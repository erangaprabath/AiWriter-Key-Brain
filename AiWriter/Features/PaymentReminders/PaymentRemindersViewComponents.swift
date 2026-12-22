//
//  PaymentRemindersViewComponents.swift
//  AiWriter — Features/PaymentReminders
//

import SwiftUI

/// What the Payment reminders screen can do.
struct PaymentRemindersActions {
    let onSetOn: (Bool) -> Void
    let onTrialDays: (Int) -> Void
    let onMonthly: (Int) -> Void
    let onYearly: (Int) -> Void
    let onTime: (Date) -> Void
    let onAllow: () -> Void
    let onOpenSettings: () -> Void
    let onRetry: () -> Void
}

// MARK: - Section (loading / data / failure)

struct PaymentRemindersSectionView: View {
    let state: PaymentRemindersState
    let actions: PaymentRemindersActions

    var body: some View {
        switch state {
        case .loading:
            PaymentRemindersLoadingView()
        case .data(let reminders):
            PaymentRemindersDataView(reminders: reminders, actions: actions)
        case .failure(let error):
            PaymentRemindersFailureView(error: error, onRetry: actions.onRetry)
        }
    }
}

// MARK: - Loading

private struct PaymentRemindersLoadingView: View {
    var body: some View {
        ProgressView()
            .tint(Theme.accent)
            .frame(maxWidth: .infinity, minHeight: 160)
    }
}

// MARK: - Data

private struct PaymentRemindersDataView: View {
    let reminders: PaymentReminders
    let actions: PaymentRemindersActions

    private var settings: ReminderSettings { reminders.settings }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SettingsGroup(title: String(localized: "Reminders", comment: "Payment reminders section title"),
                          footnote: String(localized: "A notification before a free trial ends or your plan renews, so a charge is never a surprise. Set on this iPhone only.",
                                           comment: "Payment reminders footnote")) {
                SettingsToggleRow(icon: "bell.badge",
                                  title: String(localized: "Payment reminders", comment: "Toggle: reminders before a trial ends or a plan renews"),
                                  subtitle: String(localized: "Before a free trial ends or your plan renews", comment: "Payment reminders toggle subtitle"),
                                  isOn: settings.isOn, onChange: actions.onSetOn)
                    .accessibilityIdentifier("reminders.toggle")
            }

            if settings.isOn {
                PaymentRemindersPermissionCard(permission: reminders.permission, actions: actions)

                PaymentRemindersChoiceGroup(
                    title: String(localized: "Free trial ends", comment: "Payment reminders: when the trial reminder comes"),
                    footnote: String(localized: "One reminder before the trial turns into a paid plan.", comment: "Payment reminders footnote"),
                    choices: ReminderSettings.trialChoices, selected: [settings.trialDays], id: "trial",
                    onTap: actions.onTrialDays)

                PaymentRemindersChoiceGroup(
                    title: String(localized: "Monthly plan renews", comment: "Payment reminders: monthly renewal reminders"),
                    footnote: String(localized: "Pick any. None picked: no reminders for monthly plans.", comment: "Payment reminders footnote"),
                    choices: ReminderSettings.monthlyChoices, selected: settings.monthlyDays, id: "monthly",
                    onTap: actions.onMonthly)

                PaymentRemindersChoiceGroup(
                    title: String(localized: "Yearly plan renews", comment: "Payment reminders: yearly renewal reminders"),
                    footnote: String(localized: "Pick any. None picked: no reminders for yearly plans.", comment: "Payment reminders footnote"),
                    choices: ReminderSettings.yearlyChoices, selected: settings.yearlyDays, id: "yearly",
                    onTap: actions.onYearly)

                PaymentRemindersTimeGroup(settings: settings, onTime: actions.onTime)
            }

            PaymentRemindersUpcomingGroup(upcoming: reminders.upcoming, isOn: settings.isOn)
        }
    }
}

/// Shown when iOS won't show the reminders: ask, or send to iOS Settings.
private struct PaymentRemindersPermissionCard: View {
    let permission: NotificationPermission
    let actions: PaymentRemindersActions

