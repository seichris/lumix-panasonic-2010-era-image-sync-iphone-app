import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { mkdtempSync, readFileSync, cpSync, rmSync, existsSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { cameras } from './cameras.js'
import { icons } from './icons.js'
import { guides } from './guides.js'
import { posts, parsePost } from './blog.js'

function build(t, origin, fixture) {
  const tmp = mkdtempSync(join(tmpdir(), 'retro-site-'))
  t.after(() => rmSync(tmp, { recursive:true, force:true }))
  const cwd = join(tmp,'site')
  cpSync('../COMPATIBILITY.md', join(tmp,'COMPATIBILITY.md'))
  cpSync('../PRIVACY.md', join(tmp,'PRIVACY.md'))
  for (const file of ['help.js','build.js','icons.js','icons.tsv','cameras.js','guides.js','blog.js','posts','public']) cpSync(file,join(cwd,file),{ recursive:true })
  if (fixture) writeFileSync(join(cwd,'posts/test-fixture.json'),JSON.stringify(fixture))
  execFileSync(process.execPath,['build.js'],{ cwd, env:{...process.env, SITE_URL:origin} })
  return path => readFileSync(join(cwd,'dist',path,path.endsWith('/') ? 'index.html' : ''),'utf8')
}

test('published site has unique canonical pages, crawlable links and local assets', t => {
  const origin = 'https://camera.example'
  const read = build(t, origin)
  const sitemap = read('/sitemap.xml')
  const urls = Array.from(sitemap.matchAll(/<loc>(.*?)<\/loc>/g), m => m[1])
  const paths = new Set(urls.map(url => new URL(url).pathname))
  assert.equal(paths.size, 6 + cameras.length + guides.length + (posts.length ? posts.length + 1 : 0))
  assert.equal(urls.length, paths.size)
  assert.ok(read('/robots.txt').includes('Sitemap: ' + origin + '/sitemap.xml'))
  assert.match(read('/404.html'), /noindex/)
  const titles = new Set(), descriptions = new Set(), reachable = new Set(['/'])
  for (const path of reachable) {
    const html = read(path)
    assert.ok(urls.includes(origin + path),path)
    assert.ok(html.includes(`<link rel="canonical" href="${origin}${path}">`))
    assert.doesNotMatch(html,/noindex|undefined|localhost|127\.0\.0\.1/)
    assert.equal(html.match(/<h1>/g)?.length,1)
    titles.add(html.match(/<title>(.+?)<\/title>/)[1])
    descriptions.add(html.match(/name="description" content="([^"]+)"/)[1])
    const graph = JSON.parse(html.match(/application\/ld\+json">(.+?)<\/script>/)[1])['@graph']
    assert.equal(graph[0].url,origin + path)
    if (path.startsWith('/blog/') && path !== '/blog/') {
      assert.equal(graph[0]['@type'], 'BlogPosting')
      assert.equal(graph[0].datePublished,posts.find(p=>p.path===path).published)
      assert.ok(read('/blog/').includes('href="' + path + '"'))
    }
    assert.ok(read(new URL(graph[0].image).pathname).length)
    for (const [,href] of html.matchAll(/(?:href|src)="([^"]+)"/g)) {
      const url = new URL(href,origin+path)
      if (url.protocol === 'mailto:') {
        assert.equal(href,'mailto:hi@retrolumixsync.com')
        continue
      }
      if (url.origin !== origin) {
        assert.equal(url.protocol,'https:')
        continue
      }
      const content = read(url.pathname)
      if (url.pathname.endsWith('/')) reachable.add(url.pathname)
      if (url.hash) assert.ok(content.includes(`id="${url.hash.slice(1)}"`),href)
    }
  }
  assert.deepEqual(reachable,paths)
  assert.equal(titles.size, paths.size)
  assert.equal(descriptions.size, paths.size)
})

test('all regional names have one family and only GM1S has hardware evidence', () => {
  assert.equal(cameras.length,47)
  assert.deepEqual(cameras.filter(c=>c.tested).map(c=>c.id),['GM1S'])
  const names = cameras.flatMap(c=>c.models)
  assert.equal(new Set(names).size,104)
  assert.equal(names.length,104)
  assert.equal(new Set(cameras.map(c=>c.note)).size,cameras.length)
  for (const c of cameras) assert.ok(existsSync('public/images/' + c.id + '.webp'))
})

test('preview stays out of search results', t => {
  const read = build(t,'')
  assert.match(read('/robots.txt'), /Disallow: \//)
  for (const path of ['/','/cameras/gm1s/','/guides/']) assert.match(read(path), /name="robots" content="noindex"/)
})

test('post data cannot introduce markup, unsafe links or invalid dates into metadata', t => {
  const valid = {
    title: 'Test title', description: 'Test summary', published: '2026-12-16',
    image: '/images/GM1S.webp', alt: 'Illustration',
    sections: ['One','Two'].map(heading => ({ heading, paragraphs: ['Paragraph'] })),
    links: [{label:'Camera',href:'/cameras/gm1s/'}]
  }
  assert.equal(parsePost('field-notes.json',valid).path, '/blog/field-notes/')
  const read = build(t,'https://camera.example',{ ...valid, title: '<script>Probe</script>' })
  const path = '/blog/test-fixture/'
  assert.ok(read('/').includes('href="/blog/"'))
  assert.ok(read('/blog/').includes('href="' + path + '"'))
  assert.ok(read('/sitemap.xml').includes('https://camera.example' + path))
  assert.ok(read(path).includes('<h1>&lt;script&gt;Probe&lt;/script&gt;</h1>'))
  assert.ok(!read(path).includes('<script>Probe'))
  for (const change of [
    {updated:'2026-12-15'}, {published:'2026-02-30'}, {image:'../private.webp'},
    {sections:[]}, {links:[...valid.links, {label:'Link',href:'javascript:alert(1)'}]}
  ]) assert.throws(()=>parsePost('field-notes.json',{...valid,...change}))
  assert.throws(()=>parsePost('../index.json',valid))
})

test('all iPhone icons appear in the catalog and on the right camera pages', t => {
  const read = build(t, 'https://camera.example')
  const gallery = read('/app-icons/')
  assert.equal(icons.length, 121)
  assert.equal(new Set(icons.map(i => i.id)).size, icons.length)
  assert.equal(gallery.match(/data-icon="/g).length, icons.length)
  assert.ok(read('/').includes('href="/app-icons/"'))
  for (const camera of cameras) {
    const family = read(camera.path)
    const options = icons.filter(i => i.camera === camera)
    assert.ok(options.length, camera.id)
    assert.equal(family.match(/src="\/icons\//g).length, options.length)
    for (const { id } of options) {
      assert.ok(family.includes('/icons/' + id + '.webp'))
      assert.ok(gallery.includes('/icons/' + id + '.webp'))
    }
  }
})

test('App Store links provide contact details, platform help and the shared policy', t => {
  const read = build(t, 'https://retrolumixsync.com')
  for (const path of ['/support/', '/privacy/']) {
    assert.ok(read('/').includes(`href="${path}"`))
    assert.ok(read(path).includes('<!--email_off--><a href="mailto:hi@retrolumixsync.com">hi@retrolumixsync.com</a><!--/email_off-->'))
    assert.match(read(path), /iPhone/)
    assert.match(read(path), /Downloads/)
  }
  for (const [, heading] of readFileSync('../PRIVACY.md', 'utf8').matchAll(/^## (.+)$/gm)) {
    assert.ok(read('/privacy/').includes(`<h2>${heading}</h2>`))
  }
})
