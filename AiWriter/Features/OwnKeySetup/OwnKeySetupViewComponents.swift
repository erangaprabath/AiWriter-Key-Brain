//
//  OwnKeySetupViewComponents.swift
//  AiWriter — Features/OwnKeySetup
//

import SwiftUI

// MARK: - Top bar

struct OwnKeySetupTopBar: View {
    let step: OwnKeySetupStep
    let isChecking: Bool
    let onBack: () -> Void
    let onLater: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                if step != .intro && step != .done {
                    Button(action: onBack) {
                        Image(systemName: "chevron.backward")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .disabled(isChecking)
                    .accessibilityLabel("Back")
                    .accessibilityIdentifier("ownKeySetup.back")
                }
                Spacer()
                if step != .done {
                    Button(action: onLater) {
                        Text("Later", comment: "Leaves the Own Key guide; the key can be added in Settings")
                            .font(.body)
                            .foregroundStyle(Theme.textSecondary)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityIdentifier("ownKeySetup.later")
                }
            }
            .frame(minHeight: 44)
            .padding(.horizontal, 16)

            OnboardingProgressBar(count: OwnKeySetupStep.allCases.count, index: step.rawValue)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

// MARK: - Steps

struct OwnKeySetupStepView: View {
    let viewState: OwnKeySetupViewState
    let draftKey: Binding<String>
    let onPlayVideo: () -> Void
    let onPaste: (String) -> Void
    let onToggleVisibility: () -> Void
    let onSubmit: () -> Void

    static let videoID = "ownKeySetup.video"

    var body: some View {
        switch viewState.step {
        case .intro:
            OwnKeySetupIntroView(points: viewState.points)
        case .create:
            OwnKeySetupCreateView(steps: viewState.googleSteps, needsPaidKey: viewState.needsPaidKey, onPlayVideo: onPlayVideo)
        case .paste:
            OwnKeySetupPasteView(viewState: viewState, draftKey: draftKey, onPaste: onPaste,
                                 onToggleVisibility: onToggleVisibility, onSubmit: onSubmit)
        case .done:
            OwnKeySetupDoneView(provider: viewState.savedProvider, warning: viewState.warning)
        }
    }
}

private struct OwnKeySetupTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            EmphasizedTitle(title, size: 28, style: .title)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.body)
                .foregroundStyle(Theme.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct OwnKeySetupIntroView: View {
    let points: [OwnKeySetupPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            OwnKeySetupTitle(
                title: String(localized: "Now add your Gemini key", comment: "Own Key guide, first screen title"),
                subtitle: String(localized: "Your Own Key plan is ready. We'll take you through it, one step at a time.",
                                 comment: "Own Key guide, first screen"))
            BrandCard {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(points) { point in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: point.icon)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                                .frame(width: 34, height: 34)
                                .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(point.title).font(.subheadline.weight(.bold)).foregroundStyle(Theme.textPrimary)
                                Text(point.detail).font(.subheadline).foregroundStyle(Theme.textSecondary)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}

private struct OwnKeySetupCreateView: View {
    let steps: [OwnKeyStep]
    let needsPaidKey: Bool
    let onPlayVideo: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            OwnKeySetupTitle(
                title: String(localized: "Create your key at Google", comment: "Own Key guide, second screen title"),
                subtitle: String(localized: "The page opens right here in KIVO. This is what you'll do there:",
                                 comment: "Own Key guide, above the list of steps on Google AI Studio"))
            KeyVideoView(video: .freeKey(needsBilling: needsPaidKey), onPlay: onPlayVideo)
                .id(OwnKeySetupStepView.videoID)
            OwnKeyStepsList(steps: steps)
            NewProjectGuideLink()
        }
    }
}

/// Numbered steps at Google.
struct OwnKeyStepsList: View {
    let steps: [OwnKeyStep]

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(steps) { step in
                    HStack(alignment: .top, spacing: 12) {
                        Text(step.id, format: .number)
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.white)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .frame(width: 28, height: 28)
                            .background(Theme.accent, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.title).font(.subheadline.weight(.bold)).foregroundStyle(Theme.textPrimary)
                            Text(step.detail).font(.subheadline).foregroundStyle(Theme.textSecondary)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

private struct OwnKeySetupPasteView: View {
    let viewState: OwnKeySetupViewState
    let draftKey: Binding<String>
    let onPaste: (String) -> Void
    let onToggleVisibility: () -> Void
    let onSubmit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            OwnKeySetupTitle(
                title: String(localized: "Paste your key", comment: "Own Key guide, third screen title"),
                subtitle: String(localized: "Tap Paste. KIVO checks your \(AIProvider.gemini.keyName) and saves it.",
                                 comment: "Card after the key page; the argument is e.g. Gemini API key"))
            BrandCard {
                VStack(alignment: .leading, spacing: 14) {
                    // Apple's Paste button: no "Allow Paste?" question.
                    PasteButton(payloadType: String.self) { strings in
                        let text = strings.joined()
                        Task { @MainActor in onPaste(text) }
                    }
                    .labelStyle(.titleAndIcon)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                    .tint(Theme.accent)
                    .disabled(viewState.isChecking)
                    .accessibilityIdentifier("ownKeySetup.paste")

                    OwnKeyField(text: draftKey, isVisible: viewState.isKeyVisible, hasError: viewState.hasError,
                                isDisabled: viewState.isChecking,
                                onToggleVisibility: onToggleVisibility, onSubmit: onSubmit)

                    OwnKeySaveStatusView(state: viewState.save)
                }
            }
        }
    }
}

private struct OwnKeySetupDoneView: View {
    let provider: AIProvider
    let warning: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: warning == nil ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.system(.largeTitle).weight(.semibold))
                .imageScale(.large)
                .foregroundStyle(warning == nil ? Theme.success : Theme.danger)
                .accessibilityHidden(true)
            OwnKeySetupTitle(
                title: warning == nil
                    ? String(localized: "Your key works", comment: "Own Key guide, last screen title")
                    : String(localized: "Your key is saved", comment: "Own Key guide, last screen title when the test request failed"),
                subtitle: warning ?? String(localized: "KIVO now writes with \(provider.shortName). You can change your key anytime in Settings.",
                                            comment: "Own Key guide, last screen; the argument is Gemini or ChatGPT"))
        }
        .padding(.top, 24)
    }
}

