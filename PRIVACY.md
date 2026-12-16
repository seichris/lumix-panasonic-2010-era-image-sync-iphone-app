# Retro LUMIX Sync Privacy Policy

Last updated: December 16, 2026

Retro LUMIX Sync does not collect, transmit, sell, or share personal data with WEB3 FZCO or third parties. The app has no advertising, analytics, tracking, accounts, or cloud service.

## Camera and local network

Retro LUMIX Sync connects directly to a compatible camera over the camera's local Wi-Fi network. Camera addresses, Wi-Fi credentials, photo previews, and downloaded originals stay between the iPhone and the camera. Wi-Fi passwords are passed to Apple's system Wi-Fi configuration service and are not logged by the app.

## Photos

When the user chooses to import an image or supported video, Retro LUMIX Sync adds the selected original to Apple Photos. If the user grants Photos read access, the app compares original filenames with camera filenames to mark items that were imported previously. It does not upload the library or send its contents anywhere.

After a photo is saved, the iPhone app can match its camera model to the icon collection. It stores the last recognized model code and whether the icon suggestion has been shown on the device. It does not send the model or image metadata to a server.

## Location

Location logging is off by default. The user can start or stop it in the app or through the Geotagging Home Screen widget, and can optionally enable automatic start when opening the app. The widget shares only the logging status with the app through an on-device App Group; it does not read location samples or coordinates. Location samples are stored locally on the iPhone so imported camera photos can receive a matching location. Users may also import a Google Maps `location-history.json` export from Files or the clipboard; it is parsed and merged locally, without signing in to Google or uploading the file. Users can select images in the camera gallery, search Apple Maps, and save a manual location override; those overrides are stored locally and attached to the Photos asset only when the image is imported. If the user chooses to write locations to camera photos, the selected period of the track is sent over the camera's local Wi-Fi to the connected camera, which writes coordinates into photos on its own memory card. The user can stop logging, delete the saved track, or delete the app at any time. Location data is never sent to WEB3 FZCO or a third party.

## Purchases

The optional custom app icons are a one-time In-App Purchase through Apple's App Store. Apple handles the payment; Retro LUMIX Sync only receives Apple's confirmation that the purchase belongs to the device's Apple Account, and it does not see payment details.

## Diagnostics

Camera diagnostic logs are stored locally on the iPhone. Unsupported QR codes are represented by a keyed, non-reversible reference rather than the QR payload or Wi-Fi password.

## Data retention and deletion

Downloaded temporary files are removed after an import attempt. Location tracks and local diagnostics remain on the device until the user clears them or deletes the app.

## Contact

For privacy questions or support, open an issue in the [Retro LUMIX Sync support repository](https://github.com/seichris/lumix-panasonic-2010-era-image-sync-iphone-app/issues).
