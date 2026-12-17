import SwiftUI
#if os(macOS)
import AppKit
#endif

/// The viewfinder on iPhone and Mac: live view, shutter, video, touch (click) AF and
/// shutter, zoom, manual focus, and the settings the connected camera reports as available.
struct RemoteShootingView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var session: RemoteShootingSession
    @State private var visibleNotice: RemoteShootingNotice?

    init(makeSession: @escaping @MainActor () -> RemoteShootingSession) {
        _session = StateObject(wrappedValue: makeSession())
    }

    var body: some View {
        VStack(spacing: 10) {
            statusBar
            viewfinder
            exposureReadout
            settingsStrip
            Spacer(minLength: 0)
            controlDeck
        }
        .padding(.bottom, 8)
        .background(Color.black.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .navigationTitle("Remote Shooting")
        .inlineNavigationTitle()
        .darkNavigationBar()
        .overlay(alignment: .top) { noticeBanner }
#if os(macOS)
        .background { keyboardShortcuts }
#endif
        .task { await session.start() }
        .keepsDisplayAwake()
        .onDisappear {
            Task { await session.stop() }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background: Task { await session.setAppActive(false) }
            case .active: Task { await session.setAppActive(true) }
            default: break
            }
        }
        .onChange(of: session.notice) { _, notice in
            guard let notice else { return }
            withAnimation { visibleNotice = notice }
            Task {
                try? await Task.sleep(for: .seconds(notice.style == .error ? 5 : 3))
                if visibleNotice?.id == notice.id { withAnimation { visibleNotice = nil } }
            }
        }
    }

    // MARK: Status

    private var statusBar: some View {
        HStack(spacing: 14) {
            if let battery = session.cameraState?.battery {
                Label("\(battery.level)/\(battery.maximum)", systemImage: batterySymbol(battery))
                    .accessibilityLabel("Battery \(battery.level) of \(battery.maximum)")
            }
            if let remaining = session.cameraState?.remainingPhotos {
                Label("\(remaining)", systemImage: "photo.stack")
                    .accessibilityLabel("\(remaining) photos remaining")
            }
            if session.isRecordingVideo {
                Label(recordingLabel, systemImage: "record.circle.fill")
                    .foregroundStyle(.red)
                    .accessibilityIdentifier("remote-recording-indicator")
            }
            Spacer()
            if session.controls.exposureMode != .unknown {
                Text(session.controls.exposureMode.rawValue)
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.white.opacity(0.15), in: Capsule())
                    .accessibilityLabel("Mode dial \(session.controls.exposureMode.rawValue)")
            }
        }
        .font(.caption.monospacedDigit())
        .foregroundStyle(.white)
        .padding(.horizontal)
        .frame(minHeight: 22)
    }

    private var recordingLabel: String {
        guard let seconds = session.cameraState?.videoProgressSeconds else { return "REC" }
        return String(format: "REC %d:%02d", seconds / 60, seconds % 60)
    }

    private func batterySymbol(_ battery: (level: Int, maximum: Int)) -> String {
        let fraction = Double(battery.level) / Double(battery.maximum)
        switch fraction {
        case ..<0.2: return "battery.0percent"
        case ..<0.45: return "battery.25percent"
        case ..<0.7: return "battery.50percent"
        case ..<0.95: return "battery.75percent"
        default: return "battery.100percent"
        }
    }

    // MARK: Viewfinder

    private var viewfinder: some View {
        GeometryReader { proxy in
            let imageSize = session.frame.map { CGSize(width: $0.image.width, height: $0.image.height) }
                ?? CGSize(width: 4, height: 3)
            let imageRect = Self.aspectFitRect(for: imageSize, in: proxy.size)
            ZStack(alignment: .topLeading) {
                Color.black
                // Only this layer observes the per-frame feed, so a new frame
                // redraws the picture without rebuilding menus elsewhere on screen.
                let center = session.phase == .live ? session.focusAssistCenter : nil
                let scale = center == nil ? CGFloat(1) : RemoteShootingSession.focusAssistScale
                RemoteLiveFrameLayer(feed: session.feed,
                                     imageRect: CGRect(origin: .zero, size: imageRect.size),
                                     isLive: session.phase == .live)
                    .frame(width: imageRect.width, height: imageRect.height, alignment: .topLeading)
                    .scaleEffect(scale)
                    .offset(x: (0.5 - (center?.x ?? 0.5)) * scale * imageRect.width,
                            y: (0.5 - (center?.y ?? 0.5)) * scale * imageRect.height)
                    .frame(width: imageRect.width, height: imageRect.height)
                    .clipped()
                    .offset(x: imageRect.minX, y: imageRect.minY)
                if center != nil {
                    Label("3× preview", systemImage: "plus.magnifyingglass")
                        .font(.caption.bold()).padding(6)
                        .background(.black.opacity(0.7), in: Capsule())
                        .padding(8)
                        .allowsHitTesting(false)
                }
                if let point = session.lastTouchPoint, session.phase == .live {
                    Circle()
                        .stroke(Color.yellow, lineWidth: 2)
                        .frame(width: 44, height: 44)
                        .position(x: imageRect.minX + point.x * imageRect.width,
                                  y: imageRect.minY + point.y * imageRect.height)
                        .allowsHitTesting(false)
                }
                phaseOverlay
                    .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .contentShape(Rectangle())
#if os(macOS)
            // Click to focus, meter, or shoot, like a tap on iPhone.
            .onHover { inside in
                if inside { NSCursor.crosshair.push() } else { NSCursor.pop() }
            }
#endif
            .gesture(
                SpatialTapGesture().onEnded { value in
                    guard imageRect.contains(value.location), imageRect.width > 0, imageRect.height > 0 else { return }
                    let point = CGPoint(x: (value.location.x - imageRect.minX) / imageRect.width,
                                        y: (value.location.y - imageRect.minY) / imageRect.height)
                    Task { await session.touch(at: point) }
                }
            )
        }
        .aspectRatio(4 / 3, contentMode: .fit)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("remote-shooting-viewfinder")
    }

    @ViewBuilder
    private var phaseOverlay: some View {
        switch session.phase {
        case .live:
            EmptyView()
        case .idle:
            overlayCard { ProgressView().tint(.white) }
        case let .connecting(message):
            overlayCard {
                ProgressView().tint(.white)
                Text(message)
            }
        case .awaitingCameraApproval:
            overlayCard {
                Image(systemName: "hand.raised")
                Text("Accept the connection on the camera.")
            }
        case let .paused(reason):
            overlayCard {
                Image(systemName: reason == .connectionLost ? "wifi.exclamationmark" : "pause.circle")
                Text(reason.message)
                if reason != .appInBackground {
                    Button("Retry now") { Task { await session.retry() } }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("remote-shooting-retry")
                }
            }
        case let .failed(message):
            overlayCard {
                Image(systemName: "exclamationmark.triangle")
                Text(message)
                Button("Try again") { Task { await session.retry() } }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("remote-shooting-retry")
            }
        case .ended:
            overlayCard { Text("Remote shooting ended.") }
        }
    }

    private func overlayCard<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 10, content: content)
            .font(.callout)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(16)
            .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 14))
            .padding(24)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("remote-shooting-status")
    }

    static func aspectFitRect(for imageSize: CGSize, in container: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0, container.width > 0, container.height > 0 else { return .zero }
        let scale = min(container.width / imageSize.width, container.height / imageSize.height)
        let size = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        return CGRect(x: (container.width - size.width) / 2, y: (container.height - size.height) / 2,
                      width: size.width, height: size.height)
    }

    // MARK: Exposure and settings

    private var exposureReadout: some View {
        RemoteExposureReadout(
            feed: session.feed,
            shutter: session.controls.shutter?.fallbackLabel,
            aperture: session.controls.aperture?.fallbackLabel,
            iso: session.controls.settings.first { $0.kind == .iso }?.currentLabel
        )
    }

    private var settingsStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if let shutter = session.controls.shutter { exposureMenu(shutter, id: "shutter") }
                    if let aperture = session.controls.aperture { exposureMenu(aperture, id: "aperture") }
                    ForEach(session.controls.settings) { setting in
                        settingMenu(setting)
                    }
                }
                .padding(.horizontal)
            }
            .accessibilityIdentifier("remote-settings")
            if !session.controls.hasCameraMenus, !session.controls.settings.isEmpty {
                Text("This camera did not provide its settings menu, so settings are shown read-only.")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal)
            }
        }
    }

    private func settingMenu(_ setting: RemoteShootingSetting) -> some View {
        Menu {
            if setting.groupsCompensationOptions {
                let groups = setting.compensationGroups
                ForEach(groups.neutral) { option in optionButton(option, of: setting) }
                compensationSubmenu("Brighter", systemImage: "plus.circle", options: groups.brighter, of: setting)
                compensationSubmenu("Darker", systemImage: "minus.circle", options: groups.darker, of: setting)
            } else {
                ForEach(setting.options) { option in optionButton(option, of: setting) }
            }
        } label: {
#if os(iOS)
            settingChip(title: setting.title, value: setting.currentLabel, enabled: setting.canChange)
#else
            Text(setting.currentLabel)
#endif
        }
        .macChipMenu(title: setting.title, enabled: setting.canChange && session.canOperate)
        .disabled(!setting.canChange || !session.canOperate)
        .accessibilityIdentifier("remote-setting-\(setting.kind.rawValue)")
    }

    private func optionButton(_ option: RemoteShootingSetting.Option, of setting: RemoteShootingSetting) -> some View {
        Button {
            Task { await session.apply(option, to: setting) }
        } label: {
            if setting.isCurrent(option) {
                Label(option.label, systemImage: "checkmark")
            } else {
                Text(option.label)
            }
        }
        .disabled(!option.isEnabled)
    }

    @ViewBuilder
    private func compensationSubmenu(
        _ title: String,
        systemImage: String,
        options: [RemoteShootingSetting.Option],
        of setting: RemoteShootingSetting
    ) -> some View {
        if !options.isEmpty {
            Menu {
                ForEach(options) { option in optionButton(option, of: setting) }
            } label: {
                // Name the current value on the side that holds it.
                if let current = options.first(where: setting.isCurrent) {
                    Label("\(title) (\(current.label))", systemImage: "checkmark")
                } else {
                    Label(title, systemImage: systemImage)
                }
            }
        }
    }

    private func exposureMenu(_ control: RemoteExposureControl, id: String) -> some View {
        Menu {
            let sections = control.menuSections
            exposureSubmenu(sections.higher, of: control)
            ForEach(sections.nearby) { option in exposureOptionButton(option, of: control) }
            exposureSubmenu(sections.lower, of: control)
        } label: {
#if os(iOS)
            if control.isChosenByCamera {
                // Show the value the camera is using now, not the stored A/S/M setting.
                RemoteLiveExposureChip(
                    feed: session.feed,
                    title: control.title,
                    liveValue: id == "shutter" ? \.shutterLabel : \.apertureLabel,
                    fallback: control.fallbackLabel
                )
            } else {
                RemoteSettingChip(title: control.title, value: control.currentLabel, enabled: control.isEnabled)
            }
#else
            // A Mac menu shows its label as plain text, so the chip's title sits above it.
            if control.isChosenByCamera {
                RemoteLiveExposureValue(feed: session.feed,
                                        liveValue: id == "shutter" ? \.shutterLabel : \.apertureLabel,
                                        fallback: control.fallbackLabel)
            } else {
                Text(control.currentLabel)
            }
#endif
        }
        .macChipMenu(title: control.title, enabled: control.isEnabled && session.canOperate)
        .disabled(!control.isEnabled || !session.canOperate)
        .accessibilityIdentifier("remote-setting-\(id)")
    }

    private func exposureOptionButton(_ option: LumixExposureOption, of control: RemoteExposureControl) -> some View {
        Button {
            Task { await session.apply(option, to: control) }
        } label: {
            if control.isCurrent(option) {
                Label(option.label, systemImage: "checkmark")
            } else {
                Text(option.label)
            }
        }
    }

    /// The values beyond the main menu, titled with their range (for example
    /// "1/2500 – 1/16000"), starting next to the current value.
    @ViewBuilder
    private func exposureSubmenu(_ options: [LumixExposureOption], of control: RemoteExposureControl) -> some View {
        if let nearest = options.first, let farthest = options.last {
            Menu("\(nearest.label) – \(farthest.label)") {
                ForEach(options) { option in exposureOptionButton(option, of: control) }
            }
        }
    }

    private func settingChip(title: String, value: String, enabled: Bool) -> some View {
        RemoteSettingChip(title: title, value: value, enabled: enabled)
    }

    // MARK: Controls

    private var controlDeck: some View {
        VStack(spacing: 14) {
            if session.controls.isManualFocus { manualFocusControls }
            if session.controls.supportsPowerZoom, session.zoomUnavailableMessage == nil { zoomControls }
            if let message = session.zoomUnavailableMessage {
                Text(message).font(.caption2).foregroundStyle(.white.opacity(0.7))
            }
            HStack(alignment: .center, spacing: 6) {
                Picker("Touch", selection: Binding(
                    get: { session.touchMode },
                    set: { mode in Task { await session.selectTouchMode(mode) } }
                )) {
                    ForEach(session.availableTouchModes) { mode in
                        Text(mode == .focus && session.controls.isManualFocus ? "Assist" : mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: session.allowsTouchAE ? 168 : 130)
                .accessibilityLabel("Touch action")
                .accessibilityIdentifier("remote-touch-mode")

                Spacer(minLength: 0)
                shutterButton
                Spacer(minLength: 0)

                Button {
                    Task { await session.toggleVideoRecording() }
                } label: {
                    Image(systemName: session.isRecordingVideo ? "stop.circle.fill" : "video.circle.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.red, .white.opacity(0.9))
                }
                .macPlainButton()
                .disabled(!session.canOperate)
                .frame(minWidth: 44, maxWidth: session.allowsTouchAE ? 168 : 130, alignment: .trailing)
                .accessibilityLabel(session.isRecordingVideo ? "Stop video" : "Record video")
                .macHelp(session.isRecordingVideo ? "Stop video (⇧⌘R)" : "Record video (⇧⌘R)")
                .accessibilityIdentifier("remote-video-button")
            }
            .padding(.horizontal)
        }
    }

    private var shutterButton: some View {
        ZStack {
            Circle().stroke(Color.white, lineWidth: 4).frame(width: 76, height: 76)
            Circle()
                .fill(session.isShutterPressed ? Color.gray : Color.white)
                .frame(width: 62, height: 62)
            if session.isConfirmingCapture {
                ProgressView().tint(.black)
            }
        }
        .opacity(session.canOperate ? 1 : 0.4)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard session.canOperate, !session.isShutterPressed else { return }
                    Task { await session.pressShutter() }
                }
                .onEnded { _ in Task { await session.releaseShutter() } }
        )
        .accessibilityElement()
        .accessibilityLabel("Take photo")
        .accessibilityHint("Touch and hold for burst shooting")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { Task { await session.capturePhoto() } }
        .macHelp("Click to take a photo, hold for burst (Space)")
        .accessibilityIdentifier("remote-shutter-button")
    }

    private var zoomControls: some View {
        HStack(spacing: 24) {
            holdButton("W", systemImage: "minus.magnifyingglass", identifier: "remote-zoom-wide",
                       press: { await session.startZoom(.wide, fast: false) }, release: { await session.stopZoom() })
            Text("Zoom").font(.caption).foregroundStyle(.white.opacity(0.8))
            holdButton("T", systemImage: "plus.magnifyingglass", identifier: "remote-zoom-tele",
                       press: { await session.startZoom(.tele, fast: false) }, release: { await session.stopZoom() })
        }
    }

    private var manualFocusControls: some View {
        VStack(spacing: 6) {
            HStack(spacing: 18) {
                holdButton("Near", systemImage: "chevron.backward.2", identifier: "remote-focus-near-fast",
                           press: { session.startFocusRepeat(.near, fast: true) }, release: { session.stopFocusRepeat() })
                holdButton("Near", systemImage: "chevron.backward", identifier: "remote-focus-near",
                           press: { session.startFocusRepeat(.near, fast: false) }, release: { session.stopFocusRepeat() })
                Button {
                    Task {
                        if session.touchMode != .focus { await session.selectTouchMode(.focus) }
                        session.toggleFocusAssist()
                    }
                } label: {
                    Label(session.focusAssistCenter == nil ? "3×" : "1×", systemImage: "magnifyingglass")
                        .font(.caption.bold()).frame(minWidth: 48, minHeight: 44)
                }
                .macPlainButton()
                .foregroundStyle(session.focusAssistCenter == nil ? Color.white : .yellow)
                .accessibilityLabel(session.focusAssistCenter == nil ? "Magnify preview" : "Show full preview")
                .accessibilityIdentifier("remote-mf-assist")
                .disabled(session.phase != .live)
                holdButton("Far", systemImage: "chevron.forward", identifier: "remote-focus-far",
                           press: { session.startFocusRepeat(.far, fast: false) }, release: { session.stopFocusRepeat() })
                holdButton("Far", systemImage: "chevron.forward.2", identifier: "remote-focus-far-fast",
                           press: { session.startFocusRepeat(.far, fast: true) }, release: { session.stopFocusRepeat() })
            }
            if let position = session.focusPosition {
                ProgressView(value: position.fraction)
                    .tint(.yellow)
                    .frame(maxWidth: 220)
                    .accessibilityLabel("Focus position")
            }
        }
    }

    private func holdButton(
        _ title: String,
        systemImage: String,
        identifier: String,
        press: @escaping @MainActor () async -> Void,
        release: @escaping @MainActor () async -> Void
    ) -> some View {
        HoldButton(title: title, systemImage: systemImage, isEnabled: session.canOperate, press: press, release: release)
            .macHelp("\(title): press and hold")
            .accessibilityIdentifier(identifier)
    }

#if os(macOS)
    // MARK: Keyboard

    /// Menu-style key equivalents for the viewfinder. Holding the shutter for a burst
    /// and holding zoom or focus stay pointer gestures.
    private var keyboardShortcuts: some View {
        Group {
            Button("Take photo") { Task { await session.capturePhoto() } }
                .keyboardShortcut(.space, modifiers: [])
            Button("Record video") { Task { await session.toggleVideoRecording() } }
                .keyboardShortcut("r", modifiers: [.command, .shift])
            if session.controls.supportsPowerZoom, session.zoomUnavailableMessage == nil {
                Button("Zoom in") { Task { await step(press: { await session.startZoom(.tele, fast: false) },
                                                      release: { await session.stopZoom() }) } }
                    .keyboardShortcut("=", modifiers: .command)
                Button("Zoom out") { Task { await step(press: { await session.startZoom(.wide, fast: false) },
                                                       release: { await session.stopZoom() }) } }
                    .keyboardShortcut("-", modifiers: .command)
            }
            if session.controls.isManualFocus {
                Button("Focus nearer") { Task { await step(press: { session.startFocusRepeat(.near, fast: false) },
                                                          release: { session.stopFocusRepeat() }) } }
                    .keyboardShortcut(.leftArrow, modifiers: .option)
                Button("Focus farther") { Task { await step(press: { session.startFocusRepeat(.far, fast: false) },
                                                           release: { session.stopFocusRepeat() }) } }
                    .keyboardShortcut(.rightArrow, modifiers: .option)
            }
        }
        .disabled(!session.canOperate)
        .hidden()
        .accessibilityHidden(true)
    }

    /// One short press, the same step the hold buttons' accessibility action takes.
    private func step(press: @MainActor () async -> Void, release: @MainActor () async -> Void) async {
        await press()
        try? await Task.sleep(for: .milliseconds(300))
        await release()
    }
#endif

    // MARK: Notices

    @ViewBuilder
    private var noticeBanner: some View {
        if let notice = visibleNotice {
            Text(notice.message)
                .font(.footnote.weight(.medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(noticeColor(notice.style).opacity(0.92), in: Capsule())
                .padding(.top, 6)
                .padding(.horizontal)
                .transition(.move(edge: .top).combined(with: .opacity))
                .onTapGesture { withAnimation { visibleNotice = nil } }
                .accessibilityIdentifier("remote-shooting-notice")
        }
    }

    private func noticeColor(_ style: RemoteShootingNotice.Style) -> Color {
        switch style {
        case .info: return .blue
        case .success: return .green
        case .warning: return .orange
        case .error: return .red
        }
    }
}

/// The live picture and the camera's AF frames, redrawn for every frame.
private struct RemoteLiveFrameLayer: View {
    @ObservedObject var feed: RemoteLiveViewFeed
    let imageRect: CGRect
    let isLive: Bool

    var body: some View {
        if let frame = feed.frame {
            ZStack(alignment: .topLeading) {
                Image(decorative: frame.image, scale: 1)
                    .resizable()
                    .frame(width: imageRect.width, height: imageRect.height)
                    .offset(x: imageRect.minX, y: imageRect.minY)
                    .opacity(isLive ? 1 : 0.45)
                    .allowsHitTesting(false)
                ForEach(Array(frame.metadata.afFrames.enumerated()), id: \.offset) { _, af in
                    let x0 = imageRect.minX + CGFloat(af.x0) / 1000 * imageRect.width
                    let y0 = imageRect.minY + CGFloat(af.y0) / 1000 * imageRect.height
                    let width = max(4, CGFloat(af.x1 - af.x0) / 1000 * imageRect.width)
                    let height = max(4, CGFloat(af.y1 - af.y0) / 1000 * imageRect.height)
                    Rectangle()
                        .stroke(Color(red: Double(af.red) / 255, green: Double(af.green) / 255, blue: Double(af.blue) / 255),
                                lineWidth: 2)
                        .frame(width: width, height: height)
                        .position(x: x0 + width / 2, y: y0 + height / 2)
                        .allowsHitTesting(false)
                }
            }
        }
    }
}

/// Shutter, aperture, and exposure as the camera reports them in each frame,
/// falling back to the last values read with getsetting.
private struct RemoteExposureReadout: View {
    @ObservedObject var feed: RemoteLiveViewFeed
    let shutter: String?
    let aperture: String?
    let iso: String?

    var body: some View {
        let exposure = feed.frame?.metadata.exposure
        HStack(spacing: 18) {
            Text(exposure?.shutterLabel ?? shutter ?? "–")
            Text(exposure?.apertureLabel ?? aperture ?? "–")
            Text(exposure?.exposureLabel ?? "±0")
            if let iso { Text("ISO \(iso)") }
        }
        .font(.callout.monospacedDigit().weight(.semibold))
        .foregroundStyle(.white)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("remote-exposure-readout")
    }
}

private struct RemoteSettingChip: View {
    let title: String
    let value: String
    let enabled: Bool

    var body: some View {
        VStack(spacing: 2) {
            Text(title).font(.caption2)
            Text(value).font(.callout.weight(.semibold)).lineLimit(1)
        }
        .foregroundStyle(enabled ? .white : .white.opacity(0.45))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.white.opacity(enabled ? 0.16 : 0.07), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// A read-only chip for a value the camera chooses, updated from each frame's readout.
/// It observes the feed itself so the settings strip around it does not redraw per frame.
private struct RemoteLiveExposureChip: View {
    @ObservedObject var feed: RemoteLiveViewFeed
    let title: String
    let liveValue: KeyPath<LumixLiveViewFrameMetadata.Exposure, String>
    let fallback: String

    var body: some View {
        RemoteSettingChip(
            title: title,
            value: feed.frame?.metadata.exposure?[keyPath: liveValue] ?? fallback,
            enabled: false
        )
    }
}

#if os(macOS)
/// The value a Mac menu shows for a camera-chosen exposure value, updated from each frame.
private struct RemoteLiveExposureValue: View {
    @ObservedObject var feed: RemoteLiveViewFeed
    let liveValue: KeyPath<LumixLiveViewFrameMetadata.Exposure, String>
    let fallback: String

    var body: some View {
        Text(feed.frame?.metadata.exposure?[keyPath: liveValue] ?? fallback)
    }
}
#endif

private extension View {
    /// A bare symbol button on Mac, as iOS draws a button without a style in this screen.
    @ViewBuilder
    func macPlainButton() -> some View {
#if os(macOS)
        buttonStyle(.plain)
#else
        self
#endif
    }

    /// On Mac, a camera setting is a titled pull-down menu: macOS draws a menu's label as
    /// plain text, so the chip look of the iPhone does not carry over.
    @ViewBuilder
    func macChipMenu(title: String, enabled: Bool) -> some View {
#if os(macOS)
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.white.opacity(enabled ? 0.8 : 0.45))
            self.fixedSize()
        }
#else
        self
#endif
    }
}

/// A button that reports touch-down and touch-up, for zoom and manual focus.
private struct HoldButton: View {
    let title: String
    let systemImage: String
    let isEnabled: Bool
    let press: @MainActor () async -> Void
    let release: @MainActor () async -> Void
    @State private var isPressed = false

    var body: some View {
        Image(systemName: systemImage)
            .font(.title3.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 46, height: 40)
            .background(.white.opacity(isPressed ? 0.35 : 0.16), in: RoundedRectangle(cornerRadius: 10))
            .opacity(isEnabled ? 1 : 0.4)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard isEnabled, !isPressed else { return }
                        isPressed = true
                        Task { await press() }
                    }
                    .onEnded { _ in
                        guard isPressed else { return }
                        isPressed = false
                        Task { await release() }
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                Task {
                    await press()
                    try? await Task.sleep(for: .milliseconds(300))
                    await release()
                }
            }
    }
}
