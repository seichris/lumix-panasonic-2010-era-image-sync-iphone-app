import SwiftUI

/// What someone comes to the app to do with the camera. The job decides the camera's
/// Wi-Fi function: browsing, shooting, and the camera tools use Remote Shooting & View;
/// receiving photos while shooting uses Send Images While Recording (`PushTransferView`).
enum CameraJob: String, CaseIterable, Hashable, Identifiable {
    case photos
    case liveView
    case writeLocations
    case setClock

    var id: String { rawValue }

    var title: String {
        switch self {
        case .photos: return "Get photos from the card"
        case .liveView: return "Shoot from your \(AppPlatform.deviceName)"
        case .writeLocations: return "Write locations to camera photos"
        case .setClock: return "Set the camera clock"
        }
    }

    var subtitle: String {
        switch self {
        case .photos:
            return AppPlatform.isMac ? "Browse the card and download originals" : "Browse the card and import originals"
        case .liveView: return "Live view, photos, and video"
        case .writeLocations: return "The camera adds your track's GPS to its photos"
        case .setClock: return "Match the camera's time to \(AppPlatform.thisDevice)"
        }
    }

    var systemImage: String {
        switch self {
        case .photos: return "photo.on.rectangle"
        case .liveView: return "camera.viewfinder"
        case .writeLocations: return "mappin.and.ellipse"
        case .setClock: return "clock.arrow.2.circlepath"
        }
    }

    /// The tool the camera screen opens first, for jobs that are a camera tool.
    var tool: CameraTool? {
        switch self {
        case .writeLocations: return .writeLocations
        case .setClock: return .setClock
        case .photos, .liveView: return nil
        }
    }
}

enum CameraTool: Hashable {
    case writeLocations
    case setClock
}

enum AppRoute: Hashable {
    case camera(CameraJob)
    case geotagging
    case compatibleCameras
#if os(iOS)
    case appIcon(AppIconChoice?)
#else
    /// On iPhone receiving opens full screen so it survives joining the camera's Wi-Fi;
    /// a Mac joins from the menu bar, so receiving is an ordinary page.
    case receivePhotos
#endif
    case developerSettings
}

/// The rows of the home screen's "Use your camera" section, in order, on both platforms.
enum HomeCameraAction: String, CaseIterable, Identifiable {
    case photos
    case liveView
    case receive
    case writeLocations
    case setClock

    var id: String { rawValue }

    var job: CameraJob? {
        switch self {
        case .photos: return .photos
        case .liveView: return .liveView
        case .receive: return nil
        case .writeLocations: return .writeLocations
        case .setClock: return .setClock
        }
    }

    var title: String { job?.title ?? "Receive photos as you shoot" }

    var subtitle: String {
        guard let job else {
            return AppPlatform.isMac ? "Each photo goes to Downloads as you take it" : "Each photo is saved as you take it"
        }
        return job.subtitle
    }

    var systemImage: String { job?.systemImage ?? "square.and.arrow.down.on.square" }

    /// Kept from the first iPhone release, so UI tests and accessibility tools find the same rows.
    var accessibilityIdentifier: String {
        switch self {
        case .photos: return "open-camera-photos"
        case .liveView: return "open-live-view"
        case .receive: return "open-push-transfer"
        case .writeLocations: return "home-open-location-writer"
        case .setClock: return "home-open-camera-clock"
        }
    }

    /// ⌘1 to ⌘5 in the Mac's Camera menu.
    var shortcutKey: Character {
        Character(String((Self.allCases.firstIndex(of: self) ?? 0) + 1))
    }
}

/// The navigation state both platforms share: the pushed pages and, on iPhone, the
/// full-screen receiving session. The Mac menu bar drives it through `open(_:)`.
@MainActor
final class AppNavigation: ObservableObject {
    @Published var path = NavigationPath()
    /// iPhone only: receiving runs in a full-screen cover.
    @Published var isShowingReceive = false
    /// Set while the camera is busy with a batch that leaving the page would cancel.
    @Published var isBusy = false

    var isHome: Bool { path.isEmpty && !isShowingReceive }

    func push(_ route: AppRoute) { path.append(route) }

