import Combine
import SwiftUI

/// The home stack, including the menu bar and the system Back button on Mac.
@MainActor
final class AppNavigation: ObservableObject {
    @Published private(set) var path = NavigationPath()
    @Published var isShowingReceive = false
    @Published var cardBusy = false
#if os(macOS)
    @Published private var activity: CameraActivity?
    @Published private var leavingLiveView = false
    @Published var presentingTool = false
    private weak var shooting: RemoteShootingSession?
    private var shootingChanges: AnyCancellable?

    func observe(_ coordinator: CameraModeCoordinator) {
        coordinator.$exclusiveActivity.assign(to: &$activity)
    }

    func track(_ session: RemoteShootingSession) {
        shooting = session
        shootingChanges = session.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    var hasLiveView: Bool { activity == .remoteShooting }

    var canCheckConnection: Bool {
        !cardBusy && activity == nil && !presentingTool && !leavingLiveView
    }
#endif

    func observe(_ store: CameraGalleryStore) {
        store.$isImporting.combineLatest(store.$isDeleting)
            .map { $0 || $1 }.removeDuplicates().assign(to: &$cardBusy)
    }

    var isBusy: Bool {
#if os(macOS)
        if leavingLiveView || presentingTool { return true }
        if let activity {
            guard activity == .remoteShooting, let shooting, shooting.canLeaveLiveView else { return true }
        }
#endif
        return cardBusy
    }

    var stack: Binding<NavigationPath> {
        Binding(get: { self.path }, set: { next in
#if os(macOS)
            if next != self.path { self.navigate(to: next) }
#else
            self.path = next
#endif
        })
    }

    var isHome: Bool { path.isEmpty && !isShowingReceive }

    func push(_ route: AppRoute) {
        var next = path
        next.append(route)
        navigate(to: next)
    }

    func open(_ route: AppRoute) {
        var next = NavigationPath()
#if os(macOS)
        // Each menu request opens the tool again, even after its sheet was dismissed.
        if case let .camera(job, _) = route {
            next.append(AppRoute.camera(job, requestID: UUID()))
        } else {
            next.append(route)
        }
#else
        next.append(route)
#endif
        navigate(to: next)
    }

    func open(_ action: HomeCameraAction) {
        if let job = action.job { open(.camera(job)) } else { openReceive() }
    }

    func openReceive() {
#if os(iOS)
        guard !isBusy else { return }
        isShowingReceive = true
#else
        open(.receivePhotos)
#endif
    }

    func goHome() { navigate(to: NavigationPath()) }

    func back() {
        guard !path.isEmpty else { return }
        var next = path
        next.removeLast()
        navigate(to: next)
    }

    private func navigate(to next: NavigationPath) {
        guard !isBusy else { return }
#if os(macOS)
        if activity == .remoteShooting, let shooting {
            // Moving away from an idle viewfinder must release record mode before
            // the next page can request playback or another exclusive session.
            leavingLiveView = true
            Task {
                defer { leavingLiveView = false }
                guard shooting.canLeaveLiveView else { return }
                await shooting.stop()
                guard activity == nil, !cardBusy, !presentingTool else { return }
                path = next
            }
            return
        }
#endif
        isShowingReceive = false
        path = next
    }
}
