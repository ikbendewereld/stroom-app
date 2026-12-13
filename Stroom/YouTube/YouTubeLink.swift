import Foundation

/// Wat voor soort YouTube-link de gebruiker heeft ingeplakt.
enum YouTubeLink: Equatable {
    case video(id: String)
    /// Een kanaal; `liveURL` wijst naar de /live-pagina van dat kanaal.
    case channel(liveURL: URL)

    static func parse(_ raw: String) -> YouTubeLink? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return nil }

        // Alleen een video-ID ingeplakt?
        if isVideoID(text) { return .video(id: text) }
        // Alleen een @handle ingeplakt?
        if text.hasPrefix("@"), !text.contains("/") {
            return URL(string: "https://www.youtube.com/\(text)/live").map { .channel(liveURL: $0) }
        }
        if !text.lowercased().hasPrefix("http") { text = "https://" + text }
        guard let url = URL(string: text), let host = url.host?.lowercased() else { return nil }

        let parts = url.path.split(separator: "/").map(String.init)

        if host.hasSuffix("youtu.be") {
            if let first = parts.first, isVideoID(first) { return .video(id: first) }
            return nil
        }
        guard host.hasSuffix("youtube.com") || host.hasSuffix("youtube-nocookie.com") else { return nil }

        // youtube.com/watch?v=ID
        if parts.first == "watch",
           let v = URLComponents(url: url, resolvingAgainstBaseURL: false)?
               .queryItems?.first(where: { $0.name == "v" })?.value,
           isVideoID(v) {
            return .video(id: v)
        }
        // youtube.com/live/ID, /embed/ID, /shorts/ID, /v/ID
        if parts.count >= 2, ["live", "embed", "shorts", "v"].contains(parts[0]), isVideoID(parts[1]) {
            return .video(id: parts[1])
        }
        // Kanaal: /@naam, /channel/UC..., /c/naam, /user/naam (eventueel met /live, /streams, ...)
        if let first = parts.first {
            var channelPath: String?
            if first.hasPrefix("@") {
                channelPath = first
            } else if ["channel", "c", "user"].contains(first), parts.count >= 2 {
                channelPath = "\(first)/\(parts[1])"
            }
            if let channelPath, let live = URL(string: "https://www.youtube.com/\(channelPath)/live") {
                return .channel(liveURL: live)
            }
        }
        return nil
    }

    static func isVideoID(_ s: String) -> Bool {
        s.count == 11 && s.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" } && s.allSatisfy(\.isASCII)
    }
}
