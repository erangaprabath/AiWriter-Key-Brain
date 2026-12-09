//
//  MarketingCaptureView.swift
//  AiWriter — App (debug builds only)
//
//  Real app screens for the App Store screenshots, in any app language:
//  a chat with the real Key Brain keyboard in a set state, or a real app
//  screen. Marketing/AppStore/capture.sh launches each one in the simulator
//  (KB_CAPTURE=<scene>, KB_APP_LANGUAGE=<code>) and saves the screenshots the
//  poster renderer puts into its phone frames.
//
//  Scenes: hero, onetap, replies, switch, tools, setup.
//

#if DEBUG
import SwiftUI
import Combine

struct MarketingCaptureView: View {
    let scene: String

    init(scene: String) {
        self.scene = scene
        if scene == "tools" {
            // A rough everyday message shows the tools off better than the long sample.
            WorkspaceStore.shared.text = "hey team, quick update. launch moved to friday, pls check the new timeline and lmk if any issues"
        }
    }

    var body: some View {
        Group {
            switch scene {
            case "tools":
                TabView(selection: .constant(1)) {
                    AIWriterView().tag(0).tabItem { Label("Write", systemImage: "square.and.pencil") }
                    EditingView().tag(1).tabItem { Label("Tools", systemImage: "wand.and.stars") }
                    HumanizationView().tag(2).tabItem { Label("Humanize", systemImage: "person.wave.2") }
                    SettingsView(showsDone: false).tag(3).tabItem { Label("Settings", systemImage: "gearshape") }
                }
                .tint(Theme.accent)
            case "setup":
                KeyboardGuideView()
            default:
                CaptureChatScreen(scene: scene)
            }
        }
        .preferredColorScheme(.light)
    }
}

// MARK: - Chat + real keyboard

/// What each chat scene shows. The other person writes in English (that's
/// who Key Brain users write to); only what *you* type follows the language.
private struct CaptureCopy {
    let messages: [(text: String, outgoing: Bool)]
    var copiedIndex: Int? = nil
    /// The text box above the keyboard.
    let field: String
    /// What the keyboard works on (the text before the tool ran).
    let typed: String

    static func make(scene: String, language: String) -> CaptureCopy {
        let japanese = language == "ja"
        switch scene {
        case "onetap":
            return CaptureCopy(
                messages: [("Morning team ☀️", false),
                           ("Morning! Are we still on for the 10am review?", false),
                           ("Yes, see you there", true),
                           ("Great. Can you bring the latest numbers?", false)],
                field: "Hi! Could you send me the report by tomorrow? I need it for the meeting.",
                typed: "hey can u send me the report by tmrw")
        case "replies":
            return CaptureCopy(
                messages: [("Morning! 👋", false),
                           ("Morning! Did you get the slides?", true),
                           ("Yes, they look great. Thanks!", false),
                           ("Are you coming to the office tomorrow for the review?", false)],
                copiedIndex: 3,
                field: japanese ? "明日は無理、オンラインで" : "enna bæ, online karamu",
                typed: japanese ? "明日は無理、オンラインで" : "enna bæ, online karamu")
        case "switch":
            return CaptureCopy(
                messages: [("Great work on the demo today 🎉", false),
                           ("Thanks! Happy it went well", true),
                           ("Can you send the report today?", false),
                           ("Before 5 if possible 🙏", false)],
                field: japanese ? "レポートは4時半までに送ります" : "mama report eka 4.30 venakota yawannam",
                typed: japanese ? "レポートは4時半までに送ります" : "mama report eka 4.30 venakota yawannam")
        default: // hero
            return CaptureCopy(
                messages: [("Hey! Quick one 👋", false),
                           ("Are you coming in tomorrow?", false),
                           ("Not sure yet, will let you know", true),
                           ("No worries, just tell me by tonight", false)],
                field: "I can't come to the office tomorrow, so let's have the meeting online.",
                typed: japanese ? "明日は会社に行けないから、会議はオンラインにしよう"
                                : "mata heta office enna bæ, meeting eka online karamu")
        }
    }
}

/// The keyboard's model, set up in the state each scene needs.
@MainActor
private final class CaptureKeyboard: ObservableObject {
    let keyboard: KeyboardViewModel