    /// Shows `route` directly above the home screen, from anywhere in the app.
    func open(_ route: AppRoute) {
        guard !isBusy else { return }
        isShowingReceive = false
        var path = NavigationPath()
        path.append(route)
        self.path = path
    }

    func open(_ action: HomeCameraAction) {
        if let job = action.job {
            open(.camera(job))
        } else {
            openReceive()
        }
    }

    func openReceive() {
#if os(iOS)
        guard !isBusy else { return }
        isShowingReceive = true
#else
        open(.receivePhotos)
#endif
    }

    func goHome() {
        guard !isBusy else { return }
        isShowingReceive = false
        path = NavigationPath()
    }

    func back() {
        guard !isBusy, !path.isEmpty else { return }
        path.removeLast()
    }
}

/// The first screen: the location log, then the jobs that need the camera.
struct HomeView: View {
    @ObservedObject var model: ProbeViewModel
    @ObservedObject var logger: GeotagLocationLogger
    @ObservedObject var navigation: AppNavigation
#if os(iOS)
    @ObservedObject var iconStore: AppIconStore
    private var appIcon: AppIconChoice { iconStore.currentIcon ?? .primary }
#endif

    /// The camera names in the header link here; the home screen opens the camera list.
    static let compatibleCamerasURL = URL(string: "gm1sync://compatible-cameras")!

    var body: some View {
        HomeContainer {
            Section { header }
            LocationLogCard(logger: logger)
            cameraJobs
#if os(iOS)
            iconCarousel
#endif
            aboutSection
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 10) {
                    headerIcon

                    Text("Retro LUMIX Sync")
                        .font(.largeTitle.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .accessibilityIdentifier("landing-title")
                }

                Text(alternativeText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .environment(\.openURL, OpenURLAction { url in
                        guard url == Self.compatibleCamerasURL else { return .systemAction }
                        navigation.push(.compatibleCameras)
                        return .handled
                    })
                    .accessibilityIdentifier("image-app-alternative-text")
            }

            Spacer(minLength: 0)
        }
        .homeHeaderRow()
    }

    @ViewBuilder
    private var headerIcon: some View {
#if os(iOS)
        // The chosen app icon; tapping it opens the icon picker.
        Button(action: { navigation.push(.appIcon(nil)) }) {
            Self.iconImage(appIcon.previewAssetName)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("App icon: \(appIcon.title)")
        .accessibilityIdentifier("home-app-icon")
#else
        // The Mac app always uses the Black Camera icon.
        Self.iconImage(AppIconChoice.primary.previewAssetName)
            .accessibilityLabel("App icon: \(AppIconChoice.primary.title)")
            .accessibilityIdentifier("home-app-icon")
#endif
    }

    private static func iconImage(_ name: String) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: 40, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(.quaternary, lineWidth: 0.5)
            }
    }

    /// "…like the GM1, GX7, and LX100 and more.", with the camera names as one underlined link to the camera list.
    private var alternativeText: AttributedString {
        var text = AttributedString("An independent alternative to Panasonic Image App for 2010-era Lumix cameras, like the ")
        var link = AttributedString("GM1, GX7, and LX100 and more")
        link.link = Self.compatibleCamerasURL
        link.underlineStyle = .single
        text += link
        text += AttributedString(".")
        return text
    }

    private var cameraJobs: some View {
        Section {
            ForEach(HomeCameraAction.allCases) { action in
                cameraRow(action)
            }
        } header: {
            // The connection sits in the header so it stays visible above the camera jobs.
            HStack {
                Text("Use your camera")
                Spacer(minLength: 8)
                if model.isCameraConnected {
                    Label("Connected to \(model.rememberedCameraNetwork?.ssid ?? "the camera")", systemImage: "circle.fill")
                        .labelStyle(ConnectionDotLabelStyle())
                        .font(.caption)
                        .lineLimit(1)
                        .accessibilityIdentifier("home-camera-connected")
                }
            }
        } footer: {
            if !model.isCameraConnected {
                Text("Pick what you want to do. Retro LUMIX Sync then shows which camera Wi‑Fi mode to choose.")
            }
        }
    }

    @ViewBuilder
    private func cameraRow(_ action: HomeCameraAction) -> some View {
        let label = CameraJobLabel(title: action.title, subtitle: action.subtitle, systemImage: action.systemImage)
        if let job = action.job {
            NavigationLink(value: AppRoute.camera(job)) { label }
                .accessibilityIdentifier(action.accessibilityIdentifier)
        } else {
#if os(iOS)
            // Receiving opens full screen, so this row is a button styled like the links above.
            Button(action: navigation.openReceive) {
                CameraJobLabel(title: action.title, subtitle: action.subtitle,
                               systemImage: action.systemImage, showsChevron: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(action.accessibilityIdentifier)
#else
            NavigationLink(value: AppRoute.receivePhotos) { label }
                .accessibilityIdentifier(action.accessibilityIdentifier)
#endif
        }
    }

#if os(iOS)
    private var iconCarousel: some View {
        Section("Make it yours") {
            VStack(alignment: .leading, spacing: 14) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(iconStore.featuredIcons) { icon in
                            Button { navigation.push(.appIcon(icon)) } label: {
                                IconArtwork(icon: icon, side: 66)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Preview \(icon.title)")
                            .accessibilityIdentifier("featured-\(icon.rawValue)")
                        }
                    }
                }
                Button { navigation.push(.appIcon(nil)) } label: {
                    HStack {
                        Text("Explore \(AppIconChoice.paidCount) camera icons")
                        Spacer()
                        Image(systemName: "arrow.right").font(.subheadline)
                    }
                }
                .buttonStyle(.borderless)
                .accessibilityIdentifier("explore-icons")
            }
            .padding(.vertical, 6)
        }
    }
