//
//  SubscriptionManager.swift
//  AiWriter — Services
//
//  RevenueCat wrapper. Configures the SDK at launch, tracks the "keyBrainPro"
//  entitlement, and mirrors it into the shared App Group so the keyboard
//  extension can gate features without linking RevenueCat.
//

import Foundation
import Combine
import RevenueCat

enum RevenueCatConfig {
    /// Public SDK keys from RevenueCat ▸ Project ▸ API keys.
    ///
    /// Debug builds (run from Xcode) use the Test Store key, so purchases can be
    /// tried without App Store Connect. Every other build — Diawi/ad-hoc,
    /// TestFlight, App Store — must use the App Store key (`appl_…`): the
    /// RevenueCat SDK deliberately shows an alert and crashes any Release build
    /// configured with a `test_…` key, so it can never reach the App Store.
 
    static let apiKey = "appl_mfRptyFMqBofpOLSxxbeSXMYMGu"

    /// Entitlement identifier configured in the RevenueCat dashboard.
    static let proEntitlement = "keybrainpro"

    /// Entitlement for the $0.99 Own Key plan (own Gemini/ChatGPT key only,
    /// no KIVO AI). Create it in RevenueCat with exactly this identifier.
    static let ownKeyEntitlement = "keybrainownkey"

    /// The Own Key plan's package in the current offering (custom identifier).
    /// Its product is `Ownkey`; any product ID containing "ownkey" counts.
    static let ownKeyPackage = "ownKey"

    /// True for the Own Key plan's package or product.
    static func isOwnKey(packageID: String, productID: String) -> Bool {
        packageID.lowercased() == ownKeyPackage.lowercased() || isOwnKey(productID: productID)
    }

    static func isOwnKey(productID: String) -> Bool {
        productID.lowercased().contains("ownkey")
    }

    static var isConfigured: Bool { !apiKey.contains("REPLACE") }
}

/// What the user has paid for.
enum AccessPlan: Equatable {
    case none
    /// $0.99: the app with the user's own Gemini/ChatGPT key; no KIVO AI.
    case ownKey
    /// Everything, including KIVO AI (own keys too).
    case pro
}

@MainActor
final class SubscriptionManager: ObservableObject {

    static let shared = SubscriptionManager()

    @Published private(set) var plan: AccessPlan = {
        let settings = AppSettingsStore.shared
        // Builds made with everything unlocked; see TestBuild.
        if TestBuild.isActive || settings.isPro { return .pro }
        return settings.hasOwnKeyPlan ? .ownKey : .none
    }()

    /// When the current free trial ends (nil = not on a trial).
    @Published private(set) var trialEndDate: Date?

    var isPro: Bool { plan == .pro }
    var hasOwnKeyPlan: Bool { plan == .ownKey }

    /// On the Own Key plan without a key: AI tools can't run yet.
    var needsOwnKey: Bool { hasOwnKeyPlan && OwnKeyRouting.activeProvider() == nil }

    /// Access to the app: Pro or the Own Key plan (trial included). When
    /// RevenueCat isn't configured (early development) nothing is locked.
    var hasAccess: Bool { plan != .none || !RevenueCatConfig.isConfigured }

    private var listenTask: Task<Void, Never>?

    /// Call once at launch.
    func configure() {
        if TestBuild.isActive {
            // Unlock the keyboard too (it reads this from the App Group).
            AppSettingsStore.shared.isPro = true
            AppSettingsStore.shared.hasOwnKeyPlan = false
        }
        guard RevenueCatConfig.isConfigured, !Purchases.isConfigured else { return }
        #if DEBUG
        Purchases.logLevel = .debug
        #endif
        Purchases.configure(withAPIKey: RevenueCatConfig.apiKey)

        listenTask = Task { [weak self] in
            for await info in Purchases.shared.customerInfoStream {
                self?.update(with: info)
            }
        }
    }

    func customerInfo() async throws -> CustomerInfo {
        let info = try await Purchases.shared.customerInfo()
        update(with: info)
        return info
    }

    func offerings() async throws -> Offerings {
        try await Purchases.shared.offerings()
    }

    /// Returns `true` if the purchase completed (not cancelled).
    @discardableResult
    func purchase(_ package: Package) async throws -> Bool {
        let result = try await Purchases.shared.purchase(package: package)
        update(with: result.customerInfo)
        return !result.userCancelled
    }

    /// Whether this user can still get the product's free trial / intro offer.
    func isEligibleForIntroOffer(_ product: StoreProduct) async -> Bool {
        await Purchases.shared.checkTrialOrIntroDiscountEligibility(product: product) == .eligible
    }

