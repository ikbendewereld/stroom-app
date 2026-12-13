import SwiftUI
import AppKit

struct StationListView: View {
    @EnvironmentObject var store: StreamStore
    @EnvironmentObject var player: PlayerController
    @Binding var showingAdd: Bool
    @State private var renaming: StreamItem?
    @State private var newName = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("ZENDERS")
                    .font(Theme.mono(13))
                    .kerning(1.5)
                Spacer()
                Button {
                    showingAdd = true
                } label: {
                    Label("Toevoegen", systemImage: "plus")
                        .font(Theme.body(12, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                }
                .buttonStyle(RetroButtonStyle(fill: Theme.sun, radius: 9))
                .help("Zender toevoegen (⌘N)")
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Theme.lilac)
            .overlay(alignment: .bottom) { Rectangle().fill(Theme.ink).frame(height: 2.5) }

            if store.streams.isEmpty {
                VStack(spacing: 8) {
                    Text("Nog geen zenders")
                        .font(Theme.title(17))
                    Text("Plak een YouTube-link van een livestream of kanaal om te beginnen.")
                        .font(Theme.body(12, weight: .medium))
                        .multilineTextAlignment(.center)
                        .opacity(0.7)
                }
                .foregroundStyle(Theme.ink)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(store.streams.enumerated()), id: \.element.id) { index, item in
                            StationRow(index: index, item: item,
                                       isCurrent: player.current?.id == item.id,
                                       isPlaying: player.current?.id == item.id && player.isPlaying)
                                .onTapGesture { player.play(item) }
                                .contextMenu { menu(for: item, at: index) }
                            if index < store.streams.count - 1 {
                                Rectangle().fill(Theme.ink.opacity(0.15)).frame(height: 1)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxHeight: .infinity)
        .retroPanel(fill: Theme.paper, radius: 14, shadow: 4)
        .alert("Zender hernoemen", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Naam", text: $newName)
            Button("Bewaar") {
                if let renaming { store.rename(renaming, to: newName) }
                renaming = nil
            }
            Button("Annuleer", role: .cancel) { renaming = nil }
        }
    }

    @ViewBuilder
    private func menu(for item: StreamItem, at index: Int) -> some View {
        Button("Afspelen") { player.play(item) }
        Button("Hernoemen…") {
            newName = item.title
            renaming = item
        }
        Button("Link kopiëren") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(item.sourceURL, forType: .string)
        }
        Button("Openen op YouTube") {
            if let url = URL(string: item.sourceURL) { NSWorkspace.shared.open(url) }
        }
        Divider()
        Button("Omhoog") { store.move(from: IndexSet(integer: index), to: max(index - 1, 0)) }
            .disabled(index == 0)
        Button("Omlaag") { store.move(from: IndexSet(integer: index), to: index + 2) }
            .disabled(index == store.streams.count - 1)
        Divider()
        Button("Verwijderen", role: .destructive) {
            if player.current?.id == item.id { player.stop() }
            store.remove(item)
        }
    }
}

struct StationRow: View {
    var index: Int
    var item: StreamItem
    var isCurrent: Bool
    var isPlaying: Bool
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 12) {
            Text(String(format: "%02d", index + 1))
                .font(Theme.mono(13))
                .frame(width: 34, height: 26)
                .background(RoundedRectangle(cornerRadius: 6).fill(isCurrent ? Theme.coral : Theme.cream))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.ink, lineWidth: 2))
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(Theme.body(13, weight: .bold))
                    .lineLimit(1)
                Text(subtitle)
                    .font(Theme.body(11, weight: .medium))
                    .opacity(0.6)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if isPlaying {
                Image(systemName: "waveform")
                    .foregroundStyle(Theme.coral)
            } else if hovering {
                Image(systemName: "play.fill").opacity(0.6)
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(isCurrent ? Theme.sun.opacity(0.35) : (hovering ? Theme.cream.opacity(0.6) : .clear))
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
    }

    private var subtitle: String {
        var parts: [String] = []
        if let author = item.author, author != item.title { parts.append(author) }
        parts.append(item.isChannel ? "kanaal · altijd de actuele livestream" : "livestream")
        return parts.joined(separator: " · ")
    }
}
