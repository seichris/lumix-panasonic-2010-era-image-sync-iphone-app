import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// The few places where iPhone and Mac differ: the device's name in copy, the
/// system settings the app can open, and keeping the display awake. Shared views
/// use these instead of calling UIKit or AppKit directly.
enum AppPlatform {
#if os(iOS)
    static let isMac = false
    /// "iPhone" or "Mac", for copy such as "Shoot from your iPhone".
    static let deviceName = "iPhone"
#else
    static let isMac = true
    static let deviceName = "Mac"
#endif

    /// "this iPhone" or "this Mac".
    static var thisDevice: String { "this \(deviceName)" }

    /// Where received and imported originals end up.
    static var mediaDestination: String { isMac ? "Downloads" : "Photos" }

    /// Opens the app's settings on iPhone, or the Local Network privacy pane on Mac,
    /// which is what blocks the camera connection there.
    @MainActor
    static func openSystemSettings() {
#if os(iOS)
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
#else
        openMacSettings("x-apple.systempreferences:com.apple.preference.security?Privacy_LocalNetwork")
#endif
    }

#if os(macOS)
    /// The Wi-Fi pane, for joining the camera network when the menu bar item is hidden.
    @MainActor
    static func openWiFiSettings() {
        openMacSettings("x-apple.systempreferences:com.apple.wifi-settings-extension")
    }

    @MainActor
    static func openDownloadsFolder() {
        guard let url = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first else { return }
        NSWorkspace.shared.open(url)
    }

    @MainActor
    private static func openMacSettings(_ address: String) {
        guard let url = URL(string: address) else { return }
        NSWorkspace.shared.open(url)
    }
#endif

    /// The string pasted from the clipboard, if any.
    @MainActor
    static var clipboardString: String? {
#if os(iOS)
        UIPasteboard.general.string
#else
        NSPasteboard.general.string(forType: .string)
#endif
    }

    @MainActor
    static func copyToClipboard(_ text: String) {
#if os(iOS)
        UIPasteboard.general.string = text
#else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
#endif
    }
}

/// Keeps the display awake while a screen that watches the camera is visible:
/// the idle timer on iPhone, a user-initiated activity on Mac.
@MainActor
final class DisplayAwakeAssertion {
    static let shared = DisplayAwakeAssertion()
    private var holders = 0
#if os(macOS)
    private var activity: NSObjectProtocol?
#endif

    func acquire() {
        holders += 1
        guard holders == 1 else { return }
#if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = true
#else
        activity = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiated, .idleDisplaySleepDisabled],
            reason: "Retro LUMIX Sync is connected to the camera"
        )
#endif
    }

    func release() {
        guard holders > 0 else { return }
        holders -= 1
        guard holders == 0 else { return }
#if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = false
#else
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        activity = nil
#endif
    }
}

private struct KeepsDisplayAwake: ViewModifier {
    let isActive: Bool
    @State private var holds = false

    func body(content: Content) -> some View {
        content
            .onAppear { update(isActive) }
            .onChange(of: isActive) { _, active in update(active) }
            .onDisappear { update(false) }
    }

    private func update(_ active: Bool) {
        guard active != holds else { return }
        holds = active
        if active { DisplayAwakeAssertion.shared.acquire() } else { DisplayAwakeAssertion.shared.release() }
    }
}

extension View {
    /// An inline navigation title on iPhone; Mac windows show the title in the toolbar.
    @ViewBuilder
    func inlineNavigationTitle() -> some View {
#if os(iOS)
        navigationBarTitleDisplayMode(.inline)
#else
        self
#endif
    }

    /// A pointer tooltip on Mac. iPhone keeps its existing accessibility hints.
    @ViewBuilder
    func macHelp(_ text: String) -> some View {
#if os(macOS)
        help(text)
#else
        self
#endif
    }

    /// Keeps the display awake while `isActive` and the view is on screen.
    func keepsDisplayAwake(_ isActive: Bool = true) -> some View {
        modifier(KeepsDisplayAwake(isActive: isActive))
    }

    /// A black navigation bar over a dark screen, such as the viewfinder. Mac windows
    /// keep their standard toolbar.
    @ViewBuilder
    func darkNavigationBar() -> some View {
#if os(iOS)
        toolbarBackground(.black, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
#else
        self
#endif
    }

    /// A sheet that is a window-sized task on Mac, such as writing locations to the card.
    /// On iPhone the system sizes sheets.
    @ViewBuilder
    func macSheetFrame(minWidth: CGFloat = 520, idealWidth: CGFloat = 600,
                       minHeight: CGFloat = 480, idealHeight: CGFloat = 640) -> some View {
#if os(macOS)
        frame(minWidth: minWidth, idealWidth: idealWidth, minHeight: minHeight, idealHeight: idealHeight)
#else
        self
#endif
    }
}
