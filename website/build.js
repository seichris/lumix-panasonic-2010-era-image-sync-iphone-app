import { cpSync, mkdirSync, rmSync, writeFileSync } from 'node:fs'
import { renderHelp } from './help.js'
import { cameras } from './cameras.js'
import { iconFeature, iconGallery } from './icons.js'
import { guides } from './guides.js'
import { posts, renderBlog } from './blog.js'

const store = 'https://apps.apple.com/app/id6801485290'
const repo = 'https://github.com/seichris/lumix-panasonic-2010-era-image-sync-iphone-app'
const panasonic = 'https://av.jpn.support.panasonic.com/support/global/cs/soft/image_app/'
const app = 'Retro LUMIX Sync'
const production = Boolean(process.env.SITE_URL)
const origin = process.env.SITE_URL || 'http://127.0.0.1:4173'
if (production && (!origin.startsWith('https://') || new URL(origin).origin !== origin)) {
  throw new Error('Set SITE_URL to an HTTPS origin without a path or trailing slash')
}
rmSync('dist', { recursive: true, force: true })
cpSync('public', 'dist', { recursive: true })
const urls = []
const arrow = '<span aria-hidden="true">↗</span>'
const link = (href, text) => `<a class="textlink" href="${href}">${text} ${arrow}</a>`
const badge = `<a class="badge" href="${store}"><img src="/images/app-store.svg" width="165" height="55" alt="Download on the App Store"></a>`
const logo = `<a class="logo" href="/"><img src="/camera.svg" width="37" height="30" alt="">${app}</a>`
const blogLink = posts.length ? '<a href="/blog/">Blog</a>' : ''
const header = `<a class="skip" href="#content">Skip to content</a>
<header><div class="wrap bar">${logo}
<nav aria-label="Main"><a href="/cameras/">Cameras</a><a href="/guides/">Guides</a>${blogLink}<a href="/#faq">FAQ</a></nav>
<a class="download" href="${store}">Download <span aria-hidden="true">↗</span></a></div></header>`
const footer = `<footer><div class="wrap"><div class="bar">${logo}
<nav aria-label="Footer"><a href="/app-icons/">App icons</a><a href="/cameras/">Cameras</a><a href="/guides/">Guides</a>${blogLink}
<a href="/privacy/">Privacy</a><a href="/support/">Support</a><a href="${repo}">GitHub</a></nav>
</div><p>Retro LUMIX Sync is an independent app. Panasonic and LUMIX are trademarks of their respective owners. Panasonic does not sponsor or endorse this project.</p></div></footer>`
const esc = s => s.replaceAll('&', '&amp;').replaceAll('"', '&quot;').replaceAll('<', '&lt;').replaceAll('>', '&gt;')
const guidePath = guide => '/guides/' + guide.slug + '/'

function page(path, title, description, body, options = {}) {
  const { image = '/images/coast.webp', type = 'WebPage', crumbs = [] } = options
  const url = origin + path
  const error = path === '/404.html'
  if (!error) urls.push(url)
  const data = [{ '@type': type, name: title, url, description, image: origin + image }]
  const article = type === 'Article' || type === 'BlogPosting'
  if (article) data[0].headline = title
  if (type === 'BlogPosting') Object.assign(data[0], {
    author: { '@type': 'Organization', name: app, url: origin + '/' },
    datePublished: options.published, dateModified: options.updated || options.published
  })
  if (path === '/') data.push({ '@type': 'SoftwareApplication', name: app, operatingSystem: ['iOS','macOS'],
    applicationCategory: 'MultimediaApplication', downloadUrl: store, offers: { '@type': 'Offer', price: 0, priceCurrency: 'USD' } })
  if (crumbs.length) data.push({ '@type': 'BreadcrumbList',
    itemListElement: [['Home','/'], ...crumbs].map(([name,href],i) => ({
      '@type': 'ListItem', position: i+1, name, item: origin + href
    })) })
  const metaTitle = esc(title + ' | ' + app)
  const html = `<!doctype html>
<html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${metaTitle}</title><meta name="description" content="${esc(description)}">
${!production || error ? '<meta name="robots" content="noindex">' : ''}
${error ? '' : `<link rel="canonical" href="${url}">`}
<meta name="apple-itunes-app" content="app-id=6801485290">
<meta property="og:title" content="${metaTitle}"><meta property="og:description" content="${esc(description)}">
<meta property="og:type" content="${article ? 'article' : 'website'}"><meta property="og:url" content="${url}">
<meta property="og:image" content="${origin + image}"><meta property="og:site_name" content="${app}">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="/camera.svg"><link rel="preload" as="font" type="font/woff2" href="/dm-sans.woff2" crossorigin>
<link rel="stylesheet" href="/style.css">
<script type="application/ld+json">${JSON.stringify({'@context':'https://schema.org','@graph':data}).replaceAll('<','\\u003c')}</script>
</head><body>${header}<main id="content">${body}</main>${footer}</body></html>`
  if (!error) mkdirSync('dist' + path, { recursive: true })
  writeFileSync('dist' + path + (error ? '' : 'index.html'), html)
}

