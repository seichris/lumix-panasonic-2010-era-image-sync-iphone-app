import Foundation
import StoreKit

/// A single non-consumable unlocks all camera model icons.
enum CustomIconsProduct {
    static let id = "com.web3.gm1sync.customicons"
}

enum IconPurchaseOutcome: Equatable, Sendable {
    case purchased
    case pending
    case cancelled
}

enum IconPurchaseError: LocalizedError, Equatable {
    case unavailable
    case unverified

    var errorDescription: String? {
        switch self {
        case .unavailable: return "The App Store isn't offering the custom icons right now. Try again later."
        case .unverified: return "The App Store couldn't verify this purchase."
        }
    }
}

/// StoreKit behind a seam, so the unlock rules can be tested without the App Store.
protocol IconPurchaseService: Sendable {
    /// The localized price, or nil when the App Store has no such product.
    func displayPrice() async -> String?
    func purchase() async throws -> IconPurchaseOutcome
    /// Whether this Apple Account owns the icons (and hasn't been refunded).
    func ownsCustomIcons() async -> Bool
    /// Asks the App Store to sync this account's purchases.
    func restore() async throws
    /// Calls `onChange` when a purchase or refund arrives outside `purchase()`, for
    /// example one approved through Ask to Buy or made on another device.
    func observeEntitlementChanges(_ onChange: @escaping @Sendable () async -> Void) -> Task<Void, Never>
}

struct StoreKitIconPurchaseService: IconPurchaseService {
    func displayPrice() async -> String? {
        try? await product()?.displayPrice
    }

    func purchase() async throws -> IconPurchaseOutcome {
        guard let product = try await product() else { throw IconPurchaseError.unavailable }
        switch try await product.purchase() {
        case let .success(verification):
            guard case let .verified(transaction) = verification else { throw IconPurchaseError.unverified }
            await transaction.finish()
            return .purchased
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            return .cancelled
        }
    }

    func ownsCustomIcons() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case let .verified(transaction) = result,
               transaction.productID == CustomIconsProduct.id,
               transaction.revocationDate == nil {
                return true
            }
        }
        return false
    }

    func restore() async throws {
        try await AppStore.sync()
    }

    func observeEntitlementChanges(_ onChange: @escaping @Sendable () async -> Void) -> Task<Void, Never> {
        Task.detached {
            for await result in Transaction.updates {
                if case let .verified(transaction) = result { await transaction.finish() }
                await onChange()
            }
        }
    }

    private func product() async throws -> Product? {
        try await Product.products(for: [CustomIconsProduct.id]).first
    }
}

/// Whether the custom icons are unlocked, their price, and the purchase in progress.
@MainActor
final class AppIconStore: ObservableObject {
    enum PurchaseState: Equatable {
        case idle
        case purchasing
        case restoring
        /// Waiting for approval, for example Ask to Buy.
        case pending
        case failed(String)
    }

    /// Whether this Apple Account owns the custom icons, which unlocks every icon.
    @Published private(set) var ownsPurchase = false
    @Published private(set) var price: String?
    @Published private(set) var purchaseState: PurchaseState = .idle

    // Reading alternateIconName during a system icon change can block the main thread.
    // Read it once per store, then update only when UIKit confirms a successful change.
    @Published private(set) var currentIcon = AppIconChoice.current

#if os(iOS)
    func apply(_ icon: AppIconChoice) async throws {
        guard isAvailable(icon), currentIcon != icon else { return }
        try await icon.makeAppIcon()
        currentIcon = icon
    }
#endif

    // Only retain a recognized catalog name. No identifiers, file paths or original EXIF.
    @Published private(set) var cameraModel: String?
    private let defaults: UserDefaults
    private static let modelKey = "iconCameraModel"
    private static let offeredKey = "didShowCameraIconOffer"
    private var refreshID = UUID()

    var matchingIcons: [AppIconChoice] {
        guard let cameraModel else { return [] }
        return AppIconChoice.finishOptions(for: cameraModel)
    }

    var featuredIcons: [AppIconChoice] {
        let favorites: [AppIconChoice] = [.gm1Orange, .gx85Silver, .gf7Pink, .gm1sBlue, .gm5Red, .gf8Brown, .tz99White]
        let matched = matchingIcons
        return matched + favorites.filter { !matched.contains($0) }
    }

    var unlockTitle: String {
        let label = "Unlock all \(AppIconChoice.paidCount) icons"
        return price.map { "\(label) · \($0)" } ?? label
    }

    func photoSaved(model: String) {
        guard let name = AppIconChoice.knownCamera(model), cameraModel != name else { return }
        defaults.set(name, forKey: Self.modelKey)
        cameraModel = name
    }

    var shouldOffer: Bool {
        cameraModel != nil && !ownsPurchase && purchaseState == .idle && !defaults.bool(forKey: Self.offeredKey)
    }

    func markOffered() {
        defaults.set(true, forKey: Self.offeredKey)
    }

    private let service: any IconPurchaseService
    private var updatesTask: Task<Void, Never>?

    init(service: any IconPurchaseService, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        cameraModel = defaults.string(forKey: Self.modelKey).flatMap(AppIconChoice.knownCamera)
        self.service = service
        updatesTask = service.observeEntitlementChanges { [weak self] in
            await self?.refresh()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func isAvailable(_ icon: AppIconChoice) -> Bool {
        icon == .primary || ownsPurchase
    }

    /// Loads the price and whether this Apple Account owns the icons.
    func refresh() async {
        let request = UUID()
        refreshID = request
        async let loadedPrice = service.displayPrice()
        async let owns = service.ownsCustomIcons()
        let result = await (loadedPrice, owns)
        guard request == refreshID else { return }
        ownsPurchase = result.1
        price = result.0
        if ownsPurchase, purchaseState == .pending { purchaseState = .idle }
    }

    func purchase() async {
        guard !ownsPurchase, purchaseState != .pending, purchaseState != .purchasing, purchaseState != .restoring else { return }
        purchaseState = .purchasing
        do {
            switch try await service.purchase() {
            case .purchased:
                refreshID = UUID()
                ownsPurchase = true
                purchaseState = .idle
            case .pending:
                purchaseState = .pending
            case .cancelled:
                purchaseState = .idle
            }
        } catch {
            purchaseState = .failed(error.localizedDescription)
        }
    }

    func restore() async {
        guard purchaseState != .purchasing, purchaseState != .restoring else { return }
        purchaseState = .restoring
        do {
            try await service.restore()
            await refresh()
            purchaseState = ownsPurchase ? .idle : .failed("This Apple Account hasn't bought the custom icons.")
        } catch {
            purchaseState = .failed(error.localizedDescription)
        }
    }

    func dismissError() {
        if case .failed = purchaseState { purchaseState = .idle }
    }
}

/// UI-test fixture: a price, and a purchase that succeeds without the App Store.
actor DemoIconPurchaseService: IconPurchaseService {
    private var owned = false

    func displayPrice() async -> String? { "$0.99" }

    func purchase() async throws -> IconPurchaseOutcome {
        try await Task.sleep(for: .milliseconds(300))
        owned = true
        return .purchased
    }

    func ownsCustomIcons() async -> Bool { owned }

    func restore() async throws {}

    nonisolated func observeEntitlementChanges(_ onChange: @escaping @Sendable () async -> Void) -> Task<Void, Never> {
        Task {}
    }
}
