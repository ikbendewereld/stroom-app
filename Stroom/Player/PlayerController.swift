import Foundation
import WebKit
import MediaPlayer
import SwiftUI

enum ViewMode: String, Codable {
    case watch   // kijken
    case listen  // luisteren
}

enum PlaybackState: Equatable {
    case idle
    case loading
    case playing
    case paused
    case failed(String)
}

/// Bestuurt één onzichtbare YouTube-speler. Die blijft ook spelen als het venster dicht is.
@MainActor
final class PlayerController: NSObject, ObservableObject {
    @Published private(set) var current: StreamItem?
    @Published private(set) var state: PlaybackState = .idle
    @Published var mode: ViewMode {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: "mode") }
    }
    @Published var volume: Double {
        didSet {
            UserDefaults.standard.set(volume, forKey: "volume")
            run("setVolume(\(Int(volume * 100)))")
        }
    }

    let webView: WKWebView
    weak var store: StreamStore?

    /// Bij YouTube moet een app zich identificeren; we gebruiken de bundle-ID.
    private static let origin = "https://nl.ikbendewereld.stroom"

    override init() {
        let config = WKWebViewConfiguration()
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()
        let controller = WKUserContentController()
        config.userContentController = controller
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 640, height: 360), configuration: config)
        webView.setValue(false, forKey: "drawsBackground")
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"

        mode = ViewMode(rawValue: UserDefaults.standard.string(forKey: "mode") ?? "") ?? .watch
        let savedVolume = UserDefaults.standard.object(forKey: "volume") as? Double
        volume = savedVolume ?? 0.8
        super.init()
        controller.add(WeakMessageHandler(self), name: "stroom")
        setupRemoteCommands()
    }

    var isPlaying: Bool { state == .playing }

    // MARK: - Bediening

    func play(_ item: StreamItem) {
        current = item
        state = .loading
        updateNowPlaying()
        Task { await load(item) }
    }

    func togglePlayPause() {
        switch state {
        case .playing: pause()
        case .paused: resume()
        case .idle, .failed:
            if let current { play(current) }
        case .loading: break
        }
    }

    func pause() {
        run("pause()")
        state = .paused
        updateNowPlaying()
    }

    func resume() {
        // Bij een livestream springen we terug naar 'live'.
        run("resumeLive()")
        state = .playing
        updateNowPlaying()
    }

    func stop() {
        webView.loadHTMLString("<html><body style='background:#000'></body></html>", baseURL: nil)
        current = nil
        state = .idle
        updateNowPlaying()
    }

    func next() { step(by: 1) }
    func previous() { step(by: -1) }

    private func step(by offset: Int) {
        guard let streams = store?.streams, !streams.isEmpty else { return }
        let index = current.flatMap { c in streams.firstIndex(where: { $0.id == c.id }) } ?? -1
        let nextIndex = ((index + offset) % streams.count + streams.count) % streams.count
        play(streams[nextIndex])
    }

    func toggleMode() {
        mode = (mode == .watch) ? .listen : .watch
    }

    // MARK: - Laden

    private func load(_ item: StreamItem) async {
        var videoID = item.videoID
        if item.isChannel, let url = URL(string: item.sourceURL) {
            do {
                let liveID = try await YouTubeService.currentLiveVideoID(channelLiveURL: url)
                videoID = liveID
                if liveID != item.videoID, var updated = store?.streams.first(where: { $0.id == item.id }) {
                    updated.videoID = liveID
                    store?.update(updated)
                    if current?.id == item.id { current = updated }
                }
            } catch {
                // Val terug op de laatst bekende livestream, als die er is.
                if videoID == nil {
                    state = .failed((error as? LocalizedError)?.errorDescription ?? "Kon de stream niet vinden.")
                    return
                }
            }
        }
        guard current?.id == item.id else { return }
        guard let videoID else {
            state = .failed("Kon de stream niet vinden.")
            return
        }
        webView.loadHTMLString(Self.playerHTML(videoID: videoID, volume: Int(volume * 100)),
                               baseURL: URL(string: Self.origin))
    }

    private func run(_ js: String) {
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    fileprivate func handle(message body: Any) {
        guard let dict = body as? [String: Any], let type = dict["type"] as? String else { return }
        switch type {
        case "state":
            let value = dict["value"] as? Int ?? -1
            // YouTube: 1 = speelt, 2 = pauze, 3 = buffert, 0 = afgelopen
            switch value {
            case 1: state = .playing
            case 2: state = .paused
            case 3: if state != .playing { state = .loading }
            case 0: state = .failed("De stream is afgelopen.")
            default: break
            }
            updateNowPlaying()
        case "error":
            let code = dict["value"] as? Int ?? 0
            state = .failed(Self.describe(errorCode: code))
            updateNowPlaying()
        case "autoplayBlocked":
            state = .paused
        default:
            break
        }
    }

    private static func describe(errorCode: Int) -> String {
        switch errorCode {
        case 2: return "Ongeldige video."
        case 5: return "Deze video kan hier niet afgespeeld worden."
        case 100: return "Deze stream bestaat niet (meer) of is privé."
        case 101, 150: return "De maker staat afspelen buiten YouTube niet toe."
        case 152, 153: return "YouTube weigert de speler (code \(errorCode))."
        default: return "Er ging iets mis (code \(errorCode))."
        }
    }

    // MARK: - Mediatoetsen en 'Wordt nu afgespeeld'

    private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.resume() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.next() }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previous() }
            return .success
        }
    }

    private func updateNowPlaying() {
        let info = MPNowPlayingInfoCenter.default()
        guard let current else {
            info.nowPlayingInfo = nil
            info.playbackState = .stopped
            return
        }
        info.nowPlayingInfo = [
            MPMediaItemPropertyTitle: current.title,
            MPMediaItemPropertyArtist: current.author ?? "Stroom",
            MPNowPlayingInfoPropertyIsLiveStream: true,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        info.playbackState = isPlaying ? .playing : .paused
    }

    // MARK: - HTML

    private static func playerHTML(videoID: String, volume: Int) -> String {
        """
        <!DOCTYPE html>
        <html><head>
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="referrer" content="strict-origin-when-cross-origin">
        <style>
          html, body { margin:0; padding:0; width:100%; height:100%; background:#000; overflow:hidden; }
          #player { position:absolute; inset:0; width:100%; height:100%; }
        </style>
        </head><body>
        <div id="player"></div>
        <script>
          function send(type, value) {
            try { window.webkit.messageHandlers.stroom.postMessage({type: type, value: value}); } catch (e) {}
          }
          var player = null;
          function onYouTubeIframeAPIReady() {
            player = new YT.Player('player', {
              width: '100%', height: '100%',
              videoId: '\(videoID)',
              playerVars: { autoplay: 1, controls: 0, rel: 0, playsinline: 1, disablekb: 1,
                            iv_load_policy: 3, fs: 0, origin: '\(origin)' },
              events: {
                onReady: function (e) { e.target.setVolume(\(volume)); e.target.unMute(); e.target.playVideo(); send('ready', 0); },
                onStateChange: function (e) { send('state', e.data); },
                onError: function (e) { send('error', e.data); },
                onAutoplayBlocked: function () { send('autoplayBlocked', 0); }
              }
            });
          }
          function pause() { if (player) player.pauseVideo(); }
          function resumeLive() {
            if (!player) return;
            try {
              var d = player.getDuration();
              if (d && isFinite(d) && d > 0) player.seekTo(d, true);
            } catch (e) {}
            player.playVideo();
          }
          function setVolume(v) { if (player) { player.setVolume(v); if (v > 0) player.unMute(); } }
        </script>
        <script src="https://www.youtube.com/iframe_api"></script>
        </body></html>
        """
    }
}

/// Voorkomt een geheugenlek tussen WebKit en de controller.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: PlayerController?
    init(_ target: PlayerController) { self.target = target }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        let body = message.body
        Task { @MainActor [weak target] in target?.handle(message: body) }
    }
}
