//
//  PaywallViewModel.swift
//  AiWriter — Features/Paywall
//

import Foundation
import Combine
import UIKit
import RevenueCat

// MARK: - Models

struct PaywallStatus: Equatable {
    /// What the user had before, so the headline fits their situation.
    enum History: Equatable { case new, trialEnded, subscriptionEnded }

    let isPro: Bool
    let renewalText: String?
    var history: History = .new
    /// On the $0.99 Own Key plan (not Pro).
    var isOwnKey: Bool = false
}

struct PaywallPlan: Identifiable {
    let id: String
    let title: String
    /// e.g. "$39.99"
    let price: String
    /// e.g. "/year", or "once" for lifetime.
    let period: String
    /// e.g. "$3.33/month, billed yearly"
    let detail: String
    /// e.g. "3-day free trial" — only when the user is eligible.
    let trialText: String?
    /// e.g. "Save 58%"
    var badge: String?
    /// nil for preview plans shown before RevenueCat is configured (DEBUG only).
    let package: Package?
    /// Raw price, for comparing plans.
    let amount: Decimal
    let kind: PackageType
    /// The $0.99 Own Key plan: the user's own Gemini/ChatGPT key, no KIVO AI.
    var isOwnKey: Bool = false
    /// When the free trial would end if started now (nil = no trial).
    var trialEnds: Date? = nil

    /// "Dec 5" — the trial end date in short form.
    var trialEndText: String? { trialEnds.map(PaywallDates.short) }
}

enum PaywallDates {
    /// "Dec 5", for trial end dates.
    static func short(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    /// "Dec 5, 2026", for renewal and end dates.
    static func long(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .omitted)
    }

    /// Today plus a store period (e.g. 1 week), for when a trial started now ends.
    static func end(after value: Int, _ unit: Calendar.Component, from start: Date = Date()) -> Date? {
        Calendar.current.date(byAdding: unit, value: value, to: start)
    }
}

struct PaywallFeature: Identifiable {
    let id: String
    let icon: String
    let title: String

    static let all: [PaywallFeature] = [
        PaywallFeature(id: "tools", icon: "wand.and.stars", title: String(localized: "Every writing tool")),
        PaywallFeature(id: "tones", icon: "theatermasks",
                       title: String(localized: "All 8 tones", comment: "Paywall feature: the 8 writing tones (formal, friendly…)")),
        PaywallFeature(id: "singlish", icon: "character.bubble",
                       title: String(localized: "Singlish → English",
                                     comment: "Paywall feature. Singlish = Sinhala typed in English letters")),
        PaywallFeature(id: "keyboard", icon: "keyboard", title: String(localized: "Works in every app"))
    ]
}

enum PaywallError: LocalizedError {
    case notConfigured
    case noOfferings
    case previewOnly
    case notActivated

    var errorDescription: String? {
        switch self {
        case .notConfigured: return String(localized: "Subscriptions aren't available right now. Please try again later.")
        case .noOfferings: return String(localized: "No plans are available right now. Please try again later.")
        case .previewOnly: return String(localized: "These are preview prices. Add your RevenueCat API key to enable purchases.")
        case .notActivated:
            return String(localized: "Your purchase went through, but Pro isn't active yet. Tap Restore to try again.",
                          comment: "Restore is the Restore button on the paywall")
        }
    }
}

// MARK: - State Enums

enum PaywallStatusState {
    case loading
    case data(PaywallStatus)
    case failure(Error)
}

enum PaywallPlansState {
    case loading
    case data([PaywallPlan])
    case failure(Error)
}

// MARK: - ViewState

struct PaywallViewState {
    var status: PaywallStatusState = .loading
    var plans: PaywallPlansState = .loading
    var selectedPlanID: String? = nil
    var isPurchasing: Bool = false
    var isRestoring: Bool = false
    var message: String? = nil
    /// Becomes true when a purchase or restore grants access — the view then
    /// leaves the paywall and goes home.
    var unlocked: Bool = false
    /// Required (blocking) paywall vs. one opened from Settings / Get Pro.
    var isRequired: Bool = false
    let features: [PaywallFeature] = PaywallFeature.all

    /// True when the selected plan has a free trial for this user, so the title
    /// never promises one on a plan without it.
    var offersTrial: Bool { selectedPlan?.trialText != nil }

    private var history: PaywallStatus.History {
        if case .data(let status) = status { return status.history }
        return .new
    }

    private var isOwnKey: Bool {
        if case .data(let status) = status { return status.isOwnKey }
        return false
    }

