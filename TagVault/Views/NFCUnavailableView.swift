import SwiftUI

struct NFCUnavailableView: View {
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(AppTheme.surface)
                        .frame(width: 112, height: 112)
                        .overlay(
                            Circle()
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        )

                    Image(systemName: "wave.3.right.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(AppTheme.textTertiary)
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.title3)
                                .foregroundStyle(AppTheme.warning)
                                .offset(x: 6, y: 6)
                        }
                }

                VStack(spacing: 10) {
                    Text("NFC не поддерживается")
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("Это устройство не оснащено NFC-модулем или не поддерживает чтение и запись меток. Для работы приложения требуется физический iPhone с поддержкой CoreNFC.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }

                PlatformNoticeBanner()
                    .padding(.top, 8)

                Spacer()
            }
            .padding(24)
        }
        .preferredColorScheme(.dark)
    }
}
