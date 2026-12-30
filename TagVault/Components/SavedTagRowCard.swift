import SwiftUI

struct SavedTagRowCard: View {
    let tag: SavedTag
    let onClone: () -> Void
    let onRename: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tag.name)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)

                    Text(AppTheme.dateFormatter.string(from: tag.createdAt))
                        .font(.caption)
                        .foregroundStyle(AppTheme.textTertiary)
                }

                Spacer(minLength: 8)

                Text(tag.chipName)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(AppTheme.accentSoft)
                    )
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text("UID:")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.textTertiary)

                    Text(tag.uid ?? "Не считан")
                        .font(.system(.caption, design: .monospaced).weight(.medium))
                        .foregroundStyle(tag.uid == nil ? AppTheme.textTertiary : AppTheme.textPrimary)
                        .lineLimit(1)
                }

                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: tag.hasNDEFData ? "doc.text.fill" : "doc")
                        .font(.caption2)
                        .foregroundStyle(tag.hasNDEFData ? AppTheme.cyan : AppTheme.textTertiary)
                        .padding(.top, 2)

                    Text(tag.ndefPreview)
                        .font(.footnote)
                        .foregroundStyle(tag.hasNDEFData ? AppTheme.textSecondary : AppTheme.textTertiary)
                        .lineLimit(2)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppTheme.background.opacity(0.65))
            )

            HStack(spacing: 10) {
                Button(action: onClone) {
                    Label("Клонировать на метку", systemImage: "wave.3.right.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(tag.hasNDEFData ? AppTheme.accent : AppTheme.surfaceElevated)
                        )
                        .foregroundStyle(tag.hasNDEFData ? Color.white : AppTheme.textSecondary)
                }
                .buttonStyle(.borderless)

                Button(action: onRename) {
                    Image(systemName: "pencil")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 40, height: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(AppTheme.surfaceElevated)
                        )
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Переименовать")
            }
        }
        .surfaceCard(cornerRadius: 20, padding: 16)
    }
}
