import SwiftUI
import XCTest
@testable import GM1Sync

/// The home screen's rows and navigation are shared by the iPhone and Mac apps.
@MainActor
final class HomeNavigationTests: XCTestCase {
    func testCameraRowsAreTheSameOnBothPlatformsAndKeepTheirIdentifiers() {
        XCTAssertEqual(HomeCameraAction.allCases, [.photos, .liveView, .receive, .writeLocations, .setClock])
        XCTAssertEqual(HomeCameraAction.allCases.map(\.accessibilityIdentifier), [
            "open-camera-photos", "open-live-view", "open-push-transfer",
            "home-open-location-writer", "home-open-camera-clock"
        ])
        XCTAssertEqual(HomeCameraAction.allCases.map(\.shortcutKey), ["1", "2", "3", "4", "5"])
        XCTAssertNil(HomeCameraAction.receive.job)
        for action in HomeCameraAction.allCases where action != .receive {
            XCTAssertEqual(action.job?.title, action.title)
        }
    }

    func testCopyNamesThisDevice() {
        XCTAssertEqual(CameraJob.liveView.title, "Shoot from your \(AppPlatform.deviceName)")
        XCTAssertTrue(CameraJob.setClock.subtitle.hasSuffix("this \(AppPlatform.deviceName)"))
#if os(macOS)
        XCTAssertTrue(LocationLogCard.footer.contains(CameraJob.writeLocations.title))
        XCTAssertTrue(LocationLogCard.footer.contains("Downloads keep the original metadata"))
        XCTAssertEqual(AppPlatform.deviceName, "Mac")
        XCTAssertEqual(AppPlatform.mediaDestination, "Downloads")
        XCTAssertEqual(HomeCameraAction.receive.subtitle, "Each photo goes to Downloads as you take it")
        XCTAssertEqual(CameraJob.photos.subtitle, "Browse the card and download originals")
#else
        XCTAssertEqual(CameraJob.liveView.title, "Shoot from your iPhone")
        XCTAssertEqual(HomeCameraAction.receive.subtitle, "Each photo is saved as you take it")
        XCTAssertEqual(CameraJob.photos.subtitle, "Browse the card and import originals")
        XCTAssertEqual(CameraJob.setClock.subtitle, "Match the camera's time to this iPhone")
#endif
    }

    func testAboutLinksPointAtTheProjectAndTheSupportAddress() {
        XCTAssertEqual(HomeLinks.contactEmailURL.absoluteString, "mailto:hi@retrolumixsync.com")
        XCTAssertEqual(HomeLinks.githubRepository.host, "github.com")
        XCTAssertTrue(HomeLinks.newIssue.path.hasSuffix("/issues/new"))
        XCTAssertTrue(HomeLinks.appVersionText.hasPrefix("Retro LUMIX Sync · Version "))
    }

    func testOpeningARouteReplacesThePagesAboveHome() {
        let navigation = AppNavigation()
        navigation.push(.geotagging)
        navigation.push(.developerSettings)
        XCTAssertEqual(navigation.path.count, 2)

        navigation.open(.camera(.photos))
        XCTAssertEqual(navigation.path.count, 1)
        XCTAssertFalse(navigation.isHome)

        navigation.back()
        XCTAssertTrue(navigation.isHome)
    }

    func testABusyCameraKeepsThePageOpen() {
        let navigation = AppNavigation()
        navigation.open(.camera(.photos))
        let original = navigation.path
        navigation.cardBusy = true
#if os(macOS)
        navigation.stack.wrappedValue = NavigationPath()
#endif

        navigation.open(.camera(.liveView))
        navigation.goHome()
        navigation.back()
        navigation.open(.receive)
        XCTAssertEqual(navigation.path, original)

        XCTAssertEqual(navigation.path.count, 1)
        XCTAssertFalse(navigation.isShowingReceive)
    }

#if os(macOS)
    func testRepeatedMenuActionsIssueDistinctRequests() {
        let navigation = AppNavigation()
        for job in CameraJob.allCases {
            navigation.open(.camera(job))
            let previous = navigation.path
            navigation.open(.camera(job))
            XCTAssertNotEqual(previous, navigation.path)
            XCTAssertEqual(navigation.path.count, 1)
        }
    }

    func testExclusiveActivitiesBlockProbesAndPreventLeavingActiveTools() async throws {
        let coordinator = CameraModeCoordinator()
        let navigation = AppNavigation()
        navigation.observe(coordinator)
        navigation.open(.camera(.photos))
        let original = navigation.path
        for activity in [CameraActivity.geotagWrite, .clockSync, .pushTransfer, .remoteShooting] {
            let lease = try await coordinator.beginExclusive(activity)
            XCTAssertFalse(navigation.canCheckConnection)
            XCTAssertTrue(navigation.isBusy)
            navigation.stack.wrappedValue = NavigationPath()
            navigation.open(.camera(.setClock))
            navigation.goHome()
            navigation.back()
            XCTAssertEqual(navigation.path, original)
            coordinator.endExclusive(lease)
            XCTAssertTrue(navigation.canCheckConnection)
            XCTAssertFalse(navigation.isBusy)
        }

        // Verification continues after the write lease ends.
        navigation.presentingTool = true
        navigation.goHome()
        XCTAssertEqual(navigation.path, original)
        XCTAssertFalse(navigation.canCheckConnection)
        navigation.presentingTool = false
        navigation.goHome()
        XCTAssertTrue(navigation.isHome)
    }

    func testCursorBalancesHoverAndDisappearanceInEitherOrder() {
        var transitions: [String] = []
        let cursor = ViewfinderCursor(push: { transitions.append("enter") }, pop: { transitions.append("exit") })
        cursor.setInside(false)
        cursor.setInside(true)
        cursor.setInside(true)
        cursor.setInside(false) // disappear
        cursor.setInside(false) // late exit
        XCTAssertEqual(transitions, ["enter", "exit"])
    }
#endif

    func testReceivingOpensFullScreenOnIPhoneAndAsAPageOnMac() {
        let navigation = AppNavigation()
        navigation.open(HomeCameraAction.receive)
#if os(macOS)
        XCTAssertFalse(navigation.isShowingReceive)
        XCTAssertEqual(navigation.path.count, 1)
#else
        XCTAssertTrue(navigation.isShowingReceive)
        XCTAssertTrue(navigation.path.isEmpty)
#endif
        XCTAssertFalse(navigation.isHome)

        navigation.goHome()
        XCTAssertTrue(navigation.isHome)
    }
}