const featured = ['GM1S', 'GX80', 'GM1', 'LX100', 'GM5']
const preview = featured.map(id => cameras.find(c => c.id === id))
const shortName = c => c.models.length < 4 ? c.models.join(' / ') : c.id + ' / ' + (c.models.find(m => m.startsWith('ZS')) ?? c.models.at(-2))
function card(c, hidden = false) {
  return `<li data-names="${c.models.join(' ')}" ${hidden ? 'hidden' : ''}><a href="${c.path}">
    <img src="/images/${c.id}.webp" alt="" width="600" height="600" loading="lazy">
    <strong>${shortName(c)} ${arrow}</strong>
    <small class="${c.tested ? 'verified' : ''}">${c.tested ? 'Tested on camera' : 'Untested'} · ${c.era}</small>
    ${c.models.length > 3 ? `<small>${c.models.join(' · ')}</small>` : ''}
  </a></li>`
}
function directory(home = false) {
  const rows = home ? [...preview, ...cameras.filter(c => !preview.includes(c))] : cameras
  const count = cameras.reduce((n,c) => n+c.models.length,0)
  return `<section class="wrap block" id="cameras"><div class="section-head">
    ${home ? '<h2>Find your camera</h2>' : '<h1>LUMIX cameras</h1>'}
    <label class="search" hidden><svg viewBox="0 0 24 24" width="21" height="21" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><circle cx="10" cy="10" r="7"/><path d="m15 15 6 6"/></svg>
    <input type="search" aria-label="Search by camera model" id="model" placeholder="Search models, e.g. GX85" autocomplete="off"></label></div>
    ${home ? '' : `<p class="intro">Browse ${count} model names in ${cameras.length} camera families. We’ve tested the GM1S on hardware. The other models appear in Panasonic’s Image App catalog and still need testing with Retro LUMIX Sync.</p>`}
    <p role="status" id="matches"></p>
    <ul class="grid" id="models" ${home ? 'data-preview' : ''}>${rows.map((c,i) => card(c,home && i >= preview.length)).join('')}</ul>
    ${home ? `<div id="all-models">${link('/cameras/', 'Browse all ' + cameras.length + ' camera families')}</div>` : ''}
    <script src="/directory.js" defer></script></section>`
}
const guideList = (items = guides) => `<div class="guide-list">${items.map((g,i) =>
  `<a href="${guidePath(g)}"><small>0${i+1}</small><strong>${g.title}</strong>${arrow}</a>`).join('')}</div>`
const faq = [
  ['Does it work with my LUMIX?', 'The DMC-GM1S has been tested on real hardware. Other Image App cameras are listed with their test status in the <a href="/cameras/">camera directory</a>. A model appearing there does not guarantee compatibility.'],
  ['Is Retro LUMIX Sync free?', 'Yes. All camera features are free. A one-time purchase unlocks extra app icons and supports development.'],
  ['Do I need Wi-Fi or internet access?', 'The camera creates its own Wi-Fi network. You can transfer photos away from home without mobile data or a router. The app has no account system and does not upload your photos to a server.'],
  ['Can I use it instead of Panasonic Image App?', 'On compatible cameras, Retro LUMIX Sync can handle card imports, live view and geotagging independently. You can keep Panasonic’s app installed. Close other camera apps before connecting.'],
  ['What can I do on a Mac?', 'Join the camera network from the Mac Wi-Fi menu. You can browse the card, copy originals to Downloads and log locations. Live view and receiving photos as you shoot are iPhone features.']
]

