//
//  ReminderSettings.swift
//  AiWriter — Services
//
//  The user's choices for payment reminders (Settings ▸ Payment reminders):
//  on or off, how many days before each charge, and the time of day. Read by
//  TrialReminder and RenewalReminder every time they schedule.
//

import Foundation

struct ReminderSettings: Codable, Equatable {
    var isOn = true
    /// Days before a free trial ends (one choice).
    var trialDays = 1
    /// Days before a monthly / yearly plan renews (any number of them).
    var monthlyDays: [Int] = [5, 3, 1]
    var yearlyDays: [Int] = [7]
    /// When in the day they arrive (24-hour clock).
    var hour = 9
    var minute = 0

    static let trialChoices = [2, 1]
    static let monthlyChoices = [7, 5, 3, 1]
    static let yearlyChoices = [30, 14, 7, 3, 1]
    /// Every lead time any reminder can use, so all of them can be removed.
    static let allDays = Array(Set(trialChoices + monthlyChoices + yearlyChoices)).sorted(by: >)

    private static let key = "reminders.settings"

    static var current: ReminderSettings {
        get {
            guard let data = UserDefaults.standard.data(forKey: key),
                  let saved = try? JSONDecoder().decode(ReminderSettings.self, from: data) else { return ReminderSettings() }
            return saved
        }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: key) }
    }

    /// `days` before the day of `charge`, at the chosen time.
    func fireDate(charge: Date, daysBefore days: Int, calendar: Calendar = .current) -> Date? {
        guard let day = calendar.date(byAdding: .day, value: -days, to: charge) else { return nil }
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)
    }
}
