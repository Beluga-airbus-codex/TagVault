import SwiftUI

struct NFCUnavailableView: View {
    let onRetryCheck: () -> Void
    let onContinueAnyway: () -> Void

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 22) {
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
                    Text("NFC недоступен")
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("iOS сообщает, что CoreNFC не активен. Если на вашем iPhone есть NFC-модуль, убедитесь, что приложение установлено с NFC-правами (entitlements) — бесплатная подпись Apple ID в AltStore/Sideloadly отключает доступ к NFC.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }

                VStack(spacing: 10) {
                    Button(action: onRetryCheck) {
                        Label("Проверить снова", systemImage: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Button(action: onContinueAnyway) {
                        Text("Открыть приложение")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(AppTheme.surface)
                            )
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .buttonStyle(.plain)
                }

                PlatformNoticeBanner()

                Spacer()
            }
            .padding(24)
        }
        .preferredColorScheme(.dark)
    }
}
