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

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 32, height: 32)
                .background(Theme.card, in: Circle())
                .overlay(Circle().stroke(Theme.cardStroke, lineWidth: 1))
                .frame(width: 44, height: 44)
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
        VStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(Theme.accent.opacity(0.28))
                    .frame(width: 100, height: 100)
                    .blur(radius: 30)
                    .frame(width: 52, height: 52)
                BrandMark(size: 52)
                Text("PRO")
                    .font(.caption2.weight(.heavy))
                    .fontWidth(.expanded)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Theme.proGradient, in: Capsule())
                    .overlay(Capsule().stroke(.white, lineWidth: 2))
                    .offset(x: 18, y: 10)
            }
            .padding(.bottom, 4)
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

    var body: some View {
        // Two benefits per row keeps every plan above the fold.
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                  alignment: .leading, spacing: 10) {
            ForEach(features) { feature in
                HStack(spacing: 8) {
                    Image(systemName: feature.icon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 26, height: 26)
                        .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text(feature.title)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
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
                    .font(.system(size: 18, weight: .semibold))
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
                    .font(.system(size: 18, weight: .semibold))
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
                HStack(spacing: 6) {
                    Image(systemName: "key.fill")
                    Text("Have your own Gemini or ChatGPT key?")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 2)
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
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(.white)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(plan.title)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(plan.detail)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                    if let trial = plan.trialText {
                        Text(plan.trialEndText.map {
                            String(localized: "\(trial) · ends \($0)",
                                   comment: "Free trial length and the date it ends, e.g. 3-day free trial · ends Dec 5")
                        } ?? trial)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.success)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 1) {
                    Text(plan.price)
                        .font(.headline)
                        .monospacedDigit()
                        .foregroundStyle(Theme.textPrimary)
                    Text(plan.period)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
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

// MARK: - Footer (sticky CTA + legal)

struct PaywallFooterView: View {
    let isPro: Bool
    let plan: PaywallPlan?
    let isPurchasing: Bool
    let isRestoring: Bool
    let onPurchase: () -> Void
    let onRestore: () -> Void
    let onDone: () -> Void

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

                Text(finePrint)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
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
                    .frame(height: 32)
                    .background(Theme.card, in: Capsule())
                    .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
                    .frame(minHeight: 44)
                }
                .disabled(isRestoring)
                .accessibilityLabel("Restore purchases")
            }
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
                Image(systemName: "arrow.up.right").font(.system(size: 9, weight: .bold))
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 12)
            .frame(height: 32)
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
                Image(systemName: isOwnKey && !isPro ? "key.fill" : "crown.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 44, height: 44)
                    .background(.white, in: Circle())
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
