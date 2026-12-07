import Foundation

/// A client rule a finished closet must keep. "Never mix items in one stack" is always on
/// and is not listed here.
struct LevelRule: Decodable, Hashable {
    enum RuleType: String, Decodable {
        /// Every item of `kind` must sit on shelf row `row` (0 = top row).
        case kindRow
    }

    let type: RuleType
    let kind: ItemKind?
    let row: Int?

    func text(rowCount: Int) -> String {
        switch type {
        case .kindRow:
            guard let kind, let row else { return "" }
            let place: String
            if row == 0 { place = "on the top row" }
            else if row == rowCount - 1 { place = "on the bottom row" }
            else { place = "on row \(row + 1)" }
            return "\(kind.plural.prefix(1).uppercased())\(kind.plural.dropFirst()) \(place)"
        }
    }
}

/// A move in a stored solution: `from == -1` means "take the next item from the basket".
struct SolutionMove: Decodable, Hashable {
    let from: Int
    let to: Int

    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        from = try c.decode(Int.self)
        to = try c.decode(Int.self)
    }
}

/// A level, loaded from `levels.json`. Generated and checked by `Tools/gen_levels.py`.
struct Level: Decodable, Identifiable, Hashable {
    let id: Int
    let clientId: String
    let columns: Int
    let shelfCount: Int
    let capacity: Int
    let shelves: [[Item]]
    let basket: [BasketEntry]
    let rules: [LevelRule]
    let par: Int
    let keepsakeId: String?
    let solution: [SolutionMove]?

    var rowCount: Int { (shelfCount + columns - 1) / columns }
    var itemCount: Int { shelves.reduce(0) { $0 + $1.count } + basket.filter { $0 != .keepsake }.count }
}

struct LevelPack: Decodable {
    let levels: [Level]
}