    var body: some View {
        switch permission {
        case .allowed:
            EmptyView()
        case .notAsked:
            card(text: String(localized: "Allow notifications so the reminders can reach you.", comment: "Payment reminders: notifications not asked yet"),
                 button: String(localized: "Allow notifications", comment: "Button: ask iOS for notification permission"),
                 action: actions.onAllow)
        case .denied:
            card(text: String(localized: "Notifications are off for Key Brain, so no reminders will show. Turn them on in iOS Settings.", comment: "Payment reminders: notifications denied"),
                 button: String(localized: "Open iOS Settings", comment: "Button: open Key Brain's notification settings"),
                 action: actions.onOpenSettings)
        }
    }

    private func card(text: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "bell.slash.fill").foregroundStyle(Theme.danger)
            }
            Button(button, action: action)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
                .accessibilityIdentifier("reminders.permission")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.danger.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.danger.opacity(0.3), lineWidth: 1))
    }
}

/// "7 days · 5 days · 3 days · 1 day" chips; selected ones are violet.
private struct PaymentRemindersChoiceGroup: View {
    let title: String
    let footnote: String
    let choices: [Int]
    let selected: [Int]
    let id: String
    let onTap: (Int) -> Void

    var body: some View {
        SettingsGroup(title: title, footnote: footnote) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                ForEach(choices, id: \.self) { days in
                    let isOn = selected.contains(days)
                    Button { onTap(days) } label: {
                        Text(PaymentRemindersText.daysBefore(days))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(isOn ? .white : Theme.textPrimary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(isOn ? Theme.accent : Theme.canvas, in: Capsule())
                            .overlay(Capsule().stroke(isOn ? Theme.accent : Theme.cardStroke, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                    .accessibilityIdentifier("reminders.\(id).\(days)")
                }
            }
            .padding(12)
            .sensoryFeedback(.selection, trigger: selected)
        }
    }
}

private struct PaymentRemindersTimeGroup: View {
    let settings: ReminderSettings
    let onTime: (Date) -> Void

    private var time: Date {
        Calendar.current.date(bySettingHour: settings.hour, minute: settings.minute, second: 0, of: Date()) ?? Date()
    }

    var body: some View {
        SettingsGroup(title: String(localized: "Time", comment: "Payment reminders: time of day section title")) {
            DatePicker(String(localized: "Remind me at", comment: "Payment reminders: time of day picker"),
                       selection: Binding(get: { time }, set: onTime), displayedComponents: .hourAndMinute)
                .tint(Theme.accent)
                .padding(.horizontal, 14)
                .frame(minHeight: 56)
                .accessibilityIdentifier("reminders.time")
        }
    }
}

/// The reminders actually waiting in iOS, soonest first.
private struct PaymentRemindersUpcomingGroup: View {
    let upcoming: [UpcomingReminder]
    let isOn: Bool

    var body: some View {
        SettingsGroup(title: String(localized: "Coming up", comment: "Payment reminders: scheduled reminders section title"),
                      footnote: upcoming.isEmpty ? emptyNote : nil) {
            if upcoming.isEmpty {
                Text(isOn ? String(localized: "No reminders scheduled", comment: "Payment reminders: nothing scheduled")
                          : String(localized: "Reminders are off", comment: "Payment reminders: turned off"))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                    .padding(.horizontal, 14)
            } else {
                ForEach(Array(upcoming.enumerated()), id: \.element.id) { index, reminder in
                    if index > 0 { SettingsDivider() }
                    HStack(spacing: 12) {
                        Image(systemName: "bell.fill")
                            .font(.subheadline)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(reminder.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(reminder.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 60)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var emptyNote: String? {
        isOn ? String(localized: "Reminders are set when you have a free trial or a plan that renews.",
                      comment: "Payment reminders footnote when nothing is scheduled") : nil
    }
}

enum PaymentRemindersText {
    static func daysBefore(_ days: Int) -> String {
        days == 1
            ? String(localized: "1 day", comment: "Reminder lead time chip: one day before the charge")
            : String(localized: "\(days) days", comment: "Reminder lead time chip, e.g. '5 days' before the charge")
    }
}

// MARK: - Failure

private struct PaymentRemindersFailureView: View {
    let error: Error
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(Theme.textSecondary)
            Text(error.localizedDescription)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            Button(String(localized: "Try again"), action: onRetry)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
    }
}
