import MapKit
import SwiftUI
#if os(iOS)
import UIKit
import UniformTypeIdentifiers
#endif

#if os(iOS)
struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model: ProbeViewModel
    @StateObject private var galleryStore = CameraGalleryStore()
    @StateObject private var modeCoordinator: CameraModeCoordinator
    @StateObject private var pushTransferHistory: CameraPushTransferHistory
    @StateObject private var iconStore: AppIconStore
    @State private var presentedSheet: ConnectionSheet?
    @State private var isShowingPushTransfer = false
    @State private var suggestedIcon: AppIconChoice?
    @State private var path = NavigationPath()
    private let usesFixture: Bool
    private let usesPushTransferFixture: Bool

    init() {
        let model = ProbeViewModel()
        let arguments = ProcessInfo.processInfo.arguments
        let usesFixture = arguments.contains("-UITestConnectedGallery")
        let usesPushTransferFixture = arguments.contains("-UITestPushTransfer")
        let usesIconPurchaseFixture = arguments.contains("-UITestIconPurchase")
        // As the host of unit tests the app doesn't contact the App Store.
        let hostsUnitTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        let coordinator = CameraModeCoordinator(connectionScope: model.connectionScope)
        let pushHistory = CameraPushTransferHistory(
            store: usesFixture || usesPushTransferFixture
                ? InMemoryCameraPushTransferHistoryStore()
                : UserDefaultsCameraPushTransferHistoryStore()
        )
        self.usesFixture = usesFixture
        self.usesPushTransferFixture = usesPushTransferFixture
        _model = StateObject(wrappedValue: model)
        _modeCoordinator = StateObject(wrappedValue: coordinator)
        _pushTransferHistory = StateObject(wrappedValue: pushHistory)
        if usesIconPurchaseFixture || hostsUnitTests {
            _iconStore = StateObject(wrappedValue: Self.testIcons(arguments))
        } else {
            _iconStore = StateObject(wrappedValue: AppIconStore(service: StoreKitIconPurchaseService()))
        }
        if usesFixture {
            let client = CoordinatedCameraGalleryClient(base: DemoCameraGalleryClient(), coordinator: coordinator)
            _galleryStore = StateObject(
                wrappedValue: CameraGalleryStore(clientProvider: { client }, pushTransferHistory: pushHistory)
            )
        } else {
            _galleryStore = StateObject(
                wrappedValue: CameraGalleryStore(clientProvider: {
                    CoordinatedCameraGalleryClient(base: model.makeClient(), coordinator: coordinator)
                }, sourceIdentifierProvider: {
                    model.rememberedCameraNetwork?.ssid
                        ?? model.host.trimmingCharacters(in: .whitespacesAndNewlines)
                }, importReconciler: SystemCameraImportReconciler(), pushTransferHistory: pushHistory)
            )
        }
    }

    private static func testIcons(_ arguments: [String]) -> AppIconStore {
        let store = AppIconStore(service: DemoIconPurchaseService(),
                                 defaults: UserDefaults(suiteName: "icon-test-" + UUID().uuidString)!)
        if arguments.contains("-UITestImportedGM1") { store.photoSaved(model: "DMC-GM1") }
        return store
    }

    private var geotagEnvironment: CameraGeotagEnvironment {
        if usesFixture {
            return CameraGeotagEnvironment(
                makeCamera: { DemoGeotagCamera() },
                samples: { DemoGeotagCamera.demoSamples() }
            )
        }
        let model = self.model
        return CameraGeotagEnvironment(
            makeCamera: { model.makeClient() },
            samples: { model.locationLogger.samples }
        )
    }

    private var canSuggestIcon: Bool {
        scenePhase == .active && path.isEmpty && !isShowingPushTransfer && presentedSheet == nil
            && !galleryStore.isImporting && suggestedIcon == nil && iconStore.shouldOffer
    }

    private var cameraHost: String { model.host.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func makePushTransferSession() -> PushTransferSession {
        let host = cameraHost
        let model = self.model
        var dependencies = PushTransferDependencies.standard(
            cameraHost: host,
            importer: SystemCameraMediaImporter(),
            history: pushTransferHistory,
            registrationCamera: { LumixClient(host: host) },
            locationSamples: { model.locationLogger.samples },
            cameraClockOffset: { model.cameraClockOffsetMinutes * 60 }
        )
        dependencies.onPhotoSaved = { [iconStore] in iconStore.photoSaved(model: $0) }
        dependencies.cameraNetworkName = { model.rememberedCameraNetwork?.ssid }
        dependencies.joinCameraNetwork = { try await model.joinRememberedCameraNetwork() }
        if usesPushTransferFixture {
            // The scripted camera starts off its network, so the UI test joins it from the screen.
            let network = DemoCameraNetwork()
            dependencies.localAddress = { _ in network.address }
            dependencies.cameraNetworkName = { DemoCameraNetwork.name }
            dependencies.joinCameraNetwork = { try await network.join() }
            dependencies.makeServer = { receiver, _ in DemoPushTransferServer(receiver: receiver) }
            dependencies.makeAnnouncer = { _, _, _, emit in DemoSSDPAnnouncer(emit: emit) }
            dependencies.registrationCamera = { DemoRemoteCamera() }
            dependencies.importer = DemoPushTransferImporter()
            dependencies.pendingDirectory = FileManager.default.temporaryDirectory
                .appendingPathComponent("PushTransferUITest-\(UUID().uuidString)", isDirectory: true)
        }
        return PushTransferSession(dependencies: dependencies, coordinator: modeCoordinator)
    }

    private func makeRemoteShootingSession() -> RemoteShootingSession {
        if usesFixture {
            return RemoteShootingSession(camera: DemoRemoteCamera(), coordinator: modeCoordinator) {
                DemoLiveViewSource()
            }
        }
        let client = model.makeClient()
        return RemoteShootingSession(camera: client, coordinator: modeCoordinator) {
            LumixLiveViewReceiver(cameraHost: client.host)
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            HomeView(
                model: model,
                logger: model.locationLogger,
                iconStore: iconStore,
                openCompatibleCameras: { path.append(AppRoute.compatibleCameras) },
                openAppIcon: { path.append(AppRoute.appIcon($0)) },
                openReceive: { isShowingPushTransfer = true }
            )
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
        .task {
            model.startGeotaggingIfEnabled()
            await model.refreshConnectionStatus(waitingForRememberedCamera: true)
        }
        .onAppear {
            galleryStore.onPhotoSaved = { [iconStore] in iconStore.photoSaved(model: $0) }
        }
        .task(id: canSuggestIcon) {
            guard canSuggestIcon else { return }
            // Camera Wi-Fi often lacks internet. Recheck StoreKit after leaving the camera.
            await iconStore.refresh()
            guard !Task.isCancelled, iconStore.shouldOffer, iconStore.price != nil,
                  let first = iconStore.matchingIcons.first else { return }
            suggestedIcon = first
        }
        .sheet(item: $suggestedIcon) { icon in
            AppIconOfferSheet(icon: icon, store: iconStore, camera: iconStore.cameraModel)
                .onAppear { iconStore.markOffered() }
        }
        .onOpenURL { url in
            guard model.handleLocationTrackingURL(url) else { return }
            presentedSheet = nil
            // Show the location log's new state on the home screen, unless an import is running.
            if !galleryStore.isImporting, !galleryStore.isDeleting { path = NavigationPath() }
        }
        .onChange(of: model.isCameraConnected) { _, isConnected in
            guard !isConnected else { return }
            Task { await galleryStore.resetForReconnect() }
        }
        .onChange(of: model.connectionGeneration) { _, _ in
            // A remote shooting session (or any exclusive activity) belongs to the
            // connection that started it; revoke it when that connection ends.
            modeCoordinator.connectionDidChange()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            model.startGeotaggingIfEnabled()
            Task {
                guard !galleryStore.isDeleting else { return }
                if !model.isCameraConnected { await galleryStore.resetForReconnect() }
                await model.refreshConnectionStatus(waitingForRememberedCamera: true)
                if model.isCameraConnected, !galleryStore.isImporting, !galleryStore.isDeleting {
                    await galleryStore.reloadAllMedia()
                }
            }
        }
        .sheet(item: $presentedSheet) { destination in
            switch destination {
            case .qrScanner:
                QRCodeScannerSheet { payload in
                    Task {
                        await galleryStore.resetForReconnect()
                        await model.joinCameraWiFi(qrPayload: payload)
                    }
                }
            case .manualJoin:
                ManualWiFiJoinSheet { ssid, password, isWEP in
                    Task {
                        await galleryStore.resetForReconnect()
                        await model.joinCameraWiFi(ssid: ssid, password: password, isWEP: isWEP)
                    }
                }
            }
        }
        // A full-screen cover survives the iPhone joining the camera's Wi-Fi during setup.
        .fullScreenCover(isPresented: $isShowingPushTransfer) {
            PushTransferView(cameraHost: cameraHost, makeSession: makePushTransferSession) {
                isShowingPushTransfer = false
            }
        }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case let .camera(job):
            CameraJobView(
                job: job,
                model: model,
                reconnect: {
                    Task {
                        await galleryStore.resetForReconnect()
                        await model.reconnectToRememberedCamera()
                    }
                },
                scanQRCode: { presentedSheet = .qrScanner },
                joinManually: { presentedSheet = .manualJoin }
            ) {
                CameraScreen(
                    job: job,
                    store: galleryStore,
                    model: model,
                    modeCoordinator: modeCoordinator,
                    makeRemoteShootingSession: makeRemoteShootingSession,
                    geotagEnvironment: geotagEnvironment,
                    openPushTransfer: { isShowingPushTransfer = true }
                )
            }
        case .geotagging:
            GeotaggingSettingsView(model: model)
        case .compatibleCameras:
            CameraCompatibilityView(iconStore: iconStore)
        case .appIcon(let preview):
            AppIconPickerView(store: iconStore, initial: preview)
        case .developerSettings:
            CameraDiagnosticsView(model: model) {
                Task {
                    await galleryStore.resetForReconnect()
                    await model.refreshConnectionStatus()
                }
            }
        }
    }
}

