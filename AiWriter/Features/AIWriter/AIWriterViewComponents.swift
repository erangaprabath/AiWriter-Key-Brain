//
//  AIWriterViewComponents.swift
//  AiWriter — Features/AIWriter
//

import SwiftUI

enum ResultAnchor {
    static let id = "result"
}

// MARK: - Header: the key character and the plan

struct WriteHeader: View {
    static let characterSize: CGFloat = 124

    let mood: KeyMood
    let beat: Int
    let isPro: Bool
    let onUpgrade: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            // Stands on the edge of the editor card below.
            KeyCharacterView(mood: mood, beat: beat, size: Self.characterSize)
                .padding(.leading, -14)
            Spacer(minLength: 8)
            // Builds with everything unlocked don't show plans at all.
            if !TestBuild.isActive {
                ProBadge(isPro: isPro, onUpgrade: onUpgrade)
                    .fixedSize()
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .padding(.top, 26)
            }
        }
        .padding(.top, -26)
        .padding(.bottom, -Self.characterSize * 0.115)
    }
}

private struct ProBadge: View {
    let isPro: Bool
    let onUpgrade: () -> Void

    var body: some View {
        if isPro {
            Label("Pro", systemImage: "crown.fill")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(minHeight: 30)
                .background(Theme.proGradient, in: Capsule())
                .accessibilityLabel("KIVO Pro is active")
        } else {
            Button(action: onUpgrade) {
                Label("Get Pro", systemImage: "crown.fill")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(minHeight: 34)
                    .background(Theme.ink, in: Capsule())
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressScaleStyle())
        }
    }
}

// MARK: - Keyboard setup banner (loading / data / failure)

struct DashboardSetupBannerView: View {
    let state: DashboardSetupState
    let onOpen: () -> Void

    var body: some View {
        switch state {
        case .loading:
            // Status is read synchronously on appear; nothing to show meanwhile.
            EmptyView()
        case .data(let status):
            DashboardSetupBannerDataView(status: status, onOpen: onOpen)
        case .failure(let error):
            DashboardSetupBannerFailureView(error: error, onOpen: onOpen)
        }
    }
}

private struct DashboardSetupBannerDataView: View {
    let status: KeyboardSetupStatus
    let onOpen: () -> Void

    var body: some View {
        if !status.isComplete {
            Button(action: onOpen) {
                HStack(spacing: 14) {
                    Image(systemName: status.isAdded ? "lock.open.fill" : "keyboard.fill")
                        .font(.headline)
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(status.isAdded ? "Allow Full Access" : "Add the KIVO keyboard")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(status.isAdded
                             ? "Needed for AI tools inside other apps."
                             : "Use these tools in any app you type in.")
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(14)
                .glassCard()
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityHint("Opens the setup guide")
        }
    }
}

private struct DashboardSetupBannerFailureView: View {
    let error: Error
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
    }
}

// MARK: - Editor: their text, then the result in its place

/// Everything the editor card can do.
struct WriteEditorActions {
    let onPaste: (String) -> Void
    let onFile: () -> Void
    let onMic: () -> Void
    let onClear: () -> Void
    let onCopy: () -> Void
    let onUndo: () -> Void
    let onRegenerate: () -> Void
    let onMeltFinished: () -> Void
    let onRemoveAttachment: (Attachment) -> Void
}

struct WriteEditorCard: View {
    @Binding var text: String
    let placeholder: String
    var isFocused: FocusState<Bool>.Binding
    let state: WorkspaceResultState
    let melt: WriteMelt?
    let canUndo: Bool
    let attachments: [Attachment]
    let isRecording: Bool
    let transcript: String
    let micError: String?
    /// A tool was tapped with nothing written yet.
    let needsText: Bool
    /// The field grows to this many lines, then scrolls.
    let maxLines: Int
    let actions: WriteEditorActions

    private var running: RefineMode? { state.runningMode }
    private var result: AIResult? { state.pendingResult }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isRecording {
                RecordingBar(transcript: transcript)
                    .padding([.horizontal, .top], 12)
            }

            field

            if needsText {
                Label("Write or paste your text first.", systemImage: "text.cursor")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 8)
                    .transition(.opacity)
            }

            if let note = result?.note {
                Label(note, systemImage: "info.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 8)
            }

            if let micError {
                Label(micError, systemImage: "mic.slash")
                    .font(.caption)
                    .foregroundStyle(Theme.danger)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 8)
            }

            if !attachments.isEmpty {
                VStack(spacing: 8) {
                    ForEach(attachments) { attachment in
                        AttachmentChip(attachment: attachment) { actions.onRemoveAttachment(attachment) }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }

            Group {
                if let running {
                    WriteRunningBar(mode: running)
                } else if result != nil {
                    WriteResultBar(text: text, canUndo: canUndo, actions: actions)
                } else {
                    WriteInputBar(text: text, canUndo: canUndo, isRecording: isRecording, actions: actions)
                }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 8)
        }
        .glassCard()
        .overlay(
            RoundedRectangle(cornerRadius: Glass.cardRadius, style: .continuous)
                .stroke(Theme.accent.opacity(isFocused.wrappedValue ? 0.45 : 0), lineWidth: 1.5)
        )
        .animation(.easeOut(duration: 0.2), value: isFocused.wrappedValue)
    }

