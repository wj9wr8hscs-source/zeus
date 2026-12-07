import Foundation

enum CaptureTechnology: String, Codable, CaseIterable {
    case wifi = "Wi-Fi"
    case bluetooth = "Bluetooth"
    case unknown = "Desconocido"
}

enum DeviceRole: String, Codable, CaseIterable {
    case accessPoint = "Punto de acceso"
    case station = "Cliente/estación"
    case blePeripheral = "Periférico BLE"
    case unknown = "Sin clasificar"
}

struct WardriveCapture: Codable, Identifiable, Hashable {
    var id: UUID
    var technology: CaptureTechnology
    var role: DeviceRole
    var identifier: String
    var displayName: String
    var latitude: Double?
    var longitude: Double?
    var detectedAt: Date
    var source: String

    init(id: UUID = UUID(), technology: CaptureTechnology, role: DeviceRole = .unknown,
         identifier: String, displayName: String, latitude: Double? = nil,
         longitude: Double? = nil, detectedAt: Date = .now, source: String = "Importación") {
        self.id = id
        self.technology = technology
        self.role = role
        self.identifier = identifier
        self.displayName = displayName
        self.latitude = latitude
        self.longitude = longitude
        self.detectedAt = detectedAt
        self.source = source
    }

    var hasValidCoordinate: Bool {
        guard let latitude, let longitude else { return false }
        return (-90...90).contains(latitude) && (-180...180).contains(longitude)
    }
}

struct MarauderRoutePoint: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var latitude: Double
    var longitude: Double
    var recordedAt: Date

    var hasValidCoordinate: Bool {
        (-90...90).contains(latitude) && (-180...180).contains(longitude)
    }
}

struct WardriveSession: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    var importedAt: Date = .now
    var sourceFile: String
    var captures: [WardriveCapture]
    var route: [MarauderRoutePoint]
}

struct SavedTarget: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var label: String
    var identifier: String
    var technology: CaptureTechnology
    var addedAt: Date = .now
}

struct WardriveSnapshot: Codable {
    var sessions: [WardriveSession]
    var targets: [SavedTarget]

    static let empty = WardriveSnapshot(sessions: [], targets: [])
    var captures: [WardriveCapture] { sessions.flatMap(\.captures) }
}

actor LocalWardriveStore {
    static let defaultStore = LocalWardriveStore(
        fileURL: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MarauderWardrive", isDirectory: true)
            .appendingPathComponent("wardrive-store.json")
    )

    private let fileURL: URL
    private var state: WardriveSnapshot

    init(fileURL: URL) {
        self.fileURL = fileURL
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder.wardrive.decode(WardriveSnapshot.self, from: data) {
            self.state = decoded
        } else {
            self.state = .empty
        }
    }

    func snapshot() -> WardriveSnapshot { state }

    func addTarget(_ target: SavedTarget) throws {
        guard !state.targets.contains(where: {
            $0.identifier.caseInsensitiveCompare(target.identifier) == .orderedSame
        }) else { return }
        state.targets.append(target)
        try persist()
    }

    func removeTarget(id: UUID) throws {
        state.targets.removeAll { $0.id == id }
        try persist()
    }

    func importSession(_ session: WardriveSession) throws {
        state.sessions.append(session)
        try persist()
    }

    private func persist() throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder.wardrive.encode(state)
        try data.write(to: fileURL, options: .atomic)
    }
}

private extension JSONEncoder {
    static var wardrive: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var wardrive: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
