import SwiftData
import SwiftUI

struct AddFeedSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var urlText = ""
    @State private var errorMessage: String?
    @State private var isWorking = false
    @State private var detent = PresentationDetent.medium

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Feed address")
                    .font(LanternFont.label(15, relativeTo: .subheadline))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(LanternColor.inkMuted)
                TextField(
                    "",
                    text: $urlText,
                    prompt: Text("https://example.com/feed.xml")
                        .font(LanternFont.body(17, relativeTo: .body))
                        .foregroundStyle(LanternColor.inkMuted)
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .textContentType(.URL)
                .submitLabel(.go)
                .font(LanternFont.body(17, relativeTo: .body))
                .padding(14)
                .foregroundStyle(LanternColor.inkTitle, LanternColor.inkMuted)
                .tint(LanternColor.inkMuted)
                .lanternFieldGlass()
                .accessibilityIdentifier("feed-url-field")
                .onSubmit { Task { await add() } }
                Text("Paste an RSS or Atom link.")
                    .font(LanternFont.body(13, relativeTo: .footnote))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(LanternColor.inkMuted)
                if let errorMessage {
                    Text(errorMessage)
                        .font(LanternFont.body(15, relativeTo: .subheadline))
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(LanternColor.inkTitle)
                        .accessibilityIdentifier("add-feed-error")
                }
                Button {
                    Task { await add() }
                } label: {
                    if isWorking {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Add")
                            .font(LanternFont.label(17, relativeTo: .body))
                            .frame(maxWidth: .infinity)
                    }
                }
                .lanternProminentButton()
                .controlSize(.large)
                .disabled(isWorking)
                .accessibilityIdentifier("add-feed-confirm")
                Spacer()
            }
            .padding(20)
            .tint(LanternColor.primaryButton)
            .navigationTitle("Add feed")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("add-feed-cancel")
                }
            }
            .lanternSheet()
        }
        .presentationDetents([.medium, .large], selection: $detent)
        .lanternSheetPresentation()
    }

    private func add() async {
        guard !isWorking else { return }
        errorMessage = nil
        isWorking = true
        defer { isWorking = false }
        do {
            _ = try await Library.subscribe(rawURL: urlText, context: modelContext)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? LibraryError.network.errorDescription
        }
    }
}