    var headline: String {
        if isPro { return String(localized: "You're all set") }
        if isOwnKey { return String(localized: "Upgrade to Pro") }
        switch history {
        case .trialEnded:        return String(localized: "Your free trial has ended")
        case .subscriptionEnded: return String(localized: "Your subscription has ended")
        case .new:
            if selectedPlan?.isOwnKey == true, !offersTrial { return String(localized: "Use your own AI key") }
            return offersTrial ? String(localized: "Start your free trial") : String(localized: "Unlock KIVO Pro")
        }
    }

    var subheadline: String {
        if isPro { return String(localized: "Thanks for supporting KIVO. Every tool is unlocked.") }
        if isOwnKey { return String(localized: "Add KIVO AI: no API key or AI bills needed.") }
        switch history {
        case .trialEnded, .subscriptionEnded:
            return String(localized: "Subscribe to keep writing with KIVO.")
        case .new:
            return offersTrial ? String(localized: "Every AI tool, in every app. Cancel anytime.")
                               : String(localized: "Write clearly and confidently in every app.")
        }
    }

    var isPro: Bool {
        if case .data(let status) = status { return status.isPro }
        return false
    }

    var selectedPlan: PaywallPlan? {
        guard case .data(let plans) = plans else { return nil }
        return plans.first { $0.id == selectedPlanID } ?? plans.first
    }

    var isPreview: Bool {
        guard case .data(let plans) = plans else { return false }
        return plans.contains { $0.package == nil }
    }
}

// MARK: - ViewModel

@MainActor
final class PaywallViewModel: ObservableObject {

    @Published var viewState = PaywallViewState()

    private let manager = SubscriptionManager.shared

    init(isRequired: Bool = false) {
        viewState.isRequired = isRequired
    }

    #if DEBUG
    private static let usesPreviewPlans = ProcessInfo.processInfo.environment["KB_PREVIEW_PLANS"] != nil
    #endif

    func load() async {
        #if DEBUG
        if Self.usesPreviewPlans {
            viewState.status = .data(PaywallStatus(isPro: false, renewalText: nil))
            setPlans(Self.previewPlans)
            return
        }
        #endif
        guard RevenueCatConfig.isConfigured else {
            #if DEBUG
            viewState.status = .data(PaywallStatus(isPro: false, renewalText: nil))
            setPlans(Self.previewPlans)
            #else
            viewState.status = .failure(PaywallError.notConfigured)
            viewState.plans = .failure(PaywallError.notConfigured)
            #endif
            return
        }
        // Status first: it decides whether the Own Key plan is offered.
        await loadStatus()
        await loadPlans()
    }

    private func loadStatus() async {
        viewState.status = .loading
        do {
            let info = try await manager.customerInfo()
            viewState.status = .data(Self.status(from: info))
        } catch {
            viewState.status = .failure(error)
        }
    }

    private func loadPlans() async {
        viewState.plans = .loading
        do {
            guard let offering = try await manager.offerings().current,
                  !offering.availablePackages.isEmpty else {
                throw PaywallError.noOfferings
            }
            var plans: [PaywallPlan] = []
            for package in offering.availablePackages {
                let eligible = package.storeProduct.introductoryDiscount != nil
                    ? await manager.isEligibleForIntroOffer(package.storeProduct)
                    : false
                plans.append(Self.plan(from: package, trialEligible: eligible))
            }
            setPlans(plans)
        } catch {
            viewState.plans = .failure(error)
        }
    }

    /// Adds the savings badge and pre-selects the best-value plan. The Own Key
    /// plan goes last, and isn't offered to someone who already has it.
    private func setPlans(_ plans: [PaywallPlan]) {
        var plans = plans
        if case .data(let status) = viewState.status, status.isOwnKey {
            plans.removeAll(where: \.isOwnKey)
        }
        if let monthly = plans.first(where: { $0.kind == .monthly && !$0.isOwnKey }),
           let yearlyIndex = plans.firstIndex(where: { $0.kind == .annual && !$0.isOwnKey }) {
            let fullYear = monthly.amount * 12
            if fullYear > 0 {
                let ratio = NSDecimalNumber(decimal: plans[yearlyIndex].amount / fullYear).doubleValue
                let saving = Int(((1 - ratio) * 100).rounded())
                if saving > 0 {
                    plans[yearlyIndex].badge = String(localized: "Save \(saving.formatted(.percent))",
                                                      comment: "Badge on the yearly plan; argument is a percentage, e.g. 58%")
                }
            }
        }
        // Pro plans first (yearly, then by price), the Own Key plan last.
        plans.sort { lhs, rhs in
            if lhs.isOwnKey != rhs.isOwnKey { return !lhs.isOwnKey }
            if lhs.kind == .annual { return true }
            if rhs.kind == .annual { return false }
            return lhs.amount > rhs.amount
        }
        viewState.plans = .data(plans)
        // A key set up already (in onboarding): the Own Key plan is the fit.
        let ownKeyPlan = OwnKeyRouting.activeProvider() != nil ? plans.first(where: \.isOwnKey) : nil
        viewState.selectedPlanID = (ownKeyPlan ?? plans.first)?.id
    }

