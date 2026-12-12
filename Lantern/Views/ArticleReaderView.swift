import SwiftData
import SwiftUI

struct ArticleReaderView: View {
    @Environment(\.dismiss) private var dismiss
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
        .modifier(ReaderToolbarChrome())
        .onAppear {
            guard !didMarkOnOpen else { return }
            didMarkOnOpen = true
            guard let article else { return }
            try? Library.markReadOnOpen(article, context: modelContext)
        }
    }

    private func reader(_ article: Article) -> some View {
        let body = ArticleText.body(of: article)
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header(article, body: body)
                EditorialRule()
                EditorialBody(text: body)
                if let url = originalURL(article) {
                    EditorialRule()
                    Link("Open original", destination: url)
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundStyle(LanternColor.accent)
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("open-original")
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .bottom, spacing: 12) {
            readerActions(article)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.backward")
                        .font(.body.weight(.semibold))
                }
                .accessibilityIdentifier("reader-back")
                .accessibilityLabel("Back")
                .tint(LanternColor.inkTitle)
                .shadow(color: Color.black.opacity(0.14), radius: 6, y: 2)
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                shareButton(article)
                moreButton(article)
            }
        }
    }

    private func header(_ article: Article, body: String) -> some View {
        VStack(spacing: 14) {
            if let source = article.feed?.title.trimmingCharacters(in: .whitespacesAndNewlines), !source.isEmpty {
                Text(source)
                    .font(.system(size: 12, weight: .semibold, design: .serif))
                    .tracking(1.6)
                    .textCase(.uppercase)
                    .foregroundStyle(LanternColor.accent)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            Text(article.title)
                .font(.system(size: 34, weight: .medium, design: .serif))
                .foregroundStyle(LanternColor.inkTitle)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("article-title")
            if let dek = ArticleText.dek(of: article, body: body) {
                Text(dek)
                    .font(.system(size: 18, weight: .regular, design: .serif).italic())
                    .foregroundStyle(LanternColor.inkBody)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(byline(article, body: body))
                .font(.system(size: 14, weight: .bold, design: .serif))
                .foregroundStyle(LanternColor.inkTitle)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func byline(_ article: Article, body: String) -> String {
        var parts: [String] = []
        if let author = article.author?.trimmingCharacters(in: .whitespacesAndNewlines), !author.isEmpty {
            parts.append(author)
        }
        parts.append(article.publishedAt.formatted(.dateTime.month(.wide).day().year()))
        if let read = ReadingTime.label(for: body) {
            parts.append(read)
        }
        return parts.joined(separator: "  ·  ")
    }

    @ViewBuilder
    private func shareButton(_ article: Article) -> some View {
        if let url = originalURL(article) {
            ShareLink(item: url) {
                Image(systemName: "square.and.arrow.up")
            }
            .accessibilityLabel("Share")
            .tint(LanternColor.inkTitle)
            .shadow(color: Color.black.opacity(0.14), radius: 6, y: 2)
        } else {
            ShareLink(item: article.title) {
                Image(systemName: "square.and.arrow.up")
            }
            .accessibilityLabel("Share")
            .tint(LanternColor.inkTitle)
            .shadow(color: Color.black.opacity(0.14), radius: 6, y: 2)
        }
    }

    private func moreButton(_ article: Article) -> some View {
        Menu {
            Button(article.isRead ? "Mark unread" : "Mark read") {
                try? Library.toggleRead(article, context: modelContext)
            }
            .accessibilityIdentifier("toggle-read")
            if let url = originalURL(article) {
                Link("Open original", destination: url)
            }
        } label: {
            Image(systemName: "ellipsis")
        }
        .accessibilityIdentifier("reader-more")
        .accessibilityLabel("More")
        .tint(LanternColor.inkTitle)
        .shadow(color: Color.black.opacity(0.14), radius: 6, y: 2)
    }

    private func readerActions(_ article: Article) -> some View {
        HStack(spacing: 10) {
            Spacer(minLength: 0)
            Button {
                try? Library.toggleStar(article, context: modelContext)
            } label: {
                Image(systemName: article.isStarred ? "star.fill" : "star")
                    .font(.body.weight(.semibold))
                    .frame(width: 22, height: 22)
            }
            .tint(article.isStarred ? LanternColor.star : LanternColor.inkTitle)
            .modifier(LanternRoundToolbarButton())
            .accessibilityLabel(article.isStarred ? "Unstar" : "Star")
            .accessibilityIdentifier("star-article")

            Button {
                try? Library.archive(article, context: modelContext)
                dismiss()
            } label: {
                Image(systemName: "archivebox")
                    .font(.body.weight(.semibold))
                    .frame(width: 22, height: 22)
            }
            .tint(LanternColor.inkTitle)
            .modifier(LanternRoundToolbarButton())
            .accessibilityLabel("Archive")
            .accessibilityIdentifier("archive-article")
        }
        .padding(.trailing, 20)
        .padding(.bottom, 4)
    }

    private func originalURL(_ article: Article) -> URL? {
        guard let link = article.link, let url = URL(string: link) else { return nil }
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return nil }
        return url
    }
}

/// iOS 26 draws the reader controls as floating glass. Earlier systems keep the material bar.
private struct ReaderToolbarChrome: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.toolbarBackground(.hidden, for: .navigationBar)
        } else {
            content
        }
    }
}

enum ArticleText {
    static func body(of article: Article) -> String {
        let plain = HTMLText.plainText(article.contentHTML)
        if !plain.isEmpty {
            return plain
        }
        return article.summary
    }

    /// Italic dek when the summary is its own line, not a repeat of the body.
    static func dek(of article: Article, body: String) -> String? {
        let summary = flattened(article.summary)
        guard !summary.isEmpty else { return nil }
        guard summary != flattened(body) else { return nil }
        return article.summary.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func flattened(_ text: String) -> String {
        text.split { $0.isWhitespace }.joined(separator: " ")
    }
}

private struct EditorialBody: View {
    let text: String

    private var paragraphs: [String] {
        text
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let first = paragraphs.first {
                DropCapParagraph(text: first)
            }
            ForEach(Array(paragraphs.dropFirst().enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .font(.system(size: 19, weight: .regular, design: .serif))
                    .foregroundStyle(LanternColor.inkBody)
                    .lineSpacing(6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("article-body")
    }
}

private struct DropCapParagraph: View {
    let text: String

    var body: some View {
        if let first = text.first, text.count > 1 {
            let rest = String(text.dropFirst())
            HStack(alignment: .top, spacing: 8) {
                Text(String(first))
                    .font(.system(size: 62, weight: .regular, design: .serif))
                    .foregroundStyle(LanternColor.inkTitle)
                    .fixedSize()
                    .accessibilityHidden(true)
                Text(rest)
                    .font(.system(size: 19, weight: .regular, design: .serif))
                    .foregroundStyle(LanternColor.inkBody)
                    .lineSpacing(6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            Text(text)
                .font(.system(size: 19, weight: .regular, design: .serif))
                .foregroundStyle(LanternColor.inkBody)
                .lineSpacing(6)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
