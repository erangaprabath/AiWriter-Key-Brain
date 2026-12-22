//
//  EditingViewComponents.swift
//  AiWriter — Features/Editing
//

import SwiftUI

// MARK: - Writing tools grid

struct EditingToolsSection: View {
    let running: RefineMode?
    let onSelect: (RefineMode) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    // One tile per row at accessibility text sizes, so tool names aren't cut off.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: String(localized: "Writing tools"),
                          caption: String(localized: "\(EditingViewModel.tools.count) tools", comment: "Number of writing tools; needs plural forms"))
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(EditingViewModel.tools) { mode in
                    ToolTile(mode: mode, isRunning: running == mode) { onSelect(mode) }
                }
            }
        }
    }
}

// MARK: - Tones

struct EditingTonesSection: View {
    let running: RefineMode?
    let onSelect: (RefineMode) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: String(localized: "Tone", comment: "Section title for the tone options"),
                          caption: String(localized: "Rewrite in a new voice"))
            FlowLayout(spacing: 8) {
                ForEach(RefineMode.tones) { mode in
                    ToneChip(mode: mode, isRunning: running == mode) { onSelect(mode) }
                }
            }
        }
    }
}

// MARK: - Write for a situation

/// The keyboard's 12 situations: the text in the box is the idea.
struct EditingSituationsSection: View {
    let running: WritingSituation?
    let onSelect: (WritingSituation) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: String(localized: "Write for a situation", comment: "Tools tab section: write a whole message for a situation"),
                          caption: String(localized: "Type a few words, then pick one"))
            FlowLayout(spacing: 8) {
                ForEach(WritingSituation.allCases) { situation in
                    EditingSituationChip(situation: situation, isRunning: running == situation) { onSelect(situation) }
                }
            }
        }
    }
}

private struct EditingSituationChip: View {
    let situation: WritingSituation
    let isRunning: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if isRunning {
                    ProgressView().controlSize(.small).tint(Theme.accent)
                } else {
                    SituationIcon(situation: situation, size: 20)
                }
                Text(situation.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(Theme.card, in: Capsule())
            .overlay(Capsule().stroke(isRunning ? Theme.accent : Theme.cardStroke, lineWidth: isRunning ? 1.5 : 1))
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityValue(isRunning ? "Working" : "")
    }
}

// MARK: - Reply to a message (loading / data / failure)

struct EditingRepliesSection: View {
    let state: EditingRepliesState
    let hasText: Bool
    let onSuggest: () -> Void
    let onUse: (String) -> Void
    let onCopy: (String) -> Void
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: String(localized: "Reply to a message"),
                          caption: String(localized: "Paste a message you got, then get 3 ready replies"))
            switch state {
            case .loading:
                EditingRepliesLoadingView()
            case .data(let replies):
                if replies.suggestions.isEmpty {
                    EditingSuggestRepliesButton(action: onSuggest)
                        .disabled(!hasText)
                } else {
                    EditingRepliesListView(replies: replies.suggestions, onUse: onUse, onCopy: onCopy, onClear: onClear)
                }
            case .failure(let error):
                EditingRepliesFailureView(error: error, onRetry: onSuggest)
            }
        }
    }
}

private struct EditingSuggestRepliesButton: View {
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                QuickToolIcon(tool: .reply, size: 20, color: .white)
                Text("Suggest replies", comment: "Main button in the keyboard's Reply tab")
                    .font(.headline)
                Spacer(minLength: 0)
                Image(systemName: "arrow.right").font(.subheadline.weight(.bold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(LinearGradient(colors: [Color(hex: 0x17122B), Color(hex: 0x3A2A8C)],
                                       startPoint: .leading, endPoint: .trailing), in: Capsule())
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(PressScaleStyle())
    }
}

private struct EditingRepliesLoadingView: View {
    var body: some View {
        HStack(spacing: 10) {
            ProgressView().tint(Theme.accent)
            Text("Writing replies…").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
    }
}

private struct EditingRepliesListView: View {
    let replies: [String]
    let onUse: (String) -> Void
    let onCopy: (String) -> Void
    let onClear: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            ForEach(replies, id: \.self) { reply in
                VStack(alignment: .leading, spacing: 10) {
                    Text(reply)
                        .font(.body)
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                    HStack(spacing: 10) {
                        Button { onCopy(reply) } label: {
                            Label("Copy", systemImage: "doc.on.doc").font(.subheadline.weight(.semibold))
                        }
                        Button { onUse(reply) } label: {
                            Label(String(localized: "Use text", comment: "Button: replace the editor text with the AI result"),
                                  systemImage: "text.insert").font(.subheadline.weight(.semibold))
                        }
                    }
                    .foregroundStyle(Theme.accent)
                    .buttonStyle(.borderless)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
            }
            Button(action: onClear) {
                Label("Close replies", systemImage: "xmark").font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(minHeight: 44)
            }
        }
    }
}

private struct EditingRepliesFailureView: View {
    let error: Error
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(error.localizedDescription, systemImage: "exclamationmark.circle.fill")
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Try again", action: onRetry)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
    }
}
