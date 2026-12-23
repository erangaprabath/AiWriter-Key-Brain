//
//  KeyboardGuideViewComponents.swift
//  AiWriter — Features/KeyboardGuide
//

import SwiftUI

// MARK: - One guide

struct KeyboardGuidePageView: View {
    let guide: KeyboardGuide
    let status: KeyboardSetupStatusState
    let content: KeyboardGuideContent
    let onConfirming: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            ScreenHeader(
                pill: String(localized: "Guide \(guide.rawValue) of \(KeyboardGuide.allCases.count)", comment: "Keyboard setup: which of the two guides this is, e.g. Guide 1 of 2"),
                title: title,
                subtitle: subtitle
            )
            KeyboardGuideStatusSectionView(guide: guide, state: status, onConfirming: onConfirming)
            switch guide {
            case .addKeyboard:
                KeyboardGuideStepsView(steps: content.addSteps)
                KeyboardGuideTipsView(tips: content.addTips)
            case .fullAccess:
                KeyboardGuideStepsView(steps: content.fullAccessSteps)
                KeyboardGuideFullAccessView(uses: content.fullAccessUses, neverCollected: content.neverCollected)
                KeyboardGuideTipsView(tips: content.useTips)
            }
        }
    }

    private var title: String {
        switch guide {
        case .addKeyboard: return String(localized: "Add the KIVO keyboard")
        case .fullAccess: return String(localized: "Allow Full Access")
        }
    }

    private var subtitle: String {
        switch guide {
        case .addKeyboard: return String(localized: "Use KIVO's AI tools in every app — Messages, Mail, WhatsApp and more.")
        case .fullAccess: return String(localized: "The keyboard needs it to reach the AI. Your text is only sent when you tap a tool.", comment: "Under the title Allow Full Access")
        }
    }
}

// MARK: - Status Section (loading / data / failure)

struct KeyboardGuideStatusSectionView: View {
    let guide: KeyboardGuide
    let state: KeyboardSetupStatusState
    let onConfirming: (Bool) -> Void

    var body: some View {
        switch state {
        case .loading:
            KeyboardGuideStatusLoadingView()
        case .data(let status):
            KeyboardGuideStatusDataView(guide: guide, status: status, onConfirming: onConfirming)
        case .failure(let error):
            KeyboardGuideStatusFailureView(error: error)
        }
    }
}

private struct KeyboardGuideStatusLoadingView: View {
    var body: some View {
        BrandCard {
            HStack { ProgressView(); Text("Checking setup…").foregroundStyle(Theme.textSecondary) }
                .frame(maxWidth: .infinity, minHeight: 60)
        }
    }
}

private struct KeyboardGuideStatusDataView: View {
    let guide: KeyboardGuide
    let status: KeyboardSetupStatus
    let onConfirming: (Bool) -> Void

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 12) {
                switch guide {
                case .addKeyboard:
                    StatusRow(title: status.isAdded
                                ? String(localized: "Keyboard added")
                                : String(localized: "Keyboard not added yet", comment: "Keyboard setup status"),
                              isOn: status.isAdded)
                case .fullAccess:
                    StatusRow(title: status.hasFullAccess
                                ? String(localized: "Full Access allowed")
                                : String(localized: "Full Access not confirmed yet", comment: "Keyboard setup status"),
                              isOn: status.hasFullAccess)
                    if !status.hasFullAccess {
                        KeyboardGuideFullAccessCheck(onConfirming: onConfirming)
                            .transition(.opacity)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .animation(.easeInOut(duration: 0.25), value: status)
        }
        .accessibilityIdentifier("keyboardGuide.status")
    }
}

/// Opening the keyboard is the only way to confirm Full Access, so the
/// guide offers a box to open it right here.
private struct KeyboardGuideFullAccessCheck: View {
    let onConfirming: (Bool) -> Void
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Already turned it on? Tap the box below, hold 🌐 and choose KIVO to confirm.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            TextField("Tap here, then switch to KIVO", text: $text)
                .focused($isFocused)
                .onChange(of: isFocused) { _, focused in onConfirming(focused) }
                .onDisappear { onConfirming(false) }
                .accessibilityIdentifier("keyboardGuide.confirmField")
                .font(.subheadline)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Theme.canvas, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.accent.opacity(0.5), lineWidth: 1.5))
        }
        .padding(.top, 4)
    }
}

