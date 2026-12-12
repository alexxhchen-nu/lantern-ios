import Combine
import SwiftUI
import UIKit

enum Route: Hashable {
    case feed(UUID)
    case article(String)
}

struct RootView: View {
    var body: some View {
        Group {
            if #available(iOS 26, *) {
                glassTabs
            } else {
                standardTabs
            }
        }
        .tint(LanternColor.primaryButton)
        .background(LanternChromePainter())
        .onAppear { LanternFont.installAppearance() }
        .onReceive(NotificationCenter.default.publisher(for: UIContentSizeCategory.didChangeNotification)) { _ in
            LanternFont.installAppearance()
        }
    }

    /// iOS 26 draws this TabView as a floating Liquid Glass capsule.
    /// `role: .search` (iOS 18+) pins Search at the trailing edge, separate from the other tabs.
    @available(iOS 26, *)
    private var glassTabs: some View {
        TabView {
            Tab {
                FeedsRoot()
            } label: {
                Label("Feeds", systemImage: "dot.radiowaves.up.forward")
                    .foregroundStyle(LanternColor.inkTitle)
            }
            Tab {
                StarredRoot()
            } label: {
                Label("Starred", systemImage: "star")
                    .foregroundStyle(LanternColor.inkTitle)
            }
            Tab(role: .search) {
                SearchRoot()
            } label: {
                Label("Search", systemImage: "magnifyingglass")
                    .foregroundStyle(LanternColor.inkTitle)
            }
        }
    }

    private var standardTabs: some View {
        TabView {
            FeedsRoot()
                .tabItem {
                    Label("Feeds", systemImage: "dot.radiowaves.up.forward")
                }
            StarredRoot()
                .tabItem {
                    Label("Starred", systemImage: "star")
                }
            SearchRoot()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }
        }
    }
}

struct LibraryDestination: View {
    let route: Route

    var body: some View {
        switch route {
        case .feed(let id):
            ArticleListView(feedID: id)
        case .article(let id):
            ArticleReaderView(articleID: id)
        }
    }
}

struct FeedsRoot: View {
    var body: some View {
        NavigationStack {
            FeedListView()
                .navigationDestination(for: Route.self) { LibraryDestination(route: $0) }
        }
    }
}

struct StarredRoot: View {
    var body: some View {
        NavigationStack {
            StarredListView()
                .navigationDestination(for: Route.self) { LibraryDestination(route: $0) }
        }
    }
}

struct SearchRoot: View {
    @State private var query = ""

    var body: some View {
        NavigationStack {
            SearchListView(query: query)
                .navigationTitle("Search")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
                    }
                }
                .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Titles and excerpts")
                .navigationDestination(for: Route.self) { LibraryDestination(route: $0) }
                .lanternScreen()
        }
    }
}
