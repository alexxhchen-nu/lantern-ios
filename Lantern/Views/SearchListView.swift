import SwiftData
import SwiftUI

struct SearchListView: View {
    @Query private var articles: [Article]
    let query: String

    private var results: [Article] {
        ArticleQuery.matching(articles, query: query)
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        List {
            LanternLargeTitle(title: "Search")
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 4, trailing: 16))
            if trimmedQuery.isEmpty {
                Text("Search titles and excerpts.")
                    .font(LanternFont.body(17, relativeTo: .body))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(LanternColor.inkMuted)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else if results.isEmpty {
                Text("No matching articles.")
                    .font(LanternFont.body(17, relativeTo: .body))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(LanternColor.inkMuted)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(results) { article in
                    ArticleNavigationRow(article: article, showsFeed: true)
                }
            }
        }
        .listStyle(.plain)
        .accessibilityIdentifier("search-results")
    }
}
