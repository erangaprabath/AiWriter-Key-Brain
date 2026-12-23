//
//  QuickToolsViewComponents.swift
//  AiWriter — Features/QuickTools
//

import SwiftUI

// MARK: - Section (loading / data / failure)

struct QuickToolsSectionView: View {
    let state: QuickToolsSelectionState
    let onToggle: (QuickTool) -> Void
    let onReset: () -> Void

    var body: some View {
        switch state {
        case .loading:
            QuickToolsLoadingView()
        case .data(let selection):
            QuickToolsDataView(selection: selection, onToggle: onToggle, onReset: onReset)
        case .failure(let error):
            QuickToolsFailureView(error: error)
        }
    }
}

private struct QuickToolsLoadingView: View {
    var body: some View {
        ProgressView().frame(maxWidth: .infinity, minHeight: 160)
    }
}

private struct QuickToolsDataView: View {
    let selection: QuickToolsSelection
    let onToggle: (QuickTool) -> Void
    let onReset: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            QuickToolsPicker(chosen: selection.chosen, limitReached: selection.limitReached, onToggle: onToggle)
            if !selection.isDefault {
                Button(action: onReset) {
                    Label("Back to the default tools", systemImage: "arrow.counterclockwise")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 44)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct QuickToolsFailureView: View {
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

// MARK: - Picker (also used in onboarding)

/// A preview of the keyboard strip, then every tool and tone to pick from.
struct QuickToolsPicker: View {
    let chosen: [QuickTool]
    let limitReached: Bool
    let onToggle: (QuickTool) -> Void

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
    /// Rewrite tools and Reply, the writing tools, then the tones.
    private var tools: [QuickTool] { UserProfile.quickToolChoices.filter { !$0.isTone && !$0.isWriting } }
    private var writing: [QuickTool] { UserProfile.quickToolChoices.filter(\.isWriting) }
    private var tones: [QuickTool] { UserProfile.quickToolChoices.filter { $0.isTone } }

    var body: some View {
        // The strip and the limit stay in view: the list is longer than a screen.
        LazyVStack(alignment: .leading, spacing: 18, pinnedViews: .sectionHeaders) {
            Section {
                group(title: String(localized: "Tools", comment: "Quick tools picker: rewrite tools section"), tools: tools)
                VStack(alignment: .leading, spacing: 8) {
                    group(title: String(localized: "Writing", comment: "Quick tools picker: section with tools that write a whole message, e.g. Apology"),
                          tools: writing)
                    Text("Type a short idea, then tap the tool to get the whole message. Social media posts need your own Gemini or ChatGPT key.",
                         comment: "Quick tools picker: note under the writing tools")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 4)
                }
                group(title: String(localized: "Tones", comment: "Quick tools picker: tones section"), tools: tones)
            } header: {
                header
            }
        }
        .sensoryFeedback(.selection, trigger: chosen)
        .sensoryFeedback(.warning, trigger: limitReached) { _, reached in reached }
    }

    private var header: some View {
        QuickToolsStripPreview(chosen: chosen, limitReached: limitReached, onRemove: onToggle)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func group(title: String, tools: [QuickTool]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.localizedUppercase)
                .font(.caption.weight(.semibold))
                .kerning(0.6)
                .foregroundStyle(Theme.textSecondary)
                .padding(.leading, 4)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(tools) { tool in
                    QuickToolChip(tool: tool, order: chosen.firstIndex(of: tool).map { $0 + 1 }) { onToggle(tool) }
                }
            }
        }
    }
}

/// How the strip will look above the keys, and how many tools are left to
/// pick. Tapping a tool here removes it, so there's no scrolling back to it.
struct QuickToolsStripPreview: View {
    let chosen: [QuickTool]
    let limitReached: Bool
    /// Off where the keyboard itself is right above (the Tools tab).
    var showsLabel = true
    let onRemove: (QuickTool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showsLabel {
                Label("On your keyboard", systemImage: "keyboard")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
            HStack(spacing: 6) {
                ForEach(chosen) { tool in
                    Button { onRemove(tool) } label: {
                        HStack(spacing: 5) {
                            QuickToolIcon(tool: tool, size: 17)
                            Text(verbatim: tool.shortTitle)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.55)
                        }
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background(Color.white, in: Capsule())
                        .overlay(Capsule().stroke(limitReached ? Theme.accent : Theme.cardStroke, lineWidth: 1))
                        .contentShape(Rectangle().inset(by: -5))
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityHint(Text("Removes it from your keyboard", comment: "Quick tools picker: VoiceOver hint on a chosen tool"))
                    .accessibilityIdentifier("quickTools.chosen.\(tool.rawValue)")
                    .transition(.scale.combined(with: .opacity))
                }
                ForEach(chosen.count..<UserProfile.maxQuickTools, id: \.self) { _ in
                    Capsule()
                        .strokeBorder(Theme.cardStroke, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                }
                KeySparkIcon(height: 14)
                    .frame(width: 40, height: 34)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: chosen)

            Group {
                if limitReached {
                    Label("You can keep up to 3. Tap one here to remove it first.",
                          systemImage: "exclamationmark.circle.fill")
                        .foregroundStyle(Theme.accent)
                } else {
                    Text("Tap to add or remove. \(chosen.count) of \(UserProfile.maxQuickTools) chosen.",
                         comment: "Quick tools picker hint; the numbers are how many tools are chosen and the limit (3)")
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .font(.footnote.weight(.semibold))
            .fixedSize(horizontal: false, vertical: true)
            .animation(.easeInOut(duration: 0.2), value: limitReached)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(hex: 0xE4E0EE), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

private struct QuickToolChip: View {
    let tool: QuickTool
    /// 1, 2 or 3 when chosen (its place on the strip).
    let order: Int?
    let action: () -> Void

    private var isChosen: Bool { order != nil }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                QuickToolIcon(tool: tool, size: 24, color: isChosen ? .white : nil)
                Text(verbatim: tool.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(isChosen ? .white : Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                if let order {
                    Text(order, format: .number)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 22, height: 22)
                        .background(.white, in: Circle())
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(isChosen ? Theme.accent : Glass.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isChosen ? Theme.accent : Theme.cardStroke, lineWidth: 1))
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: isChosen)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityAddTraits(isChosen ? [.isSelected] : [])
        .accessibilityIdentifier("quickTools.\(tool.rawValue)")
    }
}