/// Developer settings: the camera connection and remembered network, the camera address,
/// and the protocol tests.
private struct CameraDiagnosticsView: View {
    @ObservedObject var model: ProbeViewModel
    let checkCameraConnection: () -> Void
    @State private var isConfirmingCameraForget = false

    var body: some View {
        List {
            Section("Connection") {
                Label(
                    model.isCameraConnected ? "Connected to camera" : model.connectionStatusMessage,
                    systemImage: model.isCameraConnected ? "checkmark.circle.fill" : "wifi.exclamationmark"
                )
                .foregroundStyle(model.isCameraConnected ? .green : .secondary)
                Text("Use one camera mode: Remote Shooting & View → Direct → Image App. Browsing and original downloads do not require a second Wi-Fi destination.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let rememberedCameraSSID = model.rememberedCameraNetwork?.ssid {
                    LabeledContent("Remembered camera", value: rememberedCameraSSID)
                    Button("Forget \(rememberedCameraSSID)", role: .destructive) {
                        isConfirmingCameraForget = true
                    }
                    .accessibilityIdentifier("forget-remembered-camera")
                }
            }

            Section("Camera") {
                TextField("Camera IP", text: $model.host)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.numbersAndPunctuation)
                    .accessibilityIdentifier("camera-ip-address")
                Button("Check connection", action: checkCameraConnection)
                    .accessibilityIdentifier("check-camera-connection")
                Text("The GM1S normally uses 192.168.54.1 in Image App Direct mode.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Protocol tests") {
                Button("Probe getstate") { model.probeState() }
                Button("Request camera access") { model.requestAccess() }
                Button("Run full probe") { model.runFullProbe() }
                    .fontWeight(.semibold)
                Button("Probe media server directly") { model.browseFirstFiveDirectly() }
                Button("Browse final 5 records") { model.browseLastFive() }
                Button("Download first original JPEG") { model.downloadFirstOriginal() }
                    .disabled(model.isRunning)
                LabeledContent("Last result") {
                    Text(model.lastResult)
                        .accessibilityIdentifier("lastResult")
                }
            }
            .disabled(model.isRunning)

            if let photo = model.downloadedPhoto {
                DownloadedPhotoGeotagPreview(
                    photo: photo,
                    logger: model.locationLogger,
                    cameraClockOffsetMinutes: model.cameraClockOffsetMinutes,
                    isSaving: model.isSavingPhoto,
                    save: model.saveDownloadedOriginal
                )
            }

            if !model.resources.isEmpty {
                Section("Advertised resources") {
                    ForEach(model.resources) { resource in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(resource.profileName ?? "Unknown profile").font(.headline)
                            Text(resource.title ?? resource.url.lastPathComponent).font(.subheadline)
                            Text(resource.url.absoluteString)
                                .font(.caption2.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                }
            }

            Section {
                HStack {
                    Text("Raw probe log").font(.headline)
                    Spacer()
                    Button("Clear") { model.clearLog() }.font(.caption)
                }
                Text(model.log)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
            }
        }
        .navigationTitle("Developer settings")
        .overlay {
            if model.isRunning { ProgressView().controlSize(.large) }
        }
        .alert("Forget remembered camera?", isPresented: $isConfirmingCameraForget) {
            Button("Forget", role: .destructive) { model.forgetRememberedCamera() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Retro LUMIX Sync will remove the saved Wi-Fi password and its Auto-Join configuration. You will need to scan the camera QR code again.")
        }
    }
}

struct GeotaggingControls: View {
    @ObservedObject var logger: GeotagLocationLogger
    @Binding var autoStartGeotagging: Bool
    @Binding var cameraClockOffsetMinutes: Double
    let clearTrack: () -> Void
    @State private var isShowingTimelineImporter = false
    @State private var timelineImportError: String?
    @State private var didPasteTimelineData = false
    @State private var isImportingTimeline = false

    var body: some View {
        Section {
            if logger.isLogging {
                HStack {
                    Label("Location log running", systemImage: "location.fill")
                    Spacer()
                    if let accuracyLabel {
                        Text(accuracyLabel)
                            .monospacedDigit()
                    }
                }
                    .foregroundStyle(.green)
                Button("Stop location log", role: .destructive) { logger.stop() }
                    .accessibilityIdentifier("stop-location-log")
            } else {
                Button { logger.start() } label: {
                    Label("Start location log", systemImage: "location.circle.fill")
                }
                .accessibilityIdentifier("start-location-log")
            }

            if !logger.isLogging, logger.statusMessage != "Location logging is off." {
                Text(logger.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            LocationTrackingWidgetSetupButton()

            Toggle(isOn: $autoStartGeotagging) {
                Label("Start geotagging on app start", systemImage: "location.fill.viewfinder")
            }
            .accessibilityIdentifier("auto-start-geotagging")

            Button {
                isShowingTimelineImporter = true
            } label: {
                Label("Import Google Timeline JSON", systemImage: "arrow.down.doc")
            }
            .accessibilityIdentifier("import-google-timeline")
            .disabled(isImportingTimeline)

            Button {
                importTimelineFromClipboard()
            } label: {
                Label {
                    Text(
                        didPasteTimelineData
                            ? "Successfully pasted Timeline data"
                            : "Paste Google Timeline JSON"
                    )
                } icon: {
                    Image(
                        systemName: didPasteTimelineData
                            ? "checkmark.circle.fill"
                            : "doc.on.clipboard"
                    )
                    .foregroundStyle(didPasteTimelineData ? .green : .accentColor)
                }
            }
            .accessibilityIdentifier("paste-google-timeline")
            .disabled(isImportingTimeline)

            Text("Export location-history.json from Google Maps, choose it here, or copy its JSON and paste it. Imported points are merged with the saved track.")
                .font(.caption)
                .foregroundStyle(.secondary)

            if !logger.samples.isEmpty {
                Button("Clear saved location track", role: .destructive, action: clearTrack)
                    .disabled(logger.isLogging || isImportingTimeline)
            }

            Stepper(value: $cameraClockOffsetMinutes, in: -720...720, step: 1) {
                LabeledContent("Camera clock adjustment") {
                    Text(clockOffsetLabel)
                }
            }
            .accessibilityIdentifier("camera-clock-adjustment")

            Text("Start before shooting. The visible location session continues while this iPhone is locked. Use a positive adjustment when the camera is behind the iPhone, or a negative one when it is ahead.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .fileImporter(
            isPresented: $isShowingTimelineImporter,
            allowedContentTypes: [.json],
            onCompletion: importTimeline
        )
        .alert(
            "Google Timeline import failed",
            isPresented: Binding(
                get: { timelineImportError != nil },
                set: { if !$0 { timelineImportError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(timelineImportError ?? "The selected file could not be imported.")
        }
    }

    private func importTimeline(from result: Result<URL, Error>) {
        switch result {
        case let .success(url):
            importTimeline(pasted: false) {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                return try GoogleTimelineImporter.samples(from: url)
            }
        case let .failure(error):
            if (error as NSError).code != NSUserCancelledError {
                timelineImportError = error.localizedDescription
            }
        }
    }

    private func importTimelineFromClipboard() {
        guard let text = UIPasteboard.general.string,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            didPasteTimelineData = false
            timelineImportError = "The clipboard does not contain JSON text. Copy the Google Timeline export, then try again."
            return
        }

        importTimeline(pasted: true) { try GoogleTimelineImporter.samples(from: text) }
    }

    private func importTimeline(pasted: Bool, read: @escaping @Sendable () throws -> [LocationSample]) {
        guard !isImportingTimeline else { return }
        isImportingTimeline = true
        didPasteTimelineData = false
        Task { @MainActor in
            defer { isImportingTimeline = false }
            do {
                let imported = try await Task.detached(priority: .userInitiated, operation: read).value
                try logger.importSamples(imported)
                didPasteTimelineData = pasted
            } catch {
                timelineImportError = error.localizedDescription
            }
        }
    }

    private var accuracyLabel: String? {
        guard let accuracy = logger.latestSample?.horizontalAccuracy,
              accuracy >= 0 else { return nil }
        return "±\(Int(accuracy.rounded())) m"
    }

    private var clockOffsetLabel: String {
        let minutes = Int(cameraClockOffsetMinutes)
        if minutes == 0 { return "None" }
        return String(format: "%+d min", minutes)
    }
}

private struct DownloadedPhotoGeotagPreview: View {
    let photo: DownloadedPhoto
    @ObservedObject var logger: GeotagLocationLogger
    let cameraClockOffsetMinutes: Double
    let isSaving: Bool
    let save: () -> Void

    private var match: GeotagMatch? {
        guard let captureDate = photo.captureDate else { return nil }
        return LocationTrackMatcher.match(
            captureDate: captureDate,
            samples: logger.samples,
            cameraClockOffset: cameraClockOffsetMinutes * 60
        )
    }

    var body: some View {
        Section("Downloaded photo") {
            Text(photo.originalFilename)
                .font(.headline)

            if let captureDate = photo.captureDate {
                LabeledContent("Camera time") {
                    Text(captureDate.formatted(date: .abbreviated, time: .standard))
                }
            } else {
                Label("No EXIF capture time", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
                Text("This file can still be saved unchanged, but it cannot be matched automatically to the location track.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let match {
                MatchedLocationMap(match: match)
                Label(match.quality.rawValue, systemImage: qualityIcon(match.quality))
                    .foregroundStyle(qualityColor(match.quality))
                LabeledContent("Position") {
                    Text(String(format: "%.5f, %.5f", match.latitude, match.longitude))
                        .font(.caption.monospaced())
                }
                LabeledContent("Accuracy", value: "±\(Int(match.horizontalAccuracy.rounded())) m")
                LabeledContent("Method", value: match.method.rawValue)
                LabeledContent("Nearest sample", value: timeDifferenceLabel(match.nearestSampleTimeDifference))
            } else if photo.captureDate != nil {
                Label("No nearby location sample", systemImage: "location.slash")
                    .foregroundStyle(.orange)
                Text("Record a location track near the photo time or adjust the camera clock. Matches farther than 15 minutes are rejected.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button(match == nil ? "Save original without location" : "Save original with this location", action: save)
                .buttonStyle(.borderedProminent)
                .disabled(isSaving)
                .accessibilityIdentifier("save-downloaded-photo")

            Text("Photos receives the original camera file as its unadjusted resource. The map location is attached to the Photos asset; the downloaded JPEG bytes and the camera SD card are not modified.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func timeDifferenceLabel(_ interval: TimeInterval) -> String {
        if interval < 1 { return "same moment" }
        if interval < 60 { return "\(Int(interval.rounded())) sec away" }
        return "\(Int((interval / 60).rounded())) min away"
    }

    private func qualityIcon(_ quality: GeotagMatch.Quality) -> String {
        switch quality {
        case .excellent: return "checkmark.circle.fill"
        case .good: return "checkmark.circle"
        case .uncertain: return "exclamationmark.triangle"
        }
    }

    private func qualityColor(_ quality: GeotagMatch.Quality) -> Color {
        quality == .uncertain ? .orange : .green
    }
}

struct MatchedLocationMap: View {
    private let location: PhotoGeotagLocation
    private let markerTitle: String

    init(match: GeotagMatch) {
        location = PhotoGeotagLocation(match: match)
        markerTitle = "Matched location"
    }

    init(location: PhotoGeotagLocation, markerTitle: String = "Photo location") {
        self.location = location
        self.markerTitle = markerTitle
    }

    var body: some View {
        Map(initialPosition: .region(region)) {
            Marker(markerTitle, coordinate: location.location.coordinate)
        }
        .frame(height: 180)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityLabel("Map preview of the matched photo location")
        .id("\(location.latitude)-\(location.longitude)")
    }

    private var region: MKCoordinateRegion {
        MKCoordinateRegion(
            center: location.location.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        )
    }
}

private enum ConnectionSheet: String, Identifiable {
    case qrScanner
    case manualJoin

    var id: String { rawValue }
}
#else
struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model: ProbeViewModel
    @StateObject private var galleryStore: CameraGalleryStore
    @State private var downloadTask: Task<Void, Never>?
    @State private var checkingConnection = false

    init() {
        let model = ProbeViewModel()
        _model = StateObject(wrappedValue: model)
        _galleryStore = StateObject(wrappedValue: CameraGalleryStore(
            clientProvider: { model.makeClient() },
            sourceIdentifierProvider: { String(model.connectionGeneration) },
            importer: MacDownloadsImporter(),
            importHistoryStore: InMemoryCameraImportHistoryStore(),
            locationOverrideStore: InMemoryCameraLocationOverrideStore()
        ))
    }

    private func checkConnection() async {
        guard downloadTask == nil, !galleryStore.isDeleting, !checkingConnection else { return }
        checkingConnection = true
        defer { checkingConnection = false }
        await model.refreshConnectionStatus()
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.isCameraConnected {
                    MacCameraGallery(store: galleryStore, downloadTask: $downloadTask,
                                     checkingConnection: checkingConnection)
                        .id(model.connectionGeneration)
                } else {
                    ContentUnavailableView {
                        Label("Connect your LUMIX", systemImage: "camera")
                    } description: {
                        Text("Choose Remote Shooting & View on your camera, then join its Wi-Fi network from the Mac menu bar.")
                        Text(model.connectionStatusMessage)
                            .font(.callout)
                    } actions: {
                        Button("Check connection") { Task { await checkConnection() } }
                            .buttonStyle(.borderedProminent)
                        NavigationLink("Settings") { MacSettingsView(model: model) }
                    }
                }
            }
            .navigationTitle("Retro LUMIX Sync")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        MacSettingsView(model: model)
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .disabled(downloadTask != nil || galleryStore.isDeleting)
                    .accessibilityIdentifier("app-settings-toolbar")
                }
            }
            .overlay {
                if model.isRunning { ProgressView().controlSize(.large) }
            }
            .task {
                model.startGeotaggingIfEnabled()
                await checkConnection()
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active, downloadTask == nil, !galleryStore.isDeleting else { return }
                model.startGeotaggingIfEnabled()
                Task { await checkConnection() }
            }
        }
        .frame(minWidth: 680, minHeight: 480)
    }
}

private struct MacSettingsView: View {
    @ObservedObject var model: ProbeViewModel
    @State private var isConfirmingTrackClear = false

    var body: some View {
        List {
            if !model.isCameraConnected {
                CameraConnectionGuide(
                    statusMessage: model.connectionStatusMessage,
                    rememberedCameraSSID: nil,
                    reconnect: {},
                    scanQRCode: {},
                    joinManually: {}
                )
            }

            Section("Camera") {
                if model.isCameraConnected {
                    Label("Connected to camera", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
                TextField("Camera IP", text: $model.host)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("camera-ip-address")
                Text("The default address for this camera generation is 192.168.54.1.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Compatibility") {
                NavigationLink {
                    CameraCompatibilityView()
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Cameras that work with this app")
                        Text("GM-family and Panasonic Image App models by era")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("camera-compatibility-link")
            }

            Section("Appearance") {
                Label("Black Camera app icon", systemImage: "app.fill")
                Text("Retro LUMIX Sync uses the Black Camera logo on Mac.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            GeotaggingControls(
                logger: model.locationLogger,
                autoStartGeotagging: $model.autoStartGeotagging,
                cameraClockOffsetMinutes: $model.cameraClockOffsetMinutes,
                clearTrack: { isConfirmingTrackClear = true }
            )

            Section("Mac") {
                Label("Native Mac app", systemImage: "laptopcomputer")
                Text("Join the camera Wi-Fi from the macOS menu bar. Downloaded originals are copied to your Downloads folder.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Protocol tests") {
                Button("Probe getstate") { model.probeState() }
                Button("Request camera access") { model.requestAccess() }
                Button("Run full probe") { model.runFullProbe() }
                    .fontWeight(.semibold)
                Button("Probe media server directly") { model.browseFirstFiveDirectly() }
                Button("Browse final 5 records") { model.browseLastFive() }
                Button("Download first original JPEG") { model.downloadFirstOriginal() }
                    .disabled(model.isRunning)
                LabeledContent("Last result") {
                    Text(model.lastResult)
                        .accessibilityIdentifier("lastResult")
                }
            }
            .disabled(model.isRunning)

            if let photo = model.downloadedPhoto {
                DownloadedPhotoGeotagPreview(
                    photo: photo,
                    logger: model.locationLogger,
                    cameraClockOffsetMinutes: model.cameraClockOffsetMinutes,
                    isSaving: model.isSavingPhoto,
                    save: model.saveDownloadedOriginal
                )
            }

            if !model.resources.isEmpty {
                Section("Advertised resources") {
                    ForEach(model.resources) { resource in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(resource.profileName ?? "Unknown profile").font(.headline)
                            Text(resource.title ?? resource.url.lastPathComponent).font(.subheadline)
                            Text(resource.url.absoluteString)
                                .font(.caption2.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                }
            }

            Section {
                HStack {
                    Text("Raw probe log").font(.headline)
                    Spacer()
                    Button("Clear") { model.clearLog() }.font(.caption)
                }
                Text(model.log)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
            }
        }
        .navigationTitle("Settings")
        .overlay {
            if model.isRunning { ProgressView().controlSize(.large) }
        }
        .alert("Clear location track?", isPresented: $isConfirmingTrackClear) {
            Button("Clear", role: .destructive) { model.locationLogger.clear() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Saved location samples will be removed from this Mac. Downloaded camera originals are not affected.")
        }
    }
}

private struct GeotaggingControls: View {
    @ObservedObject var logger: GeotagLocationLogger
    @Binding var autoStartGeotagging: Bool
    @Binding var cameraClockOffsetMinutes: Double
    let clearTrack: () -> Void

    var body: some View {
        Section("Geotagging") {
            if logger.isLogging {
                Label("Location log running", systemImage: "location.fill")
                    .foregroundStyle(.green)
                Button("Stop location log", role: .destructive) { logger.stop() }
                    .accessibilityIdentifier("stop-location-log")
            } else {
                Button { logger.start() } label: {
                    Label("Start location log", systemImage: "location.circle.fill")
                }
                .accessibilityIdentifier("start-location-log")
            }

            if !logger.isLogging, logger.statusMessage != "Location logging is off." {
                Text(logger.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Toggle(isOn: $autoStartGeotagging) {
                Label("Start geotagging on app start", systemImage: "location.fill.viewfinder")
            }
            .accessibilityIdentifier("auto-start-geotagging")

            if !logger.samples.isEmpty {
                Button("Clear saved location track", role: .destructive, action: clearTrack)
                    .disabled(logger.isLogging)
            }

            Stepper(value: $cameraClockOffsetMinutes, in: -720...720, step: 1) {
                LabeledContent("Camera clock adjustment") {
                    Text(clockOffsetLabel)
                }
            }
            .accessibilityIdentifier("camera-clock-adjustment")

            Text("Start before shooting. Keep Retro LUMIX Sync open while recording on Mac. Use a positive adjustment when the camera is behind the Mac, or a negative one when it is ahead.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var clockOffsetLabel: String {
        let minutes = Int(cameraClockOffsetMinutes)
        if minutes == 0 { return "None" }
        return String(format: "%+d min", minutes)
    }
}

private struct DownloadedPhotoGeotagPreview: View {
    let photo: DownloadedPhoto
    @ObservedObject var logger: GeotagLocationLogger
    let cameraClockOffsetMinutes: Double
    let isSaving: Bool
    let save: () -> Void

    private var match: GeotagMatch? {
        guard let captureDate = photo.captureDate else { return nil }
        return LocationTrackMatcher.match(
            captureDate: captureDate,
            samples: logger.samples,
            cameraClockOffset: cameraClockOffsetMinutes * 60
        )
    }

    var body: some View {
        Section("Downloaded photo") {
            Text(photo.originalFilename)
                .font(.headline)

            if let captureDate = photo.captureDate {
                LabeledContent("Camera time") {
                    Text(captureDate.formatted(date: .abbreviated, time: .standard))
                }
            } else {
                Label("No EXIF capture time", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
                Text("This file can still be saved unchanged, but it cannot be matched automatically to the location track.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let match {
                MatchedLocationMap(match: match)
                Label(match.quality.rawValue, systemImage: qualityIcon(match.quality))
                    .foregroundStyle(qualityColor(match.quality))
                LabeledContent("Position") {
                    Text(String(format: "%.5f, %.5f", match.latitude, match.longitude))
                        .font(.caption.monospaced())
                }
                LabeledContent("Accuracy", value: "±\(Int(match.horizontalAccuracy.rounded())) m")
                LabeledContent("Method", value: match.method.rawValue)
                LabeledContent("Nearest sample", value: timeDifferenceLabel(match.nearestSampleTimeDifference))
            } else if photo.captureDate != nil {
                Label("No nearby location sample", systemImage: "location.slash")
                    .foregroundStyle(.orange)
                Text("Record a location track near the photo time or adjust the camera clock. Matches farther than 15 minutes are rejected.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button("Copy original to Downloads", action: save)
                .buttonStyle(.borderedProminent)
                .disabled(isSaving)
                .accessibilityIdentifier("save-downloaded-photo")

            Text("The original camera file is copied byte-for-byte to Downloads. The map match is shown for review; the downloaded JPEG bytes and the camera SD card are not modified.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func timeDifferenceLabel(_ interval: TimeInterval) -> String {
        if interval < 1 { return "same moment" }
        if interval < 60 { return "\(Int(interval.rounded())) sec away" }
        return "\(Int((interval / 60).rounded())) min away"
    }

    private func qualityIcon(_ quality: GeotagMatch.Quality) -> String {
        switch quality {
        case .excellent: return "checkmark.circle.fill"
        case .good: return "checkmark.circle"
        case .uncertain: return "exclamationmark.triangle"
        }
    }

    private func qualityColor(_ quality: GeotagMatch.Quality) -> Color {
        quality == .uncertain ? .orange : .green
    }
}

private struct MatchedLocationMap: View {
    let match: GeotagMatch

    var body: some View {
        Map(initialPosition: .region(region)) {
            Marker("Matched location", coordinate: match.location.coordinate)
        }
        .frame(height: 180)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityLabel("Map preview of the matched photo location")
        .id("\(match.latitude)-\(match.longitude)")
    }

    private var region: MKCoordinateRegion {
        MKCoordinateRegion(
            center: match.location.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        )
    }
}
#endif
