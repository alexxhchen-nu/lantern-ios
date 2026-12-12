import SwiftData
import SwiftUI

struct StarredListView: View {
    @Query private var articles: [Article]

    private var starred: [Article] {
        ArticleQuery.starred(articles)
    }

    var body: some View {
        List {
            if starred.isEmpty {
                Text("No starred articles.")
                    .font(LanternFont.body(17, relativeTo: .body))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(LanternColor.inkMuted)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(starred) { article in
                    ArticleNavigationRow(article: article, showsFeed: true)
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("Starred")
        .navigationBarTitleDisplayMode(.large)
        .accessibilityIdentifier("starred-list")
        .lanternScreen()
    }
}
