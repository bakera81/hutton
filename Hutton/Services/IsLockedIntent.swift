import AppIntents

/// Lets a Shortcuts automation turn Do Not Disturb on and off to match Hutton, because
/// iOS gives apps no way to do that directly. Read-only on purpose: an intent that could
/// unlock would let Siri or Shortcuts bypass the tag.
struct IsLockedIntent: AppIntent {
    static let title: LocalizedStringResource = "Is Hutton Locked"
    static let description = IntentDescription("Returns whether Hutton is currently locking this phone.")
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        let store = LockStore()
        store.recordAutomationRun(at: .now)
        return .result(value: store.load().isLocked)
    }
}
