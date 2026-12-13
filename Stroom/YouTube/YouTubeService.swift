import Foundation

enum YouTubeError: LocalizedError {
    case invalidLink
    case notLive
    case network

    var errorDescription: String? {
        switch self {
        case .invalidLink: return "Dit lijkt geen YouTube-link te zijn."
        case .notLive: return "Dit kanaal is nu niet live."
        case .network: return "YouTube is niet bereikbaar. Check je internetverbinding."
        }
    }
}

struct VideoInfo {
    var title: String
    var author: String?
}

/// Haalt informatie op bij YouTube zonder API-sleutel.
enum YouTubeService {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        // Zonder deze cookie stuurt YouTube Europese gebruikers naar een toestemmingspagina.
        config.httpAdditionalHeaders = [
            "Cookie": "SOCS=CAI; CONSENT=YES+cb",
            "Accept-Language": "nl-NL,nl;q=0.9,en;q=0.8",
            "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
        ]
        return URLSession(configuration: config)
    }()

    /// Titel en maker van een video via oEmbed.
    static func info(videoID: String) async -> VideoInfo? {
        var comps = URLComponents(string: "https://www.youtube.com/oembed")!
        comps.queryItems = [
            URLQueryItem(name: "url", value: "https://www.youtube.com/watch?v=\(videoID)"),
            URLQueryItem(name: "format", value: "json")
        ]
        guard let url = comps.url,
              let (data, _) = try? await session.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let title = json["title"] as? String else { return nil }
        return VideoInfo(title: title, author: json["author_name"] as? String)
    }

    /// Zoekt de video-ID van de livestream die nu op een kanaal draait.
    static func currentLiveVideoID(channelLiveURL: URL) async throws -> String {
        let data: Data
        do {
            (data, _) = try await session.data(from: channelLiveURL)
        } catch {
            throw YouTubeError.network
        }
        guard let html = String(data: data, encoding: .utf8) else { throw YouTubeError.notLive }

        // Als het kanaal live is, wijst de canonical-link naar de video.
        if let id = firstMatch(in: html, pattern: #"<link rel="canonical" href="https://www\.youtube\.com/watch\?v=([A-Za-z0-9_-]{11})""#) {
            return id
        }
        throw YouTubeError.notLive
    }

    /// Kanaalnaam van een /live-pagina (ook als het kanaal niet live is).
    static func channelName(channelLiveURL: URL) async -> String? {
        guard let (data, _) = try? await session.data(from: channelLiveURL),
              let html = String(data: data, encoding: .utf8) else { return nil }
        return firstMatch(in: html, pattern: #"<meta property="og:title" content="([^"]+)""#)
            .map(decodeEntities)
    }

    private static func firstMatch(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    private static func decodeEntities(_ s: String) -> String {
        s.replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
    }

    /// Maakt van een ingeplakte link een nieuwe zender.
    static func makeStream(from raw: String) async throws -> StreamItem {
        guard let link = YouTubeLink.parse(raw) else { throw YouTubeError.invalidLink }
        switch link {
        case .video(let id):
            let info = await info(videoID: id)
            return StreamItem(title: info?.title ?? "YouTube-stream",
                              author: info?.author,
                              sourceURL: raw.trimmingCharacters(in: .whitespacesAndNewlines),
                              videoID: id,
                              isChannel: false)
        case .channel(let liveURL):
            let name = await channelName(channelLiveURL: liveURL)
            let liveID = try? await currentLiveVideoID(channelLiveURL: liveURL)
            var title = name ?? liveURL.pathComponents.dropLast().last ?? "Kanaal"
            if let liveID, let info = await info(videoID: liveID) {
                title = info.title
            }
            return StreamItem(title: title,
                              author: name,
                              sourceURL: liveURL.absoluteString,
                              videoID: liveID,
                              isChannel: true)
        }
    }
}
