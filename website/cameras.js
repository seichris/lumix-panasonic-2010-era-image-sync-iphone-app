import { readFileSync } from 'node:fs'

// The model codes and validation status come from the project's hardware ledger.
// The second value identifies the North American support article, including color
// suffixes used in Panasonic's URL. A blank value uses Image App documentation.
const details = {
  GM1: ['GM1', 'The GM1 and GM1S have separate firmware. Even if a GM1 shows the same Image App connection screen as the GM1S, check a full JPEG download before relying on it for a trip.'],
  GM1S: ['', 'On firmware 2.70 we browsed the card, imported JPEG and RAW originals, recorded video and used touch focus. The camera also listed AVCHD clips it could not deliver. Try MP4 for video transfer.'],
  GM5: ['GM5', 'The GM5 joined Panasonic’s Image App lineup alongside the GM1S in October 2014. If you use the viewfinder, check the rear screen for the Wi-Fi details before moving to your phone.'],
  GF6: ['GF6', 'The GF6 was one of the first G bodies in Image App, added in April 2013. On iPhone start with the network name and password on the camera. You can skip the NFC instructions in older manuals.'],
  G6: ['G6', 'Panasonic added the G6 in May 2013. With an interchangeable zoom, frame the shot on the lens first. An ordinary mechanical zoom ring cannot be driven from your phone.'],
  GX7: ['GX7', 'Panasonic’s September 2013 notes specify Image App 1.7 or later for the GX7. If you are following an original setup leaflet, use its camera steps and join the network in Retro LUMIX Sync.'],
  GH4: ['GH4', 'Panasonic added GH4 support in 2014 and updated it for firmware 2.5 in 2016. Note the firmware when comparing results. Test with a still JPEG before trying video files from the GH4.'],
  GF7: ['GF7', 'Panasonic groups the GF7 with the February 2015 Image App release. For self-portraits, try a single shutter release with the camera in recording mode before experimenting with the camera’s own self-timer.'],
  G7: ['G7', 'Panasonic lists the G7 and G70 together, including a later update for Post Focus on firmware 2.0. For a transfer test, use a regular still instead of a frame from a Post Focus sequence.'],
  GX8: ['GX8', 'Panasonic excludes the GX8 from remote exposure compensation in its Image App instructions. Set compensation on the body if the control is unavailable on the phone.'],
  GF8: ['', 'The GF8 appears in the January 2016 Image App update. When testing a self-portrait, try importing one picture from the card first, then switch to Live view and check whether the focus target follows a tap.'],
  GX80: ['GX85', 'Panasonic added GX80 and GX85 together in Image App 1.9.12. You may see only a network name on the initial connection screen. Check the Wi-Fi Password setting before looking for a QR code.'],
  G80: ['G85', 'G80, G81 and G85 share a Panasonic Image App entry from October 2016. If your manual calls the camera G85, use its smartphone instructions and select the network name shown by your own body.'],
  GF9: ['GX850', 'The GF9 was also sold as GX800 and GX850. Panasonic’s US instructions use GX850. Check the full number on the base before using the similarly named GX80 instructions.'],
  GH5: ['GH5', 'Panasonic documents several GH5 firmware updates for Image App. Check which version you have, then try a normal JPEG. Remote video control and copying a large movie from the card are separate tests.'],
  G9: ['G9', 'These instructions cover the original DC-G9. For remote shooting, Panasonic documents a Priority of Remote Device option. Check whether the camera or smartphone has priority if controls are missing.'],
  GH5S: ['GH5S', 'Panasonic lists GH5S firmware separately from the GH5. Start with a still on the card, then test live view. A working live feed alone does not tell you whether the phone can import a particular movie format.'],
  GF10: ['', 'Panasonic lists the GF10 in its February 2018 Image App update. On the camera, look for the smartphone Wi-Fi connection. If a self-portrait session is already active, finish it before testing card access.'],
  GX9: ['GX9', 'For the GX9, Panasonic ties some remote controls to smartphone priority. If the phone shows a viewfinder but cannot change focus mode, check Priority of Remote Device on the camera.'],
  G90: ['G95', 'Panasonic’s current instructions group G95D with G90, G91 and G95. The US manual below uses G95. Include the final D in any test report so that firmware differences can be tracked.'],
  FT5: ['TS5', 'Panasonic covers the FT5 and TS5 in a separate early remote shooting guide. You can try transferring a JPEG over Wi-Fi with the camera’s doors closed. Use the TS5 manual for the US version.'],
  TZ40: ['ZS30', 'The 2013 family spans five product codes. Panasonic groups these models in its earlier remote shooting guide alongside the FT5. Check the label under the camera to distinguish ZS27 from ZS30.'],
  SZ9: ['SZ9', 'Panasonic’s early guide excludes the SZ9 from remote video recording and burst shooting. Try one still photo and check the saved image before testing any other controls.'],
  LF1: ['LF1', 'The LF1 joined Image App in June 2013. The camera can display a picture in its viewfinder while you review it. Return to recording mode on the body before looking for a live feed on the phone.'],
  SZ8: ['SZ8', 'Panasonic lists the SZ8 separately from the SZ9. Its remote guide excludes burst and video recording for the SZ8. A single JPEG is the most useful first test.'],
  TZ60: ['ZS40', 'Panasonic’s remote controls table specifically excludes the ZS40 from aperture and shutter adjustments. Set exposure on the body before shooting if the phone only displays the values.'],
  TZ55: ['ZS35', 'Panasonic groups TZ55, TZ56 and ZS35 in its March 2014 release. Remote video and burst are excluded in its guide. Take a single photo on the body before trying the gallery.'],
  FZ1000: ['FZ1000', 'The original FZ1000 joined Image App in July 2014. Check for the DMC prefix. The later DC-FZ1000M2 has a separate wireless setup. Try a small still transfer before testing an MP4.'],
  LX100: ['LX100', 'On the original LX100, Panasonic excludes remote aperture, shutter speed and exposure compensation in its guide. Use the physical ring and dials to set the exposure before trying live view.'],
  TZ70: ['ZS50', 'Use the ZS50 instructions for the US version of the TZ70 or TZ71. Panasonic groups these models in the February 2015 release. For long zoom shots, set the framing on the camera before opening live view.'],
  TZ57: ['ZS45', 'TZ57 and TZ58 owners can use the ZS45 manual for reference. Panasonic excludes this group from remote video and burst. Test the gallery with one still taken on the camera.'],
  SZ10: ['SZ10K', 'The US support page lists the black SZ10K. Panasonic’s remote guide excludes SZ10 video and burst controls. For a group photo, set up your framing first and test a single release.'],
  FT6: ['TS6', 'Panasonic groups the FT6 and TS6 with earlier rugged cameras in a dedicated remote guide. Check for TS6 on the label, since the later TS7 uses a different section of Panasonic’s instructions.'],
  FZ300: ['FZ300K', 'Panasonic’s Post Focus update for the FZ300 and FZ330 depends on firmware 2.0. Start with an ordinary JPEG so a special recording mode cannot obscure whether the transfer works.'],
  TZ100: ['ZS100', 'The ZS100 manual covers the US naming for this travel zoom family. A TZ100 shares its 2016 Image App entry with TZ101 and TZ110. Check for a trailing M2 or a 200-series code before following a different pairing guide.'],
  TZ80: ['ZS60', 'Panasonic added the TZ80, TZ81 and ZS60 in January 2016. The US manual uses ZS60, which can easily be confused with the older TZ60. Check the two letters before the number.'],
  FZ2000: ['FZ2500', 'The North American name for the FZ2000 is FZ2500. If you mainly record movies, include a still on the card for the first test. The camera may advertise a movie preview without offering the full video.'],
  LX9: ['LX10K', 'The LX9, LX10 and LX15 appear together in Panasonic’s October 2016 update. The US support site uses LX10K. Look for the LX10 smartphone section if your local manual uses LX15.'],
  FZ80: ['FZ80', 'This page covers the original DC-FZ80 and FZ82 from the February 2017 Image App update. Check the full suffix before trying these steps on a later FZ80D or FZ82D.'],
  TZ90: ['ZS70', 'Panasonic groups four TZ90-series regional names with ZS70. The ZS70 is a later camera than the TZ70. Use the US ZS70 reference below when comparing smartphone menus.'],
  TZ200: ['ZS200', 'The TZ200 series includes regional D revisions. Panasonic lists them together for Bluetooth pairing in Image App. The US reference uses ZS200. Record the entire model code if the menu differs.'],
  FT7: ['TS7', 'The FT7 and TS7 have a separate entry from the older FT5 and FT6 cameras. Panasonic excludes this generation from remote aperture and shutter adjustment. Set those on the camera if needed.'],
  LX100M2: ['LX100M2', 'The LX100 II carries the DC-LX100M2 code. Unlike the original LX100, the Mark II appears in Panasonic’s Bluetooth pairing list. Check the base plate before choosing a setup method.'],
  FZ1000M2: ['FZ1000M2', 'Panasonic lists the FZ1000 II as both FZ1000M2 and FZ10002. The final 2 is part of the model name. Use the Mark II instructions if you see Bluetooth options missing from the original FZ1000 manual.'],
  TZ95: ['ZS80', 'Panasonic’s current pairing guide includes the TZ95D, TZ96D and ZS80D revisions alongside the earlier TZ95 group. Use the ZS80 support page for the original US body and check your own firmware suffix.'],
  TZ99: ['ZS99K', 'Panasonic added the TZ99 and ZS99 in January 2025. The US support page lists ZS99K. This recent camera may handle authorization differently from the older models, so check for a prompt on the body.'],
  TZ300: ['ZS300', 'The April 2026 Image App update added TZ300 and ZS300. Check that your camera starts a Wi-Fi session and offers an original JPEG. Older Image App menu examples may differ on this generation.']
}

const rows = readFileSync('../COMPATIBILITY.md', 'utf8').split('\n').filter(line => line.startsWith('| Panasonic '))
export const cameras = rows.map(row => {
  const [, name, era, confidence] = row.split('|').map(s => s.trim())
  const [prefix, codes] = name.replace('Panasonic ', '').split('-')
  const models = codes.split(' / ')
  const id = models[0]
  const [us, note] = details[id]
  const category = id.startsWith('G') ? 'g-series' : 'point-and-shoot'
  const reference = us && prefix + '-' + us
  return {
    id, models, prefix, note, era, reference,
    path: '/cameras/' + id.toLowerCase() + '/',
    tested: id === 'GM1S' && confidence === 'Primary test target',
    bluetooth: ['GH5', 'G9', 'GH5S', 'GX9', 'G90', 'TZ200', 'LX100M2', 'FZ1000M2', 'TZ95', 'TZ99', 'TZ300'].includes(id),
    early: ['SZ9', 'FT5', 'FT6', 'TZ40'].includes(id),
    support: us && 'https://help.na.panasonic.com/camera-camcorder/lumix-' + category + '/' + reference.toLowerCase() + '/'
  }
})