#endif

    private var aboutSection: some View {
        Section {
            Text("Hi, I'm Chris and I built this app for myself and others who love to shoot on retro LUMIX cameras. It's free, with no ads or tracking. \(supportSentence)")
                .font(.subheadline)
                .padding(.vertical, 4)
                .accessibilityIdentifier("about-developer-note")

#if os(iOS)
            NavigationLink(value: AppRoute.appIcon(nil)) {
                let cameraIconCount = AppIconChoice.allCases.filter { $0.cameraModels != nil }.count
                aboutRow("Custom App Icon", detail: "Black Camera and \(cameraIconCount) camera model icons",
                         icon: Image("BlueCameraIconPreview"))
            }
            .accessibilityIdentifier("app-icon-link")
#endif

            externalLink(HomeLinks.githubRepository, title: "View this app's code on GitHub",
                         detail: "Read the source code", symbol: "chevron.left.forwardslash.chevron.right")
                .accessibilityIdentifier("github-repository-link")

            externalLink(HomeLinks.newIssue, title: "Feature requests welcome",
                         detail: "Add feature requests and bug reports on GitHub", symbol: "lightbulb")
                .accessibilityIdentifier("feature-requests-link")

            NavigationLink(value: AppRoute.developerSettings) {
                aboutRow("Developer settings", detail: "Camera address, connection, and protocol tests",
                         icon: Image(systemName: "gearshape"))
            }
            .accessibilityIdentifier("developer-settings-link")
        } header: {
            Text("About")
        } footer: {
            VStack(spacing: 4) {
                Text(HomeLinks.appVersionText)
                    .monospacedDigit()
                    .accessibilityIdentifier("app-version")
                Link(HomeLinks.contactEmail, destination: HomeLinks.contactEmailURL)
                    .accessibilityIdentifier("contact-email")
                    .help("Write to \(HomeLinks.contactEmail)")
            }
            .font(.footnote)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
        }
    }

    /// How to support development. Icons are an iPhone purchase; the Mac app has none.
    private var supportSentence: String {
#if os(iOS)
        if iconStore.ownsPurchase { return "Thank you for supporting development :)" }
        return "Buying the icon collection helps me keep every camera feature free."
#else
        return "Feature requests and bug reports help me keep it useful."
#endif
    }

    /// A link that leaves the app, styled like the rows around it, with an outward arrow.
    private func externalLink(_ url: URL, title: String, detail: String, symbol: String) -> some View {
        Link(destination: url) {
            HStack {
                aboutRow(title, detail: detail, icon: Image(systemName: symbol))
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .tint(.primary)
#if os(macOS)
        .buttonStyle(.plain)
        .help(url.absoluteString)
#endif
    }

    private func aboutRow(_ title: String, detail: String, icon: Image) -> some View {
        HStack(spacing: 12) {
            icon
                .resizable()
                .scaledToFit()
                .foregroundStyle(.blue)
                .frame(width: 28, height: 28)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Addresses and version text the home screen and the Mac's Help menu share.
enum HomeLinks {
    static let contactEmail = "hi@retrolumixsync.com"
    static let contactEmailURL = URL(string: "mailto:\(contactEmail)")!
    static let githubRepository = URL(
        string: "https://github.com/seichris/lumix-panasonic-2010-era-image-sync-iphone-app"
    )!
    static let newIssue = URL(
        string: "https://github.com/seichris/lumix-panasonic-2010-era-image-sync-iphone-app/issues/new"
    )!

    static var appVersionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "Retro LUMIX Sync · Version \(version) (\(build))"
    }
}

/// The home screen's scrolling container: an inset list under a hidden navigation bar
/// on iPhone, a grouped form at a readable width in a Mac window.
private struct HomeContainer<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
#if os(iOS)
        List(content: content)
            .listSectionSpacing(.compact)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .overlay(alignment: .top) {
                // Keep scrolling list rows clear of the status bar.
                Color.clear.frame(height: 0).background(.regularMaterial, ignoresSafeAreaEdges: .top)
            }
            .contentMargins(.top, 0, for: .scrollContent)
#else
        Form(content: content)
            .formStyle(.grouped)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .navigationTitle("Retro LUMIX Sync")
#endif
    }
}

private extension View {
    @ViewBuilder
    func homeHeaderRow() -> some View {
#if os(iOS)
        listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 0, trailing: 20))
#else
        padding(.vertical, 6)
#endif
    }
}

