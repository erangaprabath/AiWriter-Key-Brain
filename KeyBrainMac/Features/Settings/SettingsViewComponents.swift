//
//  SettingsViewComponents.swift
//  KeyBrainMac — Features/Settings
//

import SwiftUI

// MARK: - Navigation

enum SettingsPane: String, CaseIterable, Identifiable {
    case general, ai, shortcuts, appearance, about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "General"
        case .ai: return "AI & Key"
        case .shortcuts: return "Shortcuts"
        case .appearance: return "Appearance"
        case .about: return "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape.fill"
        case .ai: return "sparkles"
        case .shortcuts: return "command"
        case .appearance: return "capsule.fill"
        case .about: return "info"
        }
    }

    var tint: Color {
        switch self {
        case .general: return Color(hex: 0x8E8E93)
        case .ai: return Theme.accent
        case .shortcuts: return Color(hex: 0x2563EB)
        case .appearance: return Color(hex: 0x111111)
        case .about: return Color(hex: 0x0D9488)
        }
    }
}

struct SettingsActions {
    let openAccessibility: () -> Void
    let selectProvider: (AIProvider) -> Void
    let saveKey: (String) -> Void
    let removeKey: () -> Void
    let dismissKeyError: () -> Void
    let selectModel: (String) -> Void
    let recordShortcut: (ShortcutAction) -> Void
    let resetShortcuts: () -> Void
    let selectTyping: (TypingLanguage?) -> Void
    let setTestMode: (Bool) -> Void
    let selectProgressStyle: (ProgressStyle) -> Void
    let previewProgress: () -> Void
    let setOpensAtLogin: (Bool) -> Void
    let dismissAppearanceError: () -> Void
}

struct SettingsSidebar: View {
    @Binding var selection: SettingsPane

    var body: some View {
        List(selection: $selection) {
            HStack(spacing: 8) {
                BrandMark(size: 26)
                Text(verbatim: "Key Brain")
                    .font(.system(size: 14, weight: .heavy))
                    .fontWidth(.expanded)
            }
            .padding(.vertical, 8)
            .selectionDisabled()

            ForEach(SettingsPane.allCases) { pane in
                Label {
                    Text(pane.title)
                } icon: {
                    Image(systemName: pane.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(pane.tint.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .tag(pane)
            }
        }
        .listStyle(.sidebar)
    }
}

/// The chosen pane.
struct SettingsPaneView: View {
    let pane: SettingsPane
    let state: SettingsViewState
    let actions: SettingsActions

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(pane.title)
                    .font(.system(size: 22, weight: .bold))
                    .padding(.bottom, 2)
                switch pane {
                case .general:
                    SettingsAccessibilitySection(state: state.accessibility, onOpenSettings: actions.openAccessibility)
                    SettingsGeneralSection(state: state.general, onSelectTyping: actions.selectTyping,
                                           onTestMode: actions.setTestMode)
                case .ai:
                    SettingsAIKeySection(state: state.aiKey, onSelectProvider: actions.selectProvider,
                                         onSave: actions.saveKey, onRemove: actions.removeKey,
                                         onDismissError: actions.dismissKeyError)
                    SettingsModelsSection(state: state.models, onSelect: actions.selectModel)
                    SettingsPrivacyNote()
                case .shortcuts:
                    SettingsShortcutsSection(state: state.shortcuts, onRecord: actions.recordShortcut,
                                             onReset: actions.resetShortcuts)
                case .appearance:
                    SettingsAppearanceSection(state: state.appearance, onSelectStyle: actions.selectProgressStyle,
                                              onPreview: actions.previewProgress,
                                              onOpensAtLogin: actions.setOpensAtLogin,
                                              onDismissError: actions.dismissAppearanceError)
                case .about:
                    SettingsAbout()
                }
            }
            .padding(28)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

// MARK: - Building blocks

/// A rounded group, like a System Settings section.
private struct SettingsCard<Content: View>: View {
    var title: String? = nil
    var footer: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                    .padding(.leading, 4)
            }
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.07)))
            if let footer {
                Text(footer).font(.system(size: 11)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 4)
            }
        }
    }
}

