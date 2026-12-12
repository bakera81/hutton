import Foundation
import Testing
@testable import Hutton

struct LockStateTests {
    let tag = Data([0x04, 0xA1, 0xB2, 0xC3, 0xD4, 0xE5, 0xF6])
    let otherTag = Data([0x04, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06])
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func paired() -> LockState {
        var state = LockState()
        let accepted = state.pair(with: tag)
        #expect(accepted)
        return state
    }

    @Test func sameTagLocksThenUnlocks() {
        var state = paired()
        #expect(state.tap(tag, at: now) == .locked)
        #expect(state.isLocked)
        #expect(state.tap(tag, at: now) == .unlocked)
        #expect(!state.isLocked)
    }

    @Test func otherTagsChangeNothing() {
        var state = paired()
        #expect(state.tap(otherTag, at: now) == .wrongTag)
        #expect(!state.isLocked)
        _ = state.tap(tag, at: now)
        #expect(state.tap(otherTag, at: now) == .wrongTag)
        #expect(state.isLocked)
    }

    @Test func cannotLockWithoutATag() {
        var state = LockState()
        #expect(state.tap(tag, at: now) == .noTagPaired)
        #expect(!state.isLocked)
    }

    @Test func cannotSwapTagsWhileLocked() {
        var state = paired()
        _ = state.tap(tag, at: now)
        let accepted = state.pair(with: otherTag)
        #expect(!accepted)
        #expect(state.pairedTag == tag)
    }

    @Test func lockSurvivesSavingAndLoading() throws {
        let defaults = try #require(UserDefaults(suiteName: "HuttonTests"))
        defer { defaults.removePersistentDomain(forName: "HuttonTests") }
        var state = paired()
        _ = state.tap(tag, at: now)
        let store = LockStore(defaults: defaults)
        store.save(state)
        #expect(store.load() == state)
    }

    @Test func emergencyUnlockKeepsTheTag() {
        var state = paired()
        _ = state.tap(tag, at: now)
        state.emergencyUnlock(at: now)
        #expect(!state.isLocked)
        #expect(state.pairedTag == tag)
    }

    @Test func emergencyWaitDoublesThenResets() {
        var state = paired()
        var waits: [TimeInterval] = []
        for _ in 0..<4 {
            waits.append(state.emergencyWait(at: now) / 60)
            _ = state.tap(tag, at: now)
            state.emergencyUnlock(at: now)
        }
        #expect(waits == [15, 30, 60, 60])
        let later = now.addingTimeInterval(31 * 24 * 60 * 60)
        #expect(state.emergencyWait(at: later) / 60 == 15)
    }

    @Test func passageMustBeTypedInFull() {
        #expect(EmergencyPolicy.matchesPassage(EmergencyPolicy.passage.uppercased() + " \n"))
        #expect(!EmergencyPolicy.matchesPassage(""))
        #expect(!EmergencyPolicy.matchesPassage(String(EmergencyPolicy.passage.dropLast(5))))
    }

    @Test func rejectsTagsWithRandomIDs() {
        #expect(TagCheck.hasStableID(tag))
        #expect(!TagCheck.hasStableID(Data([0x08, 1, 2, 3])))
        #expect(!TagCheck.hasStableID(Data()))
    }
}
