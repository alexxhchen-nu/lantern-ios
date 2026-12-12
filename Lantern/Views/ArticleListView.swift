import SwiftData
import SwiftUI

struct ArticleListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var feeds: [Feed]

    let feedID: UUID
    @State private var unreadOnly = false
    @State private var isRefreshing = false
    @State private var errorMessage: String?

    private var feed: Feed? {
        feeds.first { $0.id == feedID }
    }

    private var articles: [Article] {
        guard let feed else { return [] }
        return ArticleQuery.inFeed(feed.articles, unreadOnly: unreadOnly)
    }

    var body: some View {
        Group {
            if let feed {
                articleList(feed)
            } else {
                ContentUnavailableView("Feed missing", systemImage: "questionmark", description: Text("This feed is no longer on this iPhone."))
            }
        }
        .navigationTitle(feed?.title ?? "Articles")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
            }
        }
        .lanternScreen()
        .alert("Couldn't refresh", isPresented: errorIsPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func articleList(_ feed: Feed) -> some View {
        LanternGlassGroup {
            articleRows(feed)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if feed.unreadCount > 0 {
                    Button {
                        try? Library.markAllRead(feed, context: modelContext)
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .modifier(LanternRoundToolbarButton())
                    .accessibilityLabel("Mark all read")
                    .accessibilityIdentifier("mark-all-read")
                }
            }
        }
    }

    private func articleRows(_ feed: Feed) -> some View {
        List {
            LanternLargeTitle(title: feed.title)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 4, trailing: 16))
            scopeRow(feed)
            if articles.isEmpty {
                Text(unreadOnly ? "You're caught up." : "No articles yet.")
                    .font(LanternFont.body(17, relativeTo: .body))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(LanternColor.inkMuted)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(articles) { article in
                    ArticleNavigationRow(article: article)
                }
            }
        }
        .listStyle(.plain)
        .accessibilityIdentifier("article-list")
        .refreshable {
            await refresh(feed)
        }
    }

    private func scopeRow(_ feed: Feed) -> some View {
        HStack(spacing: 8) {
            LanternFilterChip(title: "All", selected: !unreadOnly) {
                unreadOnly = false
            }
            LanternFilterChip(title: "Unread", selected: unreadOnly) {
                unreadOnly = true
            }
            .accessibilityIdentifier("unread-filter")
            Spacer(minLength: 8)
            if feed.unreadCount > 0 {
                Text("\(feed.unreadCount) unread")
                    .font(LanternFont.label(12, relativeTo: .caption))
                    .foregroundStyle(LanternColor.inkMuted)
            }
        }
        .padding(.vertical, 4)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 10, leading: 20, bottom: 14, trailing: 20))
    }

    private func refresh(_ feed: Feed) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            try await Library.refresh(feed: feed, context: modelContext)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "That address didn't respond."
        }
    }
}
