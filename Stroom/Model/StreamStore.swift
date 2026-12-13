import Foundation

/// Bewaart de lijst met zenders als JSON in ~/Library/Application Support/Stroom.
@MainActor
final class StreamStore: ObservableObject {
    @Published private(set) var streams: [StreamItem] = []

    private let fileURL: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("Stroom", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("zenders.json")
        load()
    }

    func add(_ item: StreamItem) {
        streams.append(item)
        save()
    }

    func update(_ item: StreamItem) {
        guard let index = streams.firstIndex(where: { $0.id == item.id }) else { return }
        streams[index] = item
        save()
    }

    func remove(_ item: StreamItem) {
        streams.removeAll { $0.id == item.id }
        save()
    }

    func move(from source: IndexSet, to destination: Int) {
        streams.move(fromOffsets: source, toOffset: destination)
        save()
    }

    func rename(_ item: StreamItem, to newTitle: String) {
        var copy = item
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        copy.title = trimmed
        update(copy)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        streams = (try? decoder.decode([StreamItem].self, from: data)) ?? []
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(streams) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
