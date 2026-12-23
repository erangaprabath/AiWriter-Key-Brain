//
//  KeyboardLanguagesViewComponents.swift
//  AiWriter — Features/KeyboardLanguages
//

import SwiftUI

// MARK: - Section (loading / data / failure)

struct KeyboardLanguagesSectionView: View {
    let state: KeyboardLanguagesState
    let onToggle: (KeyboardInputLanguage) -> Void
    let onStyle: (String, KeyboardInputLanguage) -> Void

    var body: some View {
        switch state {
        case .loading:
            KeyboardLanguagesLoadingView()
        case .data(let items):
            KeyboardLanguagesDataView(items: items, onToggle: onToggle, onStyle: onStyle)
        case .failure(let error):
            KeyboardLanguagesFailureView(error: error)
        }
    }
}

private struct KeyboardLanguagesLoadingView: View {
    var body: some View {
        ProgressView().frame(maxWidth: .infinity, minHeight: 160)
    }
}

private struct KeyboardLanguagesFailureView: View {
    let error: Error

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle")
            Text(error.localizedDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
    }
}

private struct KeyboardLanguagesDataView: View {
    let items: [KeyboardLanguageItem]
    let onToggle: (KeyboardInputLanguage) -> Void
    let onStyle: (String, KeyboardInputLanguage) -> Void

    var body: some View {
        VStack(spacing: 12) {
            ForEach(items) { item in
                KeyboardLanguageCard(item: item,
                                     onToggle: { onToggle(item.language) },
                                     onStyle: { onStyle($0, item.language) })
            }
        }
        .sensoryFeedback(.selection, trigger: items)
    }
}

/// One language: its name, on/off, and (when on) how it's typed.
private struct KeyboardLanguageCard: View {
    let item: KeyboardLanguageItem
    let onToggle: () -> Void
    let onStyle: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                // The language key's caption, as on the keyboard.
                Text(verbatim: item.language.keyLabel)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(item.isOn ? .white : Theme.accent)
                    .frame(width: 44, height: 44)
                    .background(item.isOn ? Theme.accent : Theme.softViolet,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: item.language.nativeName)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    // Its name in the app's language, unless that's the same.
                    if item.language.displayName != item.language.nativeName {
                        Text(verbatim: item.language.displayName)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                Spacer(minLength: 0)
                if item.isLocked {
                    Text("Always on", comment: "Keyboard languages: English can't be turned off")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                } else {
                    Toggle(isOn: Binding(get: { item.isOn }, set: { _ in onToggle() })) {
                        Text(verbatim: item.language.displayName)
                    }
                    .labelsHidden()
                    .tint(Theme.accent)
                }
            }
            .accessibilityElement(children: .combine)

            if item.isOn, let chosen = item.chosenStyle {
                VStack(alignment: .leading, spacing: 8) {
                    Picker(selection: Binding(get: { chosen.id }, set: onStyle)) {
                        ForEach(item.styles) { style in
                            Text(verbatim: style.title).tag(style.id)
                        }
                    } label: {
                        Text("Typing style", comment: "Keyboard languages: how a language is typed (Phonetic or its own keys)")
                    }
                    .pickerStyle(.segmented)
                    Text(verbatim: chosen.subtitle)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Glass.fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .stroke(item.isOn ? Theme.accent.opacity(0.35) : Theme.cardStroke, lineWidth: 1))
        .animation(.easeInOut(duration: 0.2), value: item.isOn)
    }
}