private struct ConnectionDotLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon
                .font(.system(size: 8))
                .foregroundStyle(.green)
            configuration.title
        }
    }
}

struct CameraJobLabel: View {
    let title: String
    let subtitle: String
    let systemImage: String
    var showsChevron = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

/// Start or stop the location log from the home screen; everything else about
/// geotagging lives on the Geotagging settings screen.
struct LocationLogCard: View {
    @ObservedObject var logger: GeotagLocationLogger

    var body: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: logger.isLogging ? "location.fill" : "location")
                    .font(.title2)
                    .foregroundStyle(logger.isLogging ? Color.green : Color.accentColor)
                    .frame(width: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(logger.isLogging ? "Location log running" : "Location log")
                        .font(.headline)
                    Text(statusLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if logger.isLogging {
                    Button("Stop", role: .destructive) { logger.stop() }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("stop-location-log")
                } else {
                    Button("Start") { logger.start() }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("start-location-log")
                }
            }
            .padding(.vertical, 4)

            NavigationLink(value: AppRoute.geotagging) {
                Text("Geotagging settings")
                    .font(.subheadline)
            }
            .accessibilityIdentifier("open-geotagging-settings")
        } header: {
            Text("Geotagging")
        } footer: {
            Text(Self.footer)
        }
    }

    static var footer: String {
        AppPlatform.isMac
            ? "Geotagging adds this Mac's location to each photo, based on their capture time. Keep the Mac with you while you shoot."
            : "Geotagging adds this iPhone's GPS location to each photo, based on their capture time."
    }

    private var statusLine: String {
        if let problem { return problem }
        if logger.isLogging {
            let points = "\(logger.samples.count) points"
            guard let accuracy = logger.latestSample?.horizontalAccuracy, accuracy >= 0 else { return points }
            return "±\(Int(accuracy.rounded())) m · \(points)"
        }
        return logger.samples.isEmpty ? "Off. Start it before you shoot." : "Off · \(logger.samples.count) saved points"
    }

    /// The logger's message when it needs attention, such as missing permission.
    private var problem: String? {
        let message = logger.statusMessage
        let markers = ["disabled", "Allow location access", "permission", "Could not", "failed", "unavailable"]
        return markers.contains(where: message.contains) ? message : nil
    }
}

/// Everything about geotagging: the location log, the widget, automatic start,
/// Google Timeline imports, clearing the track, and the camera clock adjustment.
struct GeotaggingSettingsView: View {
    @ObservedObject var model: ProbeViewModel
    @State private var isConfirmingTrackClear = false

