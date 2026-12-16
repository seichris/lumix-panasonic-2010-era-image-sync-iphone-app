import { readFileSync } from 'node:fs'
import { cameras } from './cameras.js'

export const icons = readFileSync('icons.tsv', 'utf8').trim().split('\n').map(line => {
  const [family, id, label] = line.split('\t')
  const camera = cameras.find(c => c.id === family)
  if (!camera || !/^[A-Z0-9]+$/i.test(id) || !/^[A-Z0-9 /-]+$/i.test(label)) throw Error('Invalid icon ' + line)
  return { camera, id, label }
})

const picture = ({ id, label }, lazy = true) =>
  `<img src="/icons/${id}.webp" width="240" height="240" alt="${label} camera icon"${lazy ? ' loading="lazy"' : ''}>`

export function iconFeature(camera) {
  const picks = camera ? icons.filter(i => i.camera === camera) :
    ['GM1Orange','GX85Silver','GF7Pink','GM1SBlue','GM5Red'].map(id => icons.find(i => i.id === id))
  const url = '/app-icons/' + (camera ? '#' + camera.id : '')
  const title = camera ? `Your ${camera.id} on your Home Screen` : 'Put your LUMIX on your Home Screen.'
  return `<section class="band"><div class="wrap block icon-feature"><div>
    <div class="eyebrow"><i></i>Custom app icons · iPhone</div>
    <h2>${title}</h2>
    <p>Choose a favorite finish for Retro LUMIX Sync. One optional purchase unlocks all ${icons.length} icons and keeps camera features free.</p>
    <a class="textlink" href="${url}">Explore ${icons.length} camera icons <span aria-hidden="true">↗</span></a>
    </div><a href="${url}" class="icon-strip" aria-label="View ${camera ? camera.id : 'all'} app icons">${picks.map(icon => picture(icon)).join('')}</a>
  </div></section>`
}

export function iconGallery(badge) {
  const sample = icons.find(item => item.id === 'GM1Orange')
  const families = cameras.map(camera => {
    const options = icons.filter(i => i.camera === camera)
    const aliases = [ ...camera.models, ...options.map(i => i.label.split(' ')[0]) ]
    return `<section class="finishes" id="${camera.id}" data-models="${[...new Set(aliases)].join(' ')}">
      <h3><a href="${camera.path}">${camera.models.join(' / ')} ↗</a></h3>
      <ul>${options.map(icon => `<li><button type="button" aria-label="${icon.label}" data-icon="${icon.label}" aria-pressed="${icon === sample}">
        ${picture(icon)}<span>${icon.label}</span></button></li>`).join('')}</ul>
    </section>`
  }).join('')
  return `<div class="wrap block icon-gallery">
    <div class="icon-intro">
      <div class="eyebrow"><i></i>${icons.length} iPhone app icons</div>
      <h1>Your LUMIX on your <em>Home Screen.</em></h1>
      <p>Pick your model and try a few colors. In Retro LUMIX Sync, open <b>Custom App Icon</b> to set your favorite. One optional purchase unlocks the whole collection.</p>
      <figure class="icon-preview"><div>${picture(sample, false)}<strong>Retro LUMIX</strong></div>
        <figcaption aria-live="polite">${sample.label}</figcaption></figure>
      ${badge}
    </div>
    <div class="catalog">
      <div class="catalog-head"><h2>Find your icon</h2>
        <label class="search" hidden><input id="icon-query" type="search" aria-label="Search icons by camera or color" placeholder="Try GM1, ZS50 or silver" autocomplete="off"></label></div>
      <p role="status" id="icon-results"></p>
      ${families}
    </div>
  </div><script src="/icons.js" defer></script>`
}
