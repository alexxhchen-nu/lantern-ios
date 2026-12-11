import SwiftUI

enum Route: Hashable {
    case feed(UUID)
    case article(String)
}

struct RootView: View {
    var body: some View {
        NavigationStack {
            FeedListView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .feed(let id):
                        ArticleListView(feedID: id)
                    case .article(let id):
                        ArticleReaderView(articleID: id)
                    }
                }
        }
        .tint(LanternColor.primaryButton)
    }
}
