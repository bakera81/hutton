import FamilyControls
import Foundation
import Observation

@MainActor
@Observable
final class HuttonModel {
    private(set) var state: LockState
    private(set) var hasScreenTimeAccess = false
    private(set) var automationLastRan: Date?
    var errorMessage: String?

    private let store = LockStore()
    private let blocker = AppBlocker()
    private let scanner = TagScanner()

    init() {
        state = store.load()
    }

    /// Follows Screen Time permission for as long as the app's UI is alive. The status can
    /// read as undetermined just after launch, and can be revoked in Settings at any time.
    func observeScreenTimeAccess() async {
        for await status in AuthorizationCenter.shared.$authorizationStatus.values {
            hasScreenTimeAccess = status == .approved
            if hasScreenTimeAccess { syncRestrictions() }
        }
    }

    /// Called whenever the app comes to the foreground.
    func refresh() {
        state = store.load()
        automationLastRan = store.automationLastRan
        syncRestrictions()
    }

    func requestScreenTimeAccess() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            hasScreenTimeAccess = AuthorizationCenter.shared.authorizationStatus == .approved
            syncRestrictions()
        } catch {
            errorMessage = "Hutton needs Screen Time access to lock apps. \(error.localizedDescription)"
        }
    }

    func scanToPair() {
        scan(prompt: "Hold your phone near the tag you want to use.") { model, tag in
            guard model.state.pair(with: tag) else {
                return .failure("Unlock Hutton before changing the tag.")
            }
            model.commit()
            return .success("This is now your Hutton tag.")
        }
    }

    func scanToToggle() {
        let prompt = state.isLocked ? "Tap your tag to unlock." : "Tap your tag to lock."
        scan(prompt: prompt) { model, tag in
            // Never claim to be locked when iOS would ignore the restrictions.
            guard model.state.isLocked || model.hasScreenTimeAccess else {
                return .failure("Screen Time access is off. Turn it on first.")
            }
            let result = model.state.tap(tag, at: .now)
            model.commit()
            switch result {
            case .locked: return .success("Locked. Tap again to unlock.")
            case .unlocked: return .success("Unlocked.")
            case .wrongTag: return .failure("That isn't your Hutton tag.")
            case .noTagPaired: return .failure("Set up a tag first.")
            }
        }
    }

    func finishSetup() {
        state.finishedSetup = true
        commit()
    }

    func completeEmergencyUnlock() {
        state.emergencyUnlock(at: .now)
        commit()
    }

    private func scan(
        prompt: String,
        onTag: @escaping @MainActor (HuttonModel, Data) -> ScanOutcome
    ) {
        guard TagScanner.isAvailable else {
            errorMessage = "This device can't read NFC tags."
            return
        }
        scanner.scan(prompt: prompt) { [weak self] tag in
            guard let self else { return .failure("Something went wrong. Try again.") }
            return onTag(self, tag)
        }
    }

    private func commit() {
        store.save(state)
        syncRestrictions()
    }

    /// Makes iOS match the saved state, which also repairs any drift between the two.
    private func syncRestrictions() {
        state.isLocked ? blocker.block() : blocker.unblock()
    }
}
