import SwiftUI
import AppKit

struct AddStreamView: View {
    @EnvironmentObject var store: StreamStore
    @EnvironmentObject var player: PlayerController
    @Environment(\.dismiss) private var dismiss

    @State private var link = ""
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Stripes().frame(width: 26, height: 26).clipShape(Circle())
                    .overlay(Circle().stroke(Theme.ink, lineWidth: 2))
                Text("Nieuwe zender")
                    .font(Theme.title(20))
            }

            Text("Plak een YouTube-link. Dat mag een livestream zijn, of een kanaal (bijvoorbeeld youtube.com/@lofigirl). Bij een kanaal zoekt Stroom zelf de stream die op dat moment live is.")
                .font(Theme.body(12, weight: .medium))
                .opacity(0.75)
                .fixedSize(horizontal: false, vertical: true)

            TextField("https://www.youtube.com/watch?v=…", text: $link)
                .textFieldStyle(.plain)
                .font(Theme.body(13, weight: .medium))
                .padding(10)
                .retroPanel(fill: .white, radius: 10, shadow: 3)
                .onSubmit(add)
                .disabled(busy)

            if let error {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(Theme.body(12))
                    .foregroundStyle(Theme.coral)
            }

            HStack {
                if busy {
                    ProgressView().controlSize(.small)
                    Text("Even zoeken…").font(Theme.body(12))
                }
                Spacer()
                Button("Annuleer") { dismiss() }
                    .buttonStyle(.plain)
                    .font(Theme.body(13))
                    .keyboardShortcut(.cancelAction)
                Button(action: add) {
                    Text("Toevoegen")
                        .font(Theme.body(13, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                }
                .buttonStyle(RetroButtonStyle(fill: Theme.teal, radius: 10))
                .keyboardShortcut(.defaultAction)
                .disabled(busy || link.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(22)
        .frame(width: 420)
        .background(Theme.cream)
        .onAppear(perform: prefillFromClipboard)
    }

    private func prefillFromClipboard() {
        guard link.isEmpty,
              let text = NSPasteboard.general.string(forType: .string),
              YouTubeLink.parse(text) != nil,
              text.lowercased().contains("youtu") else { return }
        link = text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func add() {
        let raw = link
        guard !raw.trimmingCharacters(in: .whitespaces).isEmpty, !busy else { return }
        busy = true
        error = nil
        Task {
            do {
                let item = try await YouTubeService.makeStream(from: raw)
                store.add(item)
                player.play(item)
                dismiss()
            } catch {
                self.error = (error as? LocalizedError)?.errorDescription ?? "Dat lukte niet."
            }
            busy = false
        }
    }
}
