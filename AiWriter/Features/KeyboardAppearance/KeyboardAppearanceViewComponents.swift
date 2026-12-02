//
//  KeyboardAppearanceViewComponents.swift
//  AiWriter — Features/KeyboardAppearance
//

import SwiftUI

// MARK: - Section (loading / data / failure)

struct KeyboardAppearanceSectionView: View {
    let state: KeyboardAppearanceState
    var isCompact: Bool = false
    let keyboard: KeyboardViewModel
    let editor: PreviewTextEditor
    let onSelectStyle: (KeyboardStyle) -> Void
    let onSelectTheme: (KeyboardTheme) -> Void

    var body: some View {
        switch state {
        case .loading:
            KeyboardAppearanceLoadingView()
        case .data(let appearance):
            KeyboardAppearanceDataView(
                appearance: appearance,
                isCompact: isCompact,
                keyboard: keyboard,
                editor: editor,
                onSelectStyle: onSelectStyle,
                onSelectTheme: onSelectTheme
            )
        case .failure(let error):
            KeyboardAppearanceFailureView(error: error)
        }
    }
}

private struct KeyboardAppearanceLoadingView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(Theme.card)
            .frame(height: 340)
            .overlay(ProgressView())
    }
}

private struct KeyboardAppearanceDataView: View {
    let appearance: KeyboardAppearance
    let isCompact: Bool
    let keyboard: KeyboardViewModel
    let editor: PreviewTextEditor
    let onSelectStyle: (KeyboardStyle) -> Void
    let onSelectTheme: (KeyboardTheme) -> Void

    var body: some View {
        if isCompact {
            // Onboarding: preview first, then slim pickers with no headers.
            VStack(spacing: 12) {
                KeyboardLivePreview(keyboard: keyboard, editor: editor)
                KeyboardStyleToggle(selected: appearance.style, onSelect: onSelectStyle)
                KeyboardThemePicker(selected: appearance.theme, onSelect: onSelectTheme)
            }
        } else {
            full
        }
    }

    private var full: some View {
        VStack(alignment: .leading, spacing: 18) {
            KeyboardLivePreview(keyboard: keyboard, editor: editor)

            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: String(localized: "Layout", comment: "Section title: keyboard layout options"))
                KeyboardStylePicker(selected: appearance.style, onSelect: onSelectStyle)
            }

            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: String(localized: "Color", comment: "Section title: keyboard color options"), caption: appearance.theme.subtitle)
                KeyboardThemePicker(selected: appearance.theme, onSelect: onSelectTheme)
            }
        }
    }
}

private struct KeyboardAppearanceFailureView: View {
    let error: Error

    var body: some View {
        Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)
            .frame(maxWidth: .infinity, minHeight: 120)
    }
}

// MARK: - Live preview

/// A pretend message field with the real keyboard underneath — fully usable.
struct KeyboardLivePreview: View {
    @ObservedObject var keyboard: KeyboardViewModel
    @ObservedObject var editor: PreviewTextEditor

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 8) {
                HStack(spacing: 2) {
                    Text(editor.text.isEmpty
                         ? String(localized: "Message", comment: "Placeholder in the keyboard preview's message field")
                         : editor.text)
                        .font(.subheadline)
                        .foregroundStyle(editor.text.isEmpty ? Theme.textTertiary : Theme.textPrimary)
                        .lineLimit(2)
                        .truncationMode(.head)
                    Rectangle()
                        .fill(Theme.accent)
                        .frame(width: 2, height: 18)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.canvas, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))

                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .background(Theme.card)

            KeyboardView(viewModel: keyboard)
                .frame(height: 264)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
        .shadow(color: Theme.shadowLifted, radius: 20, x: 0, y: 10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Keyboard preview")
    }
}

// MARK: - Layout picker

struct KeyboardStylePicker: View {
    let selected: KeyboardStyle
    let onSelect: (KeyboardStyle) -> Void

    var body: some View {
        HStack(spacing: 10) {
            ForEach(KeyboardStyle.allCases) { style in
                let isSelected = style == selected
                Button { onSelect(style) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: style == .typingAndAI ? "keyboard" : "sparkles")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.accent)
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? Theme.accent : Theme.cardStroke)
                        }
                        Text(style.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(style.subtitle)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(2, reservesSpace: true)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(isSelected ? Theme.softViolet : Theme.card,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isSelected ? Theme.accent : Theme.cardStroke, lineWidth: isSelected ? 2 : 1)
                    )
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}

/// Slim two-option toggle for onboarding.
struct KeyboardStyleToggle: View {
    let selected: KeyboardStyle
    let onSelect: (KeyboardStyle) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(KeyboardStyle.allCases) { style in
                let isSelected = style == selected
                Button { onSelect(style) } label: {
                    Label(style.title, systemImage: style == .typingAndAI ? "keyboard" : "sparkles")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(isSelected ? Theme.accent : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(3)
        .background(Theme.card, in: Capsule())
        .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
        .sensoryFeedback(.selection, trigger: selected)
    }
}

// MARK: - Color picker

struct KeyboardThemePicker: View {
    let selected: KeyboardTheme
    let onSelect: (KeyboardTheme) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(KeyboardTheme.allCases) { theme in
                let isSelected = theme == selected
                Button { onSelect(theme) } label: {
                    VStack(spacing: 6) {
                        KeyboardThemeSwatch(theme: theme)
                            .frame(height: 46)
                            .padding(3)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(isSelected ? Theme.accent : .clear, lineWidth: 2)
                            )
                        Text(theme.title)
                            .font(.caption.weight(isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? Theme.textPrimary : Theme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("\(theme.title) theme")
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}

/// A tiny keyboard drawn in the theme's colors, split light / dark (every
/// theme follows the iPhone's mode).
struct KeyboardThemeSwatch: View {
    let theme: KeyboardTheme

    var body: some View {
        ZStack {
            mini(KeyboardPalette.resolve(theme, colorScheme: .light))
            mini(KeyboardPalette.resolve(theme, colorScheme: .dark)).mask(DiagonalHalf())
        }
    }

    private func mini(_ palette: KeyboardPalette) -> some View {
        RoundedRectangle(cornerRadius: 11, style: .continuous)
            .fill(palette.base)
            .overlay {
                VStack(spacing: 3) {
                    HStack(spacing: 3) { key(palette.keyFace); key(palette.keyFace); key(palette.keyFace) }
                    HStack(spacing: 3) { key(palette.keyFunction); key(palette.keyFace); key(palette.sideTabFill) }
                }
                .padding(7)
            }
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
    }

    private func key(_ color: Color) -> some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous).fill(color)
    }
}

private struct DiagonalHalf: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
