import Foundation

/// Een opgeslagen YouTube-stream ("zender").
struct StreamItem: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    /// Naam die in de lijst staat (aanpasbaar).
    var title: String
    /// Kanaal/maker, als bekend.
    var author: String?
    /// De link zoals de gebruiker hem heeft ingeplakt.
    var sourceURL: String
    /// Vaste video-ID (bij een directe video-link).
    var videoID: String?
    /// Bij een kanaal-link zoeken we steeds opnieuw de actuele livestream op.
    var isChannel: Bool
    var addedAt: Date = Date()

    var thumbnailURL: URL? {
        guard let videoID else { return nil }
        return URL(string: "https://i.ytimg.com/vi/\(videoID)/hqdefault.jpg")
    }
}
