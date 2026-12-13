import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: StreamStore
    @EnvironmentObject var player: PlayerController
    @State private var showingAdd = false

    var body: some View {
        VStack(spacing: 16) {
            HeaderView()
            ScreenView()
            NowPlayingView()
            ControlsView()
            StationListView(showingAdd: $showingAdd)
        }
        .padding(.horizontal, 18)
        .padding(.top, 34)
        .padding(.bottom, 18)
        .frame(minWidth: 400, minHeight: 680)
        .background(Theme.cream.ignoresSafeArea())
        .sheet(isPresented: $showingAdd) {
            AddStreamView()
                .environmentObject(store)
                .environmentObject(player)
        }
        .onReceive(NotificationCenter.default.publisher(for: .stroomAddStream)) { _ in
            showingAdd = true
        }
        .preferredColorScheme(.light)
    }
}

extension Notification.Name {
    static let stroomAddStream = Notification.Name("stroomAddStream")
}

// MARK: - Kop

struct HeaderView: View {
    @EnvironmentObject var player: PlayerController

    var body: some View {
        HStack(spacing: 12) {
            Stripes()
                .frame(width: 34, height: 34)
                .clipShape(Circle())
                .overlay(Circle().stroke(Theme.ink, lineWidth: 2.5))
            VStack(alignment: .leading, spacing: 0) {
                Text("STROOM")
                    .font(Theme.title(26))
                    .kerning(2)
                Text("jouw livestreams, zonder browser")
                    .font(Theme.body(11, weight: .medium))
                    .opacity(0.7)
            }
            Spacer()
            OnAirLamp(on: player.isPlaying)
        }
        .foregroundStyle(Theme.ink)
    }
}

struct OnAirLamp: View {
    var on: Bool
    @State private var pulse = false

    var body: some View {
        Text(on ? "ON AIR" : "OFF AIR")
            .font(Theme.mono(11))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(on ? Color.white : Theme.ink.opacity(0.5))
            .background(Capsule().fill(on ? Theme.coral : Theme.paper))
            .overlay(Capsule().stroke(Theme.ink, lineWidth: 2))
            .shadow(color: on ? Theme.coral.opacity(pulse ? 0.8 : 0.2) : .clear, radius: 8)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.1).repeatForever()) { pulse = true }
            }
    }
}

// MARK: - Scherm

struct ScreenView: View {
    @EnvironmentObject var player: PlayerController

    var body: some View {
        ZStack {
            // De speler zit er altijd in, ook bij luisteren (dan onzichtbaar).
            PlayerSurface(webView: player.webView)
                .opacity(player.mode == .watch && player.current != nil ? 1 : 0.001)
                .allowsHitTesting(false)

            if player.current == nil {
                IdleScreen()
            } else if player.mode == .listen {
                ListenScreen()
            }

            if case .failed(let message) = player.state {
                ErrorBanner(message: message)
            } else if player.state == .loading {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
                    .padding(18)
                    .background(Circle().fill(Theme.ink.opacity(0.6)))
            }
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .retroPanel(fill: .black, radius: 16, shadow: 5)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { player.toggleMode() }
    }
}

struct IdleScreen: View {
    var body: some View {
        ZStack {
            Stripes().opacity(0.9)
            VStack(spacing: 6) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.system(size: 34, weight: .bold))
                Text("Kies een zender")
                    .font(Theme.title(18))
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .retroPanel(fill: Theme.paper, radius: 12, shadow: 3)
        }
    }
}

struct ListenScreen: View {
    @EnvironmentObject var player: PlayerController

