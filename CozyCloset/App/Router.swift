import SwiftUI

enum AppTab: Hashable {
    case home, clients, closet, shop
}

struct GameLaunch: Identifiable {
    enum Stage {
        case play
        case win(LevelResult)
        case style(Client)
    }

    let id = UUID()
    let levelId: Int
    let mode: PlayMode
    var stage: Stage = .play
}

/// App-wide navigation: the selected tab and the level being played.
@MainActor
final class Router: ObservableObject {
    @Published var tab: AppTab = .home
    @Published var launch: GameLaunch?

    func play(_ levelId: Int, mode: PlayMode) {
        guard GameContent.shared.level(levelId) != nil else { return }
        launch = GameLaunch(levelId: levelId, mode: mode)
    }

    /// For screenshots and quick checks: `-screen play|win|style|clients|closet|shop`
    /// passed as a launch argument (Xcode: Edit Scheme > Run > Arguments).
    func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-screen"), i + 1 < args.count else { return }
        switch args[i + 1] {
        case "clients": tab = .clients
        case "closet": tab = .closet
        case "shop": tab = .shop
        case "play": launch = GameLaunch(levelId: 8, mode: .story)
        case "win":
            launch = GameLaunch(levelId: 8, mode: .story, stage: .win(LevelResult(
                levelId: 8, stars: 3, coins: 60, mode: .story, keepsakeId: "clip", isClientFinale: false, isFirstClear: true)))
        case "style":
            if let ava = GameContent.shared.client("ava") { launch = GameLaunch(levelId: 9, mode: .story, stage: .style(ava)) }
        default: break
        }
    }
}
