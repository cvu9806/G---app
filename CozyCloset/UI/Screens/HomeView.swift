import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var router: Router

    private var nextLevel: Level? { GameContent.shared.level(store.currentLevelId) }
    private var nextClient: Client? { nextLevel.flatMap { GameContent.shared.client(forLevel: $0.id) } }
    private var keepsakesTotal: Int { GameContent.shared.allKeepsakes.count }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                HStack {
                    HStack(spacing: 8) {
                        Text("\(store.currentLevelId)")
                            .font(.ui(15, .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Theme.teal))
                        Text(rankTitle).font(.ui(14, .heavy))
                    }
                    Spacer()
                    CoinPill(coins: store.coins)
                }

                VStack(spacing: 6) {
                    Text("Cozy Closet").font(.display(40))
                    Text("Fold it. Sort it. Feel the calm.")
                        .font(.ui(16))
                        .foregroundStyle(Theme.muted)
                }
                .padding(.top, 12)

                ShelfHero()
                    .frame(height: 150)

                Label("Keepsakes \(store.data.keepsakes.count) / \(keepsakesTotal)", systemImage: "gift.fill")
                    .font(.ui(14, .heavy))
                    .foregroundStyle(Theme.terracotta)
                    .padding(.horizontal, 14)
                    .frame(height: 36)
                    .background(Capsule().fill(Theme.terracottaSoft))

                if let client = nextClient, let level = nextLevel, !store.allCleared {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            Avatar(client: client, size: 48)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("NEXT CLIENT · \(client.name.uppercased())")
                                    .font(.ui(11, .heavy)).tracking(0.5)
                                    .foregroundStyle(Theme.muted)
                                Text("\u{201C}\(client.intro)\u{201D}")
                                    .font(.ui(15).italic())
                                    .foregroundStyle(Theme.inkSoft)
                            }
                        }
                        Text("Story · Level \(level.id)")
                            .font(.ui(12, .heavy))
                            .foregroundStyle(Theme.teal)
                        Button("Help \(client.firstName)") { router.play(level.id, mode: .story) }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                    .padding(16)
                    .card()
                } else {
                    VStack(spacing: 10) {
                        Text("Every closet is sorted!").font(.display(22))
                        Text("More clients are coming soon. Replay any level in Zen mode.")
                            .font(.ui(14)).foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center)
                        Button("See clients") { router.tab = .clients }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                    .padding(16)
                    .card()
                }

                Button { router.play(zenLevelId, mode: .zen) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Theme.teal)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color(hex: 0xDDEBDD)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Zen fold").font(.ui(16, .heavy))
                            Text("No moves, just calm").font(.ui(13)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(14)
                }
                .buttonStyle(SoftButtonStyle())

                #if DEBUG
                debugTools
                #endif
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
    }

    /// Zen replays a random level the player has already reached.
    private var zenLevelId: Int {
        let reached = GameContent.shared.levels.map(\.id).filter { store.isUnlocked($0) }
        return reached.randomElement() ?? 1
    }

    private var rankTitle: String {
        switch store.currentLevelId {
        case ..<4: return "Tidy Rookie"
        case ..<10: return "Tidy Pro"
        default: return "Closet Whisperer"
        }
    }

    #if DEBUG
    private var debugTools: some View {
        HStack {
            Button("Debug: unlock all") { store.debugUnlockAll() }
            Spacer()
            Button("Debug: reset") { store.debugReset() }
        }
        .font(.ui(12, .bold))
        .foregroundStyle(Theme.muted)
        .padding(.top, 8)
    }
    #endif
}

/// Decorative open shelf on the home screen.
private struct ShelfHero: View {
    private let rows: [[Item]] = [
        [Item(color: .blush, kind: .top), Item(color: .blush, kind: .top), Item(color: .blush, kind: .top)],
        [Item(color: .sage, kind: .towel), Item(color: .sage, kind: .towel)],
        [Item(color: .denim, kind: .bottom), Item(color: .denim, kind: .bottom), Item(color: .denim, kind: .bottom)],
    ]

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, stack in
                VStack(spacing: 3) {
                    ForEach(Array(stack.enumerated()), id: \.offset) { _, item in
                        FoldedItemView(item: item, height: 24)
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, minHeight: 110, alignment: .bottom)
                .background(RoundedRectangle(cornerRadius: 14).fill(Theme.paper))
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 24).fill(Theme.wood).shadow(color: Theme.woodDark, radius: 0, y: 4))
        .accessibilityHidden(true)
    }
}
