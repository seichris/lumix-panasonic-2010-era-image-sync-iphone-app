// Keep menu labels aligned with the shipping iPhone app and the GM1S test notes.
export const guides = [
  {
    slug: 'transfer-lumix-photos-to-iphone',
    title: 'How to transfer LUMIX photos to your iPhone',
    label: 'Photo transfer', screen: '01', alt: 'The camera roll with three photos selected for import',
    description: 'Copy original JPEGs and RAW files from a Panasonic LUMIX camera into Apple Photos over Wi-Fi. Start with one photo to check the connection.',
    sections: [
      ['Start on the camera', 'Insert a card with at least one normal JPEG. On the GM1S, open <b>Wi-Fi → New Connection → Remote Shooting &amp; View → Direct → Image App</b>. Keep the network name visible. The remote option lets the phone browse the card, even if you have no plans to shoot remotely. Other cameras can use a different menu label.'],
      ['Join from your iPhone', 'Open Retro LUMIX Sync and tap <b>Get photos from the card</b>. Scan the code on the camera or enter its Wi-Fi name and password. For a remembered camera, tap <b>Join</b>. Allow Local Network access and approve the phone on the camera if prompted. A camera network can work without internet access.'],
      ['Check an original', 'Open a JPEG in the gallery, import it and allow Photos access. In Apple Photos, swipe up on the saved image. Check its dimensions against the size set on the camera. Seeing a thumbnail alone only confirms that a preview loaded.'],
      ['Import a batch', 'Use <b>Select</b> for individual frames or download all new items. Keep the camera awake until the transfer finishes. If you shot RAW + JPEG, check which formats the camera offers before starting a large batch. The app can import RAW files when the camera makes the originals available.'],
      ['If the gallery is empty', 'Check the network name, then pull to refresh. If you chose the camera menu for sending stored images, end that connection and return to remote shooting. For a camera that joins but never shows photos, follow the <a href="/guides/lumix-wifi-troubleshooting/">Wi-Fi checklist</a>.']
    ]
  },
  {
    slug: 'lumix-remote-shutter-live-view',
    title: 'Use your iPhone as a LUMIX remote shutter',
    label: 'Remote shooting', screen: '04', alt: 'Live view with a focus target and shutter controls on iPhone',
    description: 'Frame a photo in live view, tap to focus and release the shutter from your iPhone. Learn which controls depend on the camera body and lens.',
    sections: [
      ['Set up the shot', 'Put the camera on a stable surface with a memory card inserted. Set the mode dial on the body first. On the GM1S, choose <b>Wi-Fi → New Connection → Remote Shooting &amp; View → Direct → Image App</b>.'],
      ['Open the viewfinder', 'Tap <b>Shoot from your iPhone</b>, then join the camera network. If you are already browsing photos, switch to <b>Live view</b>. Accept a control request on the camera if one appears. Check that the image changes when you move a hand in front of the lens.'],
      ['Choose how a tap behaves', 'In <b>AF</b> mode, tap the subject to move the focus area, then press the on-screen shutter. In <b>Shutter</b> mode, tapping the scene can take a picture immediately. Try a single frame first. On the tested GM1S, holding the shutter did not reliably start a burst.'],
      ['Check the result', 'Switch back to <b>Photos</b> to see the new frame on the card. You can then import it. Video also records on the camera. Stop recording before leaving the live view screen.'],
      ['If a control is missing', 'The body reports the settings it can change in the current mode. Try A for aperture or S for shutter speed. A zoom ring on a lens does not necessarily mean it can zoom electronically. For a frozen view, bring the app to the foreground and return the camera to recording mode.']
    ]
  },
  {
    slug: 'geotag-lumix-photos',
    title: 'How to geotag LUMIX photos with your iPhone',
    label: 'Geotagging', screen: '03', alt: 'Location tracking and photo locations in Retro LUMIX Sync',
    description: 'Match photos to an iPhone location track, import Google Timeline or choose a point on the map. Keep the files on the camera card unchanged.',
    sections: [
      ['Check the camera clock', 'Compare the time on the camera with your phone, especially after travel. Set the clock before shooting. For photos you have already taken, use the camera clock adjustment in <b>Geotagging settings</b> to account for the difference.'],
      ['Record while you walk', 'Tap <b>Start</b> under Geotagging, allow location access and check that tracking is active. You can put the phone away and take pictures with the camera. Tap <b>Stop</b> when finished. The saved track stays on the phone.'],
      ['Match a photo', 'Join the camera and import a JPEG. The app compares its capture time with the saved track and supplies a location to Apple Photos. A point more than 15 minutes away is too far for a match. Swipe up on the imported photo to check the map before importing the rest.'],
      ['If you forgot to start tracking', 'In <b>Geotagging settings</b>, choose <b>Import Google Timeline JSON</b> if you have a location history export for the trip. For a single place, select pictures in the gallery and use <b>Set location</b> to choose a map result before importing.'],
      ['Keep card originals intact', 'Ordinary imports leave the card alone. The separate <b>Write locations to camera photos</b> action changes files on supported cameras. Back up the card before using that feature. The GM1S tests covered JPEGs only. Check for sensitive location data before sharing pictures.']
    ]
  },
  {
    slug: 'receive-lumix-photos-as-you-shoot',
    title: 'Receive LUMIX JPEGs as you shoot',
    label: 'Automatic transfer', screen: '02', alt: 'A camera photo and its file details on iPhone',
    description: 'Set up Send Images While Recording on a GM1S to deliver new JPEGs to your iPhone. Choose the original size and recover a missed shot.',
    sections: [
      ['Choose the sending mode', 'Use this for new pictures taken with the physical shutter. For earlier pictures, use the <a href="/guides/transfer-lumix-photos-to-iphone/">card import guide</a>. On a GM1S, select <b>Wi-Fi → Wi-Fi Function → New Connection → Send Images While Recording → Smartphone → Direct → Manual Connection</b>.'],
      ['Start the receiver', 'In Retro LUMIX Sync choose <b>Receive photos as you shoot → Start receiving</b>. Tap <b>Join</b> on that screen. Leave it open so the camera can find the phone. Select Retro LUMIX Sync when it appears on the camera.'],
      ['Choose the size', 'Select <b>Size → Original</b> on the camera, then press <b>Set</b>. Take a JPEG and wait for it to appear in Photos. A development build received a 4592 × 3448 JPEG from our GM1S in seven seconds. Other firmware and distribution builds still need testing.'],
      ['Recover a missed photo', 'Keep the phone unlocked with the receiver visible. If you take a photo while the app is in the background, the GM1S can end the session. Restart sending and import the missed frame from the card. If a file arrived but Photos access was blocked, grant access and tap <b>Try saving again</b>.']
    ]
  },
  {
    slug: 'lumix-wifi-troubleshooting',
    title: 'LUMIX Wi-Fi won’t connect to your iPhone?',
    label: 'Troubleshooting', screen: '01', alt: 'Connected camera gallery showing the Image App Direct connection',
    description: 'Work out why your camera network is missing, the gallery stays blank or a full-size photo will not download. Check each stage of the connection.',
    sections: [
      ['No network appears', 'Wake the camera. End any previous Wi-Fi session and start a new smartphone connection. Keep the screen with the network name open. On a GM1S choose <b>Remote Shooting &amp; View → Direct → Image App</b> for card access. Check your model guide for differences.'],
      ['The QR code fails', 'Enter the network name and password shown on the camera manually. If the camera only shows a network name, join it from iPhone Wi-Fi settings and return to the app. Confirm any request on the camera itself.'],
      ['Wi-Fi connects but the app cannot see the camera', 'Compare the iPhone’s selected network with the one on the camera. Stay connected even if iOS reports no internet. In Settings, check Local Network access for Retro LUMIX Sync. Close other camera apps and give the camera time to release the previous session. Our GM1S sometimes needed over a minute after a relaunch.'],
      ['The gallery opens but nothing imports', 'Check that the card has a JPEG, refresh the gallery, then check Photos permission. Try one still image. Some cameras list videos they cannot send. Our GM1S lists AVCHD clips but does not deliver the underlying video file.'],
      ['Report a repeatable problem', 'Include the exact model, firmware version, app version and the last step that worked. Say whether a thumbnail loaded and whether a JPEG reached Photos. Leave out network passwords, QR codes and private images. <a href="https://github.com/seichris/lumix-panasonic-2010-era-image-sync-iphone-app/issues/new">Open a support issue</a>.']
    ]
  }
]
