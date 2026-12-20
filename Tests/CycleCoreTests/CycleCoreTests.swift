import CoreGraphics
import Testing
@testable import CycleCore

@Suite struct CycleRingTests {
    /// Raising a window is all macOS lets us do to the real stack.
    private func raise(_ window: String, in stack: [String]) -> [String] {
        [window] + stack.filter { $0 != window }
    }

    @Test func visitsEveryWindowAndWrapsAround() {
        var ring = CycleRing<String>()
        var stack = ["A", "B", "C"]
        var visited: [String] = []
        for _ in 0..<6 {
            let next = ring.next(stack: stack)!
            visited.append(next)
            stack = raise(next, in: stack)
        }
        #expect(visited == ["B", "C", "A", "B", "C", "A"])
    }

    @Test func doesNothingWithFewerThanTwoWindows() {
        var ring = CycleRing<String>()
        #expect(ring.next(stack: []) == nil)
        #expect(ring.next(stack: ["A"]) == nil)
    }

    @Test func restartsWhenAnotherWindowIsFocused() {
        var ring = CycleRing<String>()
        #expect(ring.next(stack: ["A", "B", "C"]) == "B")
        #expect(ring.next(stack: ["C", "B", "A"]) == "B")
    }

    @Test func restartsWhenAWindowOpensOrCloses() {
        var ring = CycleRing<String>()
        #expect(ring.next(stack: ["A", "B", "C"]) == "B")
        #expect(ring.next(stack: ["D", "B", "A", "C"]) == "B")
        #expect(ring.next(stack: ["B", "A", "C"]) == "A")
    }

    @Test func keepsAdvancingWhenTheReportedStackIsStale() {
        var ring = CycleRing<String>()
        let stale = ["A", "B", "C"]
        #expect(ring.next(stack: stale) == "B")
        #expect(ring.next(stack: stale, trustRing: true) == "C")
        #expect(ring.next(stack: stale, trustRing: true) == "A")
    }
}

@Suite struct DisplayGeometryTests {
    private let displays = [
        CGRect(x: 0, y: 0, width: 1000, height: 800),
        CGRect(x: -1200, y: 0, width: 1200, height: 800),
    ]

    @Test func picksTheDisplayShowingMostOfTheWindow() {
        #expect(bestDisplay(for: CGRect(x: -100, y: 0, width: 500, height: 400), among: displays) == 0)
        #expect(bestDisplay(for: CGRect(x: -400, y: 0, width: 500, height: 400), among: displays) == 1)
    }

    @Test func returnsNilForAWindowOffEveryDisplay() {
        #expect(bestDisplay(for: CGRect(x: 5000, y: 0, width: 10, height: 10), among: displays) == nil)
    }
}

@Suite struct KeyComboTests {
    @Test func showsModifiersInStandardOrder() {
        let combo = KeyCombo(keyCode: 40, modifiers: [.command, .shift, .option, .control], keyName: "K")
        #expect(combo.displayName == "⌃⌥⇧⌘K")
    }

    @Test func knowsWhichHotkeysReplaceAnEverydayKey() {
        #expect(KeyCombo(keyCode: 40, modifiers: [], keyName: "K").replacesEverydayKey)
        #expect(KeyCombo(keyCode: 3, modifiers: .shift, keyName: "F").replacesEverydayKey)
        #expect(!KeyCombo(keyCode: 40, modifiers: .option, keyName: "K").replacesEverydayKey)
        #expect(!KeyCombo(keyCode: 96, modifiers: [], keyName: "F5").replacesEverydayKey)
        #expect(!KeyCombo(keyCode: 71, modifiers: [], keyName: "Num Lock").replacesEverydayKey)
    }
}

@Suite struct LockKeyRemapTests {
    private let numLockEntry = KeyMapping(from: 0x7_0000_0053, to: 0x7_0000_0085)
    private let userEntry = KeyMapping(from: 0x7_0000_0004, to: 0x7_0000_0005)

    private func combo(_ keyCode: UInt32) -> KeyCombo {
        KeyCombo(keyCode: keyCode, modifiers: .control, keyName: "Key")
    }

    @Test func listensForTheStandInInsteadOfALockKey() {
        #expect(LockKeyRemap.keyCodeToListenFor(combo(71)) == 95)
        #expect(LockKeyRemap.keyCodeToListenFor(combo(57)) == 95)
        #expect(LockKeyRemap.keyCodeToListenFor(combo(107)) == 95)
        #expect(LockKeyRemap.keyCodeToListenFor(combo(40)) == 40)
    }

    @Test func addsItsMappingAndKeepsTheUsers() {
        #expect(LockKeyRemap.mappings(for: combo(71), keeping: [userEntry]) == [userEntry, numLockEntry])
    }

    @Test func removesOnlyItsOwnMapping() {
        #expect(LockKeyRemap.mappings(for: nil, keeping: [userEntry, numLockEntry]) == [userEntry])
        #expect(LockKeyRemap.mappings(for: combo(40), keeping: [numLockEntry]) == [])
    }

    @Test func doesNotAddItsMappingTwice() {
        #expect(LockKeyRemap.mappings(for: combo(71), keeping: [numLockEntry]) == [numLockEntry])
    }
}
