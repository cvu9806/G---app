import SwiftUI

/// Ad placements. Names match what you would set up in AdMob / AppLovin MAX later.
enum AdPlacement: String {
    case extraShelf = "rewarded_extra_shelf"
    case doubleCoins = "rewarded_double_coins"
    case freeCoins = "rewarded_free_coins"
    case borrowRare = "rewarded_borrow_rare"
    case interstitial = "interstitial_level_end"

    var isRewarded: Bool { self != .interstitial }
}

struct AdRequest: Identifiable {
    let id = UUID()
    let placement: AdPlacement
    let completion: (Bool) -> Void
}

/// Ad entry point for the whole app. The MVP ships with a mock that shows a fake 5-second
/// ad, so every reward flow can be tested without an ad SDK or account.
///
/// To go live: keep this API, and inside `showRewarded` / `showInterstitial` call the real SDK
/// (e.g. Google Mobile Ads `RewardedAd.load` + `present`) and call `completion(true)` from its
/// reward callback. Nothing else in the app needs to change.
@MainActor
final class AdService: ObservableObject {
    @Published var current: AdRequest?

    /// Rewarded ads always stay available, even after Remove Ads (players choose them).
    func showRewarded(_ placement: AdPlacement, completion: @escaping (Bool) -> Void) {
        guard current == nil else { return }
        current = AdRequest(placement: placement, completion: completion)
    }

    func showInterstitial(noAds: Bool) {
        guard !noAds, current == nil else { return }
        current = AdRequest(placement: .interstitial) { _ in }
    }

    func finish(_ request: AdRequest, rewarded: Bool) {
        current = nil
        request.completion(rewarded)
    }
}

/// Stand-in for a real ad. Shows a countdown; a rewarded ad pays out only if watched to the end.
struct MockAdView: View {
    let request: AdRequest
    let onFinish: (Bool) -> Void
    @State private var secondsLeft = 5

    var body: some View {
        ZStack {
            Color.black.opacity(0.92).ignoresSafeArea()
            VStack(spacing: 18) {
                HStack {
                    Text(request.placement.isRewarded ? "REWARDED AD · TEST" : "AD · TEST")
                        .font(.ui(12, .heavy))
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    if secondsLeft > 0 {
                        Text("\(secondsLeft)")
                            .font(.ui(15, .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Circle().stroke(.white.opacity(0.5), lineWidth: 2))
                    } else {
                        Button {
                            onFinish(request.placement.isRewarded)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Close ad")
                    }
                }
                Spacer()
                Image(systemName: "play.rectangle.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(.white.opacity(0.85))
                Text("Your ad here")
                    .font(.display(28))
                    .foregroundStyle(.white)
                Text("This is a test ad. Connect AdMob or AppLovin MAX in AdService.swift to show real ads.")
                    .font(.ui(15))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.horizontal, 24)
                Spacer()
                if request.placement.isRewarded && secondsLeft > 0 {
                    Button("Skip (no reward)") { onFinish(false) }
                        .font(.ui(14, .bold))
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(height: 44)
                }
            }
            .padding(24)
        }
        .task {
            while secondsLeft > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                secondsLeft -= 1
            }
        }
    }
}

/// Shows the mock ad on top of whatever screen hosts it. Attach it once per presentation
/// layer (root, and the game's full-screen cover) and enable only the top-most one.
struct AdHost: ViewModifier {
    @EnvironmentObject private var ads: AdService
    let enabled: Bool

    func body(content: Content) -> some View {
        content.overlay {
            if enabled, let request = ads.current {
                MockAdView(request: request) { rewarded in
                    ads.finish(request, rewarded: rewarded)
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
    }
}

extension View {
    func adHost(enabled: Bool = true) -> some View { modifier(AdHost(enabled: enabled)) }
}
