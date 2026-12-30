import CoreNFC
import Foundation
import Observation
import UIKit

enum NFCScanMode: String, CaseIterable, Identifiable {
    case iso14443
    case iso15693
    case ndef

    var id: String { rawValue }

    var title: String {
        switch self {
        case .iso14443: return "ISO 14443"
        case .iso15693: return "ISO 15693"
        case .ndef: return "NDEF"
        }
    }

    var caption: String {
        switch self {
        case .iso14443: return "MIFARE, NTAG, ISO 7816 (UID + NDEF)"
        case .iso15693: return "Метки NFC-V (UID + NDEF)"
        case .ndef: return "Только NDEF-сообщения"
        }
    }
}

struct NFCStatusFeedback: Identifiable, Equatable {
    enum Kind: Equatable {
        case info
        case success
        case warning
        case error
    }

    let id: UUID
    let kind: Kind
    let message: String

    init(id: UUID = UUID(), kind: Kind, message: String) {
        self.id = id
        self.kind = kind
        self.message = message
    }
}

@Observable
@MainActor
final class NFCManager {
    private(set) var isSessionActive = false
    private(set) var lastScannedTag: NFCTagSnapshot?
    private(set) var statusFeedback: NFCStatusFeedback?
    private(set) var lastRepeatedLabel: String?

    var scanMode: NFCScanMode = .iso14443

    private var tagSession: NFCTagReaderSession?
    private var ndefSession: NFCNDEFReaderSession?
    private var activeProxy: SessionProxy?
    private var lastWriteMessage: NFCNDEFMessage?

    static var isNFCAvailable: Bool {
        NFCNDEFReaderSession.readingAvailable || NFCTagReaderSession.readingAvailable
    }

    var canRepeatLastWrite: Bool {
        lastWriteMessage != nil
    }

    func startScanning() {
        guard Self.isNFCAvailable else {
            statusFeedback = NFCStatusFeedback(
                kind: .error,
                message: "CoreNFC недоступен: проверьте, что приложение подписано с NFC-правами (entitlements)"
            )
            return
        }

        invalidateActiveSessions()

        let proxy = makeProxy()
        activeProxy = proxy
        isSessionActive = true
        statusFeedback = NFCStatusFeedback(kind: .info, message: "Поднесите метку к верхней части iPhone")

        switch scanMode {
        case .iso14443:
            guard NFCTagReaderSession.readingAvailable,
                  let session = NFCTagReaderSession(pollingOption: [.iso14443], delegate: proxy, queue: nil) else {
                handleFailure(kind: .error, message: "Не удалось запустить сессию чтения меток")
                return
            }
            session.alertMessage = "Поднесите NFC-метку к верхней части iPhone"
            tagSession = session
            session.begin()

        case .iso15693:
            guard NFCTagReaderSession.readingAvailable,
                  let session = NFCTagReaderSession(pollingOption: [.iso15693], delegate: proxy, queue: nil) else {
                handleFailure(kind: .error, message: "Не удалось запустить сессию ISO 15693")
                return
            }
            session.alertMessage = "Поднесите метку ISO 15693 к верхней части iPhone"
            tagSession = session
            session.begin()

        case .ndef:
            proxy.ndefOperation = .read
            let session = NFCNDEFReaderSession(delegate: proxy, queue: nil, invalidateAfterFirstRead: false)
            session.alertMessage = "Поднесите NDEF-метку к верхней части iPhone"
            ndefSession = session
            session.begin()
        }
    }

    func startCloning(tag: SavedTag) {
        guard let message = tag.makeNDEFMessage() else {
            statusFeedback = NFCStatusFeedback(
                kind: .warning,
                message: "У метки «\(tag.name)» нет NDEF-данных для записи"
            )
            return
        }
        startWriting(message: message, label: tag.name)
    }

    func startRepeating(snapshot: NFCTagSnapshot) {
        guard !snapshot.records.isEmpty else {
            statusFeedback = NFCStatusFeedback(
                kind: .warning,
                message: "На метке нет NDEF-данных для повторения (iOS не позволяет клонировать только UID)"
            )
            return
        }
        let message = NFCNDEFMessage(records: snapshot.records.map { $0.makeNFCNDEFPayload() })
        startWriting(message: message, label: snapshot.chipName)
    }

    func repeatLastWrite() {
        guard let message = lastWriteMessage else { return }
        startWriting(message: message, label: lastRepeatedLabel ?? "Метка")
    }

    func clearFeedback() {
        statusFeedback = nil
    }

    func clearLastScannedTag() {
        lastScannedTag = nil
    }

