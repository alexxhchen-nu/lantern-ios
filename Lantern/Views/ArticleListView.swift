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
        let sorted = feed.articles.sorted { lhs, rhs in
            if lhs.publishedAt != rhs.publishedAt {
                return lhs.publishedAt > rhs.publishedAt
            }
            return lhs.title < rhs.title
        }
        return unreadOnly ? sorted.filter { !$0.isRead } : sorted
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
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(unreadOnly ? "All" : "Unread") {
                    unreadOnly.toggle()
                }
                .accessibilityIdentifier("unread-filter")
                if feed.unreadCount > 0 {
                    Button {
                        try? Library.markAllRead(feed, context: modelContext)
                    } label: {
                        Image(systemName: "checkmark.circle")
                    }
                    .accessibilityLabel("Mark all read")
                    .accessibilityIdentifier("mark-all-read")
                }
            }
        }
    }

    private func articleRows(_ feed: Feed) -> some View {
        List {
            if articles.isEmpty {
                Text(unreadOnly ? "You're caught up." : "No articles yet.")
                    .font(.body)
                    .foregroundStyle(LanternColor.inkMuted)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(articles) { article in
                    NavigationLink(value: Route.article(article.stableID)) {
                        ArticleRow(article: article)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lanternGlass(cornerRadius: 16)
                    }
                    .accessibilityIdentifier("article-row-\(article.title)")
                    .accessibilityLabel("\(article.title), \(article.isRead ? "Read" : "Unread")")
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                }
            }
        }
        .listStyle(.plain)
        .listRowSpacing(8)
        .accessibilityIdentifier("article-list")
        .refreshable {
            await refresh(feed)
        }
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

private struct ArticleRow: View {
    let article: Article
    private static let relative: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(article.isRead ? Color.clear : LanternColor.unread)
                .frame(width: 8, height: 8)
                .padding(.top, 7)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(article.title)
                    .font(.body.weight(article.isRead ? .regular : .semibold))
                    .foregroundStyle(LanternColor.inkTitle)
                    .lineLimit(2)
                if !article.summary.isEmpty {
                    Text(article.summary)
                        .font(.subheadline)
                        .foregroundStyle(LanternColor.inkMuted)
                        .lineLimit(2)
                }
                Text(Self.relative.localizedString(for: article.publishedAt, relativeTo: Date()))
                    .font(.caption)
                    .foregroundStyle(LanternColor.inkMuted)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 6)
    }
}
