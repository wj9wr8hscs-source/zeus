import Foundation
import FoundationXML

enum CaptureImportError: Error, LocalizedError {
    case emptyFile
    case missingWiGLEColumns
    case malformedJSON
    case malformedGPX

    var errorDescription: String? {
        switch self {
        case .emptyFile: return "El archivo no contiene datos."
        case .missingWiGLEColumns: return "No se encuentran las columnas necesarias del CSV WiGLE."
        case .malformedJSON: return "El JSON no tiene un formato de capturas compatible."
        case .malformedGPX: return "No se ha podido interpretar el archivo GPX."
        }
    }
}

struct ImportedFileData {
    var captures: [WardriveCapture] = []
    var route: [MarauderRoutePoint] = []
}

enum WiGLEImporter {
    static func parse(data: Data) throws -> ImportedFileData {
        guard let text = String(data: data, encoding: .utf8), !text.isEmpty else {
            throw CaptureImportError.emptyFile
        }
        let rows = try RFC4180CSV.parse(text)
        guard let header = rows.first else { throw CaptureImportError.emptyFile }

        let columns = Dictionary(uniqueKeysWithValues: header.enumerated().map {
            (normalize($0.element), $0.offset)
        })
        guard let macIndex = firstColumn(["mac", "bssid", "address"], in: columns),
              let nameIndex = firstColumn(["ssid", "name"], in: columns) else {
            throw CaptureImportError.missingWiGLEColumns
        }

        let latIndex = firstColumn(["currentlatitude", "latitude", "lat"], in: columns)
        let lonIndex = firstColumn(["currentlongitude", "longitude", "lon", "lng"], in: columns)
        let typeIndex = firstColumn(["type", "networktype"], in: columns)
        let dateIndex = firstColumn(["firstseen", "lastseen", "timestamp"], in: columns)

        var result = ImportedFileData()
        for row in rows.dropFirst() where !row.isEmpty {
            guard let identifier = value(row, macIndex), !identifier.isEmpty else { continue }
            let name = value(row, nameIndex).flatMap { $0.isEmpty ? nil : $0 } ?? "(SSID oculto)"
            let rawType = typeIndex.flatMap { value(row, $0) }?.lowercased() ?? ""
            let role: DeviceRole
            if rawType.contains("infrastructure") || rawType == "ap" || rawType.contains("access point") {
                role = .accessPoint
            } else if rawType.contains("adhoc") || rawType.contains("station") || rawType.contains("client") {
                role = .station
            } else {
                role = .unknown
            }

            let latitude = latIndex.flatMap { value(row, $0) }.flatMap(Double.init)
            let longitude = lonIndex.flatMap { value(row, $0) }.flatMap(Double.init)
            let date = dateIndex.flatMap { value(row, $0) }.flatMap(parseDate) ?? .now

            result.captures.append(WardriveCapture(
                technology: .wifi,
                role: role,
                identifier: identifier,
                displayName: name,
                latitude: latitude,
                longitude: longitude,
                detectedAt: date,
                source: "WiGLE CSV"
            ))
        }
        return result
    }

    private static func normalize(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .filter { $0.isLetter || $0.isNumber }
    }

    private static func firstColumn(_ names: [String], in columns: [String: Int]) -> Int? {
        for name in names {
            if let index = columns[normalize(name)] { return index }
        }
        return nil
    }

    private static func value(_ row: [String], _ index: Int) -> String? {
        guard row.indices.contains(index) else { return nil }
        return row[index].trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func parseDate(_ value: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: value) { return date }
        let formats = ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss"]
        for format in formats {
            let dateFormatter = DateFormatter()
            dateFormatter.locale = Locale(identifier: "en_US_POSIX")
            dateFormatter.timeZone = TimeZone(secondsFromGMT: 0)
            dateFormatter.dateFormat = format
            if let date = dateFormatter.date(from: value) { return date }
        }
        return nil
    }
}

enum WardriveJSONImporter {
    private struct CaptureDocument: Decodable {
        var captures: [WardriveCapture]?
        var sessions: [WardriveSession]?
        var route: [MarauderRoutePoint]?
    }

    static func parse(data: Data) throws -> ImportedFileData {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        if let document = try? decoder.decode(CaptureDocument.self, from: data) {
            return ImportedFileData(
                captures: document.captures ?? document.sessions?.flatMap(\.captures) ?? [],
                route: document.route ?? document.sessions?.flatMap(\.route) ?? []
            )
        }
        if let captures = try? decoder.decode([WardriveCapture].self, from: data) {
            return ImportedFileData(captures: captures)
        }
        throw CaptureImportError.malformedJSON
    }
}

enum GPXImporter {
    static func parse(data: Data) throws -> ImportedFileData {
        let delegate = GPXParserDelegate()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse(), !delegate.route.isEmpty || !delegate.waypoints.isEmpty else {
            throw CaptureImportError.malformedGPX
        }
        // GPX track/route points represent the Marauder's path.
        // Waypoints are kept as observations at their recorded coordinates, not as router locations.
        return ImportedFileData(captures: delegate.waypoints, route: delegate.route)
    }
}

private final class GPXParserDelegate: NSObject, XMLParserDelegate {
    var route: [MarauderRoutePoint] = []
    var waypoints: [WardriveCapture] = []
    private var currentElement = ""
    private var currentName = ""
    private var currentTime: Date?
    private var currentLatitude: Double?
    private var currentLongitude: Double?
    private var pointKind: String?

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName.lowercased()
        if currentElement == "trkpt" || currentElement == "rtept" || currentElement == "wpt" {
            pointKind = currentElement
            currentLatitude = attributeDict["lat"].flatMap(Double.init)
            currentLongitude = attributeDict["lon"].flatMap(Double.init)
            currentName = ""
            currentTime = nil
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        switch currentElement {
        case "name": currentName += string
        case "time":
            let formatter = ISO8601DateFormatter()
            currentTime = formatter.date(from: string.trimmingCharacters(in: .whitespacesAndNewlines))
        default: break
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        let element = elementName.lowercased()
        guard element == "trkpt" || element == "rtept" || element == "wpt",
              let kind = pointKind,
              let latitude = currentLatitude,
              let longitude = currentLongitude,
              (-90...90).contains(latitude), (-180...180).contains(longitude) else { return }

        let timestamp = currentTime ?? .now
        if kind == "wpt" {
            let title = currentName.trimmingCharacters(in: .whitespacesAndNewlines)
            waypoints.append(WardriveCapture(
                technology: .unknown,
                role: .unknown,
                identifier: title.isEmpty ? "GPX waypoint" : title,
                displayName: title.isEmpty ? "Waypoint GPX" : title,
                latitude: latitude,
                longitude: longitude,
                detectedAt: timestamp,
                source: "GPX waypoint"
            ))
        } else {
            route.append(MarauderRoutePoint(latitude: latitude, longitude: longitude, recordedAt: timestamp))
        }
        pointKind = nil
        currentElement = ""
    }
}