page('/', 'Transfer LUMIX photos to iPhone & Mac',
  'Connect a classic Panasonic LUMIX camera to iPhone over Wi-Fi. Find your model, import originals, geotag photos and shoot remotely with Retro LUMIX Sync.',
  `<section class="hero"><img src="/images/coast.webp" fetchpriority="high" alt="">
    <div class="wrap"><div class="eyebrow"><i></i>For iPhone &amp; Mac</div>
    <h1>From your LUMIX<br><em>to your iPhone.</em></h1>
    <p>Import originals, shoot remotely and geotag photos over your camera’s Wi-Fi.</p>
    <div class="actions">${badge}<a href="#cameras">Find your camera <span aria-hidden="true">↓</span></a></div>
    </div></section>
    ${directory(true)}
    <section class="band"><div class="wrap block split"><div><div class="eyebrow"><i></i>Step by step</div><h2>Camera guides</h2>
    <p>From your first Wi-Fi connection to a geotagged photo in Apple Photos.</p>${link('/guides/', 'All guides')}</div>${guideList()}</div></section>
    <section class="wrap block showcase">
      <div><div class="eyebrow"><i></i>Inside the app</div><h2>Pick your best shots on the spot.</h2>
      <p>Browse your card on a bigger screen. Zoom in to check the details, then save your favorites straight to Apple Photos.</p>
      <p>All camera features are free. Optional app icons support development.</p>${badge}</div>
      <div class="screens">${['01','04','03'].map(n => {
        const g = guides.find(item => item.screen === n)
        return `<a href="${guidePath(g)}"><img src="/images/screen-${n}.webp" loading="lazy" width="660" height="1434" alt="${g.label} guide"></a>`
      }).join('')}</div>
    </section>
    ${iconFeature()}
    <section id="faq" class="wrap block split"><h2>Common questions</h2><div>${faq.map(([q,a]) => `<details><summary>${q}</summary><p>${a}</p></details>`).join('')}</div></section>`)

page('/app-icons/', 'LUMIX camera app icons for iPhone',
  'Preview custom Retro LUMIX Sync icons by Panasonic camera model and color. Match the camera on your iPhone Home Screen to your GM1, GX85, LX100 or other LUMIX.',
  iconGallery(badge), { type:'CollectionPage', image:'/images/GM1.webp', crumbs:[['App icons','/app-icons/']] })

page('/cameras/', 'Panasonic LUMIX camera compatibility & Wi-Fi setup',
  'Find your LUMIX model and regional names, check Retro LUMIX Sync test results, and get iPhone connection tips and Panasonic references.',
  directory(), { type:'CollectionPage', crumbs:[['Cameras','/cameras/']] })
page('/guides/', 'LUMIX Wi-Fi and iPhone photo guides',
  'Step-by-step help for importing photos, using live view, receiving new JPEGs, geotagging and troubleshooting Panasonic LUMIX Wi-Fi connections.',
  `<section class="wrap block"><h1>Camera guides</h1><p class="intro">Choose a task below. The camera menu examples use a GM1S. Check <a href="/cameras/">your model</a> for other names and connection options.</p>${guideList()}</section>`,
  { type:'CollectionPage', crumbs:[['Guides','/guides/']] })

for (const g of guides) {
  page(guidePath(g), g.title, g.description,
    `<article class="wrap block"><a class="back" href="/guides/">← Camera guides</a>
    <div class="article-layout"><div><h1>${g.title}</h1><p class="intro">${g.description}</p>
    <ol class="steps">${g.sections.map(([title,body]) => `<li><h2>${title}</h2><p>${body}</p></li>`).join('')}</ol>
    ${link('/cameras/', 'Find your camera')}</div>
    <aside><img class="screen" src="/images/screen-${g.screen}.webp" alt="${g.alt}" width="660" height="1434">${badge}</aside></div>
    </article><section class="wrap block related"><h2>More guides</h2>${guideList(guides.filter(other => other !== g))}</section>`,
    { type:'Article', crumbs:[['Guides','/guides/'],[g.label,guidePath(g)]] })
}

