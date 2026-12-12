import SwiftUI

struct SetupView: View {
    @Environment(HuttonModel.self) private var model

    var body: some View {
        if !model.hasScreenTimeAccess {
            SetupStep(
                number: 1,
                icon: "hourglass",
                title: "Allow Screen Time access",
                message: "Hutton uses Screen Time to lock your apps. What you do on your phone stays on your phone."
            ) {
                Button("Allow access") {
                    Task { await model.requestScreenTimeAccess() }
                }
                .buttonStyle(.primary)
            }
        } else if model.state.pairedTag == nil {
            SetupStep(
                number: 2,
                icon: "wave.3.right.circle",
                title: "Scan your tag",
                message: "Pick an NFC sticker or keyfob and keep it somewhere you have to walk to. This tag will lock and unlock your phone."
            ) {
                Button("Scan tag", action: model.scanToPair)
                    .buttonStyle(.primary)
            }
        } else {
            VStack(spacing: 0) {
                PhoneSettingsGuide()
                Button("Done", action: model.finishSetup)
                    .buttonStyle(.primary)
                    .padding(24)
            }
        }
    }
}

private struct SetupStep<Action: View>: View {
    let number: Int
    let icon: String
    let title: String
    let message: String
    @ViewBuilder let action: Action

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 72))
                .foregroundStyle(Color.brick)
                .accessibilityHidden(true)
                .padding(.bottom, 16)
            Text("Step \(number) of 3")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(title)
                .font(.title.bold())
            Text(message)
                .foregroundStyle(.secondary)
            Spacer()
            action
        }
        .multilineTextAlignment(.center)
        .padding(24)
    }
}

/// The two things iOS won't let an app do for you. Also reachable later from the home screen.
struct PhoneSettingsGuide: View {
    @Environment(HuttonModel.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        List {
            Section {
                steps([
                    "Open Shortcuts, go to Automation and add a new one.",
                    "Choose App, pick Hutton, select only Is Closed, then Run Immediately.",
                    "Create a blank automation and add the action Is Hutton Locked.",
                    "Add an If action that checks whether the result is true.",
                    "Inside If, add Set Focus and turn Do Not Disturb on until turned off.",
                    "Under Otherwise, add Set Focus and turn Do Not Disturb off.",
                ])
                Button("Open Shortcuts") {
                    if let url = URL(string: "shortcuts://") { openURL(url) }
                }
                if model.automationLastRan == nil {
                    Label("Not connected yet. Leave Hutton and come back to check.", systemImage: "circle.dashed")
                        .foregroundStyle(.secondary)
                } else {
                    Label("Connected", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            } header: {
                Text("Turn on Do Not Disturb")
            } footer: {
                Text("iOS only lets Shortcuts change Do Not Disturb. After each tap, swipe up to leave Hutton and it will update.")
            }

            Section {
                steps([
                    "Open Settings, then Screen Time, then Always Allowed.",
                    "Remove every app you can, such as Messages and Maps.",
                ])
            } header: {
                Text("Lock every app")
            } footer: {
                Text("Apps on that list can stay open when Hutton is locked. Phone always works.")
            }
        }
        .scrollContentBackground(.hidden)
    }

    private func steps(_ items: [String]) -> some View {
        ForEach(Array(items.enumerated()), id: \.offset) { index, text in
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("\(index + 1)")
                    .font(.headline)
                    .foregroundStyle(Color.brick)
                Text(text)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
