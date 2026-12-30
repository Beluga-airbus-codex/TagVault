import Foundation
import Observation

@Observable
@MainActor
final class TagStore {
    private(set) var tags: [SavedTag] = []

    private let fileURL: URL?
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(storageURL: URL? = nil, preload: [SavedTag]? = nil) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder

        if let preload {
            self.fileURL = nil
            self.tags = preload
        } else {
            self.fileURL = storageURL ?? Self.defaultStorageURL()
            load()
        }
    }

    func add(_ tag: SavedTag) {
        tags.insert(tag, at: 0)
        persist()
    }

    func rename(id: UUID, to rawName: String) {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = tags.firstIndex(where: { $0.id == id }) else {
            return
        }
        tags[index].name = trimmed
        persist()
    }

    func delete(id: UUID) {
        tags.removeAll { $0.id == id }
        persist()
    }

    func delete(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            guard tags.indices.contains(index) else { continue }
            tags.remove(at: index)
        }
        persist()
    }

    private func load() {
        guard let fileURL, FileManager.default.fileExists(atPath: fileURL.path) else {
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            tags = try decoder.decode([SavedTag].self, from: data)
        } catch {
            tags = []
        }
    }

    private func persist() {
        guard let fileURL else { return }
        do {
            let directory = fileURL.deletingLastPathComponent()
            if !FileManager.default.fileExists(atPath: directory.path) {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            }
            let data = try encoder.encode(tags)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            return
        }
    }

    private static func defaultStorageURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base
            .appendingPathComponent("TagVault", isDirectory: true)
            .appendingPathComponent("saved_tags.json")
    }
}
