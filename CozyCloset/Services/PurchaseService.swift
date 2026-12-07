import StoreKit
import SwiftUI

/// In-app purchases with StoreKit 2.
/// Product IDs must match App Store Connect and `CozyCloset.storekit` (used for local testing).
/// If the store returns no products (no StoreKit config selected, no App Store Connect setup),
/// Debug builds fall back to instant mock purchases so the flows can still be tried.
@MainActor
final class PurchaseService: ObservableObject {
    enum ProductID: String, CaseIterable {
        case removeAds = "com.cozycloset.removeads"
        case starterKit = "com.cozycloset.starterkit"
        case coins1000 = "com.cozycloset.coins1000"
        case coins3000 = "com.cozycloset.coins3000"
        case coins8000 = "com.cozycloset.coins8000"

        /// Shown only when the real price could not be loaded. Coin and kit prices are placeholders.
        var fallbackPrice: String {
            switch self {
            case .removeAds: return "$4.99"
            case .starterKit: return "$2.99"
            case .coins1000: return "$1.99"
            case .coins3000: return "$4.99"
            case .coins8000: return "$9.99"
            }
        }

        var coinAmount: Int? {
            switch self {
            case .coins1000: return 1000
            case .coins3000: return 3000
            case .coins8000: return 8000
            default: return nil
            }
        }
    }

    @Published private(set) var products: [String: Product] = [:]
    @Published private(set) var usingMock = false
    @Published private(set) var busy = false
    @Published var message: String?

    private weak var store: GameStore?
    private var updates: Task<Void, Never>?

    func start(store: GameStore) {
        guard self.store == nil else { return }
        self.store = store
        updates = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                await self?.handle(result)
            }
        }
        Task { [weak self] in
            await self?.loadProducts()
            await self?.refreshEntitlements()
        }
    }

    func price(_ id: ProductID) -> String {
        products[id.rawValue]?.displayPrice ?? id.fallbackPrice
    }

    func loadProducts() async {
        do {
            let list = try await Product.products(for: ProductID.allCases.map(\.rawValue))
            products = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
            usingMock = list.isEmpty
        } catch {
            usingMock = true
        }
    }

    func buy(_ id: ProductID) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        if let product = products[id.rawValue] {
            do {
                switch try await product.purchase() {
                case .success(let verification):
                    await handle(verification)
                case .userCancelled, .pending:
                    break
                @unknown default:
                    break
                }
            } catch {
                message = "Purchase failed. Please try again."
            }
        } else {
            #if DEBUG
            grant(id)
            message = "Test purchase (no store connected)."
            #else
            message = "The store is not available right now."
            #endif
        }
    }

    func restore() async {
        busy = true
        defer { busy = false }
        try? await AppStore.sync()
        await refreshEntitlements()
        message = "Purchases restored."
    }

    private func refreshEntitlements() async {
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let t) = result, t.revocationDate == nil, let id = ProductID(rawValue: t.productID) {
                if id == .removeAds || id == .starterKit { grant(id) }
            }
        }
    }

    private func handle(_ result: VerificationResult<StoreKit.Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        if transaction.revocationDate == nil, let id = ProductID(rawValue: transaction.productID) {
            grant(id)
        }
        await transaction.finish()
    }

    private func grant(_ id: ProductID) {
        guard let store else { return }
        switch id {
        case .removeAds: store.setNoAds()
        case .starterKit: store.grantStarterKit()
        case .coins1000, .coins3000, .coins8000: store.addCoins(id.coinAmount ?? 0)
        }
    }
}
