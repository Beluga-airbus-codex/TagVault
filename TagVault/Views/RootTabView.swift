import SwiftUI

struct RootTabView: View {
    @Environment(TagStore.self) private var tagStore

    private let isNFCAvailable = NFCManager.isNFCAvailable

    var body: some View {
        Group {
            if isNFCAvailable {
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
                NFCUnavailableView()
            }
        }
        .preferredColorScheme(.dark)
    }
}
