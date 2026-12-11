import SwiftData
import SwiftUI

struct ArticleReaderView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var articles: [Article]

    let articleID: String
    @State private var didMarkOnOpen = false

    private var article: Article? {
        articles.first { $0.stableID == articleID }
    }

    var body: some View {
        Group {
            if let article {
                reader(article)
            } else {
                ContentUnavailableView("Article missing", systemImage: "doc", description: Text("This article is no longer on this iPhone."))
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .lanternScreen()
        .onAppear {
            guard !didMarkOnOpen else { return }
            didMarkOnOpen = true
            guard let article, !article.isRead else { return }
            article.isRead = true
            try? modelContext.save()
        }
    }

    private func reader(_ article: Article) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(article.title)
                        .font(.system(size: 28, weight: .medium, design: .serif))
                        .foregroundStyle(LanternColor.inkTitle)
                        .accessibilityIdentifier("article-title")
                    meta(article)
                    Text(bodyText(article))
                        .font(.system(size: 19, design: .serif))
                        .foregroundStyle(LanternColor.inkBody)
                        .lineSpacing(7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("article-body")
                }
                .padding(20)
                .glassCard()
                if let url = originalURL(article) {
                    Link(destination: url) {
                        Text("Open original")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .lanternProminentButton()
                    .accessibilityIdentifier("open-original")
                }
            }
            .padding(16)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(article.isRead ? "Mark unread" : "Mark read") {
                    article.isRead.toggle()
                    try? modelContext.save()
                }
                .accessibilityIdentifier("toggle-read")
            }
        }
    }

    private func meta(_ article: Article) -> some View {
        let date = article.publishedAt.formatted(date: .abbreviated, time: .omitted)
        let pieces = [article.author, article.feed?.title, date].compactMap { $0 }.filter { !$0.isEmpty }
        return Text(pieces.joined(separator: " · "))
            .font(.subheadline)
            .foregroundStyle(LanternColor.inkMuted)
    }

    private func bodyText(_ article: Article) -> String {
        let plain = HTMLText.plainText(article.contentHTML)
        if !plain.isEmpty {
            return plain
        }
        return article.summary
    }

    private func originalURL(_ article: Article) -> URL? {
        guard let link = article.link, let url = URL(string: link) else { return nil }
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return nil }
        return url
    }
}