    private func startWriting(message: NFCNDEFMessage, label: String) {
        guard Self.isNFCAvailable else {
            statusFeedback = NFCStatusFeedback(
                kind: .error,
                message: "CoreNFC недоступен: проверьте подпись приложения с NFC-правами"
            )
            return
        }

        invalidateActiveSessions()

        lastWriteMessage = message
        lastRepeatedLabel = label

        let proxy = makeProxy()
        proxy.ndefOperation = .write(message)
        activeProxy = proxy
        isSessionActive = true
        statusFeedback = NFCStatusFeedback(kind: .info, message: "Поднесите пустую метку")

        let session = NFCNDEFReaderSession(delegate: proxy, queue: nil, invalidateAfterFirstRead: false)
        session.alertMessage = "Поднесите пустую метку"
        ndefSession = session
        session.begin()
    }

    private func makeProxy() -> SessionProxy {
        SessionProxy(
            onTagScanned: { [weak self] snapshot in
                Task { @MainActor in
                    self?.handleTagScanned(snapshot)
                }
            },
            onWriteCompleted: { [weak self] text in
                Task { @MainActor in
                    self?.handleSuccess(text)
                }
            },
            onFailure: { [weak self] kind, text in
                Task { @MainActor in
                    self?.handleFailure(kind: kind, message: text)
                }
            },
            onSessionEnded: { [weak self] in
                Task { @MainActor in
                    self?.handleSessionEnded()
                }
            }
        )
    }

    private func invalidateActiveSessions() {
        tagSession?.invalidate()
        tagSession = nil
        ndefSession?.invalidate()
        ndefSession = nil
        activeProxy = nil
    }

    private func handleTagScanned(_ snapshot: NFCTagSnapshot) {
        lastScannedTag = snapshot
        isSessionActive = false
        statusFeedback = NFCStatusFeedback(kind: .success, message: "Метка считана: \(snapshot.chipName)")
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func handleSuccess(_ message: String) {
        isSessionActive = false
        statusFeedback = NFCStatusFeedback(kind: .success, message: message)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func handleFailure(kind: NFCStatusFeedback.Kind, message: String) {
        isSessionActive = false
        statusFeedback = NFCStatusFeedback(kind: kind, message: message)
        if kind == .error {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        } else if kind == .warning {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
    }

    private func handleSessionEnded() {
        isSessionActive = false
        if statusFeedback?.kind == .info {
            statusFeedback = nil
        }
        tagSession = nil
        ndefSession = nil
        activeProxy = nil
    }
}

private final class SessionProxy: NSObject, NFCTagReaderSessionDelegate, NFCNDEFReaderSessionDelegate {
    enum NDEFOperation {
        case read
        case write(NFCNDEFMessage)
    }

    var ndefOperation: NDEFOperation = .read

    private let onTagScanned: (NFCTagSnapshot) -> Void
    private let onWriteCompleted: (String) -> Void
    private let onFailure: (NFCStatusFeedback.Kind, String) -> Void
    private let onSessionEnded: () -> Void
    private var didComplete = false

    init(
        onTagScanned: @escaping (NFCTagSnapshot) -> Void,
        onWriteCompleted: @escaping (String) -> Void,
        onFailure: @escaping (NFCStatusFeedback.Kind, String) -> Void,
        onSessionEnded: @escaping () -> Void
    ) {
        self.onTagScanned = onTagScanned
        self.onWriteCompleted = onWriteCompleted
        self.onFailure = onFailure
        self.onSessionEnded = onSessionEnded
    }

    // MARK: - NFCTagReaderSessionDelegate

    func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {}

    func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
        handleInvalidation(error: error)
    }

    func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        if tags.count > 1 {
            session.alertMessage = "Обнаружено несколько меток. Поднесите одну метку."
            DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(500)) {
                session.restartPolling()
            }
            return
        }

        guard let tag = tags.first else { return }

        session.connect(to: tag) { [weak self] error in
            guard let self else { return }
            if let error {
                let message = "Не удалось подключиться к метке: \(error.localizedDescription)"
                self.finishWithFailure(kind: .error, uiMessage: message)
                session.invalidate(errorMessage: "Ошибка подключения к метке")
                return
            }

            self.readConnectedTag(tag, in: session)
        }
    }

