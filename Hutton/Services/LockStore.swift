import Foundation

/// Persists `LockState`, and notes when the Shortcuts automation last checked in.
struct LockStore {
    private static let stateKey = "lockState"
    private static let automationKey = "automationLastRan"

    var defaults = UserDefaults.standard

    func load() -> LockState {
        guard let data = defaults.data(forKey: Self.stateKey),
              let state = try? JSONDecoder().decode(LockState.self, from: data)
        else { return LockState() }
        return state
    }

    func save(_ state: LockState) {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: Self.stateKey)
        }
    }

    var automationLastRan: Date? {
        defaults.object(forKey: Self.automationKey) as? Date
    }

    func recordAutomationRun(at now: Date) {
        defaults.set(now, forKey: Self.automationKey)
    }
}
