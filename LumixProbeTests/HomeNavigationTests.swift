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
        navigation.isBusy = true

        navigation.open(.camera(.liveView))
        navigation.goHome()
        navigation.back()
        navigation.open(.receive)

        XCTAssertEqual(navigation.path.count, 1)
        XCTAssertFalse(navigation.isShowingReceive)
    }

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
