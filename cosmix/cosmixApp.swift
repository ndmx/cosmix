import SwiftUI

@main
struct CosmixApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)  // For immersive look
        .windowToolbarStyle(.unifiedCompact)  // Modern macOS style
        .defaultSize(width: 1200, height: 800)
        .windowResizability(.contentSize)
        .commands {
            CommandMenu("App") {
                Button("About Cosmix") {
                    // Show about window - could be implemented later
                }
                Divider()
                Button("Quit Cosmix") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q", modifiers: .command)
            }
        }
    }
}
