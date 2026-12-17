import SwiftUI

@main
struct GM1SyncApp: App {
    var body: some Scene {
#if os(macOS)
        // One window: the app talks to one camera at a time.
        Window("Retro LUMIX Sync", id: "main") {
            ContentView()
        }
        .defaultSize(width: 980, height: 820)
        .windowResizability(.contentMinSize)
        .commands { CameraCommands() }
#else
        WindowGroup {
            ContentView()
        }
#endif
    }
}

#if os(macOS)
/// The Camera menu opens the same pages as the home screen's rows, from anywhere in the
/// window; the Help menu holds the About links.
struct CameraCommands: Commands {
    @FocusedObject private var navigation: AppNavigation?

    var body: some Commands {
        CommandMenu("Camera") {
            Group {
                Button("Home") { navigation?.goHome() }
                    .keyboardShortcut("h", modifiers: [.command, .shift])
                Button("Back") { navigation?.back() }
                    .keyboardShortcut("[")
                    .disabled(navigation?.path.isEmpty ?? true)
                Divider()
                ForEach(HomeCameraAction.allCases) { action in
                    Button(action.title) { navigation?.open(action) }
                        .keyboardShortcut(KeyEquivalent(action.shortcutKey))
                }
                Divider()
                Button("Geotagging Settings") { navigation?.open(.geotagging) }
                Button("Cameras That Work with This App") { navigation?.open(.compatibleCameras) }
                Button("Developer Settings") { navigation?.open(.developerSettings) }
            }
            // Leaving the gallery would cancel a download or a card deletion.
            .disabled(navigation == nil || navigation?.isBusy == true)
        }
        CommandGroup(replacing: .help) {
            Link("View This App's Code on GitHub", destination: HomeLinks.githubRepository)
            Link("Request a Feature or Report a Bug", destination: HomeLinks.newIssue)
            Link("Email \(HomeLinks.contactEmail)", destination: HomeLinks.contactEmailURL)
        }
    }
}
#endif
