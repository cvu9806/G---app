import SwiftUI

/// Drives one play of one level: wraps the pure engine, adds tips, haptics and rewards.
@MainActor
final class GameSession: ObservableObject {
    @Published private(set) var engine: LevelEngine
    @Published var mode: PlayMode
    @Published private(set) var tip: String
    @Published private(set) var tipIsWarning = false
    @Published var foundKeepsake: Keepsake?
    @Published private(set) var lastPlacedShelf: Int?
    @Published private(set) var shakeShelf: Int?

    let level: Level
    let client: Client
    private let store: GameStore
    private let onSolved: (LevelResult) -> Void
    private var reported = false

    init(level: Level, client: Client, mode: PlayMode, store: GameStore, onSolved: @escaping (LevelResult) -> Void) {
        self.level = level
        self.client = client
        self.mode = mode
        self.store = store
        self.onSolved = onSolved
        self.engine = LevelEngine(level: level, keepsakeAlreadyFound: store.hasKeepsake(level.keepsakeId))
        self.tip = level.id == 1 ? "Tap the laundry basket to grab an item." : ""
    }

    var isZen: Bool { mode == .zen }
    var isStuck: Bool { engine.isStuck }

    func setMode(_ m: PlayMode) {
        mode = m
        say(m == .zen ? "Zen mode: no move count, no rush." : "Story mode: finish under par for 3 stars.")
    }

    func tapBasket() {
        switch engine.draw() {
        case .drew:
            Haptics.tap()
            say(level.id <= 2 ? "Tap the folding board to fold it." : "")
        case .keepsake(let id):
            Haptics.success()
            if let id, let k = GameContent.shared.keepsake(id) {
                store.addKeepsake(id)
                foundKeepsake = k
            }
            say("")
        case .handBusy:
            Haptics.error()
            say(engine.hand?.folded == true ? "Place the item you're holding first." : "Fold the item you're holding first.", warn: true)
        case .empty:
            say("The basket is empty. Finish sorting the shelves.")
        }
        checkSolved()
    }

    func tapBoard() {
        guard engine.fold() else {
            if engine.hand == nil { say("Grab something from the basket first.") }
            return
        }
        Haptics.fold()
        if engine.isStuck {
            say("Nowhere fits this one. Undo, or add a shelf.", warn: true)
        } else {
            say(level.id <= 2 ? "Folded! Tap a shelf to place it." : (isZen ? "Swish. Nice fold." : ""))
        }
    }

    func tapShelf(_ i: Int) {
        let result = engine.tapShelf(i)
        switch result {
        case .picked:
            Haptics.tap()
            say(level.id <= 4 ? "Tap another shelf to move it, or the same one to put it back." : "")
        case .placed:
            Haptics.place()
            lastPlacedShelf = i
            say("")
        case .returned:
            say("")
        case .needsFold:
            Haptics.error()
            say("Fold it first: tap the folding board.", warn: true)
        case .full:
            reject(i, "That shelf is full (\(engine.capacity) max).")
        case .mismatch:
            reject(i, "Only on the same item, or an empty shelf.")
        case .emptyShelf:
            if engine.hand == nil { say("Grab something from the basket first.") }
        case .invalid:
            break
        }
        checkSolved()
    }

    func undo() {
        if engine.undo() { Haptics.tap(); say("") }
    }

    func restart() {
        engine = LevelEngine(level: level, keepsakeAlreadyFound: store.hasKeepsake(level.keepsakeId))
        say("Fresh start.")
    }

    func addShelf() {
        engine.addShelf()
        Haptics.success()
        say("Extra shelf added.")
    }

    private func reject(_ shelf: Int, _ message: String) {
        Haptics.error()
        shakeShelf = shelf
        say(message, warn: true)
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            if self?.shakeShelf == shelf { self?.shakeShelf = nil }
        }
    }

    private func say(_ text: String, warn: Bool = false) {
        tip = text
        tipIsWarning = warn
    }

    private func checkSolved() {
        guard !reported, engine.isSolved else { return }
        reported = true
        Haptics.success()
        let result = store.record(level: level, moves: engine.moves, mode: mode, keepsakeFound: engine.keepsakeFound)
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 700_000_000)
            self?.onSolved(result)
        }
    }
}
