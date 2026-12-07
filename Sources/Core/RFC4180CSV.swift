import Foundation

enum CSVError: Error, LocalizedError {
    case unterminatedQuotedField

    var errorDescription: String? {
        switch self {
        case .unterminatedQuotedField: return "El CSV contiene un campo entrecomillado sin cerrar."
        }
    }
}

enum RFC4180CSV {
    static func parse(_ input: String) throws -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var quoted = false
        var index = input.startIndex

        while index < input.endIndex {
            let character = input[index]
            let next = input.index(after: index)

            if quoted {
                if character == "\"" {
                    if next < input.endIndex, input[next] == "\"" {
                        field.append("\"")
                        index = input.index(after: next)
                        continue
                    }
                    quoted = false
                } else {
                    field.append(character)
                }
            } else {
                switch character {
                case "\"":
                    if field.isEmpty { quoted = true } else { field.append(character) }
                case ",":
                    row.append(field)
                    field = ""
                case "\n":
                    row.append(field.trimmingCharacters(in: CharacterSet(charactersIn: "\r")))
                    rows.append(row)
                    row = []
                    field = ""
                default:
                    field.append(character)
                }
            }
            index = next
        }

        guard !quoted else { throw CSVError.unterminatedQuotedField }
        if !field.isEmpty || !row.isEmpty {
            row.append(field.trimmingCharacters(in: CharacterSet(charactersIn: "\r")))
            rows.append(row)
        }
        return rows
    }
}
