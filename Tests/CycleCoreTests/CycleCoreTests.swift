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

    @Test func visitsOtherDisplaysLeftToRightAndWraps() {
        let three = displays + [CGRect(x: 1000, y: 0, width: 900, height: 800)]
        #expect(displaysAfter(1, among: three) == [0, 2])
        #expect(displaysAfter(0, among: three) == [2, 1])
        #expect(displaysAfter(2, among: three) == [1, 0])
        #expect(displaysAfter(0, among: displays) == [1])
        #expect(displaysAfter(0, among: [displays[0]]) == [])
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
    private let capsLock = KeyCombo(keyCode: 57, modifiers: [], keyName: "Caps Lock")
    private let numLock = KeyCombo(keyCode: 71, modifiers: [], keyName: "Num Lock")
    private let controlNumLock = KeyCombo(keyCode: 71, modifiers: .control, keyName: "Num Lock")
    private let scrollLock = KeyCombo(keyCode: 107, modifiers: [], keyName: "Scroll Lock (F14)")
    private let letter = KeyCombo(keyCode: 40, modifiers: .control, keyName: "K")

    private let numLockEntry = KeyMapping(from: 0x7_0000_0053, to: 0x7_0000_0085)
    private let userEntry = KeyMapping(from: 0x7_0000_0004, to: 0x7_0000_0005)

    @Test func givesEachLockKeyItsOwnStandIn() {
        let keyCodes = [capsLock, numLock, scrollLock].map(LockKeyRemap.keyCodeToListenFor)
        #expect(Set(keyCodes) == [93, 94, 95])
        #expect(LockKeyRemap.keyCodeToListenFor(letter) == 40)
    }

    @Test func mapsTwoLockKeysAtOnce() {
        let mappings = LockKeyRemap.mappings(for: [numLock, capsLock], keeping: [])
        #expect(mappings.count == 2)
        #expect(Set(mappings.map(\.to)).count == 2)
    }

    @Test func mapsAKeySharedByBothHotkeysOnce() {
        #expect(LockKeyRemap.mappings(for: [numLock, controlNumLock], keeping: []) == [numLockEntry])
    }

    @Test func addsItsMappingAndKeepsTheUsers() {
        #expect(LockKeyRemap.mappings(for: [numLock], keeping: [userEntry]) == [userEntry, numLockEntry])
    }

    @Test func removesOnlyItsOwnMapping() {
        #expect(LockKeyRemap.mappings(for: [], keeping: [userEntry, numLockEntry]) == [userEntry])
        #expect(LockKeyRemap.mappings(for: [letter], keeping: [numLockEntry]) == [])
    }

    @Test func doesNotAddItsMappingTwice() {
        #expect(LockKeyRemap.mappings(for: [numLock], keeping: [numLockEntry]) == [numLockEntry])
    }
}

@MainActor
@Suite struct DoublePressDetectorTests {
    /// Presses at the given times, in milliseconds, with a 200 ms wait.
    private func results(pressingAt times: [Int]) async throws -> [String] {
        var results: [String] = []
        let detector = DoublePressDetector(
            onSingle: { results.append("single") }, onDouble: { results.append("double") }
        )
        var now = 0
        for time in times {
            try await Task.sleep(for: .milliseconds(time - now))
            now = time
            detector.press(waiting: .milliseconds(200))
        }
        try await Task.sleep(for: .milliseconds(500))
        return results
    }

    @Test func reportsOnePressAfterTheWait() async throws {
        #expect(try await results(pressingAt: [0]) == ["single"])
    }

    @Test func reportsTwoQuickPressesAsOnlyADouble() async throws {
        #expect(try await results(pressingAt: [0, 60]) == ["double"])
    }

    @Test func reportsSlowPressesSeparately() async throws {
        #expect(try await results(pressingAt: [0, 500]) == ["single", "single"])
    }

    @Test func startsOverAfterADouble() async throws {
        #expect(try await results(pressingAt: [0, 60, 120]) == ["double", "single"])
    }
}
