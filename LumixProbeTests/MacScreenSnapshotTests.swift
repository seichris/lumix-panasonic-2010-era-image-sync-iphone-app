#if os(macOS)
import AppKit
import SwiftUI
import XCTest
@testable import GM1Sync

/// Lays out the Mac app's shared screens in real windows, with the demo camera and no
/// network, and checks that each one draws. Set GM1SYNC_SNAPSHOT_DIR (for xcodebuild,
/// TEST_RUNNER_GM1SYNC_SNAPSHOT_DIR) to keep the pictures for a visual review.
@MainActor
final class MacScreenSnapshotTests: XCTestCase {
    private let size = CGSize(width: 980, height: 820)

    func testHomeWithoutACamera() async throws {
        let model = makeModel(connected: false)
        await model.refreshConnectionStatus()
        try await snapshot("mac-home-disconnected") {
            NavigationStack { HomeView(model: model, logger: model.locationLogger, navigation: AppNavigation()) }
        }
    }

    func testHomeWithACamera() async throws {
        let model = makeModel(connected: true)
        await model.refreshConnectionStatus()
        XCTAssertTrue(model.isCameraConnected)
        try await snapshot("mac-home-connected") {
            NavigationStack { HomeView(model: model, logger: model.locationLogger, navigation: AppNavigation()) }
        }
    }

    func testCameraSteps() async throws {
        let model = makeModel(connected: false)
        try await snapshot("mac-camera-steps") {
            NavigationStack {
                CameraSetupView(job: .photos, model: model, reconnect: {}, scanQRCode: {}, joinManually: {})
            }
        }
    }

    func testGallery() async throws {
        let camera = makeCamera()
        try await snapshot("mac-gallery", settle: .seconds(4)) {
            NavigationStack { camera.screen(.photos) }
        }
        XCTAssertEqual(camera.store.phase, .loaded)
        XCTAssertFalse(camera.store.photos.isEmpty)
    }

    func testLiveView() async throws {
        let camera = makeCamera()
        try await snapshot("mac-live-view", settle: .seconds(4)) {
            NavigationStack { camera.screen(.liveView) }
        }
    }

    func testSwitchingCameraJobsAtTheSameStackDepthUpdatesTheWindow() async throws {
        let model = makeModel(connected: true)
        await model.refreshConnectionStatus()
        let navigation = AppNavigation()
        let root = ContentView(arguments: ["-UITestConnectedGallery"], navigation: navigation, model: model)
        let controller = NSHostingController(rootView: root)
        controller.sceneBridgingOptions = [.title, .toolbars]
        let window = NSWindow(contentViewController: controller)
        window.isReleasedWhenClosed = false
        window.setContentSize(size)
        window.orderFrontRegardless()
        defer { window.close() }

        func waitFor(_ description: String, _ condition: () -> Bool) async throws {
            let deadline = ContinuousClock.now + .seconds(8)
            while !condition() {
                guard ContinuousClock.now < deadline else {
                    XCTFail("Timed out waiting for \(description), showing \(window.title)")
                    return
                }
                try await Task.sleep(for: .milliseconds(50))
            }
        }

        navigation.open(.camera(.photos))
        try await waitFor("gallery") { window.title == "Camera Media" }
        navigation.open(.camera(.liveView))
        try await waitFor("live view") { navigation.hasLiveView && window.title == "Remote Shooting" }
        navigation.open(.camera(.photos))
        try await waitFor("gallery after shutdown") { !navigation.hasLiveView && window.title == "Camera Media" }
        XCTAssertEqual(navigation.path.count, 1)
    }

    func testCameraList() async throws {
        try await snapshot("mac-camera-list") {
            NavigationStack { CameraCompatibilityView() }
        }
    }

    func testLocationWriter() async throws {
        let camera = makeCamera()
        try await snapshot("mac-write-locations", size: CGSize(width: 640, height: 760), settle: .seconds(3)) {
            CameraGeotagWriteView(store: camera.store, coordinator: camera.coordinator, environment: camera.geotag)
        }
    }

    func testCameraClock() async throws {
        let camera = makeCamera()
        try await snapshot("mac-camera-clock", size: CGSize(width: 600, height: 640), settle: .seconds(3)) {
            CameraClockSyncView(coordinator: camera.coordinator, environment: camera.geotag)
        }
    }

    func testReceiving() async throws {
        let camera = makeCamera()
        try await snapshot("mac-receive") {
            NavigationStack {
                PushTransferView(cameraHost: "192.168.54.1", makeSession: { camera.makePushSession() }, onClose: {})
            }
        }
    }

    // MARK: Helpers

    private func makeModel(connected: Bool) -> ProbeViewModel {
        ProbeViewModel(
            defaults: UserDefaults(suiteName: "mac-snapshots-\(UUID().uuidString)")!,
            cameraNetworkStore: NoCameraNetworkStore(),
            checkCamera: { _, _ in connected }
        )
    }

