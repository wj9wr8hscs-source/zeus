import Foundation
import Combine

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

    private enum CodingKeys: String, CodingKey {
        case mac, ssid, latitude, longitude, source
        case deviceType = "device_type"
        case firstSeen = "first_seen"
        case lastSeen = "last_seen"
        case legacyId = "id"
    }

    init(mac: String, ssid: String, latitude: Double?, longitude: Double?,
         deviceType: String, firstSeen: String, lastSeen: String, source: String) {
        self.mac = mac; self.ssid = ssid; self.latitude = latitude; self.longitude = longitude
        self.deviceType = deviceType; self.firstSeen = firstSeen; self.lastSeen = lastSeen; self.source = source
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        _ = try? c.decode(Int.self, forKey: .legacyId)
        id = UUID()
        mac = try c.decodeIfPresent(String.self, forKey: .mac) ?? ""
        ssid = try c.decodeIfPresent(String.self, forKey: .ssid) ?? ""
        latitude = try c.decodeIfPresent(Double.self, forKey: .latitude)
        longitude = try c.decodeIfPresent(Double.self, forKey: .longitude)
        deviceType = try c.decodeIfPresent(String.self, forKey: .deviceType) ?? "unknown"
        firstSeen = try c.decodeIfPresent(String.self, forKey: .firstSeen) ?? ""
        lastSeen = try c.decodeIfPresent(String.self, forKey: .lastSeen) ?? ""
        source = try c.decodeIfPresent(String.self, forKey: .source) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(mac, forKey: .mac); try c.encode(ssid, forKey: .ssid)
        try c.encodeIfPresent(latitude, forKey: .latitude); try c.encodeIfPresent(longitude, forKey: .longitude)
        try c.encode(deviceType, forKey: .deviceType); try c.encode(firstSeen, forKey: .firstSeen)
        try c.encode(lastSeen, forKey: .lastSeen); try c.encode(source, forKey: .source)
    }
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
        observations.append(contentsOf: decoded)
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
