import SwiftData
import SwiftUI

struct ArticleNavigationRow: View {
    @Environment(\.modelContext) private var modelContext
    let article: Article
    var showsFeed = false

    var body: some View {
        NavigationLink(value: Route.article(article.stableID)) {
            ArticleRow(article: article, showsFeed: showsFeed)
        }
        .accessibilityIdentifier("article-row-\(article.title)")
        .accessibilityLabel(article.rowLabel)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 16))
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button {
                try? Library.toggleStar(article, context: modelContext)
            } label: {
                Label(article.isStarred ? "Unstar" : "Star", systemImage: article.isStarred ? "star.slash" : "star")
            }
            .tint(LanternColor.star)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button {
                try? Library.archive(article, context: modelContext)
            } label: {
                Label("Archive", systemImage: "archivebox")
            }
            .tint(LanternColor.archive)
        }
    }
}

struct ArticleRow: View {
    let article: Article
    var showsFeed = false

    private var initial: String {
        let letter = article.title.first { $0.isLetter || $0.isNumber }
        return letter.map { String($0).uppercased() } ?? "•"
    }

    private var byline: String {
        let date = article.publishedAt.formatted(.dateTime.month(.abbreviated).day().year())
        var parts: [String] = []
        if showsFeed, let feed = article.feed?.title.trimmingCharacters(in: .whitespacesAndNewlines), !feed.isEmpty {
            parts.append(feed)
        }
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
            HStack(alignment: .top, spacing: 10) {
                Circle()
                    .fill(article.isRead ? Color.clear : LanternColor.accent)
                    .frame(width: 6, height: 6)
                    .padding(.top, 9)
                    .accessibilityHidden(true)
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\u{201C}\(article.title)\u{201D}")
                            .font(LanternFont.displayRegular(22, relativeTo: .title2))
                            .foregroundStyle(article.isRead ? LanternColor.inkMuted : LanternColor.inkTitle)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                        if !article.summary.isEmpty {
                            Text(article.summary)
                                .font(LanternFont.body(16, relativeTo: .callout))
                                .foregroundStyle(LanternColor.inkBody)
                                .lineLimit(3)
                                .multilineTextAlignment(.leading)
                        }
                        Text(byline)
                            .font(LanternFont.byline(13, relativeTo: .footnote))
                            .tracking(0.3)
                            .foregroundStyle(LanternColor.inkMuted)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(initial)
                        .font(LanternFont.displayMedium(28, relativeTo: .title))
                        .foregroundStyle(LanternColor.inkTitle)
                        .frame(width: 64, height: 64)
                        .overlay(
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .strokeBorder(LanternColor.inkTitle.opacity(0.18), lineWidth: 0.5)
                        )
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, 14)
            EditorialRule()
        }
    }
}
