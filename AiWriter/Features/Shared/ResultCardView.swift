//
//  ResultCardView.swift
//  AiWriter — Features/Shared
//
//  The result card used on every tab, plus its loading and failure states.
//  Shows which tool produced the text, primary actions (Use text, Humanize…)
//  and Copy / Share / Regenerate.
//

import SwiftUI

struct ResultCardView: View {
    let result: AIResult
    var primary: ResultAction? = nil
    var secondary: ResultAction? = nil
    let onRegenerate: () -> Void
    let onDismiss: () -> Void

    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            Text(result.text)
                .font(.body)
                .lineSpacing(3)
                .foregroundStyle(Theme.textPrimary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let note = result.note {
                Label(note, systemImage: "info.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if primary != nil || secondary != nil {
                HStack(spacing: 10) {
                    if let secondary {
                        BrandButton(title: secondary.title, systemImage: secondary.icon,
                                    kind: .secondary, action: secondary.action)
                    }
                    if let primary {
                        BrandButton(title: primary.title, systemImage: primary.icon,
                                    kind: .dark, action: primary.action)
                    }
                }
            }

            Divider().overlay(Theme.cardStroke)

            footer
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.accent.opacity(0.35), lineWidth: 1.5))
        .shadow(color: Theme.accent.opacity(0.12), radius: 20, x: 0, y: 10)
    }

    private var header: some View {
        HStack(spacing: 10) {
            ModeBadge(mode: result.mode)
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 30, height: 30)
                    .background(Theme.softViolet.opacity(0.7), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityLabel("Dismiss result")
        }
        .padding(.top, -8)
        .padding(.trailing, -8)
    }

    private var footer: some View {
        HStack(spacing: 4) {
            FooterButton(title: copied
                            ? String(localized: "Copied", comment: "Shown briefly after the AI result is copied")
                            : String(localized: "Copy", comment: "Button: copy the AI result to the clipboard"),
                         systemImage: copied ? "checkmark" : "doc.on.doc",
                         tint: copied ? Theme.success : Theme.textSecondary) {
                UIPasteboard.general.string = result.text
                withAnimation(.easeOut(duration: 0.15)) { copied = true }
                Task {
                    try? await Task.sleep(for: .seconds(1.6))
                    withAnimation(.easeOut(duration: 0.2)) { copied = false }
                }
            }
            .sensoryFeedback(.success, trigger: copied) { _, isCopied in isCopied }

            ShareLink(item: result.text) {
                Label(String(localized: "Share", comment: "Button: share the AI result"),
                      systemImage: "square.and.arrow.up")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 44)
            }

            Spacer()

            FooterButton(title: String(localized: "Regenerate", comment: "Button: run the AI tool again for a new result"),
                         systemImage: "arrow.triangle.2.circlepath",
                         tint: Theme.accent, action: onRegenerate)
        }
        .padding(.bottom, -6)
    }
}

private struct FooterButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tint)
                .padding(.horizontal, 10)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
    }
}

/// Small violet chip naming the tool, e.g. [✦ Improve].
struct ModeBadge: View {
    let mode: RefineMode

    var body: some View {
        Label {
            Text(mode.title)
        } icon: {
            ToolIcon(mode: mode, size: 16, color: Theme.pillText)
        }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.pillText)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Theme.pillBackground, in: Capsule())
    }
}

// MARK: - Loading

/// Skeleton lines instead of a bare spinner, so the wait feels like progress.
struct ResultLoadingCard: View {
    let mode: RefineMode

    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                ModeBadge(mode: mode)
                ProgressView().controlSize(.small).tint(Theme.accent)
                Spacer()
            }
            VStack(alignment: .leading, spacing: 10) {
                ForEach([1.0, 0.92, 0.75], id: \.self) { width in
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Theme.softViolet)
                            .frame(width: geo.size.width * width)
                    }
                    .frame(height: 14)
                }
            }
            .opacity(pulse ? 0.45 : 1)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
        .onAppear { pulse = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(mode.title) in progress")
    }
}

// MARK: - Failure

struct ResultFailureCard: View {
    let error: Error
    let onRetry: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.danger)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 8) {
                Text(error.localizedDescription)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 20) {
                    Button("Try again", action: onRetry)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("result.retry")
                    // Not for "type some text" or "you're offline": support can't help there.
                    if (error as? APIError)?.isOnTheUsersSide != true {
                        ContactSupportButton()
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.danger.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.danger.opacity(0.25), lineWidth: 1))
    }
}

// MARK: - Result section (loading / data / failure)

/// Switches over the shared result state; each tab supplies its own actions.
struct WorkspaceResultSection: View {
    let state: WorkspaceResultState
    var primary: ResultAction? = nil
    var secondary: ResultAction? = nil
    let onRegenerate: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        switch state {
        case .loading(let mode):
            ResultLoadingCard(mode: mode)
                .transition(.opacity)
        case .data(let outcome):
            switch outcome {
            case .idle:
                EmptyView()
            case .result(let result):
                ResultCardView(result: result, primary: primary, secondary: secondary,
                               onRegenerate: onRegenerate, onDismiss: onDismiss)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        case .failure(let error):
            ResultFailureCard(error: error, onRetry: onRegenerate)
                .transition(.opacity)
        }
    }
}
