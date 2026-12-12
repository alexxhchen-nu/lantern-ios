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
