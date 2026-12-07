import Foundation

/// All game content, loaded once from the JSON files in the app bundle.
/// Add levels or clients by editing those files; no code change needed.
final class GameContent {
    static let shared = GameContent()

    let levels: [Level]
    let clients: [Client]

    init(bundle: Bundle = .main) {
        levels = GameContent.load(LevelPack.self, "levels", bundle: bundle)?.levels.sorted { $0.id < $1.id } ?? []
        clients = GameContent.load(ClientPack.self, "clients", bundle: bundle)?.clients ?? []
    }

    private static func load<T: Decodable>(_ type: T.Type, _ name: String, bundle: Bundle) -> T? {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            assertionFailure("Missing \(name).json in bundle")
            return nil
        }
        do {
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        } catch {
            assertionFailure("Could not decode \(name).json: \(error)")
            return nil
        }
    }

    func level(_ id: Int) -> Level? { levels.first { $0.id == id } }
    func client(_ id: String) -> Client? { clients.first { $0.id == id } }
    func client(forLevel id: Int) -> Client? { clients.first { $0.levelIds.contains(id) } }
    func keepsake(_ id: String) -> Keepsake? { clients.flatMap(\.keepsakes).first { $0.id == id } }

    var allKeepsakes: [Keepsake] { clients.flatMap(\.keepsakes) }
    var lastLevelId: Int { levels.last?.id ?? 0 }
}