/// Title and detail on the left, a switch on the right.
private struct SwitchRow: View {
    let title: String
    let detail: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
            Toggle(title, isOn: $isOn).toggleStyle(.switch).labelsHidden()
        }
    }
}

private struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(color.opacity(0.13), in: Capsule())
    }
}

private struct SettingsCardLoading: View {
    var body: some View {
        SettingsCard { ProgressView().controlSize(.small).frame(maxWidth: .infinity, minHeight: 44) }
    }
}

private struct SettingsCardFailure: View {
    let error: Error
    let retryTitle: String?
    let onRetry: (() -> Void)?

    var body: some View {
        SettingsCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                Text(error.localizedDescription)
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                if let retryTitle, let onRetry { Button(retryTitle, action: onRetry) }
            }
        }
    }
}

// MARK: - General › Accessibility

struct SettingsAccessibilitySection: View {
    let state: AccessibilityState
    let onOpenSettings: () -> Void

    var body: some View {
        switch state {
        case .loading:
            SettingsCardLoading()
        case .data(let granted):
            SettingsAccessibilityDataView(granted: granted, onOpenSettings: onOpenSettings)
        case .failure(let error):
            SettingsCardFailure(error: error, retryTitle: nil, onRetry: nil)
        }
    }
}

private struct SettingsAccessibilityDataView: View {
    let granted: Bool
    let onOpenSettings: () -> Void

    var body: some View {
        SettingsCard(title: "Permission") {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Color.blue.gradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text("Accessibility").font(.system(size: 13, weight: .semibold))
                        StatusPill(text: granted ? "On" : "Off", color: granted ? .green : .orange)
                    }
                    Text("Lets Key Brain read and replace the text in the field you're typing in, only when you press the shortcut. Password fields are never read.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                if !granted { Button("Turn On…", action: onOpenSettings).buttonStyle(.borderedProminent) }
            }
        }
    }
}

// MARK: - General › Typing language and test mode

struct SettingsGeneralSection: View {
    let state: GeneralState
    let onSelectTyping: (TypingLanguage?) -> Void
    let onTestMode: (Bool) -> Void

    var body: some View {
        switch state {
        case .loading:
            SettingsCardLoading()
        case .data(let info):
            SettingsGeneralDataView(info: info, onSelectTyping: onSelectTyping, onTestMode: onTestMode)
        case .failure(let error):
            SettingsCardFailure(error: error, retryTitle: nil, onRetry: nil)
        }
    }
}

private struct SettingsGeneralDataView: View {
    let info: GeneralInfo
    let onSelectTyping: (TypingLanguage?) -> Void
    let onTestMode: (Bool) -> Void

