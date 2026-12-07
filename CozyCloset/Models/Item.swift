import SwiftUI

/// The six fabric colors used by folded items. Codes match `levels.json` ("blush:towel").
enum ItemColor: String, Codable, CaseIterable {
    case blush, butter, denim, sage, lilac, clay

    var fill: Color {
        switch self {
        case .blush: return Color(hex: 0xE9A7A0)
        case .butter: return Color(hex: 0xF0D27A)
        case .denim: return Color(hex: 0x6F8FB8)
        case .sage: return Color(hex: 0x9DBF9E)
        case .lilac: return Color(hex: 0xA98BB0)
        case .clay: return Color(hex: 0xD98C6A)
        }
    }

    var line: Color {
        switch self {
        case .blush: return Color(hex: 0xA85A52)
        case .butter: return Color(hex: 0xA8862A)
        case .denim: return Color(hex: 0x33527A)
        case .sage: return Color(hex: 0x4E7A50)
        case .lilac: return Color(hex: 0x6B4F6E)
        case .clay: return Color(hex: 0x8E4A2C)
        }
    }

    var displayName: String { rawValue.capitalized }
}

/// What kind of garment an item is. Client rules refer to kinds ("tops up top").
enum ItemKind: String, Codable, CaseIterable {
    case towel, top, bottom, sweater, scarf, kids

    var displayName: String {
        switch self {
        case .towel: return "towel"
        case .top: return "top"
        case .bottom: return "bottom"
        case .sweater: return "knit"
        case .scarf: return "scarf"
        case .kids: return "kids' item"
        }
    }

    var plural: String {
        switch self {
        case .towel: return "towels"
        case .top: return "tops"
        case .bottom: return "bottoms"
        case .sweater: return "knits"
        case .scarf: return "scarves"
        case .kids: return "kids' clothes"
        }
    }
}

/// One folded garment. Two items are "the same" when color and kind match.
struct Item: Hashable, Codable {
    let color: ItemColor
    let kind: ItemKind

    init(color: ItemColor, kind: ItemKind) {
        self.color = color
        self.kind = kind
    }

    init?(code: String) {
        let parts = code.split(separator: ":").map(String.init)
        guard parts.count == 2,
              let c = ItemColor(rawValue: parts[0]),
              let k = ItemKind(rawValue: parts[1]) else { return nil }
        self.init(color: c, kind: k)
    }

    var code: String { "\(color.rawValue):\(kind.rawValue)" }
    var displayName: String { "\(color.displayName) \(kind.displayName)" }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let item = Item(code: raw) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown item code \(raw)")
        }
        self = item
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(code)
    }
}

/// An entry in the laundry basket: a garment, or a hidden keepsake.
enum BasketEntry: Hashable, Decodable {
    case item(Item)
    case keepsake

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        if raw == "keepsake" {
            self = .keepsake
        } else if let item = Item(code: raw) {
            self = .item(item)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown basket entry \(raw)")
        }
    }
}
