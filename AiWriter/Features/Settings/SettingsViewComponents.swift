//
//  SettingsViewComponents.swift
//  AiWriter — Features/Settings
//

import SwiftUI

// MARK: - Group + rows

struct SettingsGroup<Content: View>: View {
    let title: String
    var footnote: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.localizedUppercase)
                .font(.caption.weight(.semibold))
                .kerning(0.6)
                .foregroundStyle(Theme.textSecondary)
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) { content }
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))

            if let footnote {
                Text(footnote)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

enum SettingsRowTrailing {
    case chevron, external, none
}

struct SettingsRow: View {
    let icon: String
    let title: String
    var value: String? = nil
    var valueColor: Color = Theme.textSecondary
    /// Shown instead of `value`: the keyboard's quick tools, as their icons.
    var tools: [QuickTool]? = nil
    var trailing: SettingsRowTrailing = .none
    var action: (() -> Void)? = nil

    var body: some View {
        Group {
            if let action {
                Button(action: action) { content }
                    .buttonStyle(SettingsRowButtonStyle())
            } else {
                content
            }
        }
    }

    private var content: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 32, height: 32)
                .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            Text(title)
                .font(.body)
                .foregroundStyle(Theme.textPrimary)
            Spacer(minLength: 8)
            if let tools {
                HStack(spacing: 6) {
                    ForEach(tools) { tool in
                        QuickToolIcon(tool: tool, size: 18)
                            .frame(width: 30, height: 30)
                            .background(tool.iconTint(dark: false).opacity(0.12),
                                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(value ?? "")
            } else if let value {
                Text(value)
                    .font(.subheadline)
                    .foregroundStyle(valueColor)
            }
            switch trailing {
            case .chevron:
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
            case .external:
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
            case .none:
                EmptyView()
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// A settings row with a switch.
struct SettingsToggleRow: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    let isOn: Bool
    let onChange: (Bool) -> Void

    var body: some View {
        Toggle(isOn: Binding(get: { isOn }, set: onChange)) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 32, height: 32)
                    .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body)
                        .foregroundStyle(Theme.textPrimary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
        }
        .tint(Theme.accent)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(minHeight: 56)
    }
}

private struct SettingsRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Theme.softViolet.opacity(0.6) : .clear)
    }
}

struct SettingsDivider: View {
    var body: some View {
        Divider().overlay(Theme.cardStroke).padding(.leading, 58)
    }
}

// MARK: - Keyboard section (loading / data / failure)

struct SettingsKeyboardSectionView: View {
    let state: SettingsKeyboardState
    let onOpenGuide: () -> Void
    let onOpenSystemSettings: () -> Void
    let onOpenAppearance: () -> Void
    let onOpenQuickTools: () -> Void
    var onPasteHelp: () -> Void = {}
    var onClearLearned: () -> Void = {}
    var onTranslateLanguage: () -> Void = {}
    var onConvertsOnReturn: (Bool) -> Void = { _ in }

    var body: some View {
        switch state {
        case .loading:
            SettingsKeyboardLoadingView()
        case .data(let keyboard):
            SettingsKeyboardDataView(keyboard: keyboard, onOpenGuide: onOpenGuide,
                                     onOpenSystemSettings: onOpenSystemSettings,
                                     onOpenAppearance: onOpenAppearance,
                                     onOpenQuickTools: onOpenQuickTools, onPasteHelp: onPasteHelp,
                                     onClearLearned: onClearLearned,
                                     onTranslateLanguage: onTranslateLanguage,
                                     onConvertsOnReturn: onConvertsOnReturn)
        case .failure(let error):
            SettingsKeyboardFailureView(error: error, onOpenGuide: onOpenGuide)
        }
    }
}

private struct SettingsKeyboardLoadingView: View {
    var body: some View {
        ProgressView().frame(maxWidth: .infinity, minHeight: 56)
    }
}

private struct SettingsKeyboardDataView: View {
    let keyboard: SettingsKeyboard
    let onOpenGuide: () -> Void
    let onOpenSystemSettings: () -> Void
    let onOpenAppearance: () -> Void
    let onOpenQuickTools: () -> Void
    var onPasteHelp: () -> Void = {}
    var onClearLearned: () -> Void = {}
    var onTranslateLanguage: () -> Void = {}
    var onConvertsOnReturn: (Bool) -> Void = { _ in }

    private var statusText: String {
        if keyboard.status.isComplete { return String(localized: "Ready", comment: "Keyboard setup status: added with Full Access") }
        return keyboard.status.isAdded
            ? String(localized: "Full Access off", comment: "Keyboard setup status; Full Access is the iOS keyboard setting")
            : String(localized: "Not added", comment: "Keyboard setup status: keyboard not added in iOS Settings")
    }

