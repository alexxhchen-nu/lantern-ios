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
        .navigationBarTitleDisplayMode(.large)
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
            scopeRow(feed)
            if articles.isEmpty {
                Text(unreadOnly ? "You're caught up." : "No articles yet.")
                    .font(.system(size: 17, design: .serif))
                    .foregroundStyle(LanternColor.inkMuted)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(articles) { article in
                    NavigationLink(value: Route.article(article.stableID)) {
                        ArticleRow(article: article)
                    }
                    .accessibilityIdentifier("article-row-\(article.title)")
                    .accessibilityLabel("\(article.title), \(article.isRead ? "Read" : "Unread")")
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 16))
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
                    .font(.caption.weight(.semibold))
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

private struct ArticleRow: View {
    let article: Article

    private var initial: String {
        let letter = article.title.first { $0.isLetter || $0.isNumber }
        return letter.map { String($0).uppercased() } ?? "•"
    }

    private var byline: String {
        let date = article.publishedAt.formatted(.dateTime.month(.abbreviated).day().year())
        var parts: [String] = []
        if let author = article.author?.trimmingCharacters(in: .whitespacesAndNewlines), !author.isEmpty {
            parts.append(author)
        }
        parts.append(date)
        let body = ArticleText.body(of: article)
        if let read = ReadingTime.label(for: body) {
            parts.append(read)
        }
        return parts.joined(separator: "  ·  ")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\u{201C}\(article.title)\u{201D}")
                        .font(.system(size: 22, weight: .regular, design: .serif))
                        .foregroundStyle(article.isRead ? LanternColor.inkMuted : LanternColor.inkTitle)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                    if !article.summary.isEmpty {
                        Text(article.summary)
                            .font(.system(size: 16, weight: .regular, design: .serif))
                            .foregroundStyle(LanternColor.inkBody)
                            .lineLimit(3)
                    }
                    HStack(alignment: .center, spacing: 6) {
                        if !article.isRead {
                            Circle()
                                .fill(LanternColor.accent)
                                .frame(width: 6, height: 6)
                                .accessibilityHidden(true)
                        }
                        Text(byline)
                            .font(.system(size: 13, weight: .bold, design: .serif))
                            .foregroundStyle(LanternColor.inkTitle)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(initial)
                    .font(.system(size: 28, weight: .medium, design: .serif))
                    .foregroundStyle(LanternColor.inkTitle)
                    .frame(width: 64, height: 64)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .strokeBorder(LanternColor.inkTitle.opacity(0.18), lineWidth: 0.5)
                    )
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 14)
            EditorialRule()
        }
    }
}