    var body: some View {
        SettingsCard(title: "To English",
                     footer: "Helps the AI read words typed in English letters, like Singlish or Hinglish. Your own script works too.") {
            HStack {
                Text("I usually type")
                Spacer()
                Picker("I usually type", selection: Binding(get: { info.typing }, set: onSelectTyping)) {
                    Text("Any language").tag(TypingLanguage?.none)
                    Divider()
                    ForEach(TypingLanguage.allCases) { typing in
                        Text(Self.name(typing)).tag(TypingLanguage?.some(typing))
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
        }
        if info.testModeAvailable {
            SettingsCard(title: "Developer") {
                SwitchRow(title: "Test mode", detail: "No AI: tools only UPPERCASE the text. Debug builds only.",
                          isOn: Binding(get: { info.testMode }, set: onTestMode))
            }
        }
    }

    private static func name(_ typing: TypingLanguage) -> String {
        let language = Locale(identifier: "en").localizedString(forLanguageCode: typing.languageCode) ?? typing.languageCode
        switch typing {
        case .english, .spanish, .french: return language
        default: return "\(language) (\(typing.mixName))"
        }
    }
}

// MARK: - AI › Provider and key

struct SettingsAIKeySection: View {
    let state: AIKeyState
    let onSelectProvider: (AIProvider) -> Void
    let onSave: (String) -> Void
    let onRemove: () -> Void
    let onDismissError: () -> Void

    var body: some View {
        switch state {
        case .loading:
            SettingsAIKeyLoadingView()
        case .data(let info):
            SettingsAIKeyDataView(info: info, onSelectProvider: onSelectProvider, onSave: onSave, onRemove: onRemove)
        case .failure(let error):
            SettingsCardFailure(error: error, retryTitle: "Back", onRetry: onDismissError)
        }
    }
}

private struct SettingsAIKeyLoadingView: View {
    var body: some View {
        SettingsCard(title: "Your key") {
            HStack(spacing: 10) {
                ProgressView().controlSize(.small)
                Text("Checking your key with the provider…").foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
    }
}

private struct SettingsAIKeyDataView: View {
    let info: AIKeyInfo
    let onSelectProvider: (AIProvider) -> Void
    let onSave: (String) -> Void
    let onRemove: () -> Void

    @State private var draft = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AI").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary).padding(.leading, 4)
            HStack(spacing: 12) {
                ForEach(AIProvider.allCases) { provider in
                    ProviderCard(provider: provider, isSelected: provider == info.provider) {
                        onSelectProvider(provider)
                    }
                }
            }
        }

        SettingsCard(title: "Your \(info.provider.shortName) key",
                     footer: info.hasSavedKey ? nil : "Free keys work. Key Brain checks the key with \(info.provider.company) before saving it.") {
            if info.hasSavedKey {
                HStack(spacing: 12) {
                    Image(systemName: "key.fill")
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.green.gradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(info.maskedKey ?? info.provider.keyName)
                                .font(.system(size: 13, weight: .medium).monospaced())
                            StatusPill(text: "Saved", color: .green)
                        }
                        if let savedAt = info.savedAt {
                            Text("Added \(savedAt.formatted(date: .abbreviated, time: .omitted)) · in this Mac's Keychain")
                                .font(.system(size: 11)).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button("Remove", role: .destructive, action: onRemove)
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        SecureField(info.provider.keyName, text: $draft, prompt: Text("Paste your \(info.provider.keyName)"))
                            .textFieldStyle(.roundedBorder)
                        Button("Save Key") {
                            onSave(draft)
                            draft = ""
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    Link("Get a key from \(info.provider.keyPageName) ↗", destination: info.provider.keyPageURL)
                        .font(.system(size: 12))
                }
            }
        }
    }
}

/// A big selectable card for Gemini or ChatGPT.
private struct ProviderCard: View {
    let provider: AIProvider
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(provider == .gemini ? "GeminiLogo" : "OpenAILogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(provider.shortName).font(.system(size: 14, weight: .semibold))
                    Text(provider.company).font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 17))
                    .foregroundStyle(isSelected ? Theme.accent : Color.secondary.opacity(0.5))
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isSelected ? Theme.accent : Color.primary.opacity(0.07), lineWidth: isSelected ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - AI › Model

struct SettingsModelsSection: View {
    let state: ModelsState
    let onSelect: (String) -> Void

    var body: some View {
        switch state {
        case .loading:
            SettingsCardLoading()
        case .data(let info):
            SettingsModelsDataView(info: info, onSelect: onSelect)
        case .failure(let error):
            SettingsCardFailure(error: error, retryTitle: nil, onRetry: nil)
        }
    }
}

private struct SettingsModelsDataView: View {
    let info: ModelsInfo
    let onSelect: (String) -> Void

    var body: some View {
        SettingsCard(title: "Model", footer: "Lighter models answer faster and cost less. The first one is recommended.") {
            HStack {
                Text("\(info.provider.shortName) model")
                Spacer()
                Picker("Model", selection: Binding(get: { info.selected }, set: onSelect)) {
                    ForEach(info.models, id: \.self) { Text($0).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
            }
        }
    }
}

private struct SettingsPrivacyNote: View {
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.shield.fill").foregroundStyle(.green).font(.system(size: 16))
            Text("Your key stays in this Mac's Keychain. Your text goes straight from this Mac to Google or OpenAI, never to Key Brain's servers.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - Shortcuts

struct SettingsShortcutsSection: View {
    let state: ShortcutsState
    let onRecord: (ShortcutAction) -> Void
    let onReset: () -> Void

    var body: some View {
        switch state {
        case .loading:
            SettingsCardLoading()
        case .data(let info):
            SettingsShortcutsDataView(info: info, onRecord: onRecord, onReset: onReset)
        case .failure(let error):
            SettingsCardFailure(error: error, retryTitle: "Reset", onRetry: onReset)
        }
    }
}

private struct SettingsShortcutsDataView: View {
    let info: ShortcutsInfo
    let onRecord: (ShortcutAction) -> Void
    let onReset: () -> Void

    var body: some View {
        ForEach(ShortcutAction.allCases) { action in
            ShortcutCard(action: action, shortcut: info.shortcuts[action],
                         isRecording: info.recording == action,
                         isRefused: info.refused.contains(action),
                         onRecord: { onRecord(action) })
        }
        HStack(alignment: .top) {
            Image(systemName: "lightbulb.fill").foregroundStyle(.yellow)
            Text("If ⌃Space switches your keyboard language instead, choose another shortcut, or turn off “Select the previous input source” in System Settings › Keyboard › Keyboard Shortcuts › Input Sources.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
        HStack {
            Spacer()
            Button("Reset to Defaults", action: onReset)
        }
    }
}

private struct ShortcutCard: View {
    let action: ShortcutAction
    let shortcut: Shortcut?
    let isRecording: Bool
    let isRefused: Bool
    let onRecord: () -> Void

    private var detail: String {
        switch action {
        case .toEnglish: return "Turns what you typed into natural English, right in the text box."
        case .toolPicker: return "Opens every tool at your cursor: Improve, Fix grammar, Friendly, Formal, Flirty, Simplify."
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(action.title).font(.system(size: 14, weight: .semibold))
                    if isRefused { StatusPill(text: "Taken by another app", color: .red) }
                }
                Text(detail).font(.system(size: 12)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            if isRecording {
                Text("Press keys…  esc cancels")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Theme.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            } else {
                VStack(alignment: .trailing, spacing: 6) {
                    Button(action: onRecord) {
                        if let shortcut { BigShortcutKeys(shortcut: shortcut) } else { Text("Set") }
                    }
                    .buttonStyle(.plain)
                    .help("Click to change")
                    Button("Change", action: onRecord)
                        .buttonStyle(.link)
                        .font(.system(size: 11))
                }
            }
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(isRecording ? Theme.accent : Color.primary.opacity(0.07), lineWidth: isRecording ? 2 : 1))
    }
}

/// Big 3-D keycaps, like the iPhone app's.
private struct BigShortcutKeys: View {
    let shortcut: Shortcut

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                Text(part)
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 10)
                    .frame(minWidth: 34, minHeight: 32)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Color(nsColor: .textBackgroundColor))
                            .shadow(color: .black.opacity(0.25), radius: 0, y: 2)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color.primary.opacity(0.12)))
            }
        }
    }

    private var parts: [String] {
        shortcut.displayString.dropLast(shortcut.keyLabel.count).map(String.init) + [shortcut.keyLabel]
    }
}

// MARK: - Appearance

struct SettingsAppearanceSection: View {
    let state: AppearanceState
    let onSelectStyle: (ProgressStyle) -> Void
    let onPreview: () -> Void
    let onOpensAtLogin: (Bool) -> Void
    let onDismissError: () -> Void

    var body: some View {
        switch state {
        case .loading:
            SettingsCardLoading()
        case .data(let info):
            SettingsAppearanceDataView(info: info, onSelectStyle: onSelectStyle, onPreview: onPreview,
                                       onOpensAtLogin: onOpensAtLogin)
        case .failure(let error):
            SettingsCardFailure(error: error, retryTitle: "OK", onRetry: onDismissError)
        }
    }
}

private struct SettingsAppearanceDataView: View {
    let info: AppearanceInfo
    let onSelectStyle: (ProgressStyle) -> Void
    let onPreview: () -> Void
    let onOpensAtLogin: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Show progress and Undo").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                Spacer()
                Button(action: onPreview) { Label("Preview", systemImage: "play.fill") }
                    .controlSize(.small)
            }
            .padding(.horizontal, 4)
            HStack(spacing: 12) {
                ForEach(ProgressStyle.allCases) { style in
                    StyleCard(style: style, isSelected: style == info.style) { onSelectStyle(style) }
                }
            }
        }
        SettingsCard(title: "Startup",
                     footer: info.loginNeedsApproval ? "Allow Key Brain in System Settings › General › Login Items." : nil) {
            SwitchRow(title: "Open Key Brain at login", detail: "So ⌃Space works as soon as you start your Mac.",
                      isOn: Binding(get: { info.opensAtLogin }, set: onOpensAtLogin))
        }
    }
}

