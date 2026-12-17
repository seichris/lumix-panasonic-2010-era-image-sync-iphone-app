import { readFileSync } from 'node:fs'

const email = 'hi@retrolumixsync.com'
// Keep the public support address usable without Cloudflare’s email-decoding script.
const contact = `<!--email_off--><a href="mailto:${email}">${email}</a><!--/email_off-->`

// Keep GitHub and the App Store policy in sync. Only render plain paragraphs and headings.
function privacyText(esc) {
  const [title, ...blocks] = readFileSync('../PRIVACY.md', 'utf8').trim().split(/\r?\n\s*\r?\n/)
  if (title !== '# Retro LUMIX Sync Privacy Policy') throw new Error('Unexpected privacy policy title')
  return blocks.map(block => block.startsWith('## ')
    ? `<h2>${esc(block.slice(3))}</h2>`
    : `<p>${esc(block).replaceAll(email, contact)}</p>`).join('\n')
}

export function renderHelp({ page, esc, link }) {
  page('/support/', 'Support for iPhone and Mac',
    'Connect your LUMIX to an iPhone or Mac, find imported photos, troubleshoot Wi-Fi and email Retro LUMIX Sync support.',
    `<article class="wrap block help"><div class="article-layout"><div>
      <div class="eyebrow"><i></i>Retro LUMIX Sync</div>
      <h1>Camera support</h1>
      <p class="intro">Need help with your camera? Email ${contact} with your camera model, app version and the step where you got stuck.</p>
      <h2>Start on the camera</h2>
      <p>On a GM1S, choose <b>Wi-Fi → New Connection → Remote Shooting &amp; View → Direct → Image App</b>. Leave the network details on screen. Menu names vary by model. <a href="/cameras/">Find your camera</a> for model-specific tips.</p>
      <h2>Connect an iPhone</h2>
      <p>Scan the camera’s QR code in Retro LUMIX Sync or join its network in Settings → Wi-Fi. Allow local network access when prompted. Open <b>Get photos from the card</b>, select a photo and import it. Look in Apple Photos for the saved copy.</p>
      <h2>Connect a Mac</h2>
      <p>Join the camera network from the Wi-Fi menu in the menu bar. Open Retro LUMIX Sync, select photos in the gallery and download them. Look in <b>Finder → Downloads</b> for the original files. Use the iPhone app for live view or receiving JPEGs as you shoot.</p>
      <h2>If the gallery stays empty</h2>
      <p>Check that the camera is awake, has a card with photos and still shows a Wi-Fi connection. A camera network can show “No Internet” and still transfer photos. Check Local Network access in Privacy &amp; Security, reconnect to the camera network and refresh the gallery.</p>
      <h2>What to send us</h2>
      <p>Include your iPhone or Mac model, system version and any error message. Please leave out passwords, QR codes and private photos. Read our <a href="/privacy/">privacy policy</a> before sharing diagnostics.</p>
    </div><aside><img class="model-photo" src="/images/GM1S.webp" width="600" height="600" alt="Panasonic LUMIX GM1S camera">
      <h2>Step-by-step guides</h2>
      ${link('/guides/lumix-wifi-troubleshooting/', 'Fix Wi-Fi problems')}
      ${link('/guides/transfer-lumix-photos-to-iphone/', 'Import photos')}
      ${link('/guides/receive-lumix-photos-as-you-shoot/', 'Receive new JPEGs')}
      ${link('/guides/lumix-remote-shutter-live-view/', 'Use live view')}
    </aside></div></article>`, { type:'ContactPage', image:'/images/GM1S.webp', crumbs:[['Support','/support/']] })

  page('/privacy/', 'Privacy policy',
    'How Retro LUMIX Sync handles camera Wi-Fi, photos, downloads, location tracks, app icon purchases and diagnostic data on iPhone and Mac.',
    `<article class="wrap block help"><div class="article-layout"><div>
      <div class="eyebrow"><i></i>Retro LUMIX Sync</div>
      <h1>Privacy policy</h1>${privacyText(esc)}
    </div><aside><h2>Privacy questions</h2><p>${contact}</p>
      ${link('/support/', 'Get camera support')}</aside></div></article>`,
    { crumbs:[['Privacy','/privacy/']] })
}