    #if DEBUG
    /// KB_PREVIEW_PLANS=1: buying a preview plan "works", to walk through the
    /// screens after it without the App Store.
    func previewPurchase(isOwnKey: Bool) {
        plan = isOwnKey ? .ownKey : .pro
        AppSettingsStore.shared.isPro = plan == .pro
        AppSettingsStore.shared.hasOwnKeyPlan = plan == .ownKey
    }
    #endif

    func restore() async throws -> CustomerInfo {
        let info = try await Purchases.shared.restorePurchases()
        update(with: info)
        return info
    }

    /// The active entitlement and the plan it gives. The plan comes from the
    /// product that unlocked it: the `Ownkey` product means the Own Key plan,
    /// even though it shares the `keybrainpro` entitlement with Pro. An active
    /// entitlement with another name still unlocks the app, so a naming slip in
    /// the dashboard never traps a paying user.
    static func access(in info: CustomerInfo) -> (plan: AccessPlan, entitlement: EntitlementInfo?) {
        let entitlements = info.entitlements
        if let pro = entitlements[RevenueCatConfig.proEntitlement], pro.isActive {
            return (RevenueCatConfig.isOwnKey(productID: pro.productIdentifier) ? .ownKey : .pro, pro)
        }
        if let own = entitlements[RevenueCatConfig.ownKeyEntitlement], own.isActive { return (.ownKey, own) }
        let others = entitlements.active.values.sorted { $0.identifier < $1.identifier }
        if let other = others.first(where: { !RevenueCatConfig.isOwnKey(productID: $0.productIdentifier) }) {
            return (.pro, other)
        }
        if let own = others.first { return (.ownKey, own) }
        return (.none, nil)
    }

    /// The entitlement that grants access (for renewal dates and history).
    static func accessEntitlement(in info: CustomerInfo) -> EntitlementInfo? {
        access(in: info).entitlement
    }

    func update(with info: CustomerInfo) {
        let access = Self.access(in: info)
        let newPlan = TestBuild.isActive ? .pro : access.plan
        if !TestBuild.isActive, let entitlement = access.entitlement, entitlement.isActive,
           entitlement.periodType == .trial {
            trialEndDate = entitlement.expirationDate
            SubscriptionDates.recordTrial(productID: entitlement.productIdentifier, trialEnd: entitlement.expirationDate)
            // Remind the day before it bills; cancelled renewals need no reminder.
            TrialReminder.sync(trialEnd: entitlement.expirationDate, willRenew: entitlement.willRenew)
            // And before the first renewal of the plan it becomes (its period saved at purchase).
            if entitlement.willRenew, let end = entitlement.expirationDate,
               let period = SubscriptionDates.period(productID: entitlement.productIdentifier) {
                RenewalReminder.syncAfterTrial(trialEnd: end, period: period)
            } else {
                RenewalReminder.removeAll()
            }
        } else {
            trialEndDate = nil
            TrialReminder.sync(trialEnd: nil, willRenew: false)
            // Monthly: 5 days, 3 days and the day before each charge. Yearly: 7 days before.
            let paid = TestBuild.isActive ? nil : access.entitlement.flatMap { $0.isActive ? $0 : nil }
            let saved = paid.flatMap { SubscriptionDates.period(productID: $0.productIdentifier) }
            if let paid {
                SubscriptionDates.recordPaid(productID: paid.productIdentifier,
                                             period: RenewalReminder.period(purchased: paid.latestPurchaseDate, renews: paid.expirationDate) ?? saved,
                                             paidSince: paid.latestPurchaseDate, nextCharge: paid.expirationDate)
            }
            RenewalReminder.sync(renewal: paid?.expirationDate, purchased: paid?.latestPurchaseDate,
                                 willRenew: paid?.willRenew ?? false, knownPeriod: saved)
        }
        #if DEBUG
        let known = [RevenueCatConfig.proEntitlement, RevenueCatConfig.ownKeyEntitlement]
        let unknown = info.entitlements.all.keys.filter { !known.contains($0) }
        if !unknown.isEmpty {
            print("[Subscriptions] Entitlements with unexpected identifiers:", unknown.sorted(),
                  "— expected", known)
        }
        #endif
        plan = newPlan
        AppSettingsStore.shared.isPro = newPlan == .pro
        AppSettingsStore.shared.hasOwnKeyPlan = newPlan == .ownKey
    }
}
