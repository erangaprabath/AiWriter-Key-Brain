//
//  UIComponents.swift
//  AiWriter — Features/Shared
//
//  Reusable pieces for the Write / Tools / Humanize tabs.
//

import SwiftUI
import MessageUI

// MARK: - Flow layout (wrapping row)

struct FlowLayout: Layout {
    var spacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = Self.size(of: subview, maxWidth: maxWidth)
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
            let size = Self.size(of: subview, maxWidth: bounds.width)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX; y += rowHeight + spacing; rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }

    /// An item's natural size, but never wider than a row: a long item at a
    /// large text size wraps inside the row instead of running off screen.
    private static func size(of subview: LayoutSubview, maxWidth: CGFloat) -> CGSize {
        let natural = subview.sizeThatFits(.unspecified)
        guard natural.width > maxWidth else { return natural }
        return subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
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
            .background(Glass.fill, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Glass.stroke, lineWidth: 1))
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
            EmphasizedTitle(title)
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
    static var needsOwnKey: String {
        String(localized: "Needs your own AI key", comment: "Tool card: only works with the user's own Gemini or ChatGPT key")
    }

    let title: String
    var caption: String? = nil
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Caption under the title at accessibility text sizes.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        layout {
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if !typeSize.isAccessibilitySize { Spacer() }
            if let caption {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
            }
        }
    }
}

// MARK: - Status bar scrim

/// Fades scrolling content out under the status bar on screens without a
/// pinned header, so text never collides with the clock.
struct StatusBarScrim: ViewModifier {
    func body(content: Content) -> some View {
        // A mask instead of a color: the soft backdrop stays visible.
        content.mask {
            GeometryReader { geo in
                let top = geo.safeAreaInsets.top
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: 10)
                        .padding(.top, max(top - 6, 0))
                    Color.black
                }
                .ignoresSafeArea()
            }
        }
    }
}

extension View {
    func statusBarScrim() -> some View { modifier(StatusBarScrim()) }
}

/// The tools fade out just under the editor instead of being cut off by it.
struct PinnedScrollFade: ViewModifier {
    static let height: CGFloat = 14
    let isPinned: Bool

    func body(content: Content) -> some View {
        if isPinned {
            content.mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: Self.height)
                    Color.black
                }
                .ignoresSafeArea(edges: [.horizontal, .bottom])
            }
        } else {
            content.statusBarScrim()
        }
    }
}

/// A tab's screen: the big title stays in place and the content scrolls under
/// it. On a short screen (landscape) or at accessibility text sizes there's no
/// room for that, so the title scrolls along. No title: only the content.
struct FixedHeaderScrollView<Content: View>: View {
    var title: String? = nil
    @ViewBuilder var content: Content

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var isPinned: Bool {
        title != nil && verticalSizeClass != .compact && !typeSize.isAccessibilitySize
    }

    var body: some View {
        VStack(spacing: 0) {
            if isPinned { header.padding(.bottom, 2) }
            ScrollView {
                VStack(spacing: 0) {
                    if !isPinned { header.padding(.bottom, 18) }
                    content
                }
            }
            // An inset, not padding: a sticky row stops below the fade too.
            .safeAreaInset(edge: .top, spacing: 0) {
                Color.clear.frame(height: isPinned ? PinnedScrollFade.height : 0)
            }
            .modifier(PinnedScrollFade(isPinned: isPinned))
        }
    }

    @ViewBuilder private var header: some View {
        if let title {
            PageHeader(title: title)
                .padding(.horizontal, 20)
                .padding(.top, 8)
        }
    }
}

// MARK: - Icon button (44pt target)

