import SwiftData
import SwiftUI

struct FeedListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Feed.title) private var feeds: [Feed]
    @State private var showingAdd = false

    private var unreadTotal: Int {
        feeds.reduce(0) { $0 + $1.unreadCount }
    }

    var body: some View {
        Group {
            if feeds.isEmpty {
                emptyState
            } else {
                feedList
            }
        }
        .navigationTitle("Lantern")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                }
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
                        .font(.system(size: 28, weight: .medium, design: .serif))
                        .foregroundStyle(LanternColor.inkTitle)
                    Text("Add a feed address to start reading.")
                        .font(.body)
                        .foregroundStyle(LanternColor.inkMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
                .glassCard()
                Button("Add a feed") {
                    showingAdd = true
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
            Section {
                ForEach(feeds) { feed in
                    NavigationLink(value: Route.feed(feed.id)) {
                        FeedRow(feed: feed)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lanternGlass(cornerRadius: 16)
                    }
                    .accessibilityIdentifier("feed-row-\(feed.title)")
                    .accessibilityLabel("\(feed.title), \(feed.unreadCount) unread")
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button("Delete", role: .destructive) {
                            try? Library.delete(feed, context: modelContext)
                        }
                    }
                }
            } header: {
                if unreadTotal > 0 {
                    Text("\(unreadTotal) unread")
                        .font(.subheadline)
                        .foregroundStyle(LanternColor.inkMuted)
                        .textCase(nil)
                }
            }
        }
        .listStyle(.plain)
        .listRowSpacing(8)
        .accessibilityIdentifier("feed-list")
    }
}

private struct FeedRow: View {
    let feed: Feed

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(feed.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(LanternColor.inkTitle)
                    .lineLimit(2)
                if let host = URL(string: feed.url)?.host(percentEncoded: false) {
                    Text(host)
                        .font(.subheadline)
                        .foregroundStyle(LanternColor.inkMuted)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if feed.unreadCount > 0 {
                Text("\(feed.unreadCount)")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(LanternColor.unread)
            }
        }
        .padding(.vertical, 6)
    }
}
