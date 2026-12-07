import SwiftUI

enum PlayMode: String, Codable {
    case story, zen
}

/// Everything saved between launches. Stored as JSON in UserDefaults (no backend in the MVP).
struct SaveData: Codable {
    var coins = 200
    var highestUnlocked = 1
    var stars: [Int: Int] = [:]
    var keepsakes: Set<String> = []
    var styledClients: Set<String> = []
    var ownedDecor: Set<String> = ["w0", "r0", "d0"]
    var wall = "w0"
    var rug = "r0"
    var placedDecor: Set<String> = ["d0"]
    var noAds = false
    var starterKitClaimed = false
    var shelfTokens = 0
    var freeCoinDay = ""
    var freeCoinAdsUsed = 0
    var completionsSinceInterstitial = 0
}

/// One decor item for My Closet.
struct DecorItem: Identifiable, Hashable {
    enum Slot { case wall, rug, decor }
    let id: String
    let name: String
    let color: Color
    let price: Int
    let slot: Slot

    static let catalog: [DecorItem] = [
        DecorItem(id: "w0", name: "Linen", color: Color(hex: 0xEDE3D6), price: 0, slot: .wall),
        DecorItem(id: "w1", name: "Sage", color: Color(hex: 0xD6E2D2), price: 250, slot: .wall),
        DecorItem(id: "w2", name: "Blush", color: Color(hex: 0xF2DCD6), price: 250, slot: .wall),
        DecorItem(id: "r0", name: "Oat oval", color: Color(hex: 0xE8DCC8), price: 0, slot: .rug),
        DecorItem(id: "r1", name: "Denim", color: Color(hex: 0xA9BCD6), price: 300, slot: .rug),
        DecorItem(id: "r2", name: "Peach", color: Color(hex: 0xF2C7B3), price: 300, slot: .rug),
        DecorItem(id: "d0", name: "Hamper", color: Color(hex: 0xC9A57E), price: 0, slot: .decor),
        DecorItem(id: "d1", name: "Plant", color: Color(hex: 0x9DBF9E), price: 350, slot: .decor),
        DecorItem(id: "d2", name: "Lamp", color: Color(hex: 0xF0D27A), price: 450, slot: .decor),
    ]

    static func item(_ id: String) -> DecorItem? { catalog.first { $0.id == id } }
}

struct LevelResult: Hashable {
    let levelId: Int
    let stars: Int
    let coins: Int
    let mode: PlayMode
    let keepsakeId: String?
    let isClientFinale: Bool
    let isFirstClear: Bool
}

/// Player progress and wallet. The single source of truth the screens read from.
@MainActor
final class GameStore: ObservableObject {
    static let freeCoinAdsPerDay = 5
    static let freeCoinAmount = 50

    @Published private(set) var data: SaveData {
        didSet { save() }
    }

