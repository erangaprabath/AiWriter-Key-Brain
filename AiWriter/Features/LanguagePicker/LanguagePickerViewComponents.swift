//
//  LanguagePickerViewComponents.swift
//  AiWriter — Features/LanguagePicker
//

import SwiftUI

// MARK: - Language list

struct LanguagePickerListView: View {
    let state: LanguagePickerLanguagesState
    let onSelect: (LanguageOption) -> Void

    var body: some View {
        switch state {
        case .loading:
            LanguagePickerListLoadingView()
        case .data(let options):
            LanguagePickerListDataView(options: options, onSelect: onSelect)
        case .failure(let error):
            LanguagePickerListFailureView(error: error)
        }
    }
}

private struct LanguagePickerListLoadingView: View {
    var body: some View {
        ProgressView().frame(maxWidth: .infinity, minHeight: 120)
    }
}

private struct LanguagePickerListDataView: View {
    let options: [LanguageOption]
    let onSelect: (LanguageOption) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(options) { option in
                LanguagePickerRow(option: option) { onSelect(option) }
                if option.id != options.last?.id {
                    Rectangle().fill(Theme.cardStroke).frame(height: 1).padding(.leading, 16)
                }
            }
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
    }
}

private struct LanguagePickerRow: View {
    let option: LanguageOption
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if option.code == nil {
                    Image(systemName: "iphone")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 32, height: 32)
                        .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: option.title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    if let detail = option.detail {
                        Text(verbatim: detail)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                Spacer(minLength: 8)
                Image(systemName: option.isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(option.isSelected ? Theme.accent : Theme.cardStroke)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(option.isSelected ? [.isSelected] : [])
    }
}

private struct LanguagePickerListFailureView: View {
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

// MARK: - Language button (onboarding top bar)

/// "🌐 English ⌄": opens the language list.
struct LanguagePickerButton: View {
    let languageName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "globe")
                Text(verbatim: languageName)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .background(Theme.card, in: Capsule())
            .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Change language", comment: "Button that opens the language list"))
        .accessibilityValue(Text(verbatim: languageName))
    }
}
