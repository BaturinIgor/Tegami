import Foundation
import Observation
import StoreKit

/// Tegami Pro: StoreKit 2. The server checks the signed transaction itself, the app only shows state.
/// Losing Pro never locks letters already explained.
@MainActor
@Observable
final class ProStore {
    static let shared = ProStore()

    static let monthlyID = "com.tegami.pro.monthly"
    static let yearlyID = "com.tegami.pro.yearly"
    static let productIDs = [monthlyID, yearlyID]

    private(set) var products: [Product] = []
    private(set) var isPro = false
    private(set) var loadFailed = false
    private(set) var trialEligible = true
    private(set) var activeExpiration: Date?
    private(set) var activeIsTrial = false
    /// Signed transaction for the server (Transaction.jwsRepresentation).
    private(set) var transactionJWS: String?
    private var updates: Task<Void, Never>?

    init() {
        if Screenshots.isActive { return }
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await self?.refresh()
            }
        }
    }

    var monthly: Product? { products.first { $0.id == Self.monthlyID } }
    var yearly: Product? { products.first { $0.id == Self.yearlyID } }

    func load() async {
        if Screenshots.isActive { return }
        do {
            products = try await Product.products(for: Self.productIDs).sorted { $0.price > $1.price }
            loadFailed = products.isEmpty
            if let sub = yearly?.subscription { trialEligible = await sub.isEligibleForIntroOffer }
        } catch {
            loadFailed = true
        }
        await refresh()
    }

    func refresh() async {
        var best: (Transaction, String)?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result, Self.productIDs.contains(t.productID), t.revocationDate == nil else { continue }
            if (t.expirationDate ?? .distantPast) > (best?.0.expirationDate ?? .distantPast) {
                best = (t, result.jwsRepresentation)
            }
        }
        isPro = best != nil
        transactionJWS = best?.1
        activeExpiration = best?.0.expirationDate
        activeIsTrial = best.map { $0.0.offer?.type == .introductory && $0.0.offer?.paymentMode == .freeTrial } ?? false
        Analytics.shared.setPlan(best == nil ? "free" : activeIsTrial ? "trial" : "pro")
    }

    static func offersFreeWeek(_ product: Product) -> Bool {
        guard let offer = product.subscription?.introductoryOffer, offer.paymentMode == .freeTrial else { return false }
        return (offer.period.unit == .week && offer.period.value == 1) || (offer.period.unit == .day && offer.period.value == 7)
    }

    enum Outcome { case purchased, cancelled, pending, failed }

    func buy(_ product: Product, source: String) async -> Outcome {
        Analytics.shared.log("purchase_started", ["item_id": product.id, "source": source])
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let t) = verification else {
                    Analytics.shared.log("purchase_failed", ["item_id": product.id, "reason": "unverified"])
                    return .failed
                }
                await t.finish()
                await refresh()
                if activeIsTrial {
                    Analytics.shared.log("trial_started", ["item_id": product.id, "source": source])
                } else {
                    Analytics.shared.purchase(product)
                }
                return .purchased
            case .userCancelled:
                Analytics.shared.log("purchase_cancelled", ["item_id": product.id])
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed
            }
        } catch {
            Analytics.shared.log("purchase_failed", ["item_id": product.id, "reason": "error"])
            return .failed
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refresh()
        Analytics.shared.log("purchase_restored", ["is_pro": isPro])
    }

    func monthlyEquivalent(of product: Product) -> String? {
        guard let period = product.subscription?.subscriptionPeriod, period.unit == .year else { return nil }
        return (product.price / Decimal(12 * period.value)).formatted(product.priceFormatStyle)
    }
}