const manuals = {
  GM1: ['DMCGM1_VQT5D68', 246, 'Hold the Wi-Fi button to display the network name and password. You can also choose Wi-Fi → New Connection → Remote Shooting &amp; View.'],
  GM5: ['DMCGM5_SQW0047', 262, 'Hold Wi-Fi on the body. The GM5 displays a QR code alongside the network name and password. Press MENU/SET to enlarge the code.'],
  GX80: ['DMCGX85_SQW0669', 255, 'On the GX85 choose Setup → Wi-Fi → Wi-Fi Function → New Connection → Remote Shooting &amp; View. If the camera asks to confirm the phone on the first connection, select Yes.']
}
for (const c of cameras) {
  const { id, models, path, tested, reference, support } = c
  const manual = manuals[id]
  const setup = tested ? 'Select Wi-Fi → New Connection → Remote Shooting &amp; View → Direct → Image App. Keep the network screen visible.'
    : manual ? manual[2]
    : c.bluetooth ? 'Panasonic Image App can pair this family over Bluetooth. Retro LUMIX Sync needs the camera’s Wi-Fi network. Look for a smartphone connection without Bluetooth in the camera’s Wi-Fi settings.'
    : 'Open the camera’s Wi-Fi menu and look for a new smartphone connection for remote shooting. Menu names vary. If the camera offers a direct connection, select it and leave the network details on screen.'
  const codes = models.map(m => c.prefix + '-' + m)
  const name = shortName(c)
  const image = '/images/' + id + '.webp'
  const issue = repo + '/issues/new?title=' + encodeURIComponent(codes[0] + ' Wi-Fi test results')
  const manufacturer = panasonic + 'dsc/ios/ios' + (c.early ? '03' : '02') + '.html'
  const report = tested
    ? `<p>We also tested live view, touch shutter and camera clock updates. Burst shooting, power zoom and some reconnect cases still need testing.</p>${link(repo + '/blob/main/COMPATIBILITY.md', 'See GM1S test results')}`
    : `<p>Include your full model code, firmware, the last menu option you selected and whether an original JPEG reached Photos. Omit Wi-Fi credentials and QR codes.</p>${link(issue,'Share a test result on GitHub')}`
  page(path, 'LUMIX ' + name + ' Wi-Fi setup for iPhone',
    `${codes[0]}${models.length > 1 ? ' and regional variants' : ''} Wi-Fi and photo transfer guide. ${tested ? 'Tested with Retro LUMIX Sync on firmware 2.70.' : 'Retro LUMIX Sync compatibility is unverified.'} See connection steps and Panasonic resources.`,
    `<article class="wrap block"><a class="back" href="/cameras/">← All cameras</a>
      <div class="article-layout"><div>
      <div class="eyebrow"><i></i>Panasonic · ${c.era}</div>
      <h1>LUMIX ${name}</h1>
      <p class="codes">${codes.join(' · ')}</p>
      <p class="status ${tested ? 'verified' : ''}">${tested ? 'Tested on the GM1S · Firmware 2.70' : 'Untested with Retro LUMIX Sync'}</p>
      <p class="intro">${c.note}</p>
      ${tested ? '' : `<p>Panasonic lists this family for its own Image App. Try the steps below to check whether Retro LUMIX Sync can access your card.</p>`}
      <h2>Connect to your iPhone</h2>
      <ol class="instructions"><li>${setup}</li>
      <li>Choose <b>Get photos from the card</b> in Retro LUMIX Sync. Scan the QR code if shown, or join the displayed network by name. Allow Local Network access.</li>
      <li>Open a JPEG and import it. Check the dimensions in Apple Photos to confirm you received the original. Keep the card copy until you’ve checked it.</li></ol>
      ${link(guidePath(guides[4]),'Troubleshoot Wi-Fi')}
      <h2>${tested ? 'What else worked?' : 'Have you tried this camera?'}</h2>${report}</div>
      <aside><img class="model-photo" src="${image}" width="600" height="600" alt="LUMIX ${id} camera illustration">
      ${badge}<h2>Panasonic resources</h2>
      ${manual ? link(`https://help.na.panasonic.com/wp-content/uploads/2023/02/${manual[0]}_ENG.pdf#page=${manual[1]}`, `${reference} manual · PDF p. ${manual[1]}`) : ''}
      ${support ? link(support,reference+' support') : ''}
      ${link(manufacturer,'Image App remote controls')}
      ${c.bluetooth ? link(panasonic + 'dsc/ios/ios11.html','Pairing options') : ''}
      ${link(panasonic,'Image App model list')}</aside></div></article>
      ${iconFeature(c)}
      <section class="wrap block related"><h2>Photo guides</h2>${guideList(guides.slice(0,3))}</section>`,
    { image, crumbs:[['Cameras','/cameras/'],[name,path]] })
}
renderHelp({ page, esc, link })
renderBlog({ page, esc, badge, app })
page('/404.html', 'Page not found', 'Search for your camera or browse the guides.',
  `<section class="wrap block"><h1>Page not found</h1>${link('/cameras/','Find your camera')}</section>`)
writeFileSync('dist/robots.txt', production
  ? `User-agent: *\nAllow: /\nSitemap: ${origin}/sitemap.xml\n` : 'User-agent: *\nDisallow: /\n')
writeFileSync('dist/sitemap.xml', `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${urls.map(url => `<url><loc>${url}</loc></url>`).join('\n')}
</urlset>\n`)
console.log(`Built ${urls.length} pages for ${origin}${production ? '' : ' (preview, noindex)'}`)
