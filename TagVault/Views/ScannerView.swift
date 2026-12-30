import SwiftUI
import UIKit

struct ScannerView: View {
    @Environment(NFCManager.self) private var nfcManager
    @Environment(TagStore.self) private var tagStore

    @State private var snapshotToSave: NFCTagSnapshot?
    @State private var savedConfirmation: String?

    var body: some View {
        @Bindable var manager = nfcManager

        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    if let feedback = nfcManager.statusFeedback {
                        StatusBannerView(feedback: feedback) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                nfcManager.clearFeedback()
                            }
                        }
                    }

                    if let savedConfirmation {
                        StatusBannerView(
                            feedback: NFCStatusFeedback(kind: .success, message: savedConfirmation)
                        ) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                self.savedConfirmation = nil
                            }
                        }
                    }

                    scanModeSection(selection: $manager.scanMode)

                    scannerHeroCard

                    if let snapshot = nfcManager.lastScannedTag {
                        ScannedTagCard(
                            snapshot: snapshot,
                            onSaveTapped: {
                                snapshotToSave = snapshot
                            },
                            onRepeatTapped: {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                nfcManager.startRepeating(snapshot: snapshot)
                            },
                            onRescanTapped: {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                nfcManager.startScanning()
                            }
                        )
                    }

                    PlatformNoticeBanner()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
                .animation(.spring(response: 0.36, dampingFraction: 0.86), value: nfcManager.lastScannedTag?.id)
                .animation(.easeInOut(duration: 0.22), value: nfcManager.statusFeedback)
                .animation(.easeInOut(duration: 0.22), value: savedConfirmation)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Сканер")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if nfcManager.lastScannedTag != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Очистить") {
                            withAnimation {
                                nfcManager.clearLastScannedTag()
                                nfcManager.clearFeedback()
                            }
                        }
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
            .sheet(item: $snapshotToSave) { snapshot in
                SaveTagSheet(snapshot: snapshot) { name in
                    let item = SavedTag(name: name, snapshot: snapshot)
                    tagStore.add(item)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    showSavedBanner(for: name)
                }
            }
        }
    }

    private func scanModeSection(selection: Binding<NFCScanMode>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Режим сканирования", selection: selection) {
                ForEach(NFCScanMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            Text(selection.wrappedValue.caption)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .padding(.horizontal, 4)
        }
    }

    private var scannerHeroCard: some View {
        VStack(spacing: 16) {
            NFCPulseView(isActive: nfcManager.isSessionActive)

            VStack(spacing: 6) {
                Text(nfcManager.isSessionActive ? "Ожидание NFC-метки..." : "Готов к сканированию")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Text("Поднесите карту, брелок или метку NTAG к верхней грани iPhone")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                nfcManager.startScanning()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "wave.3.right.circle.fill")
                        .font(.title3)
                    Text(nfcManager.isSessionActive ? "Сканирование..." : "Сканировать метку")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [AppTheme.accent, AppTheme.cyan.opacity(0.9)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(nfcManager.isSessionActive)
            .opacity(nfcManager.isSessionActive ? 0.72 : 1)

            if nfcManager.canRepeatLastWrite, let label = nfcManager.lastRepeatedLabel {
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    nfcManager.repeatLastWrite()
                } label: {
                    Label("Повторить запись: \(label)", systemImage: "arrow.triangle.2.circlepath")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(AppTheme.surfaceElevated)
                        )
                        .foregroundStyle(AppTheme.cyan)
                }
                .buttonStyle(.plain)
                .disabled(nfcManager.isSessionActive)
            }
        }
        .surfaceCard(cornerRadius: 24, padding: 20)
    }

    private func showSavedBanner(for name: String) {
        savedConfirmation = "Метка «\(name)» сохранена в «Мои ключи»"
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            if savedConfirmation == "Метка «\(name)» сохранена в «Мои ключи»" {
                savedConfirmation = nil
            }
        }
    }
}