    private let key = "cozycloset.save.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let raw = defaults.data(forKey: key), let saved = try? JSONDecoder().decode(SaveData.self, from: raw) {
            data = saved
        } else {
            data = SaveData()
        }
    }

    private func save() {
        if let raw = try? JSONEncoder().encode(data) { defaults.set(raw, forKey: key) }
    }

    // MARK: Progress

    var coins: Int { data.coins }
    var noAds: Bool { data.noAds }
    var shelfTokens: Int { data.shelfTokens }

    func isUnlocked(_ levelId: Int) -> Bool { levelId <= data.highestUnlocked }
    func stars(for levelId: Int) -> Int { data.stars[levelId] ?? 0 }
    func hasKeepsake(_ id: String?) -> Bool { id.map { data.keepsakes.contains($0) } ?? false }

    /// The next level to play in Story mode.
    var currentLevelId: Int { min(data.highestUnlocked, GameContent.shared.lastLevelId) }
    var allCleared: Bool { stars(for: GameContent.shared.lastLevelId) > 0 }

    func isUnlocked(client: Client) -> Bool { isUnlocked(client.firstLevelId) }
    func isComplete(client: Client) -> Bool { client.levelIds.allSatisfy { stars(for: $0) > 0 } }

    func record(level: Level, moves: Int, mode: PlayMode, keepsakeFound: Bool) -> LevelResult {
        let firstClear = stars(for: level.id) == 0
        let earned = mode == .zen ? 1 : LevelEngine.stars(moves: moves, par: level.par)
        let coins = (firstClear ? 30 : 10) + earned * 10
        var d = data
        d.stars[level.id] = max(d.stars[level.id] ?? 0, earned)
        d.highestUnlocked = max(d.highestUnlocked, level.id + 1)
        d.coins += coins
        if keepsakeFound, let k = level.keepsakeId { d.keepsakes.insert(k) }
        d.completionsSinceInterstitial += 1
        data = d
        let client = GameContent.shared.client(forLevel: level.id)
        return LevelResult(levelId: level.id, stars: earned, coins: coins, mode: mode,
                           keepsakeId: keepsakeFound ? level.keepsakeId : nil,
                           isClientFinale: client?.lastLevelId == level.id,
                           isFirstClear: firstClear)
    }

    func addKeepsake(_ id: String) { data.keepsakes.insert(id) }

    // MARK: Wallet

    func addCoins(_ amount: Int) { data.coins += amount }

    @discardableResult
    func spend(_ amount: Int) -> Bool {
        guard data.coins >= amount else { return false }
        data.coins -= amount
        return true
    }

    func useShelfToken() -> Bool {
        guard data.shelfTokens > 0 else { return false }
        data.shelfTokens -= 1
        return true
    }

    func finishStyling(client: Client, hearts: Int) -> Int {
        let firstTime = !data.styledClients.contains(client.id)
        let reward = firstTime ? hearts * 25 : hearts * 5
        data.styledClients.insert(client.id)
        data.coins += reward
        return reward
    }

    // MARK: Decor

    func owns(_ item: DecorItem) -> Bool { data.ownedDecor.contains(item.id) }

    func isInUse(_ item: DecorItem) -> Bool {
        switch item.slot {
        case .wall: return data.wall == item.id
        case .rug: return data.rug == item.id
        case .decor: return data.placedDecor.contains(item.id)
        }
    }

    /// Buys the item if needed, then applies or toggles it. Returns false if coins are short.
    @discardableResult
    func tapDecor(_ item: DecorItem) -> Bool {
        var d = data
        if !d.ownedDecor.contains(item.id) {
            guard d.coins >= item.price else { return false }
            d.coins -= item.price
            d.ownedDecor.insert(item.id)
        }
        switch item.slot {
        case .wall: d.wall = item.id
        case .rug: d.rug = item.id
        case .decor:
            if d.placedDecor.contains(item.id) { d.placedDecor.remove(item.id) } else { d.placedDecor.insert(item.id) }
        }
        data = d
        return true
    }

    // MARK: Ads and purchases

    private static var today: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    var freeCoinAdsLeft: Int {
        data.freeCoinDay == Self.today ? max(0, Self.freeCoinAdsPerDay - data.freeCoinAdsUsed) : Self.freeCoinAdsPerDay
    }

    func grantFreeCoinAd() {
        var d = data
        if d.freeCoinDay != Self.today {
            d.freeCoinDay = Self.today
            d.freeCoinAdsUsed = 0
        }
        guard d.freeCoinAdsUsed < Self.freeCoinAdsPerDay else { return }
        d.freeCoinAdsUsed += 1
        d.coins += Self.freeCoinAmount
        data = d
    }

    /// Interstitial after every 3rd completed level, from level 4 on, unless Remove Ads is owned.
    func takeInterstitialSlot(afterLevel levelId: Int) -> Bool {
        guard !data.noAds, levelId >= 4, data.completionsSinceInterstitial >= 3 else { return false }
        data.completionsSinceInterstitial = 0
        return true
    }

    func setNoAds() { data.noAds = true }

    func grantStarterKit() {
        guard !data.starterKitClaimed else { return }
        var d = data
        d.starterKitClaimed = true
        d.coins += 2000
        d.shelfTokens += 3
        data = d
    }

    var starterKitClaimed: Bool { data.starterKitClaimed }

    #if DEBUG
    func debugReset() { data = SaveData() }
    func debugUnlockAll() {
        var d = data
        d.highestUnlocked = GameContent.shared.lastLevelId
        d.coins += 2000
        data = d
    }
    #endif
}
