import SwiftData
import SwiftUI

struct FeedListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Feed.title) private var feeds: [Feed]
    @State private var showingAdd = false
    @State private var showsUnreadOnly = false

    private var unreadTotal: Int {
        feeds.reduce(0) { $0 + $1.unreadCount }
    }

    private var visibleFeeds: [Feed] {
        showsUnreadOnly ? feeds.filter { $0.unreadCount > 0 } : feeds
    }

    var body: some View {
        Group {
            if feeds.isEmpty {
                emptyState
            } else {
                feedList
            }
        }
        .navigationTitle("Feeds")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                }
                .modifier(LanternRoundToolbarButton())
                .accessibilityIdentifier("add-feed")
                .accessibilityLabel("Add feed")
            }
        }
        .lanternScreen()
        .sheet(isPresented: $showingAdd) {
            AddFeedSheet()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Spacer()
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Your reading room is empty.")
                        .font(LanternFont.displayMedium(28, relativeTo: .title))
                        .foregroundStyle(LanternColor.inkTitle)
                        .multilineTextAlignment(.leading)
                    Text("Add a feed address to start reading.")
                        .font(LanternFont.body(17, relativeTo: .body))
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(LanternColor.inkMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
                .glassCard()
                Button {
                    showingAdd = true
                } label: {
                    Text("Add a feed")
                        .font(LanternFont.label(17, relativeTo: .body))
                        .frame(maxWidth: .infinity)
                }
                .lanternProminentButton()
                .controlSize(.large)
                .accessibilityIdentifier("add-feed-empty")
            }
            .padding(.horizontal, 20)
            Spacer()
        }
    }

    private var feedList: some View {
        LanternGlassGroup {
            feedRows
        }
    }

    private var feedRows: some View {
        List {
            LanternLargeTitle(title: "Feeds")
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 4, trailing: 16))
            scopeRow
            if visibleFeeds.isEmpty {
                Text("You're caught up.")
                    .font(LanternFont.body(17, relativeTo: .body))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(LanternColor.inkMuted)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(visibleFeeds) { feed in
                    NavigationLink(value: Route.feed(feed.id)) {
                        FeedRow(feed: feed)
                    }
                    .accessibilityIdentifier("feed-row-\(feed.title)")
                    .accessibilityLabel("\(feed.title), \(feed.unreadCount) unread")
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 16))
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button("Delete", role: .destructive) {
                            try? Library.delete(feed, context: modelContext)
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .accessibilityIdentifier("feed-list")
    }

    private var scopeRow: some View {
        HStack(spacing: 8) {
            LanternFilterChip(title: "All", selected: !showsUnreadOnly) {
                showsUnreadOnly = false
            }
            .accessibilityIdentifier("feed-filter-all")
            LanternFilterChip(title: "Unread", selected: showsUnreadOnly) {
                showsUnreadOnly = true
            }
            .accessibilityIdentifier("feed-filter-unread")
            Spacer(minLength: 8)
            if unreadTotal > 0 {
                Text("\(unreadTotal) unread")
                    .font(LanternFont.label(12, relativeTo: .caption))
                    .foregroundStyle(LanternColor.inkMuted)
            }
        }
        .padding(.vertical, 4)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 10, leading: 20, bottom: 14, trailing: 20))
    }
}

private struct FeedRow: View {
    let feed: Feed

    private var initial: String {
        let letter = feed.title.first { $0.isLetter || $0.isNumber }
        return letter.map { String($0).uppercased() } ?? "•"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Text(initial)
                    .font(LanternFont.displaySemibold(18, relativeTo: .title3))
                    .foregroundStyle(LanternColor.inkTitle)
                    .frame(width: 44, height: 44)
                    .background(
                        LanternColor.fieldFill,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(feed.title)
                        .font(LanternFont.displaySemibold(17, relativeTo: .headline))
                        .foregroundStyle(LanternColor.inkTitle)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                    if let host = URL(string: feed.url)?.host(percentEncoded: false) {
                        Text(host)
                            .font(LanternFont.body(15, relativeTo: .subheadline))
                            .multilineTextAlignment(.leading)
                            .foregroundStyle(LanternColor.inkMuted)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                if feed.unreadCount > 0 {
                    Text("\(feed.unreadCount)")
                        .font(LanternFont.label(15, relativeTo: .subheadline))
                        .monospacedDigit()
                        .foregroundStyle(LanternColor.inkTitle)
                }
            }
            .padding(.vertical, 12)
            EditorialRule()
        }
    }
}