    // MARK: - NFCNDEFReaderSessionDelegate

    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {}

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        handleInvalidation(error: error)
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        let records = messages.flatMap { $0.records.map { NDEFRecordItem(payload: $0) } }
        let snapshot = NFCTagSnapshot(
            uid: nil,
            chipName: "NDEF-метка",
            technology: "NFC Forum NDEF",
            access: .unknown,
            capacity: nil,
            records: records
        )
        finishWithScan(snapshot)
        session.alertMessage = "Метка считана"
        session.invalidate()
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        if tags.count > 1 {
            session.alertMessage = "Обнаружено несколько меток. Поднесите одну метку."
            DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(500)) {
                session.restartPolling()
            }
            return
        }

        guard let tag = tags.first else { return }

        session.connect(to: tag) { [weak self] error in
            guard let self else { return }
            if let error {
                let message = "Не удалось подключиться к метке: \(error.localizedDescription)"
                self.finishWithFailure(kind: .error, uiMessage: message)
                session.invalidate(errorMessage: "Ошибка подключения к метке")
                return
            }

            switch self.ndefOperation {
            case .read:
                self.readNDEFTag(tag, in: session)
            case .write(let message):
                self.writeNDEFMessage(message, to: tag, in: session)
            }
        }
    }

    // MARK: - Tag Processing

    private func readConnectedTag(_ tag: NFCTag, in session: NFCTagReaderSession) {
        let uidData: Data?
        let baseTechnology: String
        let baseChipName: String
        let ndefTag: NFCNDEFTag
        let mifareFamily: NFCMiFareFamily?

        switch tag {
        case .miFare(let miFareTag):
            uidData = miFareTag.identifier
            mifareFamily = miFareTag.mifareFamily
            baseTechnology = Self.mifareTechnology(for: miFareTag.mifareFamily)
            baseChipName = Self.mifareChipName(for: miFareTag.mifareFamily, capacity: nil)
            ndefTag = miFareTag

        case .iso7816(let iso7816Tag):
            uidData = iso7816Tag.identifier
            mifareFamily = nil
            baseTechnology = "ISO 14443 • ISO 7816"
            baseChipName = "ISO 7816"
            ndefTag = iso7816Tag

        case .iso15693(let iso15693Tag):
            uidData = iso15693Tag.identifier
            mifareFamily = nil
            baseTechnology = "ISO 15693 (NFC-V)"
            baseChipName = "ISO 15693"
            ndefTag = iso15693Tag

        case .feliCa(let feliCaTag):
            uidData = feliCaTag.currentIDm
            mifareFamily = nil
            baseTechnology = "ISO 18092 • FeliCa"
            baseChipName = "FeliCa"
            ndefTag = feliCaTag

        @unknown default:
            finishWithFailure(kind: .error, uiMessage: "Неподдерживаемый тип метки")
            session.invalidate(errorMessage: "Неподдерживаемый тип метки")
            return
        }

        let uidString = uidData?.hexColonString

        ndefTag.queryNDEFStatus { [weak self] status, capacity, error in
            guard let self else { return }

            if error != nil || status == .notSupported {
                let snapshot = NFCTagSnapshot(
                    uid: uidString,
                    chipName: baseChipName,
                    technology: baseTechnology,
                    access: .notSupported,
                    capacity: nil,
                    records: []
                )
                self.finishWithScan(snapshot)
                session.alertMessage = "Метка считана"
                session.invalidate()
                return
            }

            let resolvedCapacity = capacity > 0 ? capacity : nil
            let resolvedChipName: String
            if let mifareFamily {
                resolvedChipName = Self.mifareChipName(for: mifareFamily, capacity: resolvedCapacity)
            } else {
                resolvedChipName = baseChipName
            }

            ndefTag.readNDEF { [weak self] message, _ in
                guard let self else { return }
                let records = message?.records.map { NDEFRecordItem(payload: $0) } ?? []
                let snapshot = NFCTagSnapshot(
                    uid: uidString,
                    chipName: resolvedChipName,
                    technology: baseTechnology,
                    access: TagWriteAccess(ndefStatus: status),
                    capacity: resolvedCapacity,
                    records: records
                )
                self.finishWithScan(snapshot)
                session.alertMessage = "Метка считана"
                session.invalidate()
            }
        }
    }

    private func readNDEFTag(_ tag: NFCNDEFTag, in session: NFCNDEFReaderSession) {
        tag.queryNDEFStatus { [weak self] status, capacity, error in
            guard let self else { return }

            if error != nil || status == .notSupported {
                let message = "Метка не поддерживает формат NDEF"
                self.finishWithFailure(kind: .warning, uiMessage: message)
                session.invalidate(errorMessage: message)
                return
            }

            tag.readNDEF { [weak self] message, _ in
                guard let self else { return }
                let records = message?.records.map { NDEFRecordItem(payload: $0) } ?? []
                let snapshot = NFCTagSnapshot(
                    uid: nil,
                    chipName: Self.ndefChipHint(for: capacity),
                    technology: "NFC Forum NDEF",
                    access: TagWriteAccess(ndefStatus: status),
                    capacity: capacity > 0 ? capacity : nil,
                    records: records
                )
                self.finishWithScan(snapshot)
                session.alertMessage = "Метка считана"
                session.invalidate()
            }
        }
    }

    private func writeNDEFMessage(_ message: NFCNDEFMessage, to tag: NFCNDEFTag, in session: NFCNDEFReaderSession) {
        tag.queryNDEFStatus { [weak self] status, capacity, error in
            guard let self else { return }

            if error != nil {
                let text = "Ошибка: не удалось проверить статус метки"
                self.finishWithFailure(kind: .error, uiMessage: text)
                session.invalidate(errorMessage: text)
                return
            }

            switch status {
            case .notSupported:
                let text = "Ошибка: метка не поддерживает запись NDEF"
                self.finishWithFailure(kind: .error, uiMessage: text)
                session.invalidate(errorMessage: text)

            case .readOnly:
                let text = "Ошибка: метка защищена от записи"
                self.finishWithFailure(kind: .error, uiMessage: text)
                session.invalidate(errorMessage: text)

            case .readWrite:
                let requiredBytes = message.length
                if requiredBytes > capacity {
                    let systemText = "Недостаточно памяти"
                    let detailText = "Недостаточно памяти (требуется \(requiredBytes) Б, доступно \(capacity) Б)"
                    self.finishWithFailure(kind: .error, uiMessage: detailText)
                    session.invalidate(errorMessage: systemText)
                    return
                }

                tag.writeNDEF(message) { [weak self] writeError in
                    guard let self else { return }
                    if let writeError {
                        let mapped = Self.mapWriteError(writeError)
                        self.finishWithFailure(kind: .error, uiMessage: mapped)
                        session.invalidate(errorMessage: mapped)
                    } else {
                        self.didComplete = true
                        self.onWriteCompleted("Запись завершена")
                        session.alertMessage = "Запись завершена"
                        session.invalidate()
                    }
                }

            @unknown default:
                let text = "Ошибка: неизвестный статус метки"
                self.finishWithFailure(kind: .error, uiMessage: text)
                session.invalidate(errorMessage: text)
            }
        }
    }

    // MARK: - Helpers

    private func finishWithScan(_ snapshot: NFCTagSnapshot) {
        didComplete = true
        onTagScanned(snapshot)
    }

    private func finishWithFailure(kind: NFCStatusFeedback.Kind, uiMessage: String) {
        didComplete = true
        onFailure(kind, uiMessage)
    }

    private func handleInvalidation(error: Error) {
        defer { onSessionEnded() }
        guard !didComplete else { return }

        if let nfcError = error as? NFCReaderError {
            switch nfcError.code {
            case .readerSessionInvalidationErrorUserCanceled,
                 .readerSessionInvalidationErrorFirstNDEFTagRead:
                return
            case .readerSessionInvalidationErrorSessionTimeout:
                onFailure(.warning, "Время ожидания истекло. Попробуйте ещё раз.")
                return
            case .readerSessionInvalidationErrorSystemIsBusy:
                onFailure(.warning, "NFC-модуль занят. Повторите попытку.")
                return
            default:
                break
            }
        }

        onFailure(.error, error.localizedDescription)
    }

    private static func mifareTechnology(for family: NFCMiFareFamily) -> String {
        switch family {
        case .ultralight: return "ISO 14443-A • MIFARE Ultralight"
        case .desfire: return "ISO 14443-A • MIFARE DESFire"
        case .plus: return "ISO 14443-A • MIFARE Plus"
        case .unknown: return "ISO 14443-A • MIFARE"
        @unknown default: return "ISO 14443-A"
        }
    }

    private static func mifareChipName(for family: NFCMiFareFamily, capacity: Int?) -> String {
        switch family {
        case .ultralight:
            if let capacity {
                switch capacity {
                case 120...160: return "NTAG213 / Ultralight"
                case 480...540: return "NTAG215"
                case 850...930: return "NTAG216"
                case 32...64: return "MIFARE Ultralight"
                default: break
                }
            }
            return "NTAG / MIFARE Ultralight"
        case .desfire: return "MIFARE DESFire"
        case .plus: return "MIFARE Plus"
        case .unknown: return "MIFARE / ISO 14443"
        @unknown default: return "ISO 14443"
        }
    }

    private static func ndefChipHint(for capacity: Int) -> String {
        switch capacity {
        case 120...160: return "NTAG213 (NDEF)"
        case 480...540: return "NTAG215 (NDEF)"
        case 850...930: return "NTAG216 (NDEF)"
        default: return "NDEF-метка"
        }
    }

    private static func mapWriteError(_ error: Error) -> String {
        if let nfcError = error as? NFCReaderError {
            switch nfcError.code {
            case .ndefReaderSessionErrorTagNotWritable:
                return "Ошибка: метка защищена от записи"
            case .ndefReaderSessionErrorTagSizeTooSmall:
                return "Недостаточно памяти"
            case .readerTransceiveErrorTagConnectionLost:
                return "Соединение с меткой потеряно. Удерживайте телефон неподвижно."
            default:
                break
            }
        }
        return "Ошибка записи: \(error.localizedDescription)"
    }
}
