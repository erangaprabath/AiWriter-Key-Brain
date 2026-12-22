//
//  TrialReminder.swift
//  AiWriter — Services
//
//  A local notification the day before a free trial turns into a paid plan,
//  5 days, 3 days and the day before each monthly plan renews, and 7 days
//  before a yearly plan renews
//  (complaints.md #1: "they charged me without warning"). Scheduled when a
//  trial starts, kept in step with RevenueCat on every update, and removed
//  when the trial ends or the user turns off renewal. Nothing leaves the device.
//

import Foundation
import UserNotifications

enum TrialReminder {

    /// The reminder before this change (one, the day before); removed on every sync.
    private static let oldIdentifier = "keybrain.trial.reminder"


    /// A reminder closer than this to now is skipped (it would arrive as the
    /// plan starts, or the trial is almost over).
    static let minimumNotice: TimeInterval = 12 * 60 * 60

    static func identifier(days: Int) -> String { "keybrain.trial.reminder.\(days)d" }

    /// The reminder still to come for a trial ending at `trialEnd` (the user's
    /// choice of days and time; none when reminders are off).
    static func reminders(trialEnd: Date, settings: ReminderSettings = .current,
                          now: Date = Date()) -> [(days: Int, date: Date)] {
        guard settings.isOn else { return [] }
        return [settings.trialDays]
            .compactMap { days in settings.fireDate(charge: trialEnd, daysBefore: days).map { (days: days, date: $0) } }
            .filter { $0.date.timeIntervalSince(now) >= minimumNotice && $0.date < trialEnd }
    }

    /// The reminder, for the paywall's timeline (nil if too late).
    static func fireDate(trialEnd: Date, now: Date = Date()) -> Date? {
        reminders(trialEnd: trialEnd, now: now).first?.date
    }

    /// Asks for notification permission (once; iOS remembers the answer).
    /// Call right after a trial starts, when the reason is obvious.
    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    /// Schedules the reminders for an active, renewing trial, or removes them.
    static func sync(trialEnd: Date?, willRenew: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [oldIdentifier] + ReminderSettings.allDays.map(identifier(days:)))
        guard let trialEnd, willRenew else { return }

        let day = trialEnd.formatted(date: .abbreviated, time: .omitted)
        for reminder in reminders(trialEnd: trialEnd) {
            let content = UNMutableNotificationContent()
            content.title = title(days: reminder.days)
            content.body = String(localized: "Your Key Brain plan starts on \(day). To avoid being charged, cancel before then in Settings ▸ Apple Account ▸ Subscriptions.",
                                  comment: "Notification body; the argument is the date the paid plan starts, e.g. Dec 22, 2026")
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: identifier(days: reminder.days), content: content, trigger: trigger))
        }
    }

    private static func title(days: Int) -> String {
        days == 1
            ? String(localized: "Your free trial ends tomorrow",
                     comment: "Notification title, sent the day before a Key Brain free trial ends")
            : String(localized: "Your free trial ends in \(days) days",
                     comment: "Notification title, sent 5 or 3 days before a Key Brain free trial ends; the number is the days left")
    }
}

/// Reminders before a plan renews (complaints.md #1: "renews without any
/// notice"): 5 days, 3 days and the day before a monthly charge, 7 days
/// before a yearly one. Scheduled for the current period on every RevenueCat
/// update; removed when renewal is turned off. Nothing leaves the device.
enum RenewalReminder {

    enum Period: String, Codable { case monthly, yearly }

    /// Every lead time used, so all of them can be removed.
    static let allLeadDays = ReminderSettings.allDays

    static func leadDays(for period: Period, settings: ReminderSettings = .current) -> [Int] {
        guard settings.isOn else { return [] }
        switch period {
        case .monthly: return settings.monthlyDays
        case .yearly: return settings.yearlyDays
        }
    }

    static func identifier(days: Int) -> String { "keybrain.renewal.reminder.\(days)d" }

    /// Monthly or yearly, from the time between this charge and the next.
    /// (Lifetime plans, and sandbox's minutes-long periods, get nil: no reminders.)
    static func period(purchased: Date?, renews: Date?) -> Period? {
        guard let purchased, let renews else { return nil }
        let days = renews.timeIntervalSince(purchased) / 86_400
        if (25...35).contains(days) { return .monthly }
        if (350...380).contains(days) { return .yearly }
        return nil
    }

    /// The reminders still to come before `renewal`, soonest first.
    static func reminders(renewal: Date, period: Period, settings: ReminderSettings = .current,
                          now: Date = Date()) -> [(days: Int, date: Date)] {
        leadDays(for: period, settings: settings)
            .compactMap { days in settings.fireDate(charge: renewal, daysBefore: days).map { (days: days, date: $0) } }
            .filter { $0.date.timeIntervalSince(now) >= TrialReminder.minimumNotice && $0.date < renewal }
            .sorted { $0.date < $1.date }
    }

    /// The first renewal after a trial: one month or one year after it ends.
    static func firstRenewal(trialEnd: Date, period: Period) -> Date? {
        Calendar.current.date(byAdding: period == .monthly ? .month : .year, value: 1, to: trialEnd)
    }

    /// Schedules this period's reminders for a renewing monthly or yearly plan, or removes them.
    /// `knownPeriod` is used when the dates alone can't tell (a plan bought on this device).
    static func sync(renewal: Date?, purchased: Date?, willRenew: Bool, knownPeriod: Period? = nil) {
        guard let renewal, willRenew, let period = period(purchased: purchased, renews: renewal) ?? knownPeriod else {
            removeAll()
            return
        }
        schedule(renewal: renewal, period: period, afterTrial: false)
    }

    /// During a renewing trial: the reminders before the first renewal of the
    /// plan it turns into, scheduled now so they come even if the app isn't
    /// opened after the trial. Worded "if you kept your plan", since the user
    /// may cancel in Settings without opening the app.
    static func syncAfterTrial(trialEnd: Date, period: Period) {
        guard let renewal = firstRenewal(trialEnd: trialEnd, period: period) else { return removeAll() }
        schedule(renewal: renewal, period: period, afterTrial: true)
    }

    static func removeAll() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allLeadDays.map(identifier(days:)))
    }

    private static func schedule(renewal: Date, period: Period, afterTrial: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allLeadDays.map(identifier(days:)))

        let day = renewal.formatted(date: .abbreviated, time: .omitted)
        for reminder in reminders(renewal: renewal, period: period) {
            let content = UNMutableNotificationContent()
            content.title = reminder.days == 1
                ? String(localized: "Your Key Brain plan renews tomorrow",
                         comment: "Notification title, the day before a plan renews")
                : String(localized: "Your Key Brain plan renews in \(reminder.days) days",
                         comment: "Notification title, 7, 5 or 3 days before a plan renews; the number is the days left")
            content.body = afterTrial
                ? String(localized: "If you kept your plan after the free trial, it renews on \(day). To stop it, cancel before then in Settings ▸ Apple Account ▸ Subscriptions.",
                         comment: "Notification body, first renewal after a free trial; the argument is the renewal date, e.g. Jan 20, 2027")
                : String(localized: "It renews on \(day). To stop it, cancel before then in Settings ▸ Apple Account ▸ Subscriptions.",
                         comment: "Notification body; the argument is the renewal date, e.g. Jan 20, 2027")
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: identifier(days: reminder.days), content: content, trigger: trigger))
        }
    }
}
