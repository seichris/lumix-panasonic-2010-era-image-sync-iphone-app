# Retro LUMIX Sync

<p align="center">
  <img src="AppStore/Screenshots/iphone/en-US/iphone-6.9/01-sync-old-lumix-en-us-iphone-6.9-1320x2868.png" alt="Retro LUMIX Sync: Sync photos from the camera to iPhone" width="24%" />
  <img src="AppStore/Screenshots/iphone/en-US/iphone-6.9/02-image-details-en-us-iphone-6.9-1320x2868.png" alt="Retro LUMIX Sync: View image details and choose import formats" width="24%" />
  <img src="AppStore/Screenshots/iphone/en-US/iphone-6.9/03-geo-locations-en-us-iphone-6.9-1320x2868.png" alt="Retro LUMIX Sync: Geotag camera photos" width="24%" />
  <img src="AppStore/Screenshots/iphone/en-US/iphone-6.9/04-live-view-en-us-iphone-6.9-1320x2868.png" alt="Retro LUMIX Sync: Shoot from iPhone with live view" width="24%" />
</p>

[![Download Retro LUMIX Sync on the App Store](https://tools.applemediaservices.com/api/badges/download-on-the-app-store/black/en-us?size=250x83)](https://apps.apple.com/us/app/gm1-sync/id6801485290)

Retro LUMIX Sync connects classic Panasonic Lumix Wi-Fi cameras to your iPhone. Browse the camera's card, import originals into Apple Photos, shoot remotely with live view, receive JPEGs as you take them, and add locations to your photos. It is an independent alternative to Panasonic's **Image App** for people who still shoot with these cameras.

Every camera feature is free. An optional one-time purchase unlocks custom app icons and supports this solo-developed project. The native Mac app uses the same home screen and camera features: card browsing and downloads to the Downloads folder, remote shooting with live view, receiving JPEGs as you shoot, writing locations, and setting the camera clock. Custom icons are iPhone-only.

The Panasonic Lumix DMC-GM1S is the primary camera validated on real hardware. The GM1, GM5, and other Image App-era Panasonic Lumix cameras from roughly the 2010s may use a compatible protocol, but model and firmware support must be verified individually. See [COMPATIBILITY.md](COMPATIBILITY.md).

Retro LUMIX Sync is not affiliated with or endorsed by Panasonic. Panasonic, LUMIX, Image App, and the camera model names belong to their respective owners.

## What's new in 1.1.0

- **A home screen organized by camera task:** choose what you want to do, follow the camera's connection steps, and join its Wi-Fi from the app.
- **Remote shooting with live view:** take photos and videos, tap to focus or shoot, and adjust settings the camera exposes. Power zoom and manual-focus controls depend on the lens and camera.
- **Receive photos as you shoot:** use **Send Images While Recording** to save incoming JPEGs to Apple Photos while the receiving screen is open.
- **Write locations to the camera's photos and set its clock:** send a recorded track to supported cameras, check written JPEG GPS data, and align the camera's time with your iPhone.
- **Custom app icons:** Black Camera is the default. One optional purchase unlocks all camera models and colors on iPhone.

These features are in the 1.1.0 source; the App Store download may be an earlier version while the update is being prepared or reviewed.

## iPhone features

| What you want to do | What the app provides |
|---|---|
| Get photos from the card | Browse photos and videos, preview images and supported MP4s, select a batch, or download all new items. Import JPEG, JPEG + RAW, RAW-only, and supported MP4 originals into Apple Photos. |
| Avoid duplicate imports | Reconcile camera items with the Photos library and identify previously imported originals. |
| Shoot from your iPhone | Live view, shutter, video recording, touch AF/shutter, and the exposure, ISO, white-balance, drive-mode, AF-area, and peaking options the camera reports. |
| Receive photos as you shoot | Join the camera's sending network, receive new JPEGs, save them to Photos, and retry files that could not be saved yet. |
| Geotag imported photos | Record a local location track, control logging from a Home Screen widget, import Google Timeline JSON, or search Apple Maps for a manual location. |
| Write locations to camera photos | Upload a recorded track to supported cameras and read back JPEG GPS data to check the result. This changes files on the card. |
| Set the camera clock | Send the iPhone's date and time to a supported camera so photo times line up with the track. |

Connect using a remembered camera network, its Wi-Fi QR code, or its Wi-Fi name and password. Camera traffic stays local, without accounts, ads, analytics, or cloud uploads.

AVCHD items can appear in the gallery when advertised by the camera. The tested GM1S advertises an AVCHD `.TS` URL that its media server does not serve, so AVCHD playback and import are shown as unavailable rather than promised as supported.

## The home screen

The iPhone app opens on a home screen organized by what you want to do. The app icon you chose sits in front of the title; tap it to choose another. The camera names in the description ("GM1, GX7, and LX100 and more") open **Cameras that work with this app**, the camera list by era. Search by camera model or regional name. Tap any camera icon to use it or see the unlock offer.

- **Geotagging:** a short explanation and the location log's status with **Start** and **Stop**. **Geotagging settings** holds the widget setup, automatic start, Google Timeline import, clearing the track, and the camera clock adjustment.
- **Use your camera:**
  - **Get photos from the card**, **Shoot from your iPhone**, **Write locations to camera photos**, and **Set the camera clock** use the camera's **Remote Shooting & View** connection.
  - **Receive photos as you shoot** uses **Send Images While Recording**.

  Each job shows the camera steps for its connection and joins the camera's network: the remembered network, its QR code, or a name and password.
- **Make it yours** lets you try camera icons in an illustrated Home Screen preview.
- **About:** a note from the developer, the app icon, the source code on GitHub, **Feature requests welcome** (opens a new GitHub issue), **Developer settings** (connection, remembered camera, camera address, and protocol tests), and the app version.

Once connected, the camera screen switches between **Photos** and **Live view** at the top; going back to the home screen keeps the connection.

## Custom app icons

Black Camera is the default on iPhone and Mac. On iPhone, **Custom App Icon** lets you search by model, regional name or color and preview any icon for free. After a successful photo import, the app can suggest matching finishes using the camera model in the file. This happens on the iPhone. A single non-consumable purchase unlocks all camera models and colors. The app displays the local App Store price and offers **Restore purchase**. Every camera feature is free. See [the catalog and testing notes](docs/custom-app-icons.md).

## Connect a GM1S

On the camera choose:

```text
Wi-Fi → New Connection → Remote Shooting & View → Direct → Image App
```

On the home screen pick **Get photos from the card**, then join the network the camera shows: with **Join** for a camera the app remembers, its QR code, or its name and password. This one **Image App Direct** connection is sufficient for browsing previews and importing supported originals; do not switch to **Send Images Stored in the Camera**.

## Confirmed GM1S protocol

Real-device testing confirms that Retro LUMIX Sync can:

- reach the camera's local `cam.cgi` control endpoint;
- switch the camera into playback mode;
- enumerate SD-card items through UPnP `ContentDirectory:1`;
- load `CAM_TN` and `CAM_LRGTN` previews;
- download original JPEG and RAW resources advertised by the camera;
- import supported MP4 resources; and
- save supported originals to Apple Photos.

The protocol is unofficial and can vary by camera model and firmware. Real GM1S checks also cover live view, shutter, video, touch AF/shutter, exposure settings, JPEG receiving, setting the clock, and writing GPS to JPEGs. See the detailed results in [COMPATIBILITY.md](COMPATIBILITY.md).

Remaining physical checks are tracked separately: [remote shooting (#30)](https://github.com/seichris/lumix-panasonic-2010-era-image-sync-iphone-app/issues/30), [location writing and clock (#31)](https://github.com/seichris/lumix-panasonic-2010-era-image-sync-iphone-app/issues/31), and [receiving photos (#32)](https://github.com/seichris/lumix-panasonic-2010-era-image-sync-iphone-app/issues/32). Burst, manual-focus movement, power zoom, interruption cases, daylight saving, and distribution-build receiving are not all qualified yet.

## Delete selected camera items

On iPhone or Mac, select items in the gallery. The trash button appears only if the camera advertises deletion and permits removal of every selected original. Review the filenames before confirming **Delete from Camera**. A JPEG and its paired RAW are one camera item. This permanently deletes both originals from the card. Imported copies stay on your device. Importing never triggers deletion.

The app rechecks each item before sending the request, checks the card afterward and reloads the gallery. If the camera stops responding, the app stops the batch. Check the card before trying again. Camera support still needs testing with a spare or backed-up card.

## Remote shooting

On the home screen tap **Shoot from your iPhone**, or switch the connected camera screen to **Live view**. Retro LUMIX Sync asks the camera for remote control (accept the request on the camera if it asks), switches it to recording mode, and shows the camera's UDP live view.

- **Shutter:** tap to take one photo, or touch and hold for burst shooting when the camera's drive mode is set to burst. A photo is reported as saved only after the camera shows card activity or a lower remaining-shot count; an accepted shutter command alone is not treated as proof.
- **Video:** start and stop recording on the camera's card.
- In **AF** mode, tap to move the focus area. In **Shutter** mode, tap to focus and take a photo. When the camera offers **AE**, tap to meter exposure without taking a photo.
- **Zoom:** shown only when the camera lists its power-zoom commands and the lens reports a focal-length range.
- In **manual focus**, the Near and Far buttons adjust focus and the phone shows the position the camera reports. In **Assist**, tap the live picture to magnify it 3×. Tap again to recenter or tap **1×** to return to the full frame. Magnification only affects the preview on the phone.
- **Shutter speed and aperture** follow the mode dial (A, S, or M). ISO, exposure compensation, white balance, Photo Style presets, drive mode, focus mode, AF area, and focus peaking list only the values the camera's own menu offers, with values the current mode disables shown as unavailable. If a camera does not provide its menu, current values are shown read-only.

Only one part of the app controls the camera's mode at a time. Opening or refreshing the gallery waits while remote shooting holds the camera in recording mode, and when you return to the gallery it switches the camera back to playback and reloads so new photos appear. Requests that belong to an earlier connection are refused, so a slow command cannot reach a camera that joined afterwards at the same address.

Live view pauses while the app is in the background and resumes when you return. If the camera is switched to playback or operated directly, remote control pauses and resumes when the camera returns to recording mode. Leaving the screen stops a video recording started from it.

## Send Images While Recording

On the camera choose **Wi‑Fi → Wi‑Fi Function → New Connection → Send Images While Recording → Smartphone → Direct → Manual Connection**. In Retro LUMIX Sync tap **Receive photos as you shoot → Start receiving**, then **Join** the camera's network on that screen (or join it in Settings and come straight back to the app). When the camera lists "Retro LUMIX Sync", select it, choose **Size → Original** for full-size JPEGs, and press **Set**.

- Each JPEG is reported as saved only after Photos has saved it.
- Incomplete uploads are discarded, and repeated deliveries of the same bytes are skipped.
- Files that cannot be saved yet, for example without Photos access, are kept on the iPhone until **Try saving again** succeeds.
- Receiving is a foreground session that keeps the screen on. It pauses when the iPhone locks or the app leaves the foreground, and resumes when you return. A photo taken while the app is away is not sent: a GM1S then shows **Connection error** and stops sending until you start its connection again. The photo stays on the card.
- A received JPEG counts as the card original only after the gallery compares it with the file on the card. A byte-identical original is then recorded as imported without saving a duplicate.

Verified on a DMC-GM1S: the camera's own search reaches the app, which answers it directly, so the camera finds Retro LUMIX Sync without Apple's multicast networking entitlement (iOS 27.2, development build). See [docs/send-images-while-recording.md](docs/send-images-while-recording.md) for the exchange the camera uses, the entitlement request, and the checks still to run.

## Geotagging

On iPhone, tap **Add geotagging widget to home screen** in **Geotagging settings** on the home screen for a widget preview and setup guide. On iOS 18 or later, touch and hold the Retro LUMIX Sync app icon on the Home Screen, then choose the small widget. The guide also includes the widget-gallery route for other versions or layouts. iOS requires adding the widget from the Home Screen; the app cannot place it automatically.

Tap the **Geotagging** widget to turn location tracking on, then tap it again to turn tracking off. Each tap opens the app and applies the action automatically; the first start asks for location permission if needed. Stopping keeps your saved track for later photo imports. A manual stop stays off when returning to the app, even with automatic start enabled, until you start tracking again or relaunch the app.

The widget shares only the logging status with the app, never coordinates or location samples. Its display refreshes after changes made in the app. iOS controls when widget refreshes appear, so the displayed status can lag behind the app, including after force-quitting it.

Location logging is optional and visible while active. During import, Retro LUMIX Sync reads the original JPEG's EXIF capture time and matches it to a nearby or interpolated point in the locally stored location track. A camera-clock adjustment can compensate when the camera clock differs from the iPhone clock.

If logging was not enabled when the photos were taken, iPhone users can export `location-history.json` from Google Maps (Settings → Personal content → Export Timeline data) and choose **Import Google Timeline JSON** in **Geotagging settings**. If the JSON text is already copied, **Paste Google Timeline JSON** accepts it directly from the clipboard. The imported points are merged into the local track; the app does not sign in to Google or upload the file.

For a direct override, select one or more images in the camera gallery and choose **Set location**. Search Apple Maps, confirm a result, and Retro LUMIX Sync stores that location locally for each selected camera item. The override is reused after reconnecting to the same camera and is applied when the image is imported to Apple Photos; selected videos are not affected.

Matches more than 15 minutes from a usable track point are rejected. The original camera file remains unchanged; on iPhone the matched `CLLocation` is supplied separately when the asset is created in Apple Photos. On Mac the single-JPEG diagnostic preview shows a match for review. Gallery downloads preserve the original files without adding location data.

### Write the track to photos on the camera

Cameras that support it can write the recorded track into the photos on their own SD card, as Panasonic's Image App does. On the home screen choose **Write locations to camera photos**, or open **Gallery actions → Write locations to camera photos…** on the connected camera screen. Choose the track period (the latest continuous recording by default), and confirm.

Retro LUMIX Sync uploads the track and asks the camera to write. The camera chooses the photos by comparing each photo's capture time on its own clock with the track. Panasonic excludes photos that already contain location information, AVCHD videos, photos taken after the upload, and photos taken while the clock was not set. The app cannot choose individual photos, and RAW and RAW+JPEG behavior has not been verified.

Writing changes the original files on the card and cannot be undone from the app; use a backed-up or disposable card the first time. A "finished" report comes from the camera itself and is not treated as proof: **Check photos in this period** reads the original JPEGs back from the card and compares their GPS data with the track.

A stopped or interrupted write can leave some photos changed. Wait for the camera to finish writing before checking. If the original connection is still available, the app can check the same period. Use a card reader to check RAW files or to verify photos after a connection change.

### Set the camera clock

**Set the camera clock** on the home screen, or **Gallery actions → Set camera clock…** on the camera screen, sets the camera's date and time from the iPhone on the next whole minute and reads the clock back where the camera allows it. Do this before shooting. It is separate from location writing, which only tells the camera the iPhone's current time before the upload and does not change the camera's clock. Like Image App, the app sends UTC time with the standard (non-daylight-saving) offset, so the camera's own Daylight Saving setting must match.

## Privacy

Retro LUMIX Sync has no accounts, advertising, analytics, tracking, or cloud service. Camera credentials are stored in the platform Keychain and are not written to diagnostics. Location tracks and camera diagnostics remain on the device or Mac. See [PRIVACY.md](PRIVACY.md) for details.

## Build and test

The project uses [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen
xcodegen generate
open LumixProbe.xcodeproj
```

Select your own Apple development team in Xcode before installing on a physical iPhone. If you are not signing for the published app, also replace the bundle identifiers with identifiers owned by your team. A physical device is required to validate Hotspot Configuration, camera networking, Photos import, and real-camera protocol behavior. Unit and simulator UI tests can run without a camera.

The iPhone app embeds a `LocationTrackingWidget` extension. For device signing, provision the extension bundle ID and enable the same App Group (`group.com.web3.gm1sync`) for both the app and extension. When using your own bundle identifiers, update the group identifier in `project.yml` and `Shared/LocationTrackingWidgetState.swift` as well.

Keep ad hoc code signing enabled when testing the widget in Simulator. A build with `CODE_SIGNING_ALLOWED=NO` can compile successfully while omitting the App Group entitlement, preventing the app and widget from sharing tracking status.

The generated project also contains a native `GM1SyncMac` target. Build it with:

```bash
xcodebuild -project LumixProbe.xcodeproj -scheme GM1SyncMac -sdk macosx build
```

The Mac app opens on the same home screen as the iPhone app, in a resizable window: the location log, **Use your camera**, the camera list, About, developer settings and the support address. `HomeView`, `ContentView`, the camera screens and their navigation are shared SwiftUI code; `PlatformAdapters.swift` holds the few platform differences (wording, system settings, keeping the Mac awake).

Pick a job on the home screen or from the **Camera** menu (⌘1–⌘5). On the camera, choose **Remote Shooting & View**, then join the camera Wi-Fi from the Mac menu bar. The camera steps page finds the camera on its own; **Check connection** (⌘R) checks at once.

- **Get photos from the card** opens the Mac gallery. The camera roll loads the newest items first. Click a thumbnail to preview it (← and → step through items), choose JPEG, JPEG + RAW or RAW for stills, and check individual files or use **Select loaded** (⌘A). Use **Load older items** for the next page. Supported videos can be selected alongside stills. **Download** (⌘↩) copies originals to Downloads and preserves existing files with the same name. A pair is two separate files. Progress, **Cancel**, **Retry failed** and the **Open Downloads** button sit below the grid. Card deletion keeps the iPhone safeguards (⌘⌫ opens the same confirmation).
- **Shoot from your Mac** shows live view with shutter (click, or hold for burst; Space), video (⇧⌘R), exposure, Photo Style and the other settings the camera offers, click to focus or meter, 3× MF assist, manual focus (⌥← ⌥→) and power zoom (⌘+ ⌘−) where the lens supports it. **Photos | Live view** at the top (⌥⌘1, ⌥⌘2) returns to the gallery.
- **Receive photos as you shoot** saves each JPEG the camera sends to Downloads. The Mac keeps receiving behind other windows and stays awake while receiving. Leaving the page stops it.
- **Write locations to camera photos** and **Set the camera clock** open from the home screen or the gallery's **Camera tools** menu, with the same confirmation, cancellation and read-back as on iPhone.

QR joining, joining Wi-Fi from inside the app, direct Photos library import and alternate icons stay iPhone-only. The Mac app is sandboxed. Its entitlements are Downloads read-write, user-selected read-only (Google Timeline files), network client, network server (the live-view UDP port and the receiver's SSDP and HTTP sockets) and location. macOS asks for Local Network access the first time the app reaches the camera. Mac tests use a simulated card and camera; physical camera validation is still needed.

## Protocol notes

Camera control uses local HTTP endpoints such as:

```text
GET http://192.168.54.1/cam.cgi?mode=getstate
GET http://192.168.54.1/cam.cgi?mode=camcmd&value=playmode
GET http://192.168.54.1/cam.cgi?mode=get_content_info
```

Remote shooting adds:

```text
GET /cam.cgi?mode=accctrl&type=req_acc&value=0&value2=GM1Sync
GET /cam.cgi?mode=camcmd&value=recmode
GET /cam.cgi?mode=startstream&value=<phone UDP port>      (keep-alive: getstate about once a second)
GET /cam.cgi?mode=camcmd&value=capture | capture_cancel | video_recstart | video_recstop
GET /cam.cgi?mode=camctrl&type=touch&value=<x>/<y>&value2=on      (0–1000 grid)
GET /cam.cgi?mode=camcmd&value=tele-normal | wide-normal | zoomstop
GET /cam.cgi?mode=camctrl&type=focus&value=tele-normal | wide-normal   (far | near)
GET /cam.cgi?mode=getinfo&type=allmenu | curmenu | lens
GET /cam.cgi?mode=getsetting&type=iso   /   setsetting&type=iso&value=800
```

Each live-view datagram carries a 32-byte header, an optional extension with AF frames and the live exposure, and one JPEG. Malformed or incomplete frames are dropped, and only datagrams from the camera's address are accepted.

Location writing and the clock use the following commands. The normal clock-setting and JPEG GPS-writing flows have been checked on a GM1S; abort, interruption, daylight saving, and RAW behavior still need validation. See [COMPATIBILITY.md](COMPATIBILITY.md#location-writing-and-clock-validation).

```text
GET  /cam.cgi?mode=setsetting&type=clock&value=YYYYMMDDhhmmss%2BHHMM   (set the clock; UTC fields + standard offset)
GET  /cam.cgi?mode=camcmd&value=playmode
GET  /cam.cgi?mode=notify&type=clock&value=YYYYMMDDhhmmss%2BHHMM       (tell the camera the phone's time)
GET  /cam.cgi?mode=startsenddata&type=geodata&value=<bytes>&value2=1   (expects <method>once</method>)
POST /cam.cgi?mode=senddata&value2=1                                   (multipart, boundary xyzxyz, bindata.bin)
GET  /cam.cgi?mode=camctrl&type=add_location_data&value=start | abort
GET  /cam.cgi?mode=getprogress&type=add_location_data                  (prepare, exec, finish, or error)
```

The track is an 8-byte header followed by 16-byte little-endian records: GPS-epoch seconds, latitude and longitude × 10⁷, altitude in metres, and `A` for samples or `V` for the end of each continuous segment.

Media enumeration uses a UPnP `ContentDirectory:1` SOAP request. Returned DIDL-Lite items may expose multiple resources for one camera item. Retro LUMIX Sync groups them by item ID and resolves profiles according to their purpose:

| Purpose | Preferred profiles |
|---|---|
| Grid thumbnail | `CAM_TN`, then `CAM_LRGTN` |
| Detail preview | `CAM_LRGTN`, then `CAM_TN` |
| Original JPEG | `CAM_ORG`, then `CAM_RAW_JPG` |
| RAW companion | `CAM_RAW` |
| MP4 video | `CAM_MP4` and compatible MP4 resources |

Previews are cached in memory. Originals are downloaded on demand, handed to Photos unchanged, and removed from temporary app storage after the import attempt.

## Help and compatibility reports

- [Support and troubleshooting](SUPPORT.md)
- [Camera compatibility candidates](COMPATIBILITY.md)
- [Open a GitHub issue](https://github.com/seichris/lumix-panasonic-2010-era-image-sync-iphone-app/issues/new)

## Protocol references

The implementation draws on behavior independently implemented or reverse-engineered in:

- `gphoto/libgphoto2`, `camlibs/lumix/lumix.c`
- `peci1/lumix-link-desktop`
- `SahajJain01/lumix-local` (GX80 live-view packet layout, menu schema, and Image App command analysis)
- `KerbalNo15/Shutterlink` (Send Images While Recording receiver, tested by its author on a GM1 and a G85)
- Panasonic Image App documentation and support history
- Panasonic/Lumix UPnP device descriptions exposing `ContentDirectory:1`

## Automated app tests

From a Mac with Xcode and XcodeGen, run `scripts/test-app.sh macOS` or `scripts/test-app.sh iOS`. The iOS run needs an available iPhone simulator. It runs the unit suite plus two simulated camera flows for deletion confirmation and remote controls. The Mac run uses the Mac test target without a signing identity. It includes `MacScreenSnapshotTests`, which lays out the Mac home, camera steps, gallery, live view, receiving, location writing, clock and camera list with the demo camera. Set `TEST_RUNNER_GM1SYNC_SNAPSHOT_DIR` to keep the PNGs.

The App tests workflow runs both platforms on pull requests that touch app code, tests or build configuration. You can also start it manually in GitHub Actions. Physical focus movement, Wi-Fi behavior and changes to a camera card still need hardware checks.