    init(scene: String, typed: String) {
        let settings = AppSettingsStore.shared
        settings.keyboardStyle = .typingAndAI
        settings.keyboardTheme = .auto
        settings.aiEngine = .own(.gemini)
        let editor = PreviewTextEditor(text: typed)
        keyboard = KeyboardViewModel(editor: editor, service: DummyRefineService(), enforcesSubscription: false,
                                     switchesEngines: true, ownKeyStore: CaptureKeyStore(),
                                     replyService: DummyReplyService())
        let keyboard = keyboard
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            switch scene {
            case "onetap":
                keyboard.apply(.improve)
            case "replies":
                keyboard.openPanel()
                keyboard.select(.reply)
                keyboard.suggestReplies()
            case "switch":
                keyboard.openEngines()
            default:
                keyboard.apply(.transliterate)
            }
        }
    }
}

/// Pretends both keys are saved, so the Key Brain AI / Gemini / ChatGPT list shows.
private struct CaptureKeyStore: OwnKeyStoring {
    func savedKey(for provider: AIProvider) throws -> SavedOwnKey? {
        SavedOwnKey(provider: provider, key: "sample-key-for-screenshots-0000", savedAt: nil)
    }
    func save(_ key: String, for provider: AIProvider) throws {}
    func remove(for provider: AIProvider) throws {}
}

private struct CaptureChatScreen: View {
    let scene: String
    private let copy: CaptureCopy
    @StateObject private var model: CaptureKeyboard

    init(scene: String) {
        self.scene = scene
        let copy = CaptureCopy.make(scene: scene, language: AppLanguage.code)
        self.copy = copy
        _model = StateObject(wrappedValue: CaptureKeyboard(scene: scene, typed: copy.typed))
    }

    var body: some View {
        VStack(spacing: 0) {
            CaptureChatHeader(name: "Sam")
            VStack(spacing: 8) {
                Spacer(minLength: 0)
                ForEach(Array(copy.messages.enumerated()), id: \.offset) { index, message in
                    if index == copy.copiedIndex {
                        VStack(alignment: .leading, spacing: 6) {
                            Label(String(localized: "Copied"), systemImage: "doc.on.doc.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Theme.accent, in: Capsule())
                            CaptureBubble(text: message.text, outgoing: false, highlighted: true)
                        }
                    } else {
                        CaptureBubble(text: message.text, outgoing: message.outgoing)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 12)

            CaptureField(text: copy.field)

            KeyboardView(viewModel: model.keyboard)
                .frame(height: 264)
            // iOS's own row under every keyboard (globe and dictation).
            HStack {
                Image(systemName: "globe")
                Spacer()
                Image(systemName: "mic")
            }
            .font(.system(size: 22))
            .foregroundStyle(Color(hex: 0x3C3C43))
            .padding(.horizontal, 28)
            .frame(height: 50, alignment: .top)
            .padding(.top, 4)
            .background(Color(hex: 0xE2E3E8))
        }
        .background(Color.white)
        .ignoresSafeArea(edges: .bottom)
    }
}

private struct CaptureChatHeader: View {
    let name: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "chevron.left")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.accent)
            Text(verbatim: String(name.prefix(1)))
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(LinearGradient(colors: [Theme.accent, Color(hex: 0x9B82FF)], startPoint: .top, endPoint: .bottom),
                            in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: name).font(.system(size: 17, weight: .bold)).foregroundStyle(Theme.textPrimary)
                Text(verbatim: "online").font(.system(size: 12)).foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "video").font(.system(size: 19)).foregroundStyle(Theme.accent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0xE5E5EA)).frame(height: 0.5) }
    }
}

private struct CaptureBubble: View {
    let text: String
    let outgoing: Bool
    var highlighted = false

    var body: some View {
        HStack {
            if outgoing { Spacer(minLength: 60) }
            Text(verbatim: text)
                .font(.system(size: 17))
                .foregroundStyle(outgoing ? .white : Theme.textPrimary)
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(outgoing ? Theme.accent : Color(hex: 0xE9E9EB),
                            in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous)
                    .stroke(highlighted ? Theme.accent : .clear, lineWidth: 2.5))
            if !outgoing { Spacer(minLength: 60) }
        }
    }
}

private struct CaptureField: View {
    let text: String

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Image(systemName: "plus")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color(hex: 0x8E8E93))
                .frame(width: 34, height: 34)
                .background(Color(hex: 0xE9E9EB), in: Circle())
            HStack(alignment: .bottom, spacing: 2) {
                Text(verbatim: text)
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Rectangle().fill(Theme.accent).frame(width: 2, height: 21)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(Color(hex: 0xD1D1D6), lineWidth: 1))
            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(Theme.accent)
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
    }
}
#endif
