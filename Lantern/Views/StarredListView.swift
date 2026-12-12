import SwiftData
import SwiftUI

struct StarredListView: View {
    @Query private var articles: [Article]

    private var starred: [Article] {
        ArticleQuery.starred(articles)
    }

    var body: some View {
        List {
            LanternLargeTitle(title: "Starred")
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 4, trailing: 16))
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
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
            }
        }
        .accessibilityIdentifier("starred-list")
        .lanternScreen()
    }
}
