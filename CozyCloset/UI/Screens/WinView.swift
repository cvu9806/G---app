import SwiftUI

struct WinView: View {
    let result: LevelResult
    let onNext: () -> Void
    let onStyle: () -> Void
    let onHome: () -> Void

    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var ads: AdService
    @State private var doubled = false
    @State private var appeared = false

    private var level: Level? { GameContent.shared.level(result.levelId) }
    private var client: Client? { GameContent.shared.client(forLevel: result.levelId) }
    private var keepsake: Keepsake? { result.keepsakeId.flatMap { GameContent.shared.keepsake($0) } }
    private var isLastLevel: Bool { result.levelId >= GameContent.shared.lastLevelId }

    var body: some View {
        ZStack {
            Theme.linen.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    Text("LEVEL \(result.levelId) COMPLETE")
                        .font(.ui(13, .heavy))
                        .tracking(0.6)
                        .foregroundStyle(Theme.teal)
                        .padding(.top, 24)
                    Text(result.isClientFinale ? "\(client?.firstName ?? "Their") closet, sorted" : "So tidy!")
                        .font(.display(32))
                        .multilineTextAlignment(.center)

                    if result.mode == .story {
                        StarsView(stars: result.stars, size: 34)
                            .scaleEffect(appeared ? 1 : 0.4)
                            .opacity(appeared ? 1 : 0)
                    } else {
                        Label("Zen fold", systemImage: "leaf")
                            .font(.ui(15, .heavy))
                            .foregroundStyle(Theme.teal)
                    }

                    if let client {
                        HStack(alignment: .top, spacing: 12) {
                            Avatar(client: client, size: 44)
                            Text("\u{201C}\(result.isClientFinale ? client.outro : quoteLine(client))\u{201D}")
                                .font(.ui(15).italic())
                                .foregroundStyle(Theme.inkSoft)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(16)
                        .card()
                    }

                    if let keepsake {
                        HStack(spacing: 12) {
                            Image(systemName: keepsake.symbol)
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(Theme.terracotta)
                                .frame(width: 48, height: 48)
                                .background(Circle().fill(Color(hex: 0xF5D9D5)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Keepsake saved").font(.ui(12, .heavy)).foregroundStyle(Theme.terracotta)
                                Text(keepsake.name).font(.ui(16, .heavy))
                            }
                            Spacer()
                        }
                        .padding(14)
                        .card()
                    }

                    VStack(spacing: 12) {
                        HStack {
                            Text("Reward").font(.ui(15, .heavy)).foregroundStyle(Theme.muted)
                            Spacer()
                            CoinPill(coins: doubled ? result.coins * 2 : result.coins)
                        }
                        if !doubled {
                            Button {
                                ads.showRewarded(.doubleCoins) { granted in
                                    if granted {
                                        store.addCoins(result.coins)
                                        withAnimation { doubled = true }
                                    }
                                }
                            } label: {
                                Label("Watch ad · Double to \(result.coins * 2)", systemImage: "play.rectangle.fill")
                            }
                            .buttonStyle(RewardButtonStyle())
                        } else {
                            Text("Reward doubled. Thanks for watching!")
                                .font(.ui(14, .bold))
                                .foregroundStyle(Theme.teal)
                        }
                    }
                    .padding(16)
                    .card()

                    Spacer(minLength: 8)

                    if result.isClientFinale, let client {
                        Button("Style \(client.firstName)'s look", action: onStyle)
                            .buttonStyle(PrimaryButtonStyle())
                    } else if !isLastLevel {
                        Button("Next level", action: onNext)
                            .buttonStyle(PrimaryButtonStyle())
                    }
                    if isLastLevel && !result.isClientFinale {
                        Text("Chapter 1 complete! More clients are on the way.")
                            .font(.ui(15, .bold))
                            .foregroundStyle(Theme.muted)
                    }
                    Button("Home", action: onHome)
                        .font(.ui(16, .heavy))
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55).delay(0.15)) { appeared = true }
        }
    }

    private func quoteLine(_ client: Client) -> String {
        switch result.stars {
        case 3: return "Wow, you're fast. I could get used to this."
        case 2: return "Look at that. It finally makes sense."
        default: return "Much better. Thank you!"
        }
    }
}