    var body: some View {
        SettingsContainer {
            GeotaggingControls(
                logger: model.locationLogger,
                autoStartGeotagging: $model.autoStartGeotagging,
                cameraClockOffsetMinutes: $model.cameraClockOffsetMinutes,
                clearTrack: { isConfirmingTrackClear = true }
            )
        }
        .navigationTitle("Geotagging")
        .inlineNavigationTitle()
        .alert("Clear location track?", isPresented: $isConfirmingTrackClear) {
            Button("Clear", role: .destructive) { model.locationLogger.clear() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Saved location samples will be removed from \(AppPlatform.thisDevice). Downloaded camera originals are not affected.")
        }
    }
}

/// A settings page: a list on iPhone, a grouped form on Mac.
struct SettingsContainer<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
#if os(iOS)
        List(content: content)
#else
        Form(content: content)
            .formStyle(.grouped)
#endif
    }
}

/// A camera job: the camera steps for its Wi-Fi mode until the camera is connected,
/// then the camera screen. Losing the connection shows the steps again.
struct CameraJobView<Camera: View>: View {
    let job: CameraJob
    @ObservedObject var model: ProbeViewModel
    let reconnect: () -> Void
    let scanQRCode: () -> Void
    let joinManually: () -> Void
    @ViewBuilder let camera: () -> Camera

    var body: some View {
        if model.isCameraConnected {
            camera()
        } else {
            CameraSetupView(job: job, model: model, reconnect: reconnect,
                            scanQRCode: scanQRCode, joinManually: joinManually)
        }
    }
}

struct CameraSetupView: View {
    let job: CameraJob
    @ObservedObject var model: ProbeViewModel
    /// Joins the remembered network on iPhone; checks for the camera again on Mac.
    let reconnect: () -> Void
    let scanQRCode: () -> Void
    let joinManually: () -> Void

