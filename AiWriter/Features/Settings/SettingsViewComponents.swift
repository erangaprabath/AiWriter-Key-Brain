//
//  SettingsViewComponents.swift
//  AiWriter — Features/Settings
//

import SwiftUI
import MessageUI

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
                .background(Glass.fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Glass.stroke, lineWidth: 1))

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
    @Environment(\.dynamicTypeSize) private var typeSize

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
            if !typeSize.isAccessibilitySize {
                SettingsIconTile(icon: icon)
            }
            // At accessibility sizes the value goes under the title.
            let textLayout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 12))
            textLayout {
            Text(title)
                .font(.body)
                .foregroundStyle(Theme.textPrimary)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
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
            }
            if typeSize.isAccessibilitySize { Spacer(minLength: 8) }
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

/// The small violet icon at the start of a settings row (decorative).
private struct SettingsIconTile: View {
    let icon: String

    var body: some View {
        Image(systemName: icon)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .frame(width: 32, height: 32)
            .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// A settings row with a switch.
struct SettingsToggleRow: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    let isOn: Bool
    let onChange: (Bool) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Toggle(isOn: Binding(get: { isOn }, set: onChange)) {
            HStack(spacing: 12) {
                if !typeSize.isAccessibilitySize {
                    SettingsIconTile(icon: icon)
                }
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
    let onOpenGuide: (KeyboardGuide) -> Void
    let onOpenSystemSettings: () -> Void
    let onOpenAppearance: () -> Void
    /// nil hides the row (the tools have their own tab).
    var onOpenQuickTools: (() -> Void)? = nil
    var onPasteHelp: () -> Void = {}
    var onTranslateLanguage: () -> Void = {}
    var onKeyboardLanguages: () -> Void = {}

    var body: some View {
        switch state {
        case .loading:
            SettingsKeyboardLoadingView()
        case .data(let keyboard):
            SettingsKeyboardDataView(keyboard: keyboard, onOpenGuide: onOpenGuide,
                                     onOpenSystemSettings: onOpenSystemSettings,
                                     onOpenAppearance: onOpenAppearance,
                                     onOpenQuickTools: onOpenQuickTools, onPasteHelp: onPasteHelp,
                                     onTranslateLanguage: onTranslateLanguage,
                                     onKeyboardLanguages: onKeyboardLanguages)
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
    let onOpenGuide: (KeyboardGuide) -> Void
    let onOpenSystemSettings: () -> Void
    let onOpenAppearance: () -> Void
    /// nil hides the row (the tools have their own tab).
    var onOpenQuickTools: (() -> Void)? = nil
    var onPasteHelp: () -> Void = {}
    var onTranslateLanguage: () -> Void = {}
    var onKeyboardLanguages: () -> Void = {}

    var body: some View {
        SettingsRow(icon: "keyboard", title: String(localized: "Add the keyboard", comment: "Settings row: guide for adding the KIVO keyboard"),
                    value: keyboard.status.isAdded
                        ? String(localized: "Added", comment: "Keyboard setup status: the keyboard is added in iOS Settings")
                        : String(localized: "Not added", comment: "Keyboard setup status: keyboard not added in iOS Settings"),
                    valueColor: keyboard.status.isAdded ? Theme.success : Theme.textSecondary,
                    trailing: .chevron, action: { onOpenGuide(.addKeyboard) })
        SettingsDivider()
        SettingsRow(icon: "lock.open", title: String(localized: "Allow Full Access"),
                    value: keyboard.status.isComplete
                        ? String(localized: "Allowed", comment: "Settings row value: Full Access is on")
                        : String(localized: "Not allowed", comment: "Settings row value: Full Access is off"),
                    valueColor: keyboard.status.isComplete ? Theme.success : Theme.textSecondary,
                    trailing: .chevron, action: { onOpenGuide(.fullAccess) })
        SettingsDivider()
        SettingsRow(icon: "paintpalette", title: String(localized: "Appearance", comment: "Settings row: keyboard look"),
                    value: keyboard.appearanceSummary, trailing: .chevron, action: onOpenAppearance)
        SettingsDivider()
        if let onOpenQuickTools {
            SettingsRow(icon: "bolt", title: String(localized: "Quick tools", comment: "Settings row: the tools on the keyboard's one-tap strip"),
                        value: keyboard.quickToolsSummary, tools: keyboard.quickTools,
                        trailing: .chevron, action: onOpenQuickTools)
            SettingsDivider()
        }
        SettingsRow(icon: "character.bubble",
                    title: String(localized: "Translate into", comment: "Onboarding summary and Settings row: the language copied messages are translated into"),
                    value: keyboard.translateLanguage.displayName, trailing: .chevron, action: onTranslateLanguage)
        SettingsDivider()
        SettingsRow(icon: "globe",
                    title: String(localized: "Keyboard languages", comment: "Settings screen and row: the languages the keyboard types"),
                    value: keyboard.keyboardLanguagesSummary, trailing: .chevron, action: onKeyboardLanguages)
        SettingsDivider()
        SettingsRow(icon: "doc.on.clipboard",
                    title: String(localized: "Paste without asking", comment: "Settings row: stop iOS's Allow Paste question for KIVO"),
                    trailing: .chevron, action: onPasteHelp)
        SettingsDivider()
        SettingsRow(icon: "gear", title: String(localized: "Open iOS Settings"), trailing: .external, action: onOpenSystemSettings)
    }
}

private struct SettingsKeyboardFailureView: View {
    let error: Error
    let onOpenGuide: (KeyboardGuide) -> Void

    var body: some View {
        SettingsRow(icon: "exclamationmark.triangle", title: error.localizedDescription,
                    trailing: .chevron, action: { onOpenGuide(.addKeyboard) })
    }
}

// MARK: - Typing section (loading / data / failure)

/// The keyboard's on/off switches, grouped apart from the setup rows:
/// English on Return, next-word prediction, auto-correct and key taps, plus
/// clearing the words prediction has learned.
struct SettingsTypingSectionView: View {
    let state: SettingsKeyboardState
    var onConvertsOnReturn: (Bool) -> Void = { _ in }
    var onPredictsNextWord: (Bool) -> Void = { _ in }
    var onAutocorrects: (Bool) -> Void = { _ in }
    var onKeyTaps: (Bool) -> Void = { _ in }
    var onSwipeTyping: (Bool) -> Void = { _ in }
    var onClearLearned: () -> Void = {}

    var body: some View {
        switch state {
        case .loading:
            SettingsKeyboardLoadingView()
        case .data(let keyboard):
            SettingsTypingDataView(keyboard: keyboard,
                                   onConvertsOnReturn: onConvertsOnReturn,
                                   onPredictsNextWord: onPredictsNextWord,
                                   onAutocorrects: onAutocorrects,
                                   onKeyTaps: onKeyTaps,
                                   onSwipeTyping: onSwipeTyping,
                                   onClearLearned: onClearLearned)
        case .failure(let error):
            SettingsRow(icon: "exclamationmark.triangle", title: error.localizedDescription)
        }
    }
}

private struct SettingsTypingDataView: View {
    let keyboard: SettingsKeyboard
    let onConvertsOnReturn: (Bool) -> Void
    let onPredictsNextWord: (Bool) -> Void
    let onAutocorrects: (Bool) -> Void
    let onKeyTaps: (Bool) -> Void
    let onSwipeTyping: (Bool) -> Void
    let onClearLearned: () -> Void

    var body: some View {
        SettingsToggleRow(icon: "return",
                          title: String(localized: "English on Return", comment: "Settings switch: the keyboard's Return key turns a message typed in your language into English"),
                          subtitle: String(localized: "Type in your language, tap Return to turn it into English, then send.", comment: "Explains the English on Return switch in Settings"),
                          isOn: keyboard.convertsOnReturn, onChange: onConvertsOnReturn)
        SettingsDivider()
        SettingsToggleRow(icon: "text.append",
                          title: String(localized: "Predict next word", comment: "Settings switch: the keyboard suggests the next word after a space"),
                          subtitle: String(localized: "After a space, tap a suggested word instead of typing it. Learns your own phrases on this iPhone.", comment: "Explains the Predict next word switch in Settings"),
                          isOn: keyboard.predictsNextWord, onChange: onPredictsNextWord)
        SettingsDivider()
        SettingsToggleRow(icon: "scribble",
                          title: String(localized: "Swipe to type", comment: "Settings switch: slide a finger across the letters to type a word (English)"),
                          subtitle: String(localized: "Slide across the letters without lifting to type a word in English. Tap another guess above the keys to swap it.", comment: "Explains the Swipe to type switch in Settings"),
                          isOn: keyboard.swipeTyping, onChange: onSwipeTyping)
        SettingsDivider()
        SettingsToggleRow(icon: "textformat.abc.dottedunderline",
                          title: String(localized: "Auto-correct", comment: "Settings switch: the keyboard fixes typos when a word is finished"),
                          subtitle: String(localized: "Fixes a missing or swapped letter when you tap space, using words you type often. Tap delete straight after to undo.", comment: "Explains the Auto-correct switch in Settings"),
                          isOn: keyboard.autocorrects, onChange: onAutocorrects)
        SettingsDivider()
        SettingsToggleRow(icon: "hand.tap",
                          title: String(localized: "Key taps", comment: "Settings switch: a light haptic tap on every key press"),
                          subtitle: String(localized: "A light tap you can feel on every key, like the iPhone keyboard's haptic setting.", comment: "Explains the Key taps switch in Settings"),
                          isOn: keyboard.keyTaps, onChange: onKeyTaps)
        SettingsDivider()
        SettingsRow(icon: "text.badge.xmark",
                    title: String(localized: "Clear learned words", comment: "Settings row: erase the words the keyboard learned from typing"),
                    action: onClearLearned)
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
                          footnote: String(localized: "Run KIVO's AI tools on your own Google Gemini or ChatGPT account.")) {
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
    let onChooseSpelling: (EnglishSpelling?) -> Void

    var body: some View {
        switch state {
        case .loading:
            SettingsLanguageLoadingView()
        case .data(let language):
            SettingsLanguageDataView(language: language, onOpen: onOpen, onChooseSpelling: onChooseSpelling)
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
    let onChooseSpelling: (EnglishSpelling?) -> Void

    var body: some View {
        SettingsRow(icon: "globe", title: String(localized: "App language", comment: "Settings row: the language KIVO is shown in"),
                    value: language.currentName, trailing: .chevron, action: onOpen)
        SettingsDivider()
        SettingsSpellingRow(language: language, onChoose: onChooseSpelling)
    }
}

/// US, UK, Canadian or Australian spelling for AI results and the keyboard's
/// suggestions. A menu with a checkmark on the current choice.
private struct SettingsSpellingRow: View {
    let language: SettingsLanguage
    let onChoose: (EnglishSpelling?) -> Void

    var body: some View {
        Menu {
            Picker(String(localized: "English spelling"), selection: Binding(
                get: { language.chosenSpelling.map(Choice.spelling) ?? .automatic },
                set: { choice in
                    if case .spelling(let spelling) = choice { onChoose(spelling) } else { onChoose(nil) }
                }
            )) {
                Text(String(localized: "Automatic (\(language.regionSpelling.shortName))",
                            comment: "English spelling option: follow the iPhone's region; the argument is e.g. UK"))
                    .tag(Choice.automatic)
                ForEach(EnglishSpelling.allCases) { spelling in
                    Text(spelling.optionTitle).tag(Choice.spelling(spelling))
                }
            }
        } label: {
            SettingsRow(icon: "textformat.abc",
                        title: String(localized: "English spelling", comment: "Settings row: US, UK, Canadian or Australian spelling"),
                        value: language.spelling.shortName, trailing: .chevron)
        }
        .accessibilityHint(String(localized: "Used for AI results and the keyboard's suggestions"))
        .accessibilityIdentifier("settings.englishSpelling")
    }

    private enum Choice: Hashable {
        case automatic
        case spelling(EnglishSpelling)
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

// MARK: - Contact support


/// Apple's mail composer, filled in with the support address and the app
/// details (SupportReport). The user reads and sends it themselves.
struct SupportMailView: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setToRecipients([AppLinks.supportEmail])
        composer.setSubject(SupportReport.subject)
        composer.setMessageBody(SupportReport.body, isHTML: false)
        return composer
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss) }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let dismiss: DismissAction
        init(dismiss: DismissAction) { self.dismiss = dismiss }

        func mailComposeController(_ controller: MFMailComposeViewController,
                                   didFinishWith result: MFMailComposeResult, error: Error?) {
            dismiss()
        }
    }
}
