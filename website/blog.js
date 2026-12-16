import { readFileSync, readdirSync } from 'node:fs'
import assert from 'node:assert/strict'

const text = value => typeof value === 'string' && value.trim().length > 0
const date = value => /^\d{4}-\d\d-\d\d$/.test(value) && new Date(value).toISOString().startsWith(value)
const internal = path => /^\/(?:[a-z0-9-]+\/)+$/.test(path)

export function parsePost(file, post) {
  assert.match(file, /^[a-z0-9]+(?:-[a-z0-9]+)*\.json$/)
  const { title, description, published, updated, image, alt, sections, links } = post
  assert.ok([title, description, alt].every(text), file + ' needs title, description and alt text')
  assert.ok(date(published) && (updated === undefined || (date(updated) && updated >= published)), file + ' has invalid dates')
  assert.match(image, /^\/images\/(?:blog\/)?[a-zA-Z0-9-]+\.webp$/)
  assert.ok(Array.isArray(sections) && sections.length >= 2, file + ' needs sections')
  for (const { heading, paragraphs } of sections) {
    assert.ok(text(heading) && Array.isArray(paragraphs) && paragraphs.length && paragraphs.every(text), file + ' has an incomplete section')
  }
  assert.ok(Array.isArray(links) && links.some(l => internal(l.href)), file + ' needs an internal reference')
  for (const { label, href } of links) {
    assert.ok(text(label) && text(href) && (internal(href) || new URL(href).protocol === 'https:'), file + ' has an invalid reference')
  }
  return { ...post, path: '/blog/' + file.slice(0,-5) + '/' }
}

export const posts = readdirSync('posts').filter(f => f.endsWith('.json'))
  .map(f => parsePost(f, JSON.parse(readFileSync('posts/' + f,'utf8'))))
  .sort((a,b) => b.published.localeCompare(a.published) || a.path.localeCompare(b.path))

const displayDate = iso => `<time datetime="${iso}">${new Date(iso).toLocaleDateString('en-GB', {
  year: 'numeric', month: 'long', day: 'numeric', timeZone: 'UTC'
})}</time>`

export function renderBlog({ page, esc, badge, app }) {
  if (!posts.length) return
  const intro = 'Practical notes on getting photos and video off classic Panasonic LUMIX cameras, with examples from Retro LUMIX Sync.'
  const cards = posts.map(p => `<li><a href="${p.path}">
    <img src="${p.image}" width="600" height="600" loading="lazy" alt="">
    <div>${displayDate(p.published)}<h2>${esc(p.title)}</h2><p>${esc(p.description)}</p></div>
  </a></li>`).join('')
  page('/blog/', 'LUMIX photography and camera tips', intro,
    `<section class="wrap block"><h1>Camera blog</h1><p class="intro">${intro}</p>
    <ul class="posts">${cards}</ul></section>`,
    { type: 'Blog', crumbs: [['Blog','/blog/']] })

  for (const post of posts) {
    const { path, title, description, published, updated, image, alt, sections, links } = post
    const body = sections.map(s => `<h2>${esc(s.heading)}</h2>${s.paragraphs.map(p => `<p>${esc(p)}</p>`).join('')}`).join('')
    page(path, title, description, `<article class="wrap block post">
      <a class="back" href="/blog/">← Camera blog</a>
      <div class="article-layout"><div><h1>${esc(title)}</h1>
      <p class="byline">${app} · ${displayDate(published)}${updated ? ' · Updated ' + displayDate(updated) : ''}</p>
      <p class="intro">${esc(description)}</p>${body}
      <h2>Further reading</h2>
      <ul>${links.map(l => `<li><a href="${esc(l.href)}">${esc(l.label)}</a></li>`).join('')}</ul></div>
      <aside><img class="${image.includes('/screen-') ? 'screen' : 'model-photo'}" src="${image}" alt="${esc(alt)}">${badge}</aside>
      </div></article>`,
      { type: 'BlogPosting', image, published, updated, crumbs: [['Blog','/blog/'],[title,path]] })
  }
}
