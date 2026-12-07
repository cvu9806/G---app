import SwiftUI

struct ShopView: View {
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var ads: AdService
    @EnvironmentObject private var purchases: PurchaseService

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Shop").font(.display(32))
                    Spacer()
                    CoinPill(coins: store.coins)
                }
                if purchases.usingMock {
                    Text("Test store: purchases are simulated until the App Store products are set up.")
                        .font(.ui(12, .bold))
                        .foregroundStyle(Theme.muted)
                }

                // Remove Ads
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "nosign")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Theme.teal)
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(Color(hex: 0xDDEBDD)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Remove Ads").font(.ui(18, .heavy))
                            Text("No pop-up ads, ever. Bonus ads stay optional.")
                                .font(.ui(13)).foregroundStyle(Theme.muted)
                        }
                    }
                    Button(store.noAds ? "Purchased. Enjoy the calm!" : purchases.price(.removeAds)) {
                        Task { await purchases.buy(.removeAds) }
                    }
                    .buttonStyle(PrimaryButtonStyle(height: 50))
                    .disabled(store.noAds || purchases.busy)
                }
                .padding(16)
                .card()

                // Starter kit
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("ONE TIME").font(.ui(10, .heavy)).foregroundStyle(.white)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(Theme.terracotta))
                        Spacer()
                    }
                    Text("Starter Closet Kit").font(.ui(18, .heavy))
                    Text("2,000 coins and 3 extra-shelf tokens")
                        .font(.ui(13)).foregroundStyle(Theme.muted)
                    Button(store.starterKitClaimed ? "Owned" : purchases.price(.starterKit)) {
                        Task { await purchases.buy(.starterKit) }
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.terracotta, shadow: Theme.terracottaInk, height: 50))
                    .disabled(store.starterKitClaimed || purchases.busy)
                }
                .padding(16)
                .card(fill: Theme.terracottaSoft)

                Text("Coins").font(.ui(16, .heavy)).padding(.top, 4)
                HStack(spacing: 10) {
                    coinPack(.coins1000)
                    coinPack(.coins3000)
                    coinPack(.coins8000)
                }

                // Free coins
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Free coins").font(.ui(16, .heavy))
                        Text("Watch a short video · \(store.freeCoinAdsLeft) left today")
                            .font(.ui(13)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Button("+\(GameStore.freeCoinAmount)") {
                        ads.showRewarded(.freeCoins) { granted in
                            if granted { store.grantFreeCoinAd() }
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.terracotta, shadow: Theme.terracottaInk, height: 44))
                    .frame(width: 90)
                    .disabled(store.freeCoinAdsLeft == 0)
                    .opacity(store.freeCoinAdsLeft == 0 ? 0.5 : 1)
                }
                .padding(16)
                .card()

                if let message = purchases.message {
                    Text(message).font(.ui(13, .bold)).foregroundStyle(Theme.teal)
                }

                Button("Restore purchases") { Task { await purchases.restore() } }
                    .font(.ui(14, .heavy))
                    .foregroundStyle(Theme.teal)
                    .frame(maxWidth: .infinity, minHeight: 44)
                Text("Prices are shown in your local currency.")
                    .font(.ui(12)).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }

    private func coinPack(_ id: PurchaseService.ProductID) -> some View {
        Button { Task { await purchases.buy(id) } } label: {
            VStack(spacing: 6) {
                Circle().fill(Color(hex: 0xF0D27A))
                    .overlay(Circle().stroke(Color(hex: 0xA8862A), lineWidth: 3))
                    .frame(width: 34, height: 34)
                Text((id.coinAmount ?? 0).formatted()).font(.ui(16, .heavy))
                Text(purchases.price(id))
                    .font(.ui(13, .heavy))
                    .foregroundStyle(Theme.teal)
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 110)
            .background(RoundedRectangle(cornerRadius: 18).fill(Theme.card).shadow(color: Theme.cardShadow, radius: 0, y: 3))
        }
        .buttonStyle(.plain)
        .disabled(purchases.busy)
        .accessibilityLabel("\(id.coinAmount ?? 0) coins for \(purchases.price(id))")
    }
}
