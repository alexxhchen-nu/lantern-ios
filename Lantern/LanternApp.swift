import SwiftData
import SwiftUI
import UIKit

@main
struct LanternApp: App {
    private let container: ModelContainer

    init() {
        let uiTesting = ProcessInfo.processInfo.arguments.contains(LaunchArguments.uiTesting)
        let configuration = ModelConfiguration(isStoredInMemoryOnly: uiTesting, cloudKitDatabase: .none)
        do {
            let container = try ModelContainer(for: Feed.self, Article.self, configurations: configuration)
            if uiTesting {
                UIView.setAnimationsEnabled(false)
                SeedLibrary.insert(into: container.mainContext)
            }
            self.container = container
        } catch {
            fatalError("Lantern could not open its library: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
        }
        .modelContainer(container)
    }
}
