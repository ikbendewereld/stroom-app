import SwiftUI
import AppKit

@main
struct StroomApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store: StreamStore
    @StateObject private var player: PlayerController

    init() {
        let store = StreamStore()
        let player = PlayerController()
        player.store = store
        _store = StateObject(wrappedValue: store)
        _player = StateObject(wrappedValue: player)
    }

    var body: some Scene {
        Window("Stroom", id: "main") {
            ContentView()
                .environmentObject(store)
                .environmentObject(player)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 440, height: 780)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Zender toevoegen…") {
                    NotificationCenter.default.post(name: .stroomAddStream, object: nil)
                }
                .keyboardShortcut("n")
            }
            CommandMenu("Afspelen") {
                Button(player.isPlaying ? "Pauzeer" : "Speel af") { player.togglePlayPause() }
                    .keyboardShortcut("p")
                Button("Volgende zender") { player.next() }
                    .keyboardShortcut(.rightArrow)
                Button("Vorige zender") { player.previous() }
                    .keyboardShortcut(.leftArrow)
                Divider()
                Button(player.mode == .watch ? "Alleen luisteren" : "Kijken") { player.toggleMode() }
                    .keyboardShortcut("l")
                Divider()
                ForEach(Array(store.streams.prefix(9).enumerated()), id: \.element.id) { index, item in
                    Button(item.title) { player.play(item) }
                        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
                }
                Divider()
                Button("Stop") { player.stop() }
                    .keyboardShortcut(".")
            }
        }

        MenuBarExtra {
            MenuBarContent()
                .environmentObject(store)
                .environmentObject(player)
        } label: {
            Image(systemName: player.isPlaying ? "dot.radiowaves.left.and.right" : "radio")
        }
    }
}

struct MenuBarContent: View {
    @EnvironmentObject var store: StreamStore
    @EnvironmentObject var player: PlayerController
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if let current = player.current {
            Text(current.title)
        } else {
            Text("Stroom")
        }
        Button(player.isPlaying ? "Pauzeer" : "Speel af") { player.togglePlayPause() }
            .disabled(player.current == nil && store.streams.isEmpty)
        Button(player.mode == .watch ? "Alleen luisteren" : "Kijken") {
            player.toggleMode()
            if player.mode == .watch { show() }
        }
        Divider()
        ForEach(store.streams) { item in
            Button {
                player.play(item)
            } label: {
                if player.current?.id == item.id {
                    Label(item.title, systemImage: "checkmark")
                } else {
                    Text(item.title)
                }
            }
        }
        Divider()
        Button("Open Stroom") { show() }
        Button("Stop") { player.stop() }
            .disabled(player.current == nil)
        Button("Stoppen met Stroom") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private func show() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Als het venster dichtgaat blijft de muziek gewoon doorspelen.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
