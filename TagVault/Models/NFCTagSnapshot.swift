import CoreNFC
import Foundation

enum TagWriteAccess: String, Codable, Hashable {
    case readWrite
    case readOnly
    case notSupported
    case unknown

    var title: String {
        switch self {
        case .readWrite: return "Перезаписываемая"
        case .readOnly: return "Только чтение"
        case .notSupported: return "Без NDEF"
        case .unknown: return "Неизвестно"
        }
    }

    init(ndefStatus: NFCNDEFStatus) {
        switch ndefStatus {
        case .readWrite: self = .readWrite
        case .readOnly: self = .readOnly
        case .notSupported: self = .notSupported
        @unknown default: self = .unknown
        }
    }
}

struct NFCTagSnapshot: Identifiable, Hashable {
    let id: UUID
    let uid: String?
    let chipName: String
    let technology: String
    let access: TagWriteAccess
    let capacity: Int?
    let records: [NDEFRecordItem]
    let scannedAt: Date

    init(
        id: UUID = UUID(),
        uid: String?,
        chipName: String,
        technology: String,
        access: TagWriteAccess,
        capacity: Int?,
        records: [NDEFRecordItem],
        scannedAt: Date = Date()
    ) {
        self.id = id
        self.uid = uid
        self.chipName = chipName
        self.technology = technology
        self.access = access
        self.capacity = capacity
        self.records = records
        self.scannedAt = scannedAt
    }

    var hasNDEFData: Bool {
        !records.isEmpty
    }

    var ndefMessageLength: Int {
        guard !records.isEmpty else { return 0 }
        let message = NFCNDEFMessage(records: records.map { $0.makeNFCNDEFPayload() })
        return message.length
    }

    var ndefPreview: String {
        guard let first = records.first else {
            return "Нет NDEF-записей"
        }
        if records.count == 1 {
            return first.displayValue
        }
        return "\(first.displayValue) (+\(records.count - 1))"
    }
}
