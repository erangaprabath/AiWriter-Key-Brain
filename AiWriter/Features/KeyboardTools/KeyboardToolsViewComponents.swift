//
//  KeyboardToolsViewComponents.swift
//  AiWriter — Features/KeyboardTools
//

import SwiftUI

// MARK: - Keyboard on top

/// The real keyboard, drawn a little smaller so the tools below stay in view.
struct KeyboardToolsPreview: View {
    @ObservedObject var keyboard: KeyboardViewModel
    let chosen: [QuickTool]

    private static let keyboardHeight: CGFloat = 264
    private static let scale: CGFloat = 0.76

    var body: some View {
        Color.clear
            .frame(height: Self.keyboardHeight * Self.scale)
            .overlay {
                GeometryReader { geo in
                    KeyboardView(viewModel: keyboard)
                        // The strip reads its tools once; a new pick draws it again.
                        .id(chosen)
                        .frame(width: geo.size.width / Self.scale, height: Self.keyboardHeight)
                        .scaleEffect(Self.scale, anchor: .topLeading)
                }
                // Keys keep their left-to-right place in Arabic too.
                .environment(\.layoutDirection, .leftToRight)
            }
            .clipShape(RoundedRectangle(cornerRadius: Glass.cardRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Glass.cardRadius, style: .continuous).stroke(Glass.stroke, lineWidth: 1))
            .shadow(color: Theme.shadowLifted, radius: 16, x: 0, y: 8)
            // A picture of the result: the tools are added with the cards.
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Keyboard preview")
    }
}

// MARK: - Tools (loading / data / failure)

struct KeyboardToolsListView: View {
    let state: KeyboardToolsState
    let group: KeyboardToolGroup
    /// "On your keyboard" over the strip, where no keyboard is shown.
    var showsLabel = false
    let onGroup: (KeyboardToolGroup) -> Void
    let onToggle: (QuickTool) -> Void
    let onReset: () -> Void

    var body: some View {
        switch state {
        case .loading:
            KeyboardToolsLoadingView()
        case .data(let list):
            KeyboardToolsDataView(list: list, group: group, showsLabel: showsLabel, onGroup: onGroup, onToggle: onToggle, onReset: onReset)
        case .failure(let error):
            KeyboardToolsFailureView(error: error)
        }
    }
}

private struct KeyboardToolsLoadingView: View {
    var body: some View {
        ProgressView().frame(maxWidth: .infinity, minHeight: 160)
    }
}

private struct KeyboardToolsDataView: View {
    let list: KeyboardToolsList
    let group: KeyboardToolGroup
    /// "On your keyboard" over the strip, where no keyboard is shown.
    var showsLabel = false
    let onGroup: (KeyboardToolGroup) -> Void
    let onToggle: (QuickTool) -> Void
    let onReset: () -> Void

    var body: some View {
        // What's on the keyboard stays in view while the cards scroll.
        LazyVStack(alignment: .leading, spacing: 12, pinnedViews: .sectionHeaders) {
            Section {
                Picker(selection: Binding(get: { group }, set: onGroup)) {
                    ForEach(KeyboardToolGroup.allCases) { Text(verbatim: $0.title).tag($0) }
                } label: {
                    Text("Tools")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("tools.group")

                ForEach(group.tools) { tool in
                    KeyboardToolCard(tool: tool, isAdded: list.chosen.contains(tool)) { onToggle(tool) }
                }

                if !list.isDefault {
                    Button(action: onReset) {
                        Label("Back to the default tools", systemImage: "arrow.counterclockwise")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("tools.reset")
                }
            } header: {
                QuickToolsStripPreview(chosen: list.chosen, limitReached: list.limitReached, showsLabel: showsLabel, onRemove: onToggle)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
        }
        .sensoryFeedback(.selection, trigger: list.chosen)
        .sensoryFeedback(.warning, trigger: list.limitReached) { _, reached in reached }
    }
}

private struct KeyboardToolsFailureView: View {
    let error: Error

    var body: some View {
        Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)
            .frame(maxWidth: .infinity, minHeight: 80)
    }
}

// MARK: - Card

/// Icon, name and what the tool does, with Add beside it; what it works on
/// under a thin line.
private struct KeyboardToolCard: View {
    let tool: QuickTool
    let isAdded: Bool
    let onToggle: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // At accessibility text sizes Add goes under the words.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
            layout {
                QuickToolIcon(tool: tool, size: 26)
                    .frame(width: 46, height: 46)
                    .background(tool.iconTint(dark: false).opacity(0.12), in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: tool.title)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(verbatim: tool.about)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                .frame(maxWidth: .infinity, alignment: .leading)
                // Only this button reacts, so a scroll that starts on a card
                // never adds or removes a tool.
                Button(action: onToggle) { KeyboardToolAddLabel(isAdded: isAdded) }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel(Text(verbatim: "\(tool.title), \(KeyboardToolAddLabel.title(isAdded: isAdded))"))
                    .accessibilityAddTraits(isAdded ? [.isSelected] : [])
                    .accessibilityIdentifier("tools.card.\(tool.rawValue)")
            }

            Divider().overlay(Theme.cardStroke)

            HStack(spacing: 16) {
                fact(tool.source.title, icon: tool.source.icon)
                if tool.needsOwnKey {
                    fact(String(localized: "Needs your own AI key", comment: "Tool card: only works with the user's own Gemini or ChatGPT key"),
                         icon: "key")
                }
            }
        }
        .padding(14)
        .glassCard()
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: isAdded)
        .accessibilityElement(children: .contain)
    }

    private func fact(_ text: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).accessibilityHidden(true)
            Text(verbatim: text)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(Theme.textSecondary)
    }
}

private struct KeyboardToolAddLabel: View {
    let isAdded: Bool

    static func title(isAdded: Bool) -> String {
        isAdded
            ? String(localized: "Added", comment: "Keyboard setup status: the keyboard is added in iOS Settings")
            : String(localized: "Add", comment: "Button: puts this tool on the keyboard's quick strip")
    }

    var body: some View {
        HStack(spacing: 5) {
            if isAdded {
                Image(systemName: "checkmark").font(.caption.weight(.bold))
            }
            Text(verbatim: Self.title(isAdded: isAdded))
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(isAdded ? .white : Theme.textPrimary)
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 14)
        .frame(minHeight: 34)
        .background(isAdded ? Theme.ink : .white, in: Capsule())
        // A 44 pt target around the 34 pt pill.
        .padding(.vertical, 5)
        .contentShape(Rectangle())
    }
}
