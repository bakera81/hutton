import SwiftUI
import UIKit

/// The slow way out: keep this screen open for the whole wait, then type a passage.
/// Uses a monotonic clock, so changing the time in Settings doesn't help, and leaving
/// the app starts the wait again.
struct EmergencyUnlockView: View {
    let wait: TimeInterval

    @Environment(HuttonModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var deadline: ContinuousClock.Instant
    @State private var remaining: TimeInterval
    @State private var typed = ""
    @FocusState private var typing: Bool

    init(wait: TimeInterval) {
        self.wait = wait
        _deadline = State(initialValue: .now + .seconds(wait))
        _remaining = State(initialValue: wait)
    }

    private var waitIsOver: Bool { remaining <= 0 }

    var body: some View {
        ZStack {
            Color.kiln.ignoresSafeArea()
            VStack(spacing: 16) {
                HStack {
                    Button("Cancel") { dismiss() }
                        .frame(minHeight: 44)
                    Spacer()
                }
                if waitIsOver { passageEntry } else { countdown }
            }
            .padding(24)
        }
        .task(id: deadline) { await tick() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { restart() }
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    @ViewBuilder private var countdown: some View {
        Spacer()
        Text("Emergency unlock")
            .font(.title.bold())
        Text(Duration.seconds(remaining.rounded(.up)), format: .time(pattern: .minuteSecond))
            .font(.system(size: 72, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Color.brick)
        Text("Keep this screen open. If you leave Hutton or turn the screen off, the wait starts again.")
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        Spacer()
        Text("You can still make calls, including to emergency services, from the Phone app.")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
    }

    @ViewBuilder private var passageEntry: some View {
        Text("Type this to unlock")
            .font(.title2.bold())
        Text(EmergencyPolicy.passage)
            .frame(maxWidth: .infinity, alignment: .leading)
        TextField("Type the text above", text: $typed, axis: .vertical)
            .lineLimit(4...8)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($typing)
            .padding(12)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
            .onAppear { typing = true }
        Spacer()
        Button("Unlock phone") {
            model.completeEmergencyUnlock()
            dismiss()
        }
        .buttonStyle(.primary)
        .disabled(!EmergencyPolicy.matchesPassage(typed))
    }

    private func tick() async {
        while !Task.isCancelled {
            remaining = max(0, (deadline - .now) / .seconds(1))
            if waitIsOver { return }
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    private func restart() {
        typed = ""
        remaining = wait
        deadline = .now + .seconds(wait)
    }
}
