import FamilyControls
import ManagedSettings

/// Applies and lifts the Screen Time restrictions. iOS enforces these itself, so they
/// survive Hutton being force-quit and the phone being restarted.
struct AppBlocker {
    private let store = ManagedSettingsStore()

    func block() {
        // `.all(except:)` is where allowed apps will plug in later.
        store.shield.applicationCategories = .all()
        store.shield.webDomainCategories = .all()
        // Deleting Hutton would lift the restrictions, so prevent that while locked.
        store.application.denyAppRemoval = true
    }

    func unblock() {
        store.clearAllSettings()
    }
}
