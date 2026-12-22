//
//  PaymentRemindersViewModel.swift
//  AiWriter — Features/PaymentReminders
//
//  Settings ▸ Payment reminders: turn the reminders before a free trial ends
//  or a plan renews on or off, pick how many days before and at what time,
//  and see the ones scheduled (complaints.md #1: "charged without warning").
//

import Foundation
import UIKit
import UserNotifications
import Combine

// MARK: - Models

/// Whether iOS lets Key Brain show notifications.
enum NotificationPermission: Equatable {
    case allowed
    case notAsked
    case denied
}

/// One reminder waiting in iOS's queue.
struct UpcomingReminder: Identifiable, Equatable {
    let id: String
    let title: String
    let date: Date
}

struct PaymentReminders: Equatable {
    var settings: ReminderSettings
    var permission: NotificationPermission
    var upcoming: [UpcomingReminder]
}

// MARK: - State Enums

enum PaymentRemindersState {
    case loading
    case data(PaymentReminders)
    case failure(Error)
}

// MARK: - ViewState

struct PaymentRemindersViewState {
    var reminders: PaymentRemindersState = .loading
}

// MARK: - ViewModel

@MainActor
final class PaymentRemindersViewModel: ObservableObject {

    @Published var viewState = PaymentRemindersViewState()

    private let center = UNUserNotificationCenter.current()

    func load() async {
        viewState.reminders = .data(PaymentReminders(settings: ReminderSettings.current,
                                                     permission: await permission(),
                                                     upcoming: await upcoming()))
    }

    // MARK: Actions

    func setOn(_ isOn: Bool) {
        change { $0.isOn = isOn }
        if isOn {
            Task {
                // First time on: iOS asks now, while the reason is on screen.
                if await permission() == .notAsked { await TrialReminder.requestPermission() }
                await reschedule()
            }
        }
    }

    func setTrialDays(_ days: Int) {
        change { $0.trialDays = days }
    }

    func toggleMonthly(_ days: Int) {
        change { $0.monthlyDays = Self.toggled(days, in: $0.monthlyDays) }
    }

    func toggleYearly(_ days: Int) {
        change { $0.yearlyDays = Self.toggled(days, in: $0.yearlyDays) }
    }

    func setTime(_ date: Date) {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        change {
            $0.hour = parts.hour ?? 9
            $0.minute = parts.minute ?? 0
        }
    }

    func allowNotifications() {
        Task {
            await TrialReminder.requestPermission()
            await reschedule()
        }
    }

    func openSystemSettings() {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    // MARK: Private

    /// Saves the change, shows it at once, then schedules the reminders again.
    private func change(_ update: (inout ReminderSettings) -> Void) {
        var settings = ReminderSettings.current
        update(&settings)
        ReminderSettings.current = settings
        if case .data(var model) = viewState.reminders {
            model.settings = settings
            viewState.reminders = .data(model)
        }
        Task { await reschedule() }
    }

    /// Schedules from the latest plan (RevenueCat), then shows what's queued.
    private func reschedule() async {
        _ = try? await SubscriptionManager.shared.customerInfo()
        await load()
    }

    private static func toggled(_ days: Int, in list: [Int]) -> [Int] {
        (list.contains(days) ? list.filter { $0 != days } : list + [days]).sorted(by: >)
    }

    private func permission() async -> NotificationPermission {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: return .notAsked
        case .denied: return .denied
        default: return .allowed
        }
    }

    private func upcoming() async -> [UpcomingReminder] {
        let ids = Set(ReminderSettings.allDays.flatMap { [TrialReminder.identifier(days: $0), RenewalReminder.identifier(days: $0)] })
        return await center.pendingNotificationRequests()
            .filter { ids.contains($0.identifier) }
            .compactMap { request in
                guard let date = (request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() else { return nil }
                return UpcomingReminder(id: request.identifier, title: request.content.title, date: date)
            }
            .sorted { $0.date < $1.date }
    }
}
