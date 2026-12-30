import SwiftUI

struct RootTabView: View {
    @Environment(TagStore.self) private var tagStore

    @State private var isNFCAvailable = NFCManager.isNFCAvailable
    @State private var bypassAvailabilityCheck = false

    var body: some View {
        Group {
            if isNFCAvailable || bypassAvailabilityCheck {
                TabView {
                    ScannerView()
                        .tabItem {
                            Label("Сканер", systemImage: "wave.3.right.circle.fill")
                        }

                    SavedTagsView()
                        .tabItem {
                            Label("Мои ключи", systemImage: "key.horizontal.fill")
                        }
                        .badge(tagStore.tags.count)
                }
                .tint(AppTheme.accent)
            } else {
                NFCUnavailableView(
                    onRetryCheck: {
                        isNFCAvailable = NFCManager.isNFCAvailable
                    },
                    onContinueAnyway: {
                        bypassAvailabilityCheck = true
                    }
                )
            }
        }
        .preferredColorScheme(.dark)
    }
}