/// A selectable card with a small drawing of the style.
private struct StyleCard: View {
    let style: ProgressStyle
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                StyleIllustration(style: style)
                    .frame(height: 96)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(style.title).font(.system(size: 13, weight: .semibold))
                        Text(style.detail).font(.system(size: 11)).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 17))
                        .foregroundStyle(isSelected ? Theme.accent : Color.secondary.opacity(0.5))
                }
            }
            .padding(12)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isSelected ? Theme.accent : Color.primary.opacity(0.07), lineWidth: isSelected ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct StyleIllustration: View {
    let style: ProgressStyle

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(hex: 0x6D4AFF).opacity(0.55), Color(hex: 0x0E7490).opacity(0.45)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            switch style {
            case .island:
                IslandShape(ear: 4, bottomRadius: 10)
                    .fill(.black)
                    .frame(width: 150, height: 34)
                    .overlay(alignment: .bottom) {
                        HStack(spacing: 5) {
                            Circle().fill(Color(hex: 0x4ADE80)).frame(width: 5, height: 5)
                            Capsule().fill(.white.opacity(0.85)).frame(width: 62, height: 5)
                            Capsule().fill(.white).frame(width: 22, height: 9)
                        }
                        .padding(.bottom, 8)
                    }
                Capsule().fill(.white.opacity(0.75)).frame(width: 140, height: 6).offset(y: 60)
            case .cursor:
                VStack(alignment: .leading, spacing: 6) {
                    Capsule().fill(.white.opacity(0.75)).frame(width: 120, height: 6)
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Theme.ink)
                        .frame(width: 110, height: 22)
                        .overlay {
                            HStack(spacing: 5) {
                                Circle().fill(Color(hex: 0x4ADE80)).frame(width: 5, height: 5)
                                Capsule().fill(.white.opacity(0.85)).frame(width: 50, height: 5)
                                Capsule().fill(.white).frame(width: 20, height: 9)
                            }
                        }
                }
                .padding(.top, 30)
            }
        }
    }
}

// MARK: - About

struct SettingsAbout: View {
    private var version: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return "Version \(short) (\(build))"
    }

    var body: some View {
        VStack(spacing: 14) {
            AppIconArtwork(size: 96)
                .shadow(color: Theme.accent.opacity(0.35), radius: 16, y: 8)
            Text(verbatim: "Key Brain for Mac")
                .font(.system(size: 22, weight: .heavy))
                .fontWidth(.expanded)
            Text("Type in your own language in any app. Press ⌃Space. It becomes natural English.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text(version).font(.system(size: 11)).foregroundStyle(.tertiary)
            HStack(spacing: 16) {
                Link("Website", destination: URL(string: "https://key-brain.vercel.app")!)
                Link("Privacy", destination: URL(string: "https://key-brain.vercel.app/privacy/")!)
                Link("Support", destination: URL(string: "https://key-brain.vercel.app/support/")!)
            }
            .font(.system(size: 12, weight: .medium))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    }
}
