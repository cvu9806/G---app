import SwiftUI

struct RootView: View {
    @EnvironmentObject private var router: Router

    var body: some View {
        ZStack {
            Theme.linen.ignoresSafeArea()
            Group {
                switch router.tab {
                case .home: HomeView()
                case .clients: ClientsView()
                case .closet: ClosetView()
                case .shop: ShopView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { TabBar() }
        .adHost(enabled: router.launch == nil)
        .fullScreenCover(item: $router.launch) { launch in
            GameContainerView(launch: launch)
        }
    }
}

private struct TabBar: View {
    @EnvironmentObject private var router: Router

    var body: some View {
        HStack(spacing: 0) {
            item("Home", "house.fill", .home)
            item("Clients", "person.2.fill", .clients)
            item("My Closet", "tshirt.fill", .closet)
            item("Shop", "bag.fill", .shop)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .background(
            Theme.card
                .shadow(color: Theme.cardShadow, radius: 0, y: -2)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func item(_ title: String, _ icon: String, _ tab: AppTab) -> some View {
        let on = router.tab == tab
        return Button { router.tab = tab } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold))
                Text(title).font(.ui(11, .heavy))
            }
            .foregroundStyle(on ? Theme.teal : Theme.muted)
            .frame(maxWidth: .infinity, minHeight: 50)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Everything that happens inside a level: play, win, the style bonus, then the next level.
struct GameContainerView: View {
    let launch: GameLaunch

    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var ads: AdService
    @State private var levelId: Int
    @State private var mode: PlayMode
    @State private var stage: GameLaunch.Stage
    @State private var playToken = UUID()

    init(launch: GameLaunch) {
        self.launch = launch
        _levelId = State(initialValue: launch.levelId)
        _mode = State(initialValue: launch.mode)
        _stage = State(initialValue: launch.stage)
    }

    var body: some View {
        ZStack {
            switch stage {
            case .play:
                if let level = GameContent.shared.level(levelId), let client = GameContent.shared.client(forLevel: levelId) {
                    GameView(level: level, client: client, mode: mode, store: store,
                             onSolved: { result in withAnimation { stage = .win(result) } },
                             onExit: close)
                        .id(playToken)
                } else {
                    Button("Back", action: close)
                }
            case .win(let result):
                WinView(result: result,
                        onNext: { next(after: result.levelId) },
                        onStyle: {
                            if let c = GameContent.shared.client(forLevel: result.levelId) { withAnimation { stage = .style(c) } }
                        },
                        onHome: close)
                    .transition(.move(edge: .bottom))
            case .style(let client):
                StyleView(client: client) {
                    if client.lastLevelId < GameContent.shared.lastLevelId {
                        next(after: client.lastLevelId)
                    } else {
                        close()
                    }
                }
                .transition(.move(edge: .trailing))
            }
        }
        .adHost(enabled: true)
    }

    private func next(after id: Int) {
        let showAd = store.takeInterstitialSlot(afterLevel: id)
        guard GameContent.shared.level(id + 1) != nil else { close(); return }
        levelId = id + 1
        playToken = UUID()
        withAnimation { stage = .play }
        if showAd { ads.showInterstitial(noAds: store.noAds) }
    }

    private func close() {
        router.launch = nil
    }
}
