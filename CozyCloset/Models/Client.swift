import SwiftUI

struct Keepsake: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let quote: String
}

enum StyleShape: String, Decodable {
    case tee, blouse, sweater, jeans, skirt, shorts, clip, tote, pearls, scarf, hat
}

struct StyleOption: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let color: String
    let shape: StyleShape
    let points: Int
    let rare: Bool?

    var isRare: Bool { rare ?? false }
    var swatch: Color { Color(hexString: color) }
}

struct StyleCategory: Decodable, Hashable {
    let name: String
    let options: [StyleOption]
}

struct StyleChallenge: Decodable, Hashable {
    let title: String
    let prompt: String
    let categories: [StyleCategory]

    var perfectScore: Int { categories.reduce(0) { $0 + ($1.options.map(\.points).max() ?? 0) } }
}

/// A client: a person whose closet you sort over a few levels, with a story and a style bonus.
struct Client: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let initial: String
    let room: String
    let avatarBg: String
    let avatarInk: String
    let skin: String
    let hair: String
    let intro: String
    let rule: String
    let outro: String
    let levelIds: [Int]
    let keepsakes: [Keepsake]
    let style: StyleChallenge

    var firstName: String { name.replacingOccurrences(of: "Grandma ", with: "").replacingOccurrences(of: "The ", with: "") }
    var lastLevelId: Int { levelIds.max() ?? 0 }
    var firstLevelId: Int { levelIds.min() ?? 0 }
}

struct ClientPack: Decodable {
    let clients: [Client]
}