    private func makeCamera() -> DemoCameraScreens {
        DemoCameraScreens(model: makeModel(connected: true))
    }

    private func snapshot<V: View>(
        _ name: String,
        size: CGSize? = nil,
        settle: Duration = .seconds(1.5),
        @ViewBuilder _ content: () -> V
    ) async throws {
        let size = size ?? self.size
        let controller = NSHostingController(rootView: content().frame(width: size.width, height: size.height))
        controller.sceneBridgingOptions = [.title, .toolbars]
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentViewController = controller
        window.setContentSize(size)
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        try await Task.sleep(for: settle)

        let frame = try XCTUnwrap(window.contentView?.superview)
        frame.layoutSubtreeIfNeeded()
        let bitmap = try XCTUnwrap(frame.bitmapImageRepForCachingDisplay(in: frame.bounds))
        frame.cacheDisplay(in: frame.bounds, to: bitmap)

        XCTAssertGreaterThan(distinctColors(in: bitmap), 8, "\(name) drew nothing")
        let directory = ProcessInfo.processInfo.environment["GM1SYNC_SNAPSHOT_DIR"]
            .map { URL(fileURLWithPath: $0, isDirectory: true) }
            ?? FileManager.default.temporaryDirectory.appendingPathComponent("GM1SyncSnapshots", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        try png.write(to: directory.appendingPathComponent("\(name).png"))
    }

    private func distinctColors(in bitmap: NSBitmapImageRep) -> Int {
        var colors = Set<String>()
        for x in stride(from: 0, to: bitmap.pixelsWide, by: max(1, bitmap.pixelsWide / 40)) {
            for y in stride(from: 0, to: bitmap.pixelsHigh, by: max(1, bitmap.pixelsHigh / 40)) {
                guard let color = bitmap.colorAt(x: x, y: y) else { continue }
                colors.insert(String(format: "%.2f-%.2f-%.2f", color.redComponent, color.greenComponent, color.blueComponent))
            }
        }
        return colors.count
    }
}

/// The demo camera wired the way ContentView wires the real one, without its launch arguments.
@MainActor
private struct DemoCameraScreens {
    let model: ProbeViewModel
    let coordinator: CameraModeCoordinator
    let store: CameraGalleryStore
    let history = CameraPushTransferHistory(store: InMemoryCameraPushTransferHistoryStore())
    let geotag = CameraGeotagEnvironment(makeCamera: { DemoGeotagCamera() }, samples: { DemoGeotagCamera.demoSamples() })

    init(model: ProbeViewModel) {
        self.model = model
        let coordinator = CameraModeCoordinator(connectionScope: model.connectionScope)
        self.coordinator = coordinator
        let client = CoordinatedCameraGalleryClient(base: DemoCameraGalleryClient(), coordinator: coordinator)
        store = CameraGalleryStore(
            clientProvider: { client },
            importer: MacDownloadsImporter(directory: FileManager.default.temporaryDirectory
                .appendingPathComponent("GM1SyncSnapshotDownloads", isDirectory: true)),
            importHistoryStore: InMemoryCameraImportHistoryStore(),
            locationOverrideStore: InMemoryCameraLocationOverrideStore()
        )
    }

    func screen(_ job: CameraJob) -> CameraScreen {
        CameraScreen(
            job: job, store: store, model: model, modeCoordinator: coordinator,
            makeRemoteShootingSession: {
                RemoteShootingSession(camera: DemoRemoteCamera(), coordinator: coordinator) { DemoLiveViewSource() }
            },
            geotagEnvironment: geotag,
            openPushTransfer: {}
        )
    }

    func makePushSession() -> PushTransferSession {
        var dependencies = PushTransferDependencies.standard(
            cameraHost: "192.168.54.1", importer: DemoPushTransferImporter(), history: history,
            registrationCamera: { DemoRemoteCamera() }, locationSamples: { [] }, cameraClockOffset: { 0 }
        )
        let network = DemoCameraNetwork()
        dependencies.localAddress = { _ in network.address }
        dependencies.makeServer = { receiver, _ in DemoPushTransferServer(receiver: receiver) }
        dependencies.makeAnnouncer = { _, _, _, emit in DemoSSDPAnnouncer(emit: emit) }
        dependencies.pendingDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("PushTransferSnapshot-\(UUID().uuidString)", isDirectory: true)
        return PushTransferSession(dependencies: dependencies, coordinator: coordinator)
    }
}

private struct NoCameraNetworkStore: CameraNetworkStoring {
    func load() throws -> RememberedCameraNetwork? { nil }
    func save(_ network: RememberedCameraNetwork) throws {}
    func remove() throws {}
}
#endif