    // MARK: - Actions

    func select(_ plan: PaywallPlan) {
        viewState.selectedPlanID = plan.id
    }

    func purchaseSelected() {
        guard !viewState.isPurchasing, let plan = viewState.selectedPlan else { return }
        guard let package = plan.package else {
            #if DEBUG
            if Self.usesPreviewPlans {
                manager.previewPurchase(isOwnKey: plan.isOwnKey)
                viewState.unlocked = true
                return
            }
            #endif
            viewState.message = PaywallError.previewOnly.localizedDescription
            return
        }
        viewState.isPurchasing = true
        Task {
            defer { viewState.isPurchasing = false }
            do {
                guard try await manager.purchase(package) else { return }   // cancelled
                // Saved on this device: monthly or yearly, and the trial's dates, so the
                // renewal reminders can follow on from the trial.
                if let period: RenewalReminder.Period = plan.kind == .monthly ? .monthly : plan.kind == .annual ? .yearly : nil {
                    SubscriptionDates.recordPurchase(productID: package.storeProduct.productIdentifier,
                                                     period: period, trialEnd: manager.trialEndDate)
                }
                // A trial just started: ask now, so the day-before reminder can show,
                // then schedule it again (iOS drops requests added before permission).
                if manager.trialEndDate != nil {
                    await TrialReminder.requestPermission()
                    _ = try? await manager.customerInfo()
                }
                // Straight to the dashboard once access is active.
                if manager.hasAccess {
                    viewState.unlocked = true
                    return
                }
                await loadStatus()
                if manager.hasAccess {
                    viewState.unlocked = true
                } else {
                    viewState.message = PaywallError.notActivated.localizedDescription
                }
            } catch {
                viewState.message = error.localizedDescription
            }
        }
    }

    func restore() {
        guard !viewState.isRestoring else { return }
        guard RevenueCatConfig.isConfigured else {
            viewState.message = PaywallError.previewOnly.localizedDescription
            return
        }
        viewState.isRestoring = true
        Task {
            defer { viewState.isRestoring = false }
            do {
                let info = try await manager.restore()
                viewState.status = .data(Self.status(from: info))
                if manager.hasAccess {
                    viewState.unlocked = true
                } else {
                    viewState.message = String(localized: "No active subscription was found for this Apple ID.")
                }
            } catch {
                viewState.message = error.localizedDescription
            }
        }
    }

    func manageSubscription() {
        UIApplication.shared.open(AppLinks.manageSubscriptions)
    }

    // MARK: - Mapping

    private static func status(from info: CustomerInfo) -> PaywallStatus {
        let access = SubscriptionManager.access(in: info)
        let entitlement = access.entitlement
            ?? info.entitlements[RevenueCatConfig.proEntitlement]
            ?? info.entitlements.all.values.first
        let isPro = access.plan == .pro
        if access.plan == .ownKey, let entitlement {
            return PaywallStatus(isPro: false, renewalText: renewalText(entitlement), isOwnKey: true)
        }
        var renewal: String?
        if isPro, let entitlement, entitlement.expirationDate != nil {
            renewal = renewalText(entitlement)
        } else if isPro {
            renewal = String(localized: "Lifetime access")
        }
        var history: PaywallStatus.History = .new
        if let entitlement, !entitlement.isActive {
            history = entitlement.periodType == .trial ? .trialEnded : .subscriptionEnded
        }
        return PaywallStatus(isPro: isPro, renewalText: renewal, history: history)
    }

    /// "Free trial · ends Dec 5, 2026", "Renews Dec 5, 2026" or "Ends Dec 5, 2026".
    private static func renewalText(_ entitlement: EntitlementInfo) -> String? {
        guard let date = entitlement.expirationDate else { return nil }
        let formatted = PaywallDates.long(date)
        if entitlement.periodType == .trial {
            return String(localized: "Free trial · ends \(formatted)", comment: "Argument is a date, e.g. Dec 5, 2026")
        }
        return entitlement.willRenew
            ? String(localized: "Renews \(formatted)", comment: "Subscription status; argument is a date, e.g. Dec 5, 2026")
            : String(localized: "Ends \(formatted)", comment: "Subscription status; argument is a date, e.g. Dec 5, 2026")
    }

    /// The Own Key plan is promoted: the cheapest way in, and a Gemini key is
    /// free from Google. "KIVO AI not included" stays so nobody is surprised.
    static let ownKeyBadge = String(localized: "Lowest price", comment: "Badge on the Own Key plan")
    static let ownKeyDetail = String(localized: "Every tool on your own Gemini or ChatGPT key. KIVO AI not included.",
                                     comment: "Own Key plan description on the paywall")