    var body: some View {
        SettingsRow(icon: "keyboard", title: String(localized: "Keyboard setup"), value: statusText,
                    valueColor: keyboard.status.isComplete ? Theme.success : Theme.textSecondary,
                    trailing: .chevron, action: onOpenGuide)
        SettingsDivider()
        SettingsRow(icon: "paintpalette", title: String(localized: "Appearance", comment: "Settings row: keyboard look"),
                    value: keyboard.appearanceSummary, trailing: .chevron, action: onOpenAppearance)
        SettingsDivider()
        SettingsRow(icon: "bolt", title: String(localized: "Quick tools", comment: "Settings row: the tools on the keyboard's one-tap strip"),
                    value: keyboard.quickToolsSummary, tools: keyboard.quickTools,
                    trailing: .chevron, action: onOpenQuickTools)
        SettingsDivider()
        SettingsRow(icon: "character.bubble",
                    title: String(localized: "Translate into", comment: "Onboarding summary and Settings row: the language copied messages are translated into"),
                    value: keyboard.translateLanguage.displayName, trailing: .chevron, action: onTranslateLanguage)
        SettingsDivider()
        SettingsToggleRow(icon: "return",
                          title: String(localized: "English on Return", comment: "Settings switch: the keyboard's Return key turns a message typed in your language into English"),
                          subtitle: String(localized: "Type in your language, tap Return to turn it into English, then send.", comment: "Explains the English on Return switch in Settings"),
                          isOn: keyboard.convertsOnReturn, onChange: onConvertsOnReturn)
        SettingsDivider()
        SettingsRow(icon: "doc.on.clipboard",
                    title: String(localized: "Paste without asking", comment: "Settings row: stop iOS's Allow Paste question for Key Brain"),
                    trailing: .chevron, action: onPasteHelp)
        SettingsDivider()
        SettingsRow(icon: "text.badge.xmark",
                    title: String(localized: "Clear learned words", comment: "Settings row: erase the words the keyboard learned from typing"),
                    action: onClearLearned)
        SettingsDivider()
        SettingsRow(icon: "gear", title: String(localized: "Open iOS Settings"), trailing: .external, action: onOpenSystemSettings)
    }
}

private struct SettingsKeyboardFailureView: View {
    let error: Error
    let onOpenGuide: () -> Void

    var body: some View {
        SettingsRow(icon: "exclamationmark.triangle", title: error.localizedDescription,
                    trailing: .chevron, action: onOpenGuide)
    }
}

// MARK: - Info section (loading / data / failure)

struct SettingsInfoSectionView: View {
    let state: SettingsInfoState

    var body: some View {
        switch state {
        case .loading:
            SettingsInfoLoadingView()
        case .data(let info):
            SettingsInfoDataView(info: info)
        case .failure(let error):
            SettingsInfoFailureView(error: error)
        }
    }
}

private struct SettingsInfoLoadingView: View {
    var body: some View {
        ProgressView().frame(maxWidth: .infinity, minHeight: 56)
    }
}

private struct SettingsInfoDataView: View {
    let info: SettingsInfo

    var body: some View {
        SettingsRow(icon: "bolt", title: String(localized: "AI engine"),
                    value: info.isConnected
                        ? String(localized: "Connected", comment: "AI engine status: the AI server is set up")
                        : String(localized: "Offline demo", comment: "AI engine status: no AI server, sample answers only"),
                    valueColor: info.isConnected ? Theme.success : Theme.textSecondary)
        SettingsDivider()
        SettingsRow(icon: "info.circle", title: String(localized: "Version", comment: "Settings row: app version"), value: info.version)
    }
}

private struct SettingsInfoFailureView: View {
    let error: Error

    var body: some View {
        SettingsRow(icon: "exclamationmark.triangle", title: error.localizedDescription)
    }
}

// MARK: - Own AI key (loading / data / failure)

/// The whole "Your own AI key" group. Draws nothing while the feature is
/// switched off (see FeatureFlags.ownAPIKey).
struct SettingsOwnKeyGroup: View {
    let state: SettingsOwnKeyState
    let onOpen: () -> Void

    var body: some View {
        if FeatureFlags.ownAPIKey {
            SettingsGroup(title: String(localized: "Your own AI key"),
                          footnote: String(localized: "Run Key Brain's AI tools on your own Google Gemini or ChatGPT account.")) {
                SettingsOwnKeySectionView(state: state, onOpen: onOpen)
            }
        }
    }
}

struct SettingsOwnKeySectionView: View {
    let state: SettingsOwnKeyState
    let onOpen: () -> Void

    var body: some View {
        switch state {
        case .loading:
            SettingsOwnKeyLoadingView()
        case .data(let ownKey):
            SettingsOwnKeyDataView(ownKey: ownKey, onOpen: onOpen)
        case .failure(let error):
            SettingsOwnKeyFailureView(error: error, onOpen: onOpen)
        }
    }
}

private struct SettingsOwnKeyLoadingView: View {
    var body: some View {
        ProgressView().frame(maxWidth: .infinity, minHeight: 56)
    }
}

private struct SettingsOwnKeyDataView: View {
    let ownKey: SettingsOwnKey
    let onOpen: () -> Void

