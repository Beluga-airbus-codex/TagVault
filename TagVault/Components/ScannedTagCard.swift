import SwiftUI
import UIKit

struct ScannedTagCard: View {
    let snapshot: NFCTagSnapshot
    let onSaveTapped: () -> Void
    let onRepeatTapped: () -> Void
    let onRescanTapped: () -> Void

    @State private var copiedUID = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(snapshot.chipName)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    Text(snapshot.technology)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer(minLength: 8)

                statusBadge
            }

            uidSection

            ndefSection

            VStack(spacing: 10) {
                Button(action: onRepeatTapped) {
                    Label("Повторить NFC", systemImage: "arrow.triangle.2.circlepath.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(snapshot.hasNDEFData ? AppTheme.accent : AppTheme.surfaceElevated)
                        )
                        .foregroundStyle(snapshot.hasNDEFData ? Color.white : AppTheme.textSecondary)
                }
                .buttonStyle(.plain)

                HStack(spacing: 10) {
                    Button(action: onSaveTapped) {
                        Label("Сохранить в базу", systemImage: "square.and.arrow.down.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(AppTheme.surfaceElevated)
                            )
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .buttonStyle(.plain)

                    Button(action: onRescanTapped) {
                        Image(systemName: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 46, height: 44)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(AppTheme.surfaceElevated)
                            )
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Повторить сканирование")
                }
            }
        }
        .surfaceCard(cornerRadius: 22, padding: 18)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var statusBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(accessColor)
                .frame(width: 7, height: 7)

            Text(accessLabel)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(accessColor)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule(style: .continuous)
                .fill(accessColor.opacity(0.14))
        )
    }

    private var accessColor: Color {
        switch snapshot.access {
        case .readWrite: return AppTheme.success
        case .readOnly: return AppTheme.warning
        case .notSupported, .unknown: return AppTheme.textSecondary
        }
    }

    private var accessLabel: String {
        if let capacity = snapshot.capacity {
            return "\(snapshot.access.title) • \(capacity) Б"
        }
        return snapshot.access.title
    }

    private var uidSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("UID (серийный номер)")
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.textTertiary)

            HStack(spacing: 10) {
                if let uid = snapshot.uid {
                    Text(uid)
                        .font(.system(.callout, design: .monospaced).weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        UIPasteboard.general.string = uid
                        withAnimation(.easeInOut(duration: 0.2)) {
                            copiedUID = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                copiedUID = false
                            }
                        }
                    } label: {
                        Image(systemName: copiedUID ? "checkmark" : "doc.on.doc")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(copiedUID ? AppTheme.success : AppTheme.textSecondary)
                            .frame(width: 30, height: 30)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(AppTheme.surfaceElevated)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Скопировать UID")
                } else {
                    Text("Недоступен в режиме NDEF")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppTheme.background.opacity(0.75))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: 1)
            )
        }
    }

    private var ndefSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Записи NDEF")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textTertiary)

                Spacer()

                if snapshot.hasNDEFData {
                    Text("\(snapshot.records.count) • \(snapshot.ndefMessageLength) Б")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            if snapshot.records.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textTertiary)
                    Text("На метке нет NDEF-данных")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(AppTheme.background.opacity(0.5))
                )
            } else {
                VStack(spacing: 8) {
                    ForEach(snapshot.records) { record in
                        recordRow(record)
                    }
                }
            }
        }
    }

    private func recordRow(_ record: NDEFRecordItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: record.kind.systemImage)
                    .font(.caption)
                    .foregroundStyle(AppTheme.accent)

                Text(record.kind.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)

                if let languageCode = record.languageCode, !languageCode.isEmpty {
                    Text(languageCode.uppercased())
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(AppTheme.textTertiary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(AppTheme.surfaceElevated))
                }

                Spacer()

                Text("\(record.byteCount) Б")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(AppTheme.textTertiary)
            }

            if let url = record.urlValue {
                Link(destination: url) {
                    Text(record.displayValue)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.cyan)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                Text(record.displayValue)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textPrimary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.background.opacity(0.75))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
    }
}
