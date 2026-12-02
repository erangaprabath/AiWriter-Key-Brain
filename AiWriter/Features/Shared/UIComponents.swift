//
//  UIComponents.swift
//  AiWriter — Features/Shared
//
//  Reusable pieces for the Write / Tools / Humanize tabs.
//

import SwiftUI

// MARK: - Flow layout (wrapping row)

struct FlowLayout: Layout {
    var spacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0; y += rowHeight + spacing; rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth == .infinity ? x : maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x: CGFloat = bounds.minX, y: CGFloat = bounds.minY, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX; y += rowHeight + spacing; rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Surfaces

struct SoftCard<Content: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
            .shadow(color: Theme.shadowSoft, radius: 16, x: 0, y: 8)
    }
}

// MARK: - Headers

/// Large left-aligned title for a tab's root screen.
struct PageHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Section title with an optional caption on the right.
struct SectionHeader: View {
    let title: String
    var caption: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let caption {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

// MARK: - Status bar scrim

/// Fades scrolling content out under the status bar on screens without a
/// pinned header, so text never collides with the clock.
struct StatusBarScrim: ViewModifier {
    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            GeometryReader { geo in
                let top = geo.safeAreaInsets.top
                let fade: CGFloat = 16
                // Solid behind the status bar, then a short fade below it.
                LinearGradient(
                    stops: [
                        .init(color: Theme.canvas, location: 0),
                        .init(color: Theme.canvas, location: top / (top + fade)),
                        .init(color: Theme.canvas.opacity(0), location: 1)
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: top + fade)
                .ignoresSafeArea(edges: .top)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

extension View {
    func statusBarScrim() -> some View { modifier(StatusBarScrim()) }
}

// MARK: - Icon button (44pt target)

struct IconCircleButton: View {
    let systemImage: String
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 44, height: 44)
                .background(Theme.card, in: Circle())
                .overlay(Circle().stroke(Theme.cardStroke, lineWidth: 1))
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - Composer (shared text editor)

/// The one text editor used on every tab: field, attachments, and a toolbar
/// with Paste / File / Mic, a word count and Clear (with Undo).
struct ComposerCard: View {
    @Binding var text: String
    var placeholder: String = String(localized: "Write or paste your text…")
    var lines: ClosedRange<Int> = 5...14
    var isFocused: FocusState<Bool>.Binding
    var attachments: [Attachment] = []
    var onRemoveAttachment: ((Attachment) -> Void)? = nil
    /// The copied text, from Apple's Paste button (which never shows iOS's
    /// "Allow Paste" question, unlike reading the clipboard ourselves).
    let onPaste: (String) -> Void
    var onFile: (() -> Void)? = nil
    var onMic: (() -> Void)? = nil
    var isRecording: Bool = false
    var transcript: String = ""
    var micError: String? = nil

    @State private var undoText: String?

    private var wordCount: Int {
        text.split { $0.isWhitespace || $0.isNewline }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isRecording {
                RecordingBar(transcript: transcript)
                    .padding([.horizontal, .top], 12)
            }

            TextField(placeholder, text: $text, axis: .vertical)
                .focused(isFocused)
                .lineLimit(lines)
                .font(.body)
                .lineSpacing(3)
                .foregroundStyle(Theme.textPrimary)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Your text")

            if let micError {
                Label(micError, systemImage: "mic.slash")
                    .font(.caption)
                    .foregroundStyle(Theme.danger)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }

            if !attachments.isEmpty {
                VStack(spacing: 8) {
                    ForEach(attachments) { attachment in
                        AttachmentChip(attachment: attachment) { onRemoveAttachment?(attachment) }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }

            Divider().overlay(Theme.cardStroke)

            HStack(spacing: 8) {
                PasteButton(payloadType: String.self) { strings in
                    let text = strings.joined(separator: "\n")
                    Task { @MainActor in onPaste(text) }
                }
                .labelStyle(.titleAndIcon)
                .buttonBorderShape(.capsule)
                .tint(Theme.accent)
                .frame(minHeight: 44)
                if let onFile {
                    Button(action: onFile) {
                        Image(systemName: "paperclip")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(width: 44, height: 44)
                            .background(Theme.softViolet.opacity(0.7), in: Circle())
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel("Import a file")
                }
                if let onMic {
                    Button(action: onMic) {
                        Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(isRecording ? .white : Theme.accent)
                            .frame(width: 44, height: 44)
                            .background(isRecording ? Theme.danger : Theme.softViolet, in: Circle())
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel(isRecording ? "Stop dictation" : "Dictate")
                }

                Spacer(minLength: 4)

                if let undoText {
                    Button {
                        text = undoText
                        self.undoText = nil
                    } label: {
                        Label("Undo", systemImage: "arrow.uturn.backward")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(minHeight: 44)
                    }
                    .transition(.opacity)
                } else {
                    Text(wordCount == 1
                         ? String(localized: "1 word", comment: "Word count in the editor when there is exactly one word")
                         : String(localized: "\(wordCount) words", comment: "Word count in the editor; needs plural forms"))
                        .font(.footnote)
                        .lineLimit(1)
                        .fixedSize()
                        .monospacedDigit()
                        .foregroundStyle(Theme.textSecondary)
                        .contentTransition(.numericText())
                }

                if !text.isEmpty {
                    Button {
                        let cleared = text
                        withAnimation(.easeOut(duration: 0.2)) {
                            undoText = cleared
                            text = ""
                        }
                        Task {
                            try? await Task.sleep(for: .seconds(5))
                            withAnimation { if undoText == cleared { undoText = nil } }
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(Theme.textTertiary)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Clear text")
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(isFocused.wrappedValue ? Theme.accent.opacity(0.5) : Theme.cardStroke,
                        lineWidth: isFocused.wrappedValue ? 1.5 : 1)
        )
        .shadow(color: Theme.shadowSoft, radius: 16, x: 0, y: 8)
        .animation(.easeOut(duration: 0.2), value: isFocused.wrappedValue)
    }
}

private struct ComposerToolButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize()
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(Theme.softViolet.opacity(0.7), in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct RecordingBar: View {
    let transcript: String
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(Theme.danger).frame(width: 10, height: 10)
                .opacity(pulse ? 0.3 : 1)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: pulse)
            Text(transcript.isEmpty ? String(localized: "Listening…", comment: "Shown while dictation waits for speech") : transcript)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(2)
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.softViolet.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onAppear { pulse = true }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(transcript.isEmpty ? "Listening" : "Heard: \(transcript)")
    }
}

// MARK: - Attachment chip

struct AttachmentChip: View {
    let attachment: Attachment
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: attachment.symbol)
                .foregroundStyle(Theme.accent)
                .frame(width: 32, height: 32)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(attachment.name).font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary).lineLimit(1)
                Text(attachment.sizeText).font(.caption).foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Remove \(attachment.name)")
        }
        .padding(.leading, 8)
        .background(Theme.softViolet.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Action tile (dashboard grid: icon + title)

struct ActionTile: View {
    let mode: RefineMode
    let isRunning: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(mode.iconTint(dark: false).opacity(0.12))
                        .frame(width: 44, height: 44)
                    if isRunning {
                        ProgressView().tint(Theme.accent)
                    } else {
                        ToolIcon(mode: mode, size: 28)
                    }
                }
                Text(mode.title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(isRunning ? Theme.accent : Theme.cardStroke, lineWidth: isRunning ? 1.5 : 1))
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(mode.title)
        .accessibilityValue(isRunning ? "Working" : "")
    }
}

// MARK: - Tool tile (Tools grid: icon + title + description)

struct ToolTile: View {
    let mode: RefineMode
    let isRunning: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(mode.iconTint(dark: false).opacity(0.12))
                        .frame(width: 40, height: 40)
                    if isRunning {
                        ProgressView().tint(Theme.accent)
                    } else {
                        ToolIcon(mode: mode, size: 26)
                    }
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(mode.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Text(mode.subtitle)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2, reservesSpace: true)
                        .multilineTextAlignment(.leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(isRunning ? Theme.accent : Theme.cardStroke, lineWidth: isRunning ? 1.5 : 1))
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(isRunning ? "Working" : "")
    }
}

// MARK: - Tone chip

struct ToneChip: View {
    let mode: RefineMode
    let isRunning: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if isRunning {
                    ProgressView().controlSize(.small).tint(Theme.accent)
                } else {
                    ToolIcon(mode: mode, size: 20)
                }
                Text(mode.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .fixedSize()
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(Theme.card, in: Capsule())
            .overlay(Capsule().stroke(isRunning ? Theme.accent : Theme.cardStroke, lineWidth: isRunning ? 1.5 : 1))
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityValue(isRunning ? "Working" : "")
    }
}

// MARK: - Language chip (translate row)

struct LanguageChip: View {
    let flag: String
    let name: String
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(flag).font(.system(size: 18)).accessibilityHidden(true)
                Text(name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize()
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(Theme.card, in: Capsule())
            .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("Translate to \(name)")
    }
}