// MARK: - Bottom buttons

struct OwnKeySetupActionsView: View {
    let viewState: OwnKeySetupViewState
    let onStep: (OwnKeySetupStep) -> Void
    let onOpenKeyPage: () -> Void
    let onOtherKey: () -> Void
    let onSubmit: () -> Void
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            switch viewState.step {
            case .intro:
                BrandButton(title: String(localized: "Show me how", comment: "Own Key guide: goes to the steps for making a key"),
                            systemImage: "arrow.right", kind: .accent) { onStep(.create) }
                    .accessibilityIdentifier("ownKeySetup.start")
                link(String(localized: "I already have a key", comment: "Own Key guide: skips to pasting the key"),
                     id: "ownKeySetup.haveKey") { onStep(.paste) }
                link(String(localized: "Use a ChatGPT key instead", comment: "Own Key guide: opens the screen for other AI keys"),
                     id: "ownKeySetup.chatGPT", action: onOtherKey)
            case .create:
                BrandButton(title: openTitle, kind: .accent, action: onOpenKeyPage)
                    .accessibilityIdentifier("ownKeySetup.openGoogle")
                link(String(localized: "I copied my key", comment: "Own Key guide: goes to pasting the key"),
                     id: "ownKeySetup.copied") { onStep(.paste) }
            case .paste:
                BrandButton(title: String(localized: "Check and save key"), systemImage: nil, kind: .accent,
                            isLoading: viewState.isChecking, action: onSubmit)
                    .disabled(!viewState.canSubmit)
                    .accessibilityIdentifier("ownKeySetup.check")
                link(String(localized: "Open \(AIProvider.gemini.keyPageName) again",
                            comment: "The argument is Google AI Studio or OpenAI Platform"),
                     id: "ownKeySetup.openAgain", action: onOpenKeyPage)
                    .disabled(viewState.isChecking)
            case .done:
                BrandButton(title: String(localized: "Continue"), systemImage: "arrow.right", kind: .accent, action: onFinish)
                    .accessibilityIdentifier("ownKeySetup.finish")
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 6)
        .background(.ultraThinMaterial)
    }

    private var openTitle: String {
        String(localized: "Open \(AIProvider.gemini.keyPageName)",
               comment: "Opens the page where the user creates an API key, e.g. Open Google AI Studio")
    }

    private func link(_ title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier(id)
    }
}

/// The full key screen, on ChatGPT.
struct OwnKeySetupOtherKeysSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            OwnKeyView(provider: .openAI)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
    }
}
