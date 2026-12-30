import SwiftUI

@main
struct TagVaultApp: App {
    @State private var tagStore = TagStore()
    @State private var nfcManager = NFCManager()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(tagStore)
                .environment(nfcManager)
                .preferredColorScheme(.dark)
        }
    }
}
