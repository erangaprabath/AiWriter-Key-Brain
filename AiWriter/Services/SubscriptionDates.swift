//
//  SubscriptionDates.swift
//  AiWriter — Services
//
//  The dates of the user's plan, kept on this device: when the free trial
//  started and ends, whether it becomes a monthly or yearly plan, and the
//  paid dates once it has. Used so the renewal reminders can follow on from
//  the trial without waiting for the app to be opened. Nothing leaves the device.
//

import Foundation

struct SavedPlan: Codable, Equatable {
    var productID: String
    var period: RenewalReminder.Period
    var trialStart: Date?
    var trialEnd: Date?
    /// The latest paid charge, and the next one.
    var paidSince: Date?
    var nextCharge: Date?
}

enum SubscriptionDates {

    private static let key = "subscription.savedPlan"

    static var saved: SavedPlan? {
        get {
            guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
            return try? JSONDecoder().decode(SavedPlan.self, from: data)
        }
        set {
            UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: key)
        }
    }

    /// A plan was bought: its period, and the trial's dates if it starts with one.
    static func recordPurchase(productID: String, period: RenewalReminder.Period, trialEnd: Date?, now: Date = Date()) {
        saved = SavedPlan(productID: productID, period: period,
                          trialStart: trialEnd == nil ? nil : now, trialEnd: trialEnd,
                          paidSince: trialEnd == nil ? now : nil, nextCharge: nil)
    }

    /// The trial's latest end date, from RevenueCat.
    static func recordTrial(productID: String, trialEnd: Date?) {
        guard var plan = saved, plan.productID == productID else { return }
        plan.trialEnd = trialEnd
        saved = plan
    }

    /// Paid (after the trial, or a renewal): the charge and the next one.
    static func recordPaid(productID: String, period: RenewalReminder.Period?, paidSince: Date?, nextCharge: Date?) {
        var plan = saved?.productID == productID ? saved! : SavedPlan(productID: productID, period: period ?? .monthly)
        if let period { plan.period = period }
        plan.paidSince = paidSince
        plan.nextCharge = nextCharge
        saved = plan
    }

    /// The period of a plan bought on this device (nil for another product).
    static func period(productID: String) -> RenewalReminder.Period? {
        saved?.productID == productID ? saved?.period : nil
    }
}

private extension SavedPlan {
    init(productID: String, period: RenewalReminder.Period) {
        self.init(productID: productID, period: period, trialStart: nil, trialEnd: nil, paidSince: nil, nextCharge: nil)
    }
}
