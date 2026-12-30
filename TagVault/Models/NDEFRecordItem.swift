import CoreNFC
import Foundation

enum NDEFRecordKind: String, Codable, Hashable {
    case text
    case uri
    case media
    case external
    case empty
    case unknown

    var title: String {
        switch self {
        case .text: return "Текст"
        case .uri: return "Ссылка"
        case .media: return "Медиа"
        case .external: return "Внешний тип"
        case .empty: return "Пустая запись"
        case .unknown: return "Данные"
        }
    }

    var systemImage: String {
        switch self {
        case .text: return "doc.text"
        case .uri: return "link"
        case .media: return "doc.richtext"
        case .external: return "puzzlepiece.extension"
        case .empty: return "circle.dashed"
        case .unknown: return "shippingbox"
        }
    }
}

struct NDEFRecordItem: Identifiable, Codable, Hashable {
    let id: UUID
    let typeNameFormatRawValue: UInt8
    let type: Data
    let identifier: Data
    let payload: Data
    let kind: NDEFRecordKind
    let displayValue: String
    let languageCode: String?

    init(
        id: UUID = UUID(),
        typeNameFormatRawValue: UInt8,
        type: Data,
        identifier: Data,
        payload: Data,
        kind: NDEFRecordKind,
        displayValue: String,
        languageCode: String? = nil
    ) {
        self.id = id
        self.typeNameFormatRawValue = typeNameFormatRawValue
        self.type = type
        self.identifier = identifier
        self.payload = payload
        self.kind = kind
        self.displayValue = displayValue
        self.languageCode = languageCode
    }

    init(payload record: NFCNDEFPayload) {
        self.id = UUID()
        self.typeNameFormatRawValue = record.typeNameFormat.rawValue
        self.type = record.type
        self.identifier = record.identifier
        self.payload = record.payload

        switch record.typeNameFormat {
        case .empty:
            self.kind = .empty
            self.displayValue = "Пустая запись"
            self.languageCode = nil

        case .nfcWellKnown:
            if let url = record.wellKnownTypeURIPayload() {
                self.kind = .uri
                self.displayValue = url.absoluteString
                self.languageCode = nil
            } else {
                let (text, locale) = record.wellKnownTypeTextPayload()
                if let text {
                    self.kind = .text
                    self.displayValue = text
                    self.languageCode = locale?.identifier
                } else {
                    self.kind = .unknown
                    self.displayValue = Self.fallbackDisplay(for: record.payload)
                    self.languageCode = nil
                }
            }

        case .absoluteURI:
            self.kind = .uri
            self.displayValue = String(data: record.payload, encoding: .utf8)
                ?? String(data: record.type, encoding: .utf8)
                ?? Self.fallbackDisplay(for: record.payload)
            self.languageCode = nil

        case .media:
            self.kind = .media
            let mime = String(data: record.type, encoding: .utf8) ?? "application/octet-stream"
            let body = Self.fallbackDisplay(for: record.payload)
            self.displayValue = body.isEmpty ? mime : "\(mime): \(body)"
            self.languageCode = nil

        case .nfcExternal:
            self.kind = .external
            let extType = String(data: record.type, encoding: .utf8) ?? "external"
            let body = Self.fallbackDisplay(for: record.payload)
            self.displayValue = body.isEmpty ? extType : "\(extType): \(body)"
            self.languageCode = nil

        case .unknown, .unchanged:
            self.kind = .unknown
            self.displayValue = Self.fallbackDisplay(for: record.payload)
            self.languageCode = nil

        @unknown default:
            self.kind = .unknown
            self.displayValue = Self.fallbackDisplay(for: record.payload)
            self.languageCode = nil
        }
    }

    var byteCount: Int {
        payload.count + type.count + identifier.count
    }

    var urlValue: URL? {
        guard kind == .uri else { return nil }
        return URL(string: displayValue)
    }

    func makeNFCNDEFPayload() -> NFCNDEFPayload {
        let format = NFCTypeNameFormat(rawValue: typeNameFormatRawValue) ?? .unknown
        return NFCNDEFPayload(
            format: format,
            type: type,
            identifier: identifier,
            payload: payload
        )
    }

    private static func fallbackDisplay(for data: Data) -> String {
        guard !data.isEmpty else { return "" }
        if let utf8 = String(data: data, encoding: .utf8),
           utf8.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) || $0 == "\n" || $0 == "\t" }) {
            return utf8
        }
        return data.hexColonString
    }
}

extension Data {
    var hexColonString: String {
        map { String(format: "%02X", $0) }.joined(separator: ":")
    }
}
