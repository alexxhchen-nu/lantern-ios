import SwiftData
import SwiftUI
import UIKit

enum LanternDatabase {
    static var container: ModelContainer!
}

@main
struct LanternApp: App {
    private let container: ModelContainer

    init() {
        let uiTesting = ProcessInfo.processInfo.arguments.contains(LaunchArguments.uiTesting)
        // Unit tests run inside the app process. An unsigned simulator build cannot
        // create the on-disk SwiftData store, so tests stay in memory.
        let unitTesting = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        if uiTesting {
            UIView.setAnimationsEnabled(false)
        }
        LanternFont.installAppearance()
        let configuration = ModelConfiguration(
            uiTesting || unitTesting ? "memory" : "library",
            isStoredInMemoryOnly: uiTesting || unitTesting,
            cloudKitDatabase: .none
        )
        do {
            let container = try ModelContainer(for: Feed.self, Article.self, configurations: configuration)
            if uiTesting {
                SeedLibrary.insert(into: container.mainContext)
            }
            LanternDatabase.container = container
            self.container = container
        } catch {
            fatalError("Lantern could not open its library: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modifier(LanternUITestingStyle())
        }
        .modelContainer(container)
    }
}

/// UI tests lock light mode so the screenshot artifact shows the Editorial source palette.
/// A normal launch follows the system, including the derived dark palette.
private struct LanternUITestingStyle: ViewModifier {
    func body(content: Content) -> some View {
        if ProcessInfo.processInfo.arguments.contains(LaunchArguments.uiTesting) {
            content.preferredColorScheme(.light)
        } else {
            content
        }
    }
}
