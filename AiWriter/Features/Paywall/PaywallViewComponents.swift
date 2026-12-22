//
//  PaywallViewComponents.swift
//  AiWriter — Features/Paywall
//

import SwiftUI
import RevenueCat

// MARK: - Background + close

struct PaywallBackgroundView: View {
    var body: some View {
        ZStack(alignment: .top) {
            Theme.canvas
            Theme.canvasGlow.frame(height: 520)
        }
        .ignoresSafeArea()
    }
}

struct PaywallCloseButton: View {
    let action: () -> Void
    /// The circle grows with the text size, so the ✕ always fits inside it.
    @ScaledMetric(relativeTo: .subheadline) private var circle: CGFloat = 32

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.subheadline.weight(.bold))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(Theme.textSecondary)
                .frame(width: min(circle, 48), height: min(circle, 48))
                .background(Theme.card, in: Circle())
                .overlay(Circle().stroke(Theme.cardStroke, lineWidth: 1))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("Close")
    }
}

// MARK: - Hero

struct PaywallHeroView: View {
    let title: String
    let subtitle: String

    var body: some View {
        // Short on purpose: the plans should be on screen without scrolling.
        VStack(spacing: 8) {
            Text("PRO")
                .font(.caption2.weight(.heavy))
                .fontWidth(.expanded)
                .foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Theme.proGradient, in: Capsule())
                .accessibilityHidden(true)

            VStack(spacing: 4) {
                Text(title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Features

struct PaywallFeaturesView: View {
    let features: [PaywallFeature]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Two benefits per row keeps every plan above the fold; one per row at
        // accessibility text sizes so the benefit names aren't cut off.
        let count = typeSize.isAccessibilitySize ? 1 : 2
        VStack(alignment: .leading, spacing: 10) {
        Text("What you get", comment: "Paywall: heading over the list of benefits")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.textSecondary)
            .accessibilityAddTraits(.isHeader)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: count),
                  alignment: .leading, spacing: 10) {
            ForEach(features) { feature in
                HStack(spacing: 8) {
                    if !typeSize.isAccessibilitySize {
                        Image(systemName: feature.icon)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 26, height: 26)
                            .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    Text(feature.title)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .minimumScaleFactor(typeSize.isAccessibilitySize ? 1 : 0.85)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
        .shadow(color: Theme.shadowSoft, radius: 16, x: 0, y: 8)
    }
}

// MARK: - Status Section (loading / data / failure)

struct PaywallStatusSectionView: View {
    let state: PaywallStatusState
    let onManage: () -> Void

    var body: some View {
        switch state {
        case .loading:
            PaywallStatusLoadingView()
        case .data(let status):
            PaywallStatusDataView(status: status, onManage: onManage)
        case .failure(let error):
            PaywallStatusFailureView(error: error)
        }
    }
}

private struct PaywallStatusLoadingView: View {
    var body: some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text("Checking your plan…").font(.footnote).foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 24)
    }
}

private struct PaywallStatusDataView: View {
    let status: PaywallStatus
    let onManage: () -> Void

    var body: some View {
        if status.isOwnKey {
            HStack(spacing: 14) {
                Image(systemName: "key.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 44, height: 44)
                    .background(Theme.softViolet, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your plan: Own Key").font(.headline).foregroundStyle(Theme.textPrimary)
                    Text(status.renewalText ?? String(localized: "Active", comment: "Subscription status"))
                        .font(.footnote).foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 0)
                Button(action: onManage) {
                    Text("Manage", comment: "Opens the App Store page for managing the subscription")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
        } else if status.isPro {
            HStack(spacing: 14) {
                Image(systemName: "crown.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Theme.proGradient, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Key Brain Pro").font(.headline).foregroundStyle(Theme.textPrimary)
                    Text(status.renewalText ?? String(localized: "Active", comment: "Subscription status"))
                        .font(.footnote).foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 0)
                Button(action: onManage) {
                    Text("Manage", comment: "Opens the App Store page for managing the subscription")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.accent.opacity(0.3), lineWidth: 1.5))
        }
    }
}

private struct PaywallStatusFailureView: View {
    let error: Error

    var body: some View {
        Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Plans Section (loading / data / failure)

struct PaywallPlansSectionView: View {
    let state: PaywallPlansState
    let selectedID: String?
    let isPreview: Bool
    let onSelect: (PaywallPlan) -> Void
    let onRetry: () -> Void

    var body: some View {
        switch state {
        case .loading:
            PaywallPlansLoadingView()
        case .data(let plans):
            PaywallPlansDataView(plans: plans, selectedID: selectedID, isPreview: isPreview, onSelect: onSelect)
        case .failure(let error):
            PaywallPlansFailureView(error: error, onRetry: onRetry)
        }
    }
}

private struct PaywallPlansLoadingView: View {
    var body: some View {
        VStack(spacing: 12) {
            ForEach(0..<2, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Theme.card)
                    .frame(height: 76)
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
                    .overlay(ProgressView().controlSize(.small))
            }
        }
        .accessibilityLabel("Loading plans")
    }
}

private struct PaywallPlansDataView: View {
    let plans: [PaywallPlan]
    let selectedID: String?
    let isPreview: Bool
    let onSelect: (PaywallPlan) -> Void

    var body: some View {
        VStack(spacing: 10) {
            ForEach(plans.filter { !$0.isOwnKey }) { plan in
                PaywallPlanCard(plan: plan, isSelected: plan.id == selectedID) { onSelect(plan) }
            }
            let ownKeyPlans = plans.filter(\.isOwnKey)
            if !ownKeyPlans.isEmpty {
                // Always shown and promoted: the cheapest plan, and Gemini keys are free.
                VStack(alignment: .leading, spacing: 2) {
                    Label(String(localized: "Or bring your own AI key", comment: "Paywall heading over the Own Key plan"),
                          systemImage: "key.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("Gemini keys are free from Google. Use yours and pay less for every tool.",
                         comment: "Paywall line over the Own Key plan")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 6)
                .padding(.bottom, 4)
                ForEach(ownKeyPlans) { plan in
                    PaywallPlanCard(plan: plan, isSelected: plan.id == selectedID) { onSelect(plan) }
                }
            }
            if isPreview {
                Label("Preview prices. Add your RevenueCat key to sell real plans.", systemImage: "eye")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .sensoryFeedback(.selection, trigger: selectedID)

    }
}

private struct PaywallPlanCard: View {
    let plan: PaywallPlan
    let isSelected: Bool
    let onTap: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(isSelected ? Theme.accent : Theme.cardStroke, lineWidth: 2)
                        .frame(width: 24, height: 24)
                    if isSelected {
                        Circle().fill(Theme.accent).frame(width: 24, height: 24)
                        Image(systemName: "checkmark")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(.white)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(plan.title)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    if !plan.detail.isEmpty {
                        Text(plan.detail)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    // Just the length: the dates are in the timeline under the plans.
                    if let trial = plan.trialText {
                        Text(trial)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.success)
                    }
                    // At accessibility sizes the price goes under the plan name.
                    if typeSize.isAccessibilitySize { price(alignment: .leading) }
                }

                Spacer(minLength: 8)

                if !typeSize.isAccessibilitySize { price(alignment: .trailing) }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            // Room for the "Save" badge so it doesn't cover the plan name.
            .padding(.top, typeSize.isAccessibilitySize && plan.badge != nil ? 28 : 0)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isSelected ? Theme.softViolet.opacity(0.6) : Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(isSelected ? Theme.accent : Theme.cardStroke, lineWidth: isSelected ? 2 : 1)
            )
            .overlay(alignment: .topTrailing) {
                if let badge = plan.badge {
                    Text(badge)
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Theme.proGradient, in: Capsule())
                        .offset(x: -14, y: -11)
                }
            }
            .animation(.easeOut(duration: 0.2), value: isSelected)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private func price(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(plan.price)
                .font(.headline)
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
            Text(plan.period)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

private struct PaywallPlansFailureView: View {
    let error: Error
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.title3)
                .foregroundStyle(Theme.textSecondary)
            Text(error.localizedDescription)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            Button("Try again", action: onRetry)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
    }
}

// MARK: - Trial timeline

/// Today → reminder → plan starts, shown for a plan with a free trial so nobody
/// is surprised by the first charge (complaints.md #1).
struct PaywallTrialTimelineView: View {
    let plan: PaywallPlan
    @Environment(\.dynamicTypeSize) private var typeSize

    private struct Step: Identifiable {
        let id: Int
        let icon: String
        let when: String
        let what: String
    }

    private var steps: [Step] {
        guard let end = plan.trialEnds else { return [] }
        var steps = [Step(id: 0, icon: "lock.open.fill",
                          when: String(localized: "Today", comment: "Trial timeline: the day the free trial starts"),
                          what: String(localized: "Free", comment: "Trial timeline: today costs nothing"))]
        if let reminder = TrialReminder.fireDate(trialEnd: end) {
            steps.append(Step(id: 1, icon: "bell.fill",
                              when: PaywallDates.short(reminder),
                              what: String(localized: "Reminder", comment: "Trial timeline: we send a reminder the day before the trial ends")))
        }
        steps.append(Step(id: 2, icon: "creditcard.fill",
                          when: PaywallDates.short(end),
                          what: "\(plan.price)\(plan.period)"))
        return steps
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
            layout {
                ForEach(steps) { step in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: step.icon)
                            .font(.footnote)
                            .foregroundStyle(Theme.accent)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(step.when).font(.footnote.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                            Text(step.what).font(.footnote).foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .frame(maxWidth: typeSize.isAccessibilitySize ? nil : .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }
            if let end = plan.trialEnds {
                Text("Cancel before \(PaywallDates.short(end)) and you pay nothing.",
                     comment: "Under the trial timeline; the argument is the date the trial ends")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.success)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
        .accessibilityIdentifier("paywall.trialTimeline")
    }
}

// MARK: - Footer (sticky CTA + legal)

struct PaywallFooterView: View {
    let isPro: Bool
    let plan: PaywallPlan?
    let isPurchasing: Bool
    let isRestoring: Bool
    let onPurchase: () -> Void
    let onRestore: () -> Void
    let onDone: () -> Void
    /// False at accessibility text sizes: the fine print and links then sit at
    /// the end of the scrolling content, so the sticky footer stays small.
    var showsDetails: Bool = true

    var body: some View {
        VStack(spacing: 10) {
            if isPro {
                BrandButton(title: String(localized: "Start writing"), systemImage: "arrow.right", kind: .accent, action: onDone)
            } else {
                BrandButton(
                    title: plan?.trialText != nil
                        ? String(localized: "Start free trial")
                        : String(localized: "Continue", comment: "Paywall button that buys the selected plan"),
                    systemImage: nil,
                    kind: .accent,
                    isLoading: isPurchasing,
                    action: onPurchase
                )
                .disabled(plan == nil)

                if showsDetails { PaywallFinePrint(plan: plan) }
            }

            if showsDetails { PaywallLegalRow(isRestoring: isRestoring, onRestore: onRestore) }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 6)
        .background(
            Theme.canvas
                .shadow(color: Theme.shadowLifted, radius: 16, x: 0, y: -4)
                .ignoresSafeArea()
        )
    }
}

/// Terms, Privacy and Restore: in a row, or stacked at accessibility sizes.
struct PaywallLegalRow: View {
    let isRestoring: Bool
    let onRestore: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
                PaywallLegalButton(title: String(localized: "Terms of Use"), url: AppLinks.termsOfUse)
                PaywallLegalButton(title: String(localized: "Privacy Policy"), url: AppLinks.privacyPolicy)
                Button(action: onRestore) {
                    Group {
                        if isRestoring {
                            ProgressView().controlSize(.mini)
                        } else {
                            Text("Restore", comment: "Restores earlier App Store purchases")
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .frame(minHeight: 32)
                    .background(Theme.card, in: Capsule())
                    .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
                    .frame(minHeight: 44)
                }
                .disabled(isRestoring)
                .accessibilityLabel("Restore purchases")
        }
    }
}

/// Price, trial and renewal terms under the buy button.
struct PaywallFinePrint: View {
    let plan: PaywallPlan?

    var body: some View {
        Text(finePrint)
            .font(.caption)
            .foregroundStyle(Theme.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var finePrint: String {
        guard let plan else { return String(localized: "Cancel anytime.") }
        if plan.kind == .lifetime { return String(localized: "One-time purchase. No subscription.") }
        // Store price plus the localized period suffix, e.g. "$7.99/month".
        let price = "\(plan.price)\(plan.period)"
        var start = price
        if let trial = plan.trialText {
            if let end = plan.trialEndText {
                start = String(localized: "\(trial.capitalizedFirst) until \(end), then \(price)",
                               comment: "Paywall fine print: trial length, the date it ends, then the price, e.g. 3-day free trial until Dec 5, then $39.99/year")
            } else {
                start = String(localized: "\(trial.capitalizedFirst), then \(price)",
                               comment: "Paywall fine print: trial length, then the price, e.g. 3-day free trial, then $39.99/year")
            }
        }
        if plan.isOwnKey {
            return String(localized: "\(start). AI use is billed by Google or OpenAI. Cancel anytime.",
                          comment: "Paywall fine print; argument is the price or trial terms, e.g. $0.99/month")
        }
        return String(localized: "\(start). Cancel anytime.",
                      comment: "Paywall fine print; argument is the price or trial terms, e.g. $7.99/month")
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

/// Opens the Terms of Use or Privacy Policy page in Safari.
struct PaywallLegalButton: View {
    let title: String
    let url: URL

    var body: some View {
        Link(destination: url) {
            HStack(spacing: 4) {
                Text(title)
                Image(systemName: "arrow.up.right").font(.caption2.weight(.bold))
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(minHeight: 32)
            .background(Theme.softViolet, in: Capsule())
            .frame(minHeight: 44)
        }
        .accessibilityHint("Opens in Safari")
    }
}

// MARK: - Settings entry card

struct PaywallEntryCard: View {
    let isPro: Bool
    var isOwnKey: Bool = false
    /// When the user's free trial ends (nil = not on a trial).
    var trialEnds: Date? = nil
    let onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private var subtitle: String {
        if let trialEnds, isPro || isOwnKey {
            return String(localized: "Free trial · ends \(PaywallDates.long(trialEnds))",
                          comment: "Argument is a date, e.g. Dec 5, 2026")
        }
        if isPro { return String(localized: "Manage your subscription") }
        return isOwnKey ? String(localized: "Own Key plan · add Key Brain AI") : String(localized: "Unlock every tool and tone")
    }

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 14) {
                // Decorative: dropped at accessibility sizes to give the text room.
                if !typeSize.isAccessibilitySize {
                    Image(systemName: isOwnKey && !isPro ? "key.fill" : "crown.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 44, height: 44)
                        .background(.white, in: Circle())
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(isPro ? "Key Brain Pro" : (isOwnKey ? "Own Key plan" : "Upgrade to Pro"))
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(18)
            .background(Theme.proGradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Theme.accent.opacity(0.3), radius: 18, x: 0, y: 10)
        }
        .buttonStyle(PressScaleStyle())
    }
}