    private static func plan(from package: Package, trialEligible: Bool) -> PaywallPlan {
        let product = package.storeProduct
        let perMonth = product.localizedPricePerMonth

        let title: String, period: String, detail: String
        switch package.packageType {
        case .annual:
            title = String(localized: "Yearly", comment: "Plan name")
            period = String(localized: "/year", comment: "Billing period shown right after a price, e.g. $39.99/year")
            detail = perMonth.map {
                String(localized: "\($0)/month, billed yearly", comment: "Argument is a monthly price, e.g. $3.33")
            } ?? String(localized: "Billed yearly")
        case .monthly:
            title = String(localized: "Monthly", comment: "Plan name")
            period = String(localized: "/month", comment: "Billing period shown right after a price, e.g. $7.99/month")
            detail = ""  // "/month" next to the price says it
        case .weekly:
            title = String(localized: "Weekly", comment: "Plan name")
            period = String(localized: "/week", comment: "Billing period shown right after a price, e.g. $1.99/week")
            detail = ""  // "/week" next to the price says it
        case .lifetime:
            title = String(localized: "Lifetime", comment: "Plan name")
            period = String(localized: "once", comment: "Billing period shown under the price of a one-time purchase")
            detail = String(localized: "Pay once, keep forever")
        default:
            title = product.localizedTitle; period = ""; detail = product.localizedDescription
        }

        var trial: String?
        var trialEnds: Date?
        if trialEligible, let intro = product.introductoryDiscount, intro.paymentMode == .freeTrial {
            let length = intro.subscriptionPeriod
            trial = trialText(length)
            trialEnds = PaywallDates.end(after: length.value * intro.numberOfPeriods, calendarUnit(length.unit))
        }

        if RevenueCatConfig.isOwnKey(packageID: package.identifier, productID: product.productIdentifier) {
            return PaywallPlan(
                id: package.identifier, title: String(localized: "Own Key", comment: "Plan name"),
                price: product.localizedPriceString,
                period: period.isEmpty
                    ? String(localized: "/month", comment: "Billing period shown right after a price, e.g. $7.99/month")
                    : period,
                detail: ownKeyDetail,
                trialText: trial, badge: ownKeyBadge,
                package: package, amount: product.price, kind: package.packageType, isOwnKey: true,
                trialEnds: trialEnds
            )
        }
        return PaywallPlan(
            id: package.identifier, title: title, price: product.localizedPriceString,
            period: period, detail: detail, trialText: trial, badge: nil,
            package: package, amount: product.price, kind: package.packageType,
            trialEnds: trialEnds
        )
    }

    private static func calendarUnit(_ unit: SubscriptionPeriod.Unit) -> Calendar.Component {
        switch unit {
        case .day: return .day
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        @unknown default: return .day
        }
    }

    /// "3-day free trial", "1-week free trial"… One whole phrase per unit so
    /// each language can word (and pluralize) it its own way.
    private static func trialText(_ length: SubscriptionPeriod) -> String {
        let count = length.value
        switch length.unit {
        case .day:
            return String(localized: "\(count)-day free trial", comment: "Length of a free trial, e.g. 3-day free trial")
        case .week:
            return String(localized: "\(count)-week free trial", comment: "Length of a free trial, e.g. 1-week free trial")
        case .month:
            return String(localized: "\(count)-month free trial", comment: "Length of a free trial, e.g. 1-month free trial")
        case .year:
            return String(localized: "\(count)-year free trial", comment: "Length of a free trial, e.g. 1-year free trial")
        @unknown default:
            return String(localized: "\(count)-period free trial", comment: "Length of a free trial in billing periods")
        }
    }

    #if DEBUG
    /// Shown only in debug builds before an API key is set, so the paywall
    /// design can be reviewed. Purchases are disabled for these.
    private static let previewPlans: [PaywallPlan] = [
        PaywallPlan(id: "preview_annual", title: "Yearly", price: "$39.99", period: "/year",
                    detail: "$3.33/month, billed yearly", trialText: "3-day free trial", badge: nil,
                    package: nil, amount: 39.99, kind: .annual, trialEnds: PaywallDates.end(after: 3, .day)),
        PaywallPlan(id: "preview_monthly", title: "Monthly", price: "$7.99", period: "/month",
                    detail: "", trialText: nil, badge: nil,
                    package: nil, amount: 7.99, kind: .monthly),
        PaywallPlan(id: "preview_own_key", title: "Own Key", price: "$0.99", period: "/month",
                    detail: ownKeyDetail,
                    trialText: nil, badge: ownKeyBadge, package: nil, amount: 0.99, kind: .custom, isOwnKey: true)
    ]
    #endif
}