private struct StatusRow: View {
    let title: String
    let isOn: Bool
    var hint: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isOn ? Theme.accent : Theme.textSecondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                if let hint {
                    Text(hint).font(.caption2).foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

private struct KeyboardGuideStatusFailureView: View {
    let error: Error

    var body: some View {
        BrandCard {
            Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                .font(.caption).foregroundStyle(.red)
                .frame(maxWidth: .infinity, minHeight: 60)
        }
    }
}

// MARK: - Steps

struct KeyboardGuideStepsView: View {
    let steps: [KeyboardGuideStep]

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 16) {
                SectionPill(text: String(localized: "Step by step"), icon: "list.number")
                ForEach(steps) { step in
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            Circle().fill(Theme.accent).frame(width: 28, height: 28)
                            Text(step.id, format: .number).font(.caption.weight(.bold)).foregroundStyle(.white)
                                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Label(step.title, systemImage: step.symbol)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(step.detail)
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }
}

// MARK: - Why Full Access

/// iOS warns that a keyboard with Full Access "can transmit anything you
/// type". This says in plain words what KIVO uses it for and what it
/// never collects, right before the user decides.
struct KeyboardGuideFullAccessView: View {
    let uses: [KeyboardGuideStep]
    let neverCollected: [KeyboardGuideStep]
    @Environment(\.openURL) private var openURL

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionPill(text: String(localized: "Why Full Access?", comment: "Keyboard guide card title"), icon: "lock.shield")
                Text("iOS shows a warning when you turn it on, because a keyboard with Full Access could send what you type. Here's what KIVO actually does with it.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                KeyboardGuideFactList(title: String(localized: "Used only for", comment: "Full Access explainer heading"),
                                      facts: uses, tint: Theme.accent)
                KeyboardGuideFactList(title: String(localized: "Never collected", comment: "Full Access explainer heading"),
                                      facts: neverCollected, tint: Theme.success)

                Text("Without Full Access you can still type with KIVO. Only the AI tools stop working.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    openURL(AppLinks.privacyPolicy)
                } label: {
                    Label(String(localized: "Read the privacy policy"), systemImage: "arrow.up.right")
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: 44)
                }
                .tint(Theme.accent)
                .accessibilityHint(String(localized: "Opens in Safari"))
            }
        }
        .accessibilityIdentifier("keyboardGuide.fullAccess")
    }
}

private struct KeyboardGuideFactList: View {
    let title: String
    let facts: [KeyboardGuideStep]
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            ForEach(facts) { fact in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: fact.symbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(tint)
                        .frame(width: 24)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(fact.title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                        Text(fact.detail).font(.caption).foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

// MARK: - Main button

/// Open Settings until this guide is done, then on to the next one or out.
struct KeyboardGuideControls: View {
    let guide: KeyboardGuide
    let status: KeyboardSetupStatusState
    let isFirstLaunch: Bool
    let onOpenSettings: () -> Void
    let onNext: () -> Void
    let onFinish: () -> Void

    private var isAdded: Bool {
        if case .data(let status) = status { return status.isAdded }
        return false
    }
    private var hasFullAccess: Bool {
        if case .data(let status) = status { return status.hasFullAccess }
        return false
    }

    var body: some View {
        Group {
            if guide == .addKeyboard && isAdded {
                BrandButton(title: String(localized: "Next: allow Full Access", comment: "Keyboard setup button: go to the second guide"),
                            systemImage: "arrow.right", kind: .accent, action: onNext)
                    .accessibilityIdentifier("keyboardGuide.next")
            } else if guide == .fullAccess && hasFullAccess {
                BrandButton(title: isFirstLaunch ? String(localized: "Continue to KIVO") : String(localized: "Done"),
                            systemImage: isFirstLaunch ? "arrow.right" : "checkmark", kind: .accent, action: onFinish)
                    .accessibilityIdentifier("keyboardGuide.finish")
            } else {
                BrandButton(title: String(localized: "Open Settings"), systemImage: "arrow.up.right", kind: .accent, action: onOpenSettings)
                    .accessibilityIdentifier("keyboardGuide.openSettings")
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Tips

struct KeyboardGuideTipsView: View {
    let tips: [KeyboardGuideStep]

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionPill(text: String(localized: "Tips"), icon: "lightbulb")
                ForEach(tips) { tip in
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Theme.softViolet).frame(width: 34, height: 34)
                            Image(systemName: tip.symbol).foregroundStyle(Theme.accent)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tip.title).font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(tip.detail).font(.caption).foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }
}
