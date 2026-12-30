import SwiftUI

struct PlatformNoticeBanner: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 18))
                .foregroundStyle(AppTheme.warning)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 6) {
                Text("Ограничения платформы iOS")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Text("iOS не позволяет эмулировать произвольные домофонные ключи или пропуска напрямую через iPhone (ограничение Apple) и не поддерживает частоту 125 кГц (RFID / EM-Marine).")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Приложение работает для чтения UID (13,56 МГц) и копирования NDEF-данных на физические перезаписываемые болванки.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.surface.opacity(0.9))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppTheme.warning.opacity(0.24), lineWidth: 1)
        )
    }
}
