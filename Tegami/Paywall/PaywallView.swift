import StoreKit
import SwiftUI

/// Shown at the moment of need (free explanations used up) or from the home footer / Settings. Never at launch.
/// "Not now" is visible at once (guidelines 3.1.2 / 5.6). Price, period, auto-renew, Restore, Terms, Privacy always shown.
struct PaywallView: View {
    let source: String
    var embedded = false
    var finished: ((Bool) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var selected: String = ProStore.yearlyID
    @State private var buying = false
    @State private var opened = Date()
    private let store = ProStore.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack {
                    Button("Not now") { close(purchased: false) }
                    Spacer()
                }
                SealMark(size: 64)
                VStack(spacing: 8) {
                    Text(source == "scan_limit" ? LocalizedStringKey("You've used your free explanations") : LocalizedStringKey("Tegami Pro"))
                        .font(.title.bold()).multilineTextAlignment(.center)
                    Text("Never wonder what a letter from Japan wants again.")
                        .font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                VStack(alignment: .leading, spacing: 14) {
                    row("infinity", "Explain every letter you get")
                    row("globe", "In 23 languages, from Vietnamese to Nepali")
                    row("bell.badge", "Deadline reminders and calendar")
                    row("exclamationmark.shield", "Scam check on suspicious mail")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))

                if store.products.isEmpty {
                    if store.loadFailed {
                        Text("Couldn't load prices. Check your connection.").foregroundStyle(.secondary)
                        Button("Try again") { Task { await store.load() } }
                    } else {
                        ProgressView()
                    }
                } else {
                    VStack(spacing: 10) {
                        if let yearly = store.yearly { plan(yearly) }
                        if let monthly = store.monthly { plan(monthly) }
                    }
                    Button {
                        Task { await buy() }
                    } label: {
                        Group {
                            if buying { ProgressView() } else { Text(ctaTitle) }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(buying)
                    Text(verbatim: finePrint).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                HStack(spacing: 20) {
                    Button("Restore") { Task { await store.restore(); if store.isPro { close(purchased: true) } } }
                    Button("Terms") { openURL(Support.termsURL) }
                    Button("Privacy") { openURL(Support.privacyURL) }
                }
                .font(.footnote)
            }
            .padding(24)
        }
        .task {
            if store.products.isEmpty { await store.load() }
            opened = Date()
            Analytics.shared.log("paywall_shown", ["source": source, "trial_offered": trialOffered])
        }
        .analyticsScreen("paywall")
    }

    private var selectedProduct: Product? { store.products.first { $0.id == selected } }

    private var trialOffered: Bool {
        guard let yearly = store.yearly else { return false }
        return store.trialEligible && ProStore.offersFreeWeek(yearly)
    }

    private var ctaTitle: LocalizedStringKey {
        selected == ProStore.yearlyID && trialOffered ? "Try free for 7 days" : "Continue"
    }

    private var finePrint: String {
        guard let product = selectedProduct else { return "" }
        let price = product.displayPrice
        let isYearly = product.id == ProStore.yearlyID
        if isYearly && trialOffered {
            return String(localized: "7 days free, then \(price) per year. Renews automatically until cancelled. Cancel anytime in Settings at least 24 hours before the trial ends.")
        }
        return isYearly
            ? String(localized: "\(price) per year. Renews automatically until cancelled. Cancel anytime in Settings.")
            : String(localized: "\(price) per month. Renews automatically until cancelled. Cancel anytime in Settings.")
    }

    private func row(_ icon: String, _ text: LocalizedStringKey) -> some View {
        Label { Text(text) } icon: { Image(systemName: icon).foregroundStyle(Theme.accent) }
    }

    private func plan(_ product: Product) -> some View {
        let isYearly = product.id == ProStore.yearlyID
        let isSelected = selected == product.id
        return Button {
            selected = product.id
            Analytics.shared.log("paywall_plan_selected", ["item_id": product.id])
        } label: {
            HStack {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle").foregroundStyle(Theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(isYearly ? LocalizedStringKey("Yearly") : LocalizedStringKey("Monthly")).font(.headline)
                    if isYearly, let perMonth = store.monthlyEquivalent(of: product) {
                        Text("\(perMonth) per month").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: product.displayPrice).font(.headline)
                    if isYearly && trialOffered { Text("7 days free").font(.caption.bold()).foregroundStyle(Theme.accent) }
                }
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 12).strokeBorder(isSelected ? Theme.accent : Color.secondary.opacity(0.3), lineWidth: isSelected ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func buy() async {
        guard let product = selectedProduct else { return }
        buying = true
        defer { buying = false }
        if await store.buy(product, source: source) == .purchased { close(purchased: true) }
    }

    private func close(purchased: Bool) {
        Analytics.shared.log("paywall_closed", ["source": source, "purchased": purchased, "seconds": Int(Date().timeIntervalSince(opened))])
        if let finished { finished(purchased) } else { dismiss() }
    }
}