    private var field: some View {
        TextField(placeholder, text: $text, axis: .vertical)
            .focused(isFocused)
            .lineLimit(3...maxLines)
            .foregroundStyle(running?.iconTint(dark: false) ?? Theme.textPrimary)
            .modifier(WorkingPulse(isWorking: running != nil))
            .disabled(running != nil || melt != nil)
            .opacity(melt == nil ? 1 : 0)
            // Hidden and shown at once; MeltingText does the moving.
            .transaction(value: melt) { $0.animation = nil }
            .accessibilityLabel("Your text")
            .accessibilityIdentifier("write.editor")
            .overlay(alignment: .topLeading) {
                if let melt {
                    MeltingText(from: melt.from, to: melt.to, tint: melt.mode.iconTint(dark: false),
                                onFinish: actions.onMeltFinished)
                        .id(melt.id)
                        .lineLimit(maxLines)
                }
            }
            // No extra line spacing: iOS 26 leaves it out of the field's height
            // and cuts off the last line.
            .font(.title3.weight(.medium))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.top, 20)
            .padding(.bottom, 12)
    }
}

/// The text breathes in the tool's color while the AI works on it.
private struct WorkingPulse: ViewModifier {
    let isWorking: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDim = false

    // One view for both states: swapping views would fade the new text in
    // before it melts.
    func body(content: Content) -> some View {
        content
            .opacity(isWorking ? (reduceMotion ? 0.6 : (isDim ? 0.35 : 0.85)) : 1)
            .animation(isWorking && !reduceMotion ? .easeInOut(duration: 0.6).repeatForever(autoreverses: true) : nil,
                       value: isDim)
            .onChange(of: isWorking) { _, working in isDim = working }
    }
}

/// "Fixing grammar…" with the tool's icon (the key character is the spinner).
private struct WriteRunningBar: View {
    let mode: RefineMode

    var body: some View {
        HStack(spacing: 8) {
            ToolIcon(mode: mode, size: 20)
            Text(verbatim: mode.progressTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(mode.iconTint(dark: false))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .frame(minHeight: 44)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(mode.title) in progress")
    }
}

/// Paste, file, dictate, word count, clear.
private struct WriteInputBar: View {
    let text: String
    let canUndo: Bool
    let isRecording: Bool
    let actions: WriteEditorActions
    @Environment(\.dynamicTypeSize) private var typeSize

    private var wordCount: Int {
        text.split { $0.isWhitespace || $0.isNewline }.count
    }

    /// Apple's button, which never shows iOS's "Allow Paste" question.
    private var pasteButton: some View {
        PasteButton(payloadType: String.self) { strings in
            let text = strings.joined(separator: "\n")
            Task { @MainActor in actions.onPaste(text) }
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Group {
                if typeSize.isAccessibilitySize {
                    pasteButton.labelStyle(.iconOnly)
                } else {
                    pasteButton.labelStyle(.titleAndIcon)
                }
            }
            .buttonBorderShape(.capsule)
            .tint(Theme.ink)
            .frame(minHeight: 44)

            WriteBarIcon(systemImage: "paperclip", action: actions.onFile)
                .accessibilityLabel("Import a file")
            WriteBarIcon(systemImage: isRecording ? "stop.fill" : "mic.fill",
                         tint: isRecording ? .white : Theme.textPrimary,
                         fill: isRecording ? Theme.danger : .white.opacity(0.75), action: actions.onMic)
                .accessibilityLabel(isRecording ? "Stop dictation" : "Dictate")

            Spacer(minLength: 4)

            if canUndo {
                WriteUndoButton(action: actions.onUndo)
            } else if !typeSize.isAccessibilitySize {
                Text(wordCount == 1
                     ? String(localized: "1 word", comment: "Word count in the editor when there is exactly one word")
                     : String(localized: "\(wordCount) words", comment: "Word count in the editor; needs plural forms"))
                    .font(.footnote)
                    .lineLimit(1)
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
                    .contentTransition(.numericText())
            }

            if !text.isEmpty {
                Button(action: actions.onClear) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(Theme.textTertiary)
                        .frame(width: 40, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Clear text")
            }
        }
    }
}

/// Copy first, then Undo, try again and share.
private struct WriteResultBar: View {
    let text: String
    let canUndo: Bool
    let actions: WriteEditorActions
    @State private var copied = false

    var body: some View {
        HStack(spacing: 6) {
            Button(action: copy) {
                Label(copied
                        ? String(localized: "Copied", comment: "Shown briefly after the AI result is copied")
                        : String(localized: "Copy", comment: "Button: copy the AI result to the clipboard"),
                      systemImage: copied ? "checkmark" : "doc.on.doc")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 40)
                    .background(copied ? Theme.success : Theme.ink, in: Capsule())
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PillButtonStyle())
            .sensoryFeedback(.success, trigger: copied) { _, isCopied in isCopied }
            .accessibilityIdentifier("write.copy")

            if canUndo { WriteUndoButton(action: actions.onUndo) }

            Spacer(minLength: 0)

            WriteBarIcon(systemImage: "arrow.triangle.2.circlepath", action: actions.onRegenerate)
                .accessibilityLabel(Text("Regenerate", comment: "Button: run the AI tool again for a new result"))
            ShareLink(item: text) {
                WriteBarIcon.Face(systemImage: "square.and.arrow.up")
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityLabel(Text("Share", comment: "Button: share the AI result"))
        }
    }

    private func copy() {
        actions.onCopy()
        withAnimation(.easeOut(duration: 0.15)) { copied = true }
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(.easeOut(duration: 0.2)) { copied = false }
        }
    }
}

private struct WriteUndoButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Undo", systemImage: "arrow.uturn.backward")
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 10)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityIdentifier("write.undo")
    }
}

