import SwiftUI

struct HomeView: View {
    @Environment(HuttonModel.self) private var model
    @State private var showingSettings = false
    @State private var showingEmergency = false

    private var isLocked: Bool { model.state.isLocked }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Spacer()
                if !isLocked {
                    Button("Settings", systemImage: "gearshape") { showingSettings = true }
                        .labelStyle(.iconOnly)
                        .font(.title2)
                        .frame(minWidth: 44, minHeight: 44)
                }
            }
            .frame(height: 44)

            Spacer()

            Image(systemName: isLocked ? "lock.fill" : "lock.open")
                .font(.system(size: 96))
                .foregroundStyle(isLocked ? Color.brick : .secondary)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 180, height: 180)
                .contentShape(Rectangle())
                // The secret way in to the emergency unlock. Documented only in the README.
                .onLongPressGesture(minimumDuration: 8, maximumDistance: 40) {
                    if isLocked { showingEmergency = true }
                }
                .accessibilityHidden(true)

            Text(isLocked ? "Locked" : "Unlocked")
                .font(.largeTitle.bold())

            if let since = model.state.lockedSince {
                Text("Since \(since, format: .dateTime.weekday(.wide).hour().minute())")
                    .foregroundStyle(.secondary)
            } else {
                Text("Tap your tag to lock every app except Phone.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            if !model.hasScreenTimeAccess {
                VStack(spacing: 8) {
                    Text("Screen Time access is off, so apps aren't locked.")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                    Button("Allow access") {
                        Task { await model.requestScreenTimeAccess() }
                    }
                    .frame(minHeight: 44)
                }
            }

            Button(isLocked ? "Scan tag to unlock" : "Scan tag to lock", action: model.scanToToggle)
                .buttonStyle(.primary)
                .disabled(!isLocked && !model.hasScreenTimeAccess)
        }
        .padding(24)
        .sensoryFeedback(.success, trigger: isLocked)
        .sheet(isPresented: $showingSettings) { SettingsView() }
        .fullScreenCover(isPresented: $showingEmergency) {
            EmergencyUnlockView(wait: model.state.emergencyWait(at: .now))
        }
    }
}

private struct SettingsView: View {
    @Environment(HuttonModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PhoneSettingsGuide()
                .background(Color.kiln)
                .safeAreaInset(edge: .bottom) {
                    Button("Use a different tag", action: model.scanToPair)
                        .buttonStyle(.primary)
                        .padding(24)
                        .background(Color.kiln)
                }
                .navigationTitle("Settings")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
    }
}
