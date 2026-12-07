import SwiftUI

/// Bonus after a client's last level: dress them for their big day.
struct StyleView: View {
    let client: Client
    let onDone: () -> Void

    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var ads: AdService
    @State private var tab = 0
    @State private var picks: [Int]
    @State private var borrowedRare = false
    @State private var reward: Int?

    init(client: Client, onDone: @escaping () -> Void) {
        self.client = client
        self.onDone = onDone
        // Start with the first non-rare option in each category.
        _picks = State(initialValue: client.style.categories.map { cat in cat.options.firstIndex { !$0.isRare } ?? 0 })
    }

    private var challenge: StyleChallenge { client.style }
    private func picked(_ c: Int) -> StyleOption? {
        guard challenge.categories.indices.contains(c) else { return nil }
        let opts = challenge.categories[c].options
        return opts.indices.contains(picks[c]) ? opts[picks[c]] : nil
    }
    private var score: Int { challenge.categories.indices.compactMap { picked($0)?.points }.reduce(0, +) }
    private var hearts: Int {
        let perfect = challenge.perfectScore
        if score >= perfect { return 3 }
        if score >= perfect - 1 { return 2 }
        return 1
    }
    private var wearingRare: Bool { challenge.categories.indices.contains { picked($0)?.isRare == true } }
    private var vibe: String {
        switch hearts {
        case 3: return "Perfect. This is so me!"
        case 2: return "Cute! Almost there."
        default: return "Hmm, not quite me..."
        }
    }

    var body: some View {
        ZStack {
            Theme.linen.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    VStack(spacing: 4) {
                        Text("BONUS · STYLE THE CLIENT")
                            .font(.ui(12, .heavy)).tracking(0.6)
                            .foregroundStyle(Theme.terracotta)
                        Text("\(client.firstName): \(challenge.title)")
                            .font(.display(26))
                    }
                    .padding(.top, 16)

                    HStack(alignment: .top, spacing: 10) {
                        Avatar(client: client, size: 36)
                        Text("\u{201C}\(challenge.prompt)\u{201D}")
                            .font(.ui(14).italic())
                            .foregroundStyle(Theme.inkSoft)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(14)
                    .card()

                    ZStack(alignment: .topTrailing) {
                        OutfitFigure(client: client, top: picked(0), bottom: picked(1), extra: picked(2))
                            .frame(height: 280)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 26).fill(Color(hexString: client.avatarBg).opacity(0.6)))
                            .animation(.spring(response: 0.3), value: picks)
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("\(client.firstName.uppercased())'S VIBE")
                                .font(.ui(10, .heavy)).foregroundStyle(Theme.muted)
                            HStack(spacing: 3) {
                                ForEach(0..<3, id: \.self) { i in
                                    Image(systemName: "heart.fill")
                                        .foregroundStyle(i < hearts ? Theme.heart : Theme.cardShadow)
                                }
                            }
                            Text(vibe).font(.ui(12, .heavy))
                        }
                        .padding(12)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("\(hearts) of 3 hearts. \(vibe)")
                    }

                    categoryTabs
                    optionsRow

                    if wearingRare && !borrowedRare {
                        VStack(spacing: 6) {
                            Button {
                                ads.showRewarded(.borrowRare) { granted in
                                    if granted { borrowedRare = true }
                                }
                            } label: {
                                Label("Watch ad to borrow rare pieces", systemImage: "play.rectangle.fill")
                            }
                            .buttonStyle(RewardButtonStyle())
                            Text("Rare pieces are on loan for this look.")
                                .font(.ui(12)).foregroundStyle(Theme.muted)
                        }
                    }

                    Button("Send \(client.firstName) off") {
                        let coins = store.finishStyling(client: client, hearts: hearts)
                        Haptics.success()
                        withAnimation { reward = coins }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(wearingRare && !borrowedRare)
                    .opacity(wearingRare && !borrowedRare ? 0.5 : 1)

                    Button("Skip", action: onDone)
                        .font(.ui(15, .heavy))
                        .foregroundStyle(Theme.muted)
                        .frame(minHeight: 44)
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }

            if let reward {
                ZStack {
                    Theme.ink.opacity(0.5).ignoresSafeArea()
                    VStack(spacing: 12) {
                        HStack(spacing: 4) {
                            ForEach(0..<hearts, id: \.self) { _ in
                                Image(systemName: "heart.fill").font(.system(size: 28)).foregroundStyle(Theme.heart)
                            }
                        }
                        Text("\(client.firstName) loves it!").font(.display(26))
                        CoinPill(coins: reward)
                        Button("Continue", action: onDone).buttonStyle(PrimaryButtonStyle())
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(24)
                    .background(RoundedRectangle(cornerRadius: 30).fill(Theme.paper))
                    .padding(28)
                }
                .transition(.opacity)
            }
        }
    }

    private var categoryTabs: some View {
        HStack(spacing: 0) {
            ForEach(Array(challenge.categories.enumerated()), id: \.offset) { i, cat in
                Button { tab = i } label: {
                    Text(cat.name)
                        .font(.ui(14, .heavy))
                        .foregroundStyle(tab == i ? Theme.teal : Theme.muted)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(RoundedRectangle(cornerRadius: 12).fill(tab == i ? Theme.card : .clear))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == i ? .isSelected : [])
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chip))
    }

    private var optionsRow: some View {
        let options = challenge.categories.indices.contains(tab) ? challenge.categories[tab].options : []
        return HStack(spacing: 10) {
            ForEach(Array(options.enumerated()), id: \.offset) { k, option in
                let on = picks[tab] == k
                Button {
                    picks[tab] = k
                    Haptics.tap()
                } label: {
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(option.swatch)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.ink.opacity(0.15), lineWidth: 1))
                            .frame(height: 52)
                            .overlay(alignment: .topTrailing) {
                                if option.isRare {
                                    Text("RARE")
                                        .font(.ui(9, .heavy)).foregroundStyle(.white)
                                        .padding(.horizontal, 5).padding(.vertical, 2)
                                        .background(Capsule().fill(Color(hex: 0x6B4F6E)))
                                        .offset(x: 4, y: -6)
                                }
                            }
                        Text(option.name)
                            .font(.ui(12, .heavy))
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .frame(height: 32)
                        Text(on ? "WEARING" : option.isRare ? "TRY ON" : "FROM CLOSET")
                            .font(.ui(9, .heavy))
                            .foregroundStyle(on ? Theme.teal : Theme.muted)
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(on ? Theme.teal : .clear, lineWidth: 3))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(option.name)\(option.isRare ? ", rare" : "")\(on ? ", wearing" : "")")
            }
        }
    }
}