private struct WriteBarIcon: View {
    let systemImage: String
    var tint: Color = Theme.textPrimary
    var fill: Color = .white.opacity(0.75)
    let action: () -> Void

    var body: some View {
        Button(action: action) { Face(systemImage: systemImage, tint: tint, fill: fill) }
            .buttonStyle(PressScaleStyle())
    }

    struct Face: View {
        let systemImage: String
        var tint: Color = Theme.textPrimary
        var fill: Color = .white.opacity(0.75)

        var body: some View {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(fill, in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
    }
}

// MARK: - Scrolling under the editor

// MARK: - Tools

/// The tools that work on the whole text.
struct WriteToolsGrid: View {
    let modes: [RefineMode]
    let running: RefineMode?
    let onSelect: (RefineMode) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 2 : 4)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: String(localized: "Tools", comment: "Title of the Tools tab"))
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(modes) { mode in
                    WriteToolTile(mode: mode, isRunning: running == mode) { onSelect(mode) }
                }
            }
        }
    }
}

private struct WriteToolTile: View {
    let mode: RefineMode
    let isRunning: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let tint = mode.iconTint(dark: false)
        let shape = RoundedRectangle(cornerRadius: Glass.tileRadius, style: .continuous)
        Button(action: action) {
            VStack(spacing: 5) {
                ToolIcon(mode: mode, size: 27, color: isRunning ? .white : tint)
                Text(mode.shortTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isRunning ? .white : Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 5)
            .frame(maxWidth: .infinity, minHeight: 70)
            .background(isRunning ? tint : Glass.fill, in: shape)
            .overlay(shape.stroke(isRunning ? tint : Glass.stroke, lineWidth: 1))
            .opacity(isEnabled || isRunning ? 1 : 0.5)
            .animation(.easeOut(duration: 0.2), value: isRunning)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(mode.title)
        .accessibilityValue(isRunning ? "Working" : "")
        .accessibilityIdentifier("write.tool.\(mode.rawValue)")
    }
}

/// The one main action: the tool for what they said they need.
struct WriteMainButton: View {
    let tool: SignatureTool
    let isRunning: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ToolIcon(mode: tool.mode, size: 22, color: .white)
                Text(verbatim: tool.button)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Theme.ink, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(PillButtonStyle())
        .accessibilityHint(tool.detail)
        .accessibilityValue(isRunning ? "Working" : "")
        .accessibilityIdentifier("write.signature.\(tool.goal.rawValue)")
    }
}

// MARK: - Translate row

struct DashboardTranslateRow: View {
    var needsOwnKey = false
    let onSelect: (Language) -> Void
    let onMore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: String(localized: "Translate"), caption: needsOwnKey ? SectionHeader.needsOwnKey : nil)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Language.quick) { language in
                        LanguageChip(flag: language.flag, name: language.displayName) { onSelect(language) }
                    }
                    Button(action: onMore) {
                        Label("More", systemImage: "ellipsis")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .padding(.horizontal, 14)
                            .frame(height: 44)
                            .background(Theme.softViolet, in: Capsule())
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel("More languages")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 2)
            }
            .padding(.horizontal, -20)
        }
    }
}

// MARK: - Language picker

struct LanguagePickerSheet: View {
    let onSelect: (Language) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var languages: [Language] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return Language.all }
        return Language.all.filter {
            $0.displayName.localizedCaseInsensitiveContains(trimmed) || $0.name.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            List(languages) { language in
                Button {
                    onSelect(language)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        Text(language.flag).font(.title3).accessibilityHidden(true)
                        Text(language.displayName).foregroundStyle(Theme.textPrimary)
                        Spacer()
                    }
                    .frame(minHeight: 36)
                }
            }
            .overlay {
                if languages.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search languages")
            .navigationTitle("Translate to")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
