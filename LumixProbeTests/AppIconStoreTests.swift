import Foundation
import XCTest
@testable import GM1Sync

@MainActor
final class AppIconStoreTests: XCTestCase {
    private let cameraModelIcons = AppIconChoice.allCases.filter { $0.cameraModels != nil }

    func testCameraSuggestionsMatchExactRegionalNamesAndOnlyAppearOnce() async {
        let name = UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let store = AppIconStore(service: FakeIconPurchaseService(), defaults: defaults)
        store.photoSaved(model: "Unknown-GM1")
        XCTAssertFalse(store.shouldOffer)
        store.photoSaved(model: " Panasonic DMC-GM1 ")
        XCTAssertEqual(store.cameraModel, "GM1")
        XCTAssertEqual(store.matchingIcons, [.gm1Silver, .gm1AllBlack, .gm1Orange, .gm1White, .gm1ColetteBlue])
        XCTAssertTrue(store.shouldOffer)
        store.markOffered()
        let again = AppIconStore(service: FakeIconPurchaseService(), defaults: defaults)
        XCTAssertEqual(again.cameraModel, "GM1")
        again.photoSaved(model: "DC-GX880")
        XCTAssertEqual(again.featuredIcons.first, .gf10)
        XCTAssertTrue(again.matchingIcons.contains(.gx880SilverBlack))
        XCTAssertFalse(again.shouldOffer)
        XCTAssertEqual(Set(again.featuredIcons).count, again.featuredIcons.count)
    }

    func testBuyersNeverGetAnImportOffer() async {
        let name = UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let store = AppIconStore(service: FakeIconPurchaseService(outcome: .success(.purchased)), defaults: defaults)
        await store.purchase()
        store.photoSaved(model: "DMC-GM1S")
        XCTAssertFalse(store.shouldOffer)
        XCTAssertEqual(store.matchingIcons, [.gm1sOrange, .gm1sBlue, .gm1sBrown])
    }

    func testBlackCameraIsFreeAndCustomIconsWaitForThePurchase() async {
        let store = AppIconStore(service: FakeIconPurchaseService())
        await store.refresh()
        XCTAssertEqual(AppIconChoice.allCases.filter(store.isAvailable), [.primary])
        XCTAssertTrue(cameraModelIcons.allSatisfy { !store.isAvailable($0) })
        XCTAssertEqual(store.price, "$0.99")
    }

    func testAPurchaseUnlocksEveryIcon() async {
        let store = AppIconStore(service: FakeIconPurchaseService(outcome: .success(.purchased)))
        await store.purchase()
        XCTAssertTrue(store.ownsPurchase)
        XCTAssertTrue(AppIconChoice.allCases.allSatisfy(store.isAvailable))
        XCTAssertEqual(store.purchaseState, .idle)
    }

    func testCancellingKeepsTheIconsLocked() async {
        let store = AppIconStore(service: FakeIconPurchaseService(outcome: .success(.cancelled)))
        await store.purchase()
        XCTAssertFalse(store.ownsPurchase)
        XCTAssertFalse(store.isAvailable(.gx85))
        XCTAssertEqual(store.purchaseState, .idle)
    }

    func testAskToBuyWaitsAndUnlocksWhenApproved() async {
        let service = FakeIconPurchaseService(outcome: .success(.pending))
        let store = AppIconStore(service: service)
        await store.purchase()
        XCTAssertEqual(store.purchaseState, .pending)
        XCTAssertFalse(store.ownsPurchase)

        await service.grant()
        XCTAssertTrue(store.ownsPurchase, "An approved purchase arrives as a transaction update")
        XCTAssertEqual(store.purchaseState, .idle)
    }

    func testAFailedPurchaseIsReportedAndCanBeDismissed() async {
        let store = AppIconStore(service: FakeIconPurchaseService(outcome: .failure(IconPurchaseError.unavailable)))
        await store.purchase()
        XCTAssertEqual(store.purchaseState, .failed(IconPurchaseError.unavailable.localizedDescription))
        XCTAssertFalse(store.ownsPurchase)
        store.dismissError()
        XCTAssertEqual(store.purchaseState, .idle)
    }

    func testRestoreUnlocksWhenTheAccountOwnsTheIcons() async {
        let service = FakeIconPurchaseService(ownsAfterRestore: true)
        let store = AppIconStore(service: service)
        await store.refresh()
        XCTAssertFalse(store.ownsPurchase)
        await store.restore()
        XCTAssertTrue(store.ownsPurchase)
        XCTAssertTrue(store.isAvailable(.fz1000))
        XCTAssertEqual(store.purchaseState, .idle)
    }

    func testRestoreWithoutAPurchaseSaysSo() async {
        let store = AppIconStore(service: FakeIconPurchaseService())
        await store.restore()
        XCTAssertEqual(store.purchaseState, .failed("This Apple Account hasn't bought the custom icons."))
    }

    func testARefundLocksTheIconsAgain() async {
        let service = FakeIconPurchaseService()
        let store = AppIconStore(service: service)
        await service.grant()
        XCTAssertTrue(store.isAvailable(.gx9))
        await service.revoke()
        XCTAssertFalse(store.ownsPurchase)
        XCTAssertFalse(store.isAvailable(.gx9))
    }
}

/// An App Store stand-in. `grant()` and `revoke()` deliver a transaction update, as an
/// approved Ask to Buy request, a purchase on another device, or a refund would.
private final class FakeIconPurchaseService: IconPurchaseService, @unchecked Sendable {
    private let lock = NSLock()
    private let outcome: Result<IconPurchaseOutcome, Error>
    private let ownsAfterRestore: Bool
    private var owned = false
    private var onChange: (@Sendable () async -> Void)?

    init(outcome: Result<IconPurchaseOutcome, Error> = .success(.cancelled), ownsAfterRestore: Bool = false) {
        self.outcome = outcome
        self.ownsAfterRestore = ownsAfterRestore
    }

    func displayPrice() async -> String? { "$0.99" }

    func purchase() async throws -> IconPurchaseOutcome {
        let result = try outcome.get()
        if result == .purchased { lock.withLock { owned = true } }
        return result
    }

    func ownsCustomIcons() async -> Bool { lock.withLock { owned } }

    func restore() async throws {
        if ownsAfterRestore { lock.withLock { owned = true } }
    }

    func observeEntitlementChanges(_ onChange: @escaping @Sendable () async -> Void) -> Task<Void, Never> {
        lock.withLock { self.onChange = onChange }
        return Task {}
    }

    func grant() async {
        let handler = lock.withLock { () -> (@Sendable () async -> Void)? in
            owned = true
            return onChange
        }
        await handler?()
    }

    func revoke() async {
        let handler = lock.withLock { () -> (@Sendable () async -> Void)? in
            owned = false
            return onChange
        }
        await handler?()
    }
}
