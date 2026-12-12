import SwiftUI

@main
struct HuttonApp: App {
    @State private var model = HuttonModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.dark)
                .tint(.brick)
                .task { await model.observeScreenTimeAccess() }
                .onChange(of: scenePhase, initial: true) { _, phase in
                    if phase == .active { model.refresh() }
                }
        }
    }
}
