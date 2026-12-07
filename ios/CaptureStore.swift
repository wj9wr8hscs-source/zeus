import Foundation

struct Observation: Identifiable, Codable {
    var id = UUID()
    var mac: String
    var ssid: String
    var latitude: Double?
    var longitude: Double?
    var deviceType: String
    var firstSeen: String
    var lastSeen: String
    var source: String
}

struct ManualTarget: Identifiable, Codable {
    var id = UUID()
    var value: String
    var note: String
    var createdAt = Date()
}

@MainActor
final class CaptureStore: ObservableObject {
    @Published private(set) var observations: [Observation] = []
    @Published private(set) var targets: [ManualTarget] = []
    private let fileURL: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        fileURL = base.appendingPathComponent("wardrive-data.json")
        load()
    }

    func addTarget(_ value: String, note: String = "") {
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        if let index = targets.firstIndex(where: { $0.value.caseInsensitiveCompare(clean) == .orderedSame }) {
            targets[index].note = note
        } else {
            targets.insert(ManualTarget(value: clean, note: note), at: 0)
        }
        save()
    }

    func importJSON(_ data: Data, source: String) throws {
        let decoded = try JSONDecoder().decode([Observation].self, from: data)
        observations.append(contentsOf: decoded.map {
            Observation(mac: $0.mac, ssid: $0.ssid, latitude: $0.latitude,
                         longitude: $0.longitude, deviceType: $0.deviceType,
                         firstSeen: $0.firstSeen, lastSeen: $0.lastSeen, source: source)
        })
        save()
    }

    func exportJSON() throws -> Data {
        try JSONEncoder.pretty.encode(observations)
    }

    func filtered(_ query: String) -> [Observation] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return observations }
        return observations.filter {
            $0.mac.localizedCaseInsensitiveContains(q) ||
            $0.ssid.localizedCaseInsensitiveContains(q) ||
            $0.deviceType.localizedCaseInsensitiveContains(q)
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let saved = try? JSONDecoder().decode(SavedData.self, from: data) else { return }
        observations = saved.observations
        targets = saved.targets
    }

    private func save() {
        let payload = SavedData(observations: observations, targets: targets)
        guard let data = try? JSONEncoder.pretty.encode(payload) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private struct SavedData: Codable {
        var observations: [Observation]
        var targets: [ManualTarget]
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
