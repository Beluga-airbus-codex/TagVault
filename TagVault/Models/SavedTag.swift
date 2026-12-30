import CoreNFC
import Foundation

struct SavedTag: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    let uid: String?
    let chipName: String
    let technology: String
    let capacity: Int?
    let records: [NDEFRecordItem]
    let createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        uid: String?,
        chipName: String,
        technology: String,
        capacity: Int?,
        records: [NDEFRecordItem],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.uid = uid
        self.chipName = chipName
        self.technology = technology
        self.capacity = capacity
        self.records = records
        self.createdAt = createdAt
    }

    init(name: String, snapshot: NFCTagSnapshot) {
        self.id = UUID()
        self.name = name
        self.uid = snapshot.uid
        self.chipName = snapshot.chipName
        self.technology = snapshot.technology
        self.capacity = snapshot.capacity
        self.records = snapshot.records
        self.createdAt = Date()
    }

    var hasNDEFData: Bool {
        !records.isEmpty
    }

    var ndefPreview: String {
        guard let first = records.first else {
            return "Нет NDEF-данных"
        }
        if records.count == 1 {
            return first.displayValue
        }
        return "\(first.displayValue) (+\(records.count - 1))"
    }

    func makeNDEFMessage() -> NFCNDEFMessage? {
        guard !records.isEmpty else { return nil }
        return NFCNDEFMessage(records: records.map { $0.makeNFCNDEFPayload() })
    }
}
