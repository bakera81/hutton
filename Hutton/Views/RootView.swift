import SwiftUI

struct RootView: View {
    @Environment(HuttonModel.self) private var model

    var body: some View {
        @Bindable var model = model
        ZStack {
            Color.kiln.ignoresSafeArea()
            // A locked phone always shows the lock screen, whatever else is unfinished.
            if model.state.finishedSetup || model.state.isLocked {
                HomeView()
            } else {
                SetupView()
            }
        }
        .alert("Hutton", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}