    var body: some View {
        SettingsRow(icon: "key", title: String(localized: "AI keys"), value: ownKey.statusText,
                    valueColor: ownKey.isActive ? Theme.success : Theme.textSecondary,
                    trailing: .chevron, action: onOpen)
    }
}

private struct SettingsOwnKeyFailureView: View {
    let error: Error
    let onOpen: () -> Void

    var body: some View {
        SettingsRow(icon: "exclamationmark.triangle", title: error.localizedDescription,
                    trailing: .chevron, action: onOpen)
    }
}

// MARK: - Language

struct SettingsLanguageSectionView: View {
    let state: SettingsLanguageState
    let onOpen: () -> Void

    var body: some View {
        switch state {
        case .loading:
            SettingsLanguageLoadingView()
        case .data(let language):
            SettingsLanguageDataView(language: language, onOpen: onOpen)
        case .failure(let error):
            SettingsLanguageFailureView(error: error, onOpen: onOpen)
        }
    }
}

private struct SettingsLanguageLoadingView: View {
    var body: some View {
        ProgressView().frame(maxWidth: .infinity, minHeight: 56)
    }
}

private struct SettingsLanguageDataView: View {
    let language: SettingsLanguage
    let onOpen: () -> Void

    var body: some View {
        SettingsRow(icon: "globe", title: String(localized: "App language", comment: "Settings row: the language Key Brain is shown in"),
                    value: language.currentName, trailing: .chevron, action: onOpen)
    }
}

private struct SettingsLanguageFailureView: View {
    let error: Error
    let onOpen: () -> Void

    var body: some View {
        SettingsRow(icon: "exclamationmark.triangle", title: error.localizedDescription,
                    trailing: .chevron, action: onOpen)
    }
}

// MARK: - Privacy

struct SettingsAIConsentRow: View {
    let status: AIConsent
    let onOpen: () -> Void

    private var value: String {
        switch status {
        case .granted:  return String(localized: "Allowed", comment: "AI processing consent status")
        case .declined: return String(localized: "Off", comment: "AI processing consent status")
        case .unknown:  return String(localized: "Not set", comment: "Settings value: nothing chosen yet")
        }
    }

    var body: some View {
        SettingsRow(icon: "lock.shield", title: String(localized: "AI processing"), value: value,
                    valueColor: status == .granted ? Theme.success : Theme.textSecondary,
                    trailing: .chevron, action: onOpen)
    }
}

// MARK: - Legal

struct SettingsLegalRows: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        SettingsRow(icon: "doc.text", title: String(localized: "Terms of Use"), trailing: .external) {
            openURL(AppLinks.termsOfUse)
        }
        SettingsDivider()
        SettingsRow(icon: "hand.raised", title: String(localized: "Privacy Policy"), trailing: .external) {
            openURL(AppLinks.privacyPolicy)
        }
    }
}

// MARK: - Translate into

/// The language list for Settings › Keyboard › Translate into.
struct TranslateLanguagePicker: View {
    let selected: Language
    let onSelect: (Language) -> Void

    var body: some View {
        NavigationStack {
            List(Language.translateChoices) { language in
                Button { onSelect(language) } label: {
                    HStack(spacing: 12) {
                        Text(verbatim: language.flag).font(.title3)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(language.displayName)
                                .foregroundStyle(Theme.textPrimary)
                            if let native = language.nativeName, native != language.displayName {
                                Text(verbatim: native)
                                    .font(.footnote)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        Spacer(minLength: 0)
                        if language == selected {
                            Image(systemName: "checkmark").foregroundStyle(Theme.accent).fontWeight(.semibold)
                        }
                    }
                    .frame(minHeight: 44)
                }
                .accessibilityAddTraits(language == selected ? .isSelected : [])
            }
            .navigationTitle(String(localized: "Translate into", comment: "Onboarding summary and Settings row: the language copied messages are translated into"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Made in Sri Lanka

/// "Made with ❤ in 🇱🇰": a red heart and the real flag image (not emoji),
/// at the bottom of Settings.
struct MadeInSriLankaFooter: View {
    var body: some View {
        HStack(spacing: 5) {
            Text("Made with", comment: "Settings footer, before a red heart: Made with ♥ in Sri Lanka")
            Image(systemName: "heart.fill")
                .foregroundStyle(Color(hex: 0xE11D48))
                .accessibilityLabel(String(localized: "love", comment: "Settings footer: the heart in Made with love in Sri Lanka"))
            Text("in", comment: "Settings footer: Made with ♥ in [Sri Lanka flag]")
            // The official flag (Wikimedia Commons, public domain).
            Image("SriLankaFlag")
                .resizable()
                .frame(width: 24, height: 12)
                .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 2, style: .continuous).stroke(Color.black.opacity(0.08), lineWidth: 0.5))
                .accessibilityLabel(String(localized: "Sri Lanka", comment: "Settings footer: the flag's name for VoiceOver"))
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(Theme.textSecondary)
        .accessibilityElement(children: .combine)
        .padding(.bottom, 8)
    }
}