    var body: some View {
        ZStack {
            if let url = player.current?.thumbnailURL {
                AsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Theme.ink
                }
                .blur(radius: 18)
                .saturation(1.4)
                .overlay(Theme.ink.opacity(0.35))
            } else {
                Stripes()
            }
            VStack(spacing: 14) {
                Equalizer(active: player.isPlaying)
                    .frame(width: 150, height: 60)
                Text("je luistert")
                    .font(Theme.mono(12))
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .clipped()
    }
}

struct Equalizer: View {
    var active: Bool
    private let colors = [Theme.coral, Theme.sun, Theme.teal, Theme.lilac, Theme.sun, Theme.coral, Theme.teal]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: !active)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(colors.indices, id: \.self) { i in
                    let wave = (sin(t * (2.2 + Double(i) * 0.7) + Double(i)) + 1) / 2
                    let height = active ? 0.2 + 0.8 * wave : 0.15
                    RoundedRectangle(cornerRadius: 3)
                        .fill(colors[i])
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(Theme.ink, lineWidth: 2))
                        .frame(height: 60 * height)
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }
}

struct ErrorBanner: View {
    var message: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 22))
            Text(message)
                .font(Theme.body(13))
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(Theme.ink)
        .padding(14)
        .retroPanel(fill: Theme.sun, radius: 12, shadow: 3)
        .padding(20)
    }
}

// MARK: - Nu bezig

struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerController

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(player.current?.title ?? "Niets aan het afspelen")
                    .font(Theme.body(15, weight: .bold))
                    .lineLimit(1)
                Text(statusText)
                    .font(Theme.mono(11))
                    .opacity(0.65)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .retroPanel(fill: Theme.paper, radius: 12, shadow: 3)
    }

    private var statusText: String {
        let who = player.current?.author.map { "\($0) · " } ?? ""
        switch player.state {
        case .idle: return "kies hieronder een zender"
        case .loading: return who + "afstemmen…"
        case .playing: return who + (player.mode == .watch ? "live · kijken" : "live · luisteren")
        case .paused: return who + "gepauzeerd"
        case .failed: return who + "storing"
        }
    }
}

// MARK: - Bediening

struct ControlsView: View {
    @EnvironmentObject var player: PlayerController

    var body: some View {
        VStack(spacing: 12) {
        HStack(spacing: 12) {
            Button(action: player.previous) {
                Image(systemName: "backward.fill").frame(width: 40, height: 40)
            }
            .buttonStyle(RetroButtonStyle(fill: Theme.paper))
            .help("Vorige zender")

            Button(action: player.togglePlayPause) {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 20, weight: .black))
                    .frame(width: 54, height: 46)
            }
            .buttonStyle(RetroButtonStyle(fill: Theme.coral))
            .keyboardShortcut(.space, modifiers: [])
            .help("Afspelen / pauzeren (spatiebalk)")

            Button(action: player.next) {
                Image(systemName: "forward.fill").frame(width: 40, height: 40)
            }
            .buttonStyle(RetroButtonStyle(fill: Theme.paper))
            .help("Volgende zender")

            Spacer(minLength: 4)

            ModeSwitch()
        }
        .font(.system(size: 15, weight: .bold))

        HStack(spacing: 10) {
            Image(systemName: "speaker.fill").font(.system(size: 12))
            Slider(value: $player.volume, in: 0...1)
                .tint(Theme.teal)
            Image(systemName: "speaker.wave.3.fill").font(.system(size: 12))
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 4)
        }
    }
}

struct ModeSwitch: View {
    @EnvironmentObject var player: PlayerController

    var body: some View {
        HStack(spacing: 0) {
            segment(.watch, label: "KIJK", icon: "tv")
            Rectangle().fill(Theme.ink).frame(width: 2.5)
            segment(.listen, label: "LUISTER", icon: "headphones")
        }
        .fixedSize()
        .retroPanel(fill: Theme.paper, radius: 12, shadow: 3)
        .help("Wissel tussen kijken en luisteren (⌘L)")
    }

    private func segment(_ mode: ViewMode, label: String, icon: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.3)) { player.mode = mode }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                Text(label).font(Theme.mono(11))
            }
            .padding(.horizontal, 10)
            .frame(height: 40)
            .foregroundStyle(Theme.ink)
            .background(player.mode == mode ? Theme.teal : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