struct IconCircleButton: View {
    let systemImage: String
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 44, height: 44)
                .background(Glass.fill, in: Circle())
                .overlay(Circle().stroke(Glass.stroke, lineWidth: 1))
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
    @Environment(\.dynamicTypeSize) private var typeSize

    private var pasteButton: some View {
        PasteButton(payloadType: String.self) { strings in
            let text = strings.joined(separator: "\n")
            Task { @MainActor in onPaste(text) }
        }
    }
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
                // Icon only at accessibility sizes, so the row fits the screen.
                Group {
                    if typeSize.isAccessibilitySize {
                        pasteButton.labelStyle(.iconOnly)
                    } else {
                        pasteButton.labelStyle(.titleAndIcon)
                    }
                }
                .buttonBorderShape(.capsule)
                .tint(Theme.accent)
                .frame(minHeight: 44)
                if let onFile {
                    Button(action: onFile) {
                        Image(systemName: "paperclip")
                            .font(.subheadline.weight(.semibold))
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
                            .font(.subheadline.weight(.semibold))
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
                } else if !typeSize.isAccessibilitySize {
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
                            .font(.body)
                            .foregroundStyle(Theme.textTertiary)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Clear text")
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
        .background(Glass.fill, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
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
                .background(Glass.fill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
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
            .background(Glass.fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
            .background(Glass.fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(Glass.fill, in: Capsule())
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
                Text(flag).font(.body).accessibilityHidden(true)
                Text(name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize()
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(Glass.fill, in: Capsule())
            .overlay(Capsule().stroke(Glass.stroke, lineWidth: 1))
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("Translate to \(name)")
    }
}

// MARK: - Support email

/// "Need help? Email …": the support address, shown where people get stuck
/// (paywall, billing). Tap to write an email; press and hold to copy it.
struct SupportEmailLink: View {
    var prompt: String = String(localized: "Questions about billing or the app?", comment: "Line above the support email address")
    /// The email's subject, e.g. SupportReport.billingSubject.
    let subject: String
    @Environment(\.openURL) private var openURL
    @State private var showCopied = false

    var body: some View {
        VStack(spacing: 2) {
            Text(prompt)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
            Button {
                SupportEmail.open(subject: subject, with: openURL) { showCopied = true }
            } label: {
                Text(AppLinks.supportEmail)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: 44)
            }
            .contextMenu {
                Button(String(localized: "Copy email address"), systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = AppLinks.supportEmail
                }
            }
            .accessibilityLabel(String(localized: "Email support at \(AppLinks.supportEmail)",
                                       comment: "The argument is the support email address"))
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("supportEmail")
        .supportEmailCopiedAlert(isPresented: $showCopied)
    }
}

/// "Contact support" on an error: an email with the app version, plan and
/// the error that just happened (never the user's text), as in Settings.
/// Apple Mail if it's set up, else the default mail app; with neither, the
/// details are copied.
struct ContactSupportButton: View {
    @Environment(\.openURL) private var openURL
    @State private var showMail = false
    @State private var showCopied = false

    var body: some View {
        Button(String(localized: "Contact support"), action: contact)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .frame(minHeight: 44)
            .accessibilityIdentifier("result.contactSupport")
            .sheet(isPresented: $showMail) {
                SupportMailView().ignoresSafeArea()
            }
            .alert(String(localized: "Details copied", comment: "Alert title: support details were copied"),
                   isPresented: $showCopied) {
                Button(String(localized: "OK"), role: .cancel) {}
            } message: {
                Text("No mail app is set up. Paste the details into an email to \(AppLinks.supportEmail).",
                     comment: "The argument is the support email address")
            }
    }

    private func contact() {
        if MFMailComposeViewController.canSendMail() {
            showMail = true
        } else if let url = SupportReport.mailtoURL {
            openURL(url) { accepted in
                if !accepted { copyDetails() }
            }
        } else {
            copyDetails()
        }
    }

    private func copyDetails() {
        UIPasteboard.general.string = SupportReport.details
        showCopied = true
    }
}

/// Opens the user's mail app with a new email to support. With no mail app,
/// the address is copied instead and `onCopied` tells the user.
@MainActor
enum SupportEmail {
    static func open(subject: String, with openURL: OpenURLAction, onCopied: @escaping () -> Void) {
        guard let url = AppLinks.supportMailto(subject: subject) else { return copy(onCopied) }
        openURL(url) { accepted in
            if !accepted { copy(onCopied) }
        }
    }

    private static func copy(_ onCopied: () -> Void) {
        UIPasteboard.general.string = AppLinks.supportEmail
        onCopied()
    }
}

extension View {
    /// "No mail app is set up. The address was copied."
    func supportEmailCopiedAlert(isPresented: Binding<Bool>) -> some View {
        alert(String(localized: "Email address copied", comment: "Alert title: the support email address was copied"),
              isPresented: isPresented) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text("No mail app is set up on this iPhone. Paste \(AppLinks.supportEmail) into your email app to reach us.",
                 comment: "The argument is the support email address")
        }
    }
}
