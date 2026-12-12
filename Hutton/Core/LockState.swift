import Foundation

/// Everything Hutton remembers between launches, and the rules for changing it.
/// Deliberately free of Apple frameworks so it can be tested anywhere.
struct LockState: Codable, Equatable {
    enum TapResult: Equatable {
        case locked
        case unlocked
        case wrongTag
        case noTagPaired
    }

    private(set) var pairedTag: Data?
    private(set) var lockedSince: Date?
    private(set) var emergencyUnlocks: [Date] = []
    var finishedSetup = false

    var isLocked: Bool { lockedSince != nil }

    /// Pairing is refused while locked; otherwise any spare tag would be a way out.
    mutating func pair(with tag: Data) -> Bool {
        guard !isLocked, !tag.isEmpty else { return false }
        pairedTag = tag
        return true
    }

    /// The same tag locks and unlocks.
    mutating func tap(_ tag: Data, at now: Date) -> TapResult {
        guard let pairedTag else { return .noTagPaired }
        guard tag == pairedTag else { return .wrongTag }
        if isLocked {
            lockedSince = nil
            return .unlocked
        }
        lockedSince = now
        return .locked
    }

    mutating func emergencyUnlock(at now: Date) {
        guard isLocked else { return }
        lockedSince = nil
        emergencyUnlocks.append(now)
    }

    /// How long the next emergency unlock takes.
    func emergencyWait(at now: Date) -> TimeInterval {
        EmergencyPolicy.wait(previousUnlocks: emergencyUnlocks, now: now)
    }
}

/// The back door. It always works, but each use within 30 days doubles the next wait.
enum EmergencyPolicy {
    static let baseWait: TimeInterval = 15 * 60
    static let maximumWait: TimeInterval = 60 * 60
    static let memory: TimeInterval = 30 * 24 * 60 * 60

    static let passage = """
        I am choosing to unlock my phone without my tag. \
        This is for something that really cannot wait, \
        and not because I am bored.
        """

    static func wait(previousUnlocks: [Date], now: Date) -> TimeInterval {
        let recent = previousUnlocks.filter { now.timeIntervalSince($0) < memory }.count
        return min(baseWait * pow(2, Double(recent)), maximumWait)
    }

    /// Ignores capitalisation and extra spaces, but every word and punctuation mark must match.
    static func matchesPassage(_ typed: String) -> Bool {
        normalise(typed) == normalise(passage)
    }

    private static func normalise(_ text: String) -> String {
        text.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

enum TagCheck {
    /// ISO 14443 reserves 4-byte IDs starting 0x08 for IDs that are regenerated on every
    /// read. Pairing one would lock the phone with a tag that never matches again.
    static func hasStableID(_ id: Data) -> Bool {
        !id.isEmpty && !(id.count == 4 && id.first == 0x08)
    }
}
