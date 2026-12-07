import Foundation

/// The item the player is holding: drawn from the basket (needs folding first)
/// or lifted off a shelf (already folded).
struct Hand: Equatable {
    enum Source: Equatable {
        case basket
        case shelf(Int)
    }

    let item: Item
    let source: Source
    var folded: Bool
}

/// Pure puzzle rules, no UI. Kept in sync with `Tools/gen_levels.py`, which uses the same
/// rules to prove every level can be solved. Unit tests replay the stored solutions here.
struct LevelEngine {
    enum DrawResult: Equatable {
        case drew(Item)
        case keepsake(String?)
        case handBusy
        case empty
    }

    enum TapResult: Equatable {
        case picked, placed, returned, needsFold, full, mismatch, emptyShelf, invalid
    }

    private struct Snapshot {
        let shelves: [[Item]]
        let basketIndex: Int
        let moves: Int
    }

    let level: Level
    private(set) var shelves: [[Item]]
    private(set) var basketIndex = 0
    private(set) var hand: Hand?
    private(set) var moves = 0
    private(set) var keepsakeFound: Bool
    private(set) var extraShelves = 0
    private var history: [Snapshot] = []
    private var pending: Snapshot?

    init(level: Level, keepsakeAlreadyFound: Bool = false) {
        self.level = level
        self.shelves = level.shelves
        while shelves.count < level.shelfCount { shelves.append([]) }
        self.keepsakeFound = keepsakeAlreadyFound
    }

    var capacity: Int { level.capacity }
    var columns: Int { level.columns }
    var canUndo: Bool { hand != nil || !history.isEmpty }

    /// Basket entries still to come, counting a keepsake only until it is found.
    var basketRemaining: Int {
        guard basketIndex < level.basket.count else { return 0 }
        return level.basket[basketIndex...].filter { entry in
            if case .item = entry { return true }
            return !keepsakeFound
        }.count
    }

    /// The entry the player would get by tapping the basket now.
    var nextEntry: BasketEntry? {
        var i = basketIndex
        while i < level.basket.count {
            if level.basket[i] == .keepsake && keepsakeFound { i += 1; continue }
            return level.basket[i]
        }
        return nil
    }

    func row(of shelf: Int) -> Int { shelf / columns }

    func canPlace(_ item: Item, on shelf: Int) -> Bool {
        guard shelves.indices.contains(shelf) else { return false }
        let stack = shelves[shelf]
        return stack.count < capacity && (stack.last == nil || stack.last == item)
    }

    // MARK: - Actions

    mutating func draw() -> DrawResult {
        guard hand == nil else { return .handBusy }
        skipFoundKeepsakes()
        guard basketIndex < level.basket.count else { return .empty }
        switch level.basket[basketIndex] {
        case .keepsake:
            basketIndex += 1
            keepsakeFound = true
            return .keepsake(level.keepsakeId)
        case .item(let item):
            pending = snapshot()
            basketIndex += 1
            hand = Hand(item: item, source: .basket, folded: false)
            return .drew(item)
        }
    }

    @discardableResult
    mutating func fold() -> Bool {
        guard var h = hand, !h.folded else { return false }
        h.folded = true
        hand = h
        return true
    }

    mutating func tapShelf(_ i: Int) -> TapResult {
        guard shelves.indices.contains(i) else { return .invalid }
        guard let h = hand else {
            guard let top = shelves[i].last else { return .emptyShelf }
            pending = snapshot()
            shelves[i].removeLast()
            hand = Hand(item: top, source: .shelf(i), folded: true)
            return .picked
        }
        if !h.folded { return .needsFold }
        if h.source == .shelf(i) {
            shelves[i].append(h.item)
            hand = nil
            pending = nil
            return .returned
        }
        if shelves[i].count >= capacity { return .full }
        if let last = shelves[i].last, last != h.item { return .mismatch }
        shelves[i].append(h.item)
        hand = nil
        moves += 1
        if let p = pending { history.append(p) }
        pending = nil
        return .placed
    }

    /// Puts a held item back where it came from.
    mutating func cancelHand() {
        guard let h = hand else { return }
        switch h.source {
        case .shelf(let s): shelves[s].append(h.item)
        case .basket: basketIndex = pending?.basketIndex ?? max(0, basketIndex - 1)
        }
        hand = nil
        pending = nil
    }

    /// Undo puts back a held item, or else reverses the last placement. No move penalty.
    @discardableResult
    mutating func undo() -> Bool {
        if hand != nil {
            cancelHand()
            return true
        }
        guard let s = history.popLast() else { return false }
        shelves = s.shelves
        while shelves.count < level.shelfCount + extraShelves { shelves.append([]) }
        basketIndex = s.basketIndex
        moves = s.moves
        return true
    }

    mutating func addShelf() {
        shelves.append([])
        extraShelves += 1
    }

    // MARK: - State

    /// "Never mix items in one stack."
    var noMixing: Bool { shelves.allSatisfy { stack in stack.allSatisfy { $0 == stack.first } } }

    func isSatisfied(_ rule: LevelRule) -> Bool {
        switch rule.type {
        case .kindRow:
            guard let kind = rule.kind, let row = rule.row else { return true }
            for (i, stack) in shelves.enumerated() where stack.contains(where: { $0.kind == kind }) {
                if self.row(of: i) != row { return false }
            }
            return true
        }
    }

    var isSolved: Bool {
        guard hand == nil, nextEntry == nil else { return false }
        let stacksDone = shelves.allSatisfy { stack in
            stack.isEmpty || (stack.count == capacity && stack.allSatisfy { $0 == stack[0] })
        }
        return stacksDone && level.rules.allSatisfy(isSatisfied)
    }

    /// The held basket item fits nowhere. The player needs Undo, Restart or an extra shelf.
    var isStuck: Bool {
        guard let h = hand, h.folded, h.source == .basket else { return false }
        return !shelves.indices.contains { canPlace(h.item, on: $0) }
    }

    /// Items sitting in finished stacks (full, one kind, right row). Shown in Zen mode.
    var sortedItemCount: Int {
        shelves.enumerated().reduce(0) { total, pair in
            let (i, stack) = pair
            guard stack.count == capacity, stack.allSatisfy({ $0 == stack[0] }) else { return total }
            let rowOK = level.rules.allSatisfy { rule in
                guard rule.type == .kindRow, rule.kind == stack[0].kind, let r = rule.row else { return true }
                return row(of: i) == r
            }
            return rowOK ? total + stack.count : total
        }
    }

    static func stars(moves: Int, par: Int) -> Int {
        if moves <= par { return 3 }
        if moves <= par + max(3, par / 2) { return 2 }
        return 1
    }

    // MARK: - Private

    private func snapshot() -> Snapshot {
        Snapshot(shelves: shelves, basketIndex: basketIndex, moves: moves)
    }

    private mutating func skipFoundKeepsakes() {
        while basketIndex < level.basket.count, level.basket[basketIndex] == .keepsake, keepsakeFound {
            basketIndex += 1
        }
    }
}
