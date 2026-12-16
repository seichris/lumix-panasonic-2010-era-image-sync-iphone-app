import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { mkdtempSync, readFileSync, cpSync, rmSync, existsSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { cameras } from './cameras.js'
import { guides } from './guides.js'

function build(t, origin) {
  const tmp = mkdtempSync(join(tmpdir(), 'retro-site-'))
  t.after(() => rmSync(tmp, { recursive:true, force:true }))
  const cwd = join(tmp,'site')
  cpSync('../COMPATIBILITY.md', join(tmp,'COMPATIBILITY.md'))
  for (const file of ['build.js','cameras.js','guides.js','public']) cpSync(file,join(cwd,file),{ recursive:true })
  execFileSync(process.execPath,['build.js'],{ cwd, env:{...process.env, SITE_URL:origin} })
  return path => readFileSync(join(cwd,'dist',path,path.endsWith('/') ? 'index.html' : ''),'utf8')
}

test('published site has unique canonical pages, crawlable links and local assets', t => {
  const origin = 'https://camera.example'
  const read = build(t, origin)
  const sitemap = read('/sitemap.xml')
  const urls = Array.from(sitemap.matchAll(/<loc>(.*?)<\/loc>/g), m => m[1])
  const paths = new Set(urls.map(url => new URL(url).pathname))
  assert.equal(paths.size, 3 + cameras.length + guides.length)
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
    assert.ok(read(new URL(graph[0].image).pathname).length)
    for (const [,href] of html.matchAll(/(?:href|src)="([^"]+)"/g)) {
      const url = new URL(href,origin+path)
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