    var body: some View {
        SettingsContainer {
            Section {
                step(1, "Choose Wi‑Fi → Wi‑Fi Function → New Connection → Remote Shooting & View.")
                step(2, "The camera shows its network name, password, and a QR code.")
                Text("Connected this camera before? Choose Wi‑Fi Function → Select a destination from History instead.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("On the camera")
            }

            Section {
                deviceSteps
                Label(model.connectionStatusMessage, systemImage: "wifi.exclamationmark")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("camera-connection-status")
            } header: {
                Text("On \(AppPlatform.thisDevice)")
            }
        }
        .navigationTitle(job.title)
        .inlineNavigationTitle()
#if os(macOS)
        // A Mac joins the camera from the menu bar, outside the app, so look for the
        // camera until it answers.
        .task {
            while !Task.isCancelled, !model.isCameraConnected {
                try? await Task.sleep(for: .seconds(3))
                guard !Task.isCancelled, !model.isCameraConnected, !model.isRunning else { continue }
                await model.refreshConnectionStatus()
            }
        }
#endif
    }

    @ViewBuilder
    private var deviceSteps: some View {
#if os(iOS)
        if let ssid = model.rememberedCameraNetwork?.ssid {
            actionButton("Join \(ssid)", systemImage: "wifi", prominent: true, action: reconnect)
                .accessibilityIdentifier("reconnect-remembered-camera")
            actionButton("Scan another camera QR code", systemImage: "qrcode.viewfinder", action: scanQRCode)
                .accessibilityIdentifier("scan-camera-qr-code")
        } else {
            actionButton("Scan camera QR code", systemImage: "qrcode.viewfinder", prominent: true, action: scanQRCode)
                .accessibilityIdentifier("scan-camera-qr-code")
        }
        actionButton("Enter wi-fi name and password", systemImage: "keyboard", action: joinManually)
            .accessibilityIdentifier("join-camera-wifi-manually")
#else
        step(3, "Click the Wi‑Fi icon in the menu bar and choose the camera's network, for example GM1S‑XXXXXX. Enter the password the camera shows.")
        step(4, "Come back here. Retro LUMIX Sync finds the camera on its own.")
        HStack {
            Button("Open Wi‑Fi Settings") { AppPlatform.openWiFiSettings() }
                .accessibilityIdentifier("open-wifi-settings")
            Spacer()
            Button(action: reconnect) {
                Label("Check connection", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut("r")
            .disabled(model.isRunning)
            .accessibilityIdentifier("check-camera-connection")
        }
#endif
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(number)")
                .font(.subheadline.monospacedDigit().bold())
                .foregroundStyle(.secondary)
            Text(text)
                .font(.subheadline)
        }
    }

#if os(iOS)
    @ViewBuilder
    private func actionButton(_ title: String, systemImage: String, prominent: Bool = false,
                              action: @escaping () -> Void) -> some View {
        let button = Button(action: action) {
            Label(title, systemImage: systemImage)
                .labelStyle(.titleAndIcon)
                .frame(maxWidth: .infinity)
        }
        .controlSize(.large)
        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
        if prominent {
            button.buttonStyle(.borderedProminent)
        } else {
            button.buttonStyle(.bordered)
        }
    }
#endif
}

/// The connected camera: its photos and its live view, switched at the top.
struct CameraScreen: View {
    enum Mode: Hashable {
        case photos
        case liveView
    }

    let job: CameraJob
    @ObservedObject var store: CameraGalleryStore
    @ObservedObject var model: ProbeViewModel
    @ObservedObject var modeCoordinator: CameraModeCoordinator
    let makeRemoteShootingSession: @MainActor () -> RemoteShootingSession
    let geotagEnvironment: CameraGeotagEnvironment
    let openPushTransfer: () -> Void
    /// Mac only: set while a connection check runs, which hides card deletion.
    var isCheckingConnection = false
    @State private var mode: Mode
    /// A camera tool the job asked for, opened once by the gallery.
    @State private var pendingTool: CameraTool?

    init(
        job: CameraJob,
        store: CameraGalleryStore,
        model: ProbeViewModel,
        modeCoordinator: CameraModeCoordinator,
        makeRemoteShootingSession: @escaping @MainActor () -> RemoteShootingSession,
        geotagEnvironment: CameraGeotagEnvironment,
        openPushTransfer: @escaping () -> Void,
        isCheckingConnection: Bool = false
    ) {
        self.job = job
        self.store = store
        self.model = model
        self.modeCoordinator = modeCoordinator
        self.makeRemoteShootingSession = makeRemoteShootingSession
        self.geotagEnvironment = geotagEnvironment
        self.openPushTransfer = openPushTransfer
        self.isCheckingConnection = isCheckingConnection
        _mode = State(initialValue: job == .liveView ? .liveView : .photos)
        _pendingTool = State(initialValue: job.tool)
    }

    /// Live view needs the camera to itself: not while importing or while
    /// another activity, such as writing locations, holds it.
    private var canSwitchMode: Bool {
        !(store.isImporting || store.isDeleting || (mode == .photos && modeCoordinator.exclusiveActivity != nil))
    }

    var body: some View {
        Group {
            switch mode {
            case .photos:
#if os(iOS)
                CameraGalleryView(
                    store: store,
                    model: model,
                    modeCoordinator: modeCoordinator,
                    geotagEnvironment: geotagEnvironment,
                    openPushTransfer: openPushTransfer,
                    pendingTool: $pendingTool
                )
#else
                MacCameraGallery(
                    store: store,
                    modeCoordinator: modeCoordinator,
                    geotagEnvironment: geotagEnvironment,
                    checkingConnection: isCheckingConnection,
                    openPushTransfer: openPushTransfer,
                    pendingTool: $pendingTool
                )
#endif
            case .liveView:
                RemoteShootingView(makeSession: makeRemoteShootingSession)
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Camera view", selection: $mode) {
                    Text("Photos").tag(Mode.photos)
                    Text("Live view").tag(Mode.liveView)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 200)
                .disabled(!canSwitchMode)
                .accessibilityIdentifier("camera-view-picker")
            }
        }
#if os(macOS)
        .background {
            // ⌘⌥1 and ⌘⌥2 switch between the card and the viewfinder.
            Group {
                Button("Photos") { mode = .photos }.keyboardShortcut("1", modifiers: [.command, .option])
                Button("Live view") { mode = .liveView }.keyboardShortcut("2", modifiers: [.command, .option])
            }
            .disabled(!canSwitchMode)
            .hidden()
        }
#endif
    }
}
