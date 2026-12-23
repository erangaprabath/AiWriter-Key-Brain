//
//  KeyboardToolsViewModel.swift
//  AiWriter — Features/KeyboardTools
//
//  Every tool that can go on the keyboard's one-tap strip, in three groups.
//

import Foundation
import Combine

// MARK: - Models

enum KeyboardToolGroup: String, CaseIterable, Identifiable {
    case tools, writing, tones

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tools: return String(localized: "Tools", comment: "Quick tools picker: rewrite tools section")
        case .writing: return String(localized: "Writing", comment: "Quick tools picker: section with tools that write a whole message, e.g. Apology")
        case .tones: return String(localized: "Tones", comment: "Quick tools picker: tones section")
        }
    }

    var tools: [QuickTool] {
        UserProfile.quickToolChoices.filter { tool in
            switch self {
            case .tools: return !tool.isTone && !tool.isWriting
            case .writing: return tool.isWriting
            case .tones: return tool.isTone
            }
        }
    }
}

struct KeyboardToolsList: Equatable {
    /// On the keyboard now, in strip order.
    let chosen: [QuickTool]
    /// Still the tools we picked for them.
    let isDefault: Bool
    /// The last tap was refused: already three, or it was the only one left.
    let limitReached: Bool
}

// MARK: - State Enums

enum KeyboardToolsState {
    case loading
    case data(KeyboardToolsList)
    case failure(Error)
}

// MARK: - ViewState

struct KeyboardToolsViewState {
    var tools: KeyboardToolsState = .loading
    var group: KeyboardToolGroup = .tools
}

// MARK: - ViewModel

@MainActor
final class KeyboardToolsViewModel: ObservableObject {

    @Published var viewState = KeyboardToolsViewState()

    private let settings = AppSettingsStore.shared

    /// On the keyboard now (empty until loaded).
    var chosen: [QuickTool] {
        if case .data(let list) = viewState.tools { return list.chosen }
        return []
    }

    func load() {
        show(settings.userProfile, limitReached: false)
    }

    func choose(_ group: KeyboardToolGroup) {
        viewState.group = group
    }

    func toggle(_ tool: QuickTool) {
        var profile = settings.userProfile
        let changed = profile.toggleQuickTool(tool)
        if changed { settings.userProfile = profile }
        show(profile, limitReached: !changed)
    }

    func reset() {
        var profile = settings.userProfile
        profile.resetQuickTools()
        settings.userProfile = profile
        show(profile, limitReached: false)
    }

    private func show(_ profile: UserProfile, limitReached: Bool) {
        viewState.tools = .data(KeyboardToolsList(
            chosen: profile.keyboardQuickTools,
            isDefault: !profile.hasCustomQuickTools,
            limitReached: limitReached
        ))
    }
}

// MARK: - What each tool does

extension QuickTool {

    /// What the tool works on, shown at the bottom of its card.
    enum Source {
        case typedText, copiedMessage, idea

        var title: String {
            switch self {
            case .typedText: return String(localized: "Works on your text", comment: "Tool card: the tool works on the text the user typed")
            case .copiedMessage: return String(localized: "Works on a copied message", comment: "Tool card: the tool works on a message the user copied")
            case .idea: return String(localized: "Works from a short idea", comment: "Tool card: the tool writes a whole message from a few words")
            }
        }

        var icon: String {
            switch self {
            case .typedText: return "text.cursor"
            case .copiedMessage: return "doc.on.doc"
            case .idea: return "lightbulb"
            }
        }
    }

    var source: Source {
        switch self {
        case .mode: return .typedText
        case .reply, .simplifyMessage, .translateMessage: return .copiedMessage
        case .write: return .idea
        }
    }

    var needsOwnKey: Bool {
        if case .write(let situation) = self { return situation.needsOwnKey }
        return false
    }

    /// One plain sentence for the tool's card.
    var about: String {
        switch self {
        case .reply: return String(localized: "Get ready answers to a message you copied.", comment: "Tool card: Reply")
        case .simplifyMessage: return String(localized: "Read a hard message in simple words.", comment: "Tool card: Simplify a copied message")
        case .translateMessage: return String(localized: "Read a message you copied in your own language.", comment: "Tool card: Translate a copied message")
        case .mode(let mode): return mode.cardText
        case .write(let situation): return situation.cardText
        }
    }
}

private extension RefineMode {
    var cardText: String {
        switch self {
        case .transliterate: return String(localized: "Type in your language, even in English letters, and get natural English.", comment: "Tool card: To English")
        case .grammar: return String(localized: "Fix grammar, spelling and punctuation. Your words stay the same.", comment: "Tool card: Fix Grammar")
        case .improve: return String(localized: "Make your text clearer and easier to read.", comment: "Tool card: Improve")
        case .rephrase: return String(localized: "Say the same thing in a different way.", comment: "Tool card: Rephrase")
        case .summarize: return String(localized: "Make a long text short and keep the main points.", comment: "Tool card: Summarize")
        case .makeLonger: return String(localized: "Add more detail to a short text.", comment: "Tool card: Make Longer")
        case .humanize: return String(localized: "Make AI text sound like a real person wrote it.", comment: "Tool card: Humanize")
        case .friendly: return String(localized: "Sound warm and kind.", comment: "Tool card: Friendly tone")
        case .formal: return String(localized: "Sound professional, for work and official messages.", comment: "Tool card: Formal tone")
        case .confident: return String(localized: "Sound sure of what you say.", comment: "Tool card: Confident tone")
        case .casual: return String(localized: "Sound relaxed, like talking to a friend.", comment: "Tool card: Casual tone")
        case .positive: return String(localized: "Sound cheerful and hopeful.", comment: "Tool card: Positive tone")
        case .relaxed: return String(localized: "Sound calm and easygoing.", comment: "Tool card: Relaxed tone")
        case .direct: return String(localized: "Get straight to the point.", comment: "Tool card: Direct tone")
        case .worried: return String(localized: "Show that you care or have a concern.", comment: "Tool card: Worried tone")
        case .flirty: return String(localized: "Sound playful and flirty.", comment: "Tool card: Flirty tone")
        case .romantic: return String(localized: "Sound loving and romantic.", comment: "Tool card: Romantic tone")
        case .pickupLine: return String(localized: "Turn your words into a sweet pick-up line.", comment: "Tool card: Pick-up Line")
        case .simplify, .translate, .explain, .compose: return subtitle
        }
    }
}

private extension WritingSituation {
    var cardText: String {
        switch self {
        case .leaveRequest: return String(localized: "Ask your manager or teacher for time off.", comment: "Tool card: Leave request")
        case .runningLate: return String(localized: "Say you're late and when you'll arrive.", comment: "Tool card: Running late")
        case .apology: return String(localized: "Say sorry in a sincere way.", comment: "Tool card: Apology")
        case .thankYou: return String(localized: "Thank someone warmly.", comment: "Tool card: Thank you")
        case .askToMeet: return String(localized: "Ask for a meeting or a call.", comment: "Tool card: Ask to meet")
        case .followUp: return String(localized: "Remind someone politely about something you're waiting for.", comment: "Tool card: Follow up")
        case .sayNo: return String(localized: "Turn something down without sounding rude.", comment: "Tool card: Say no politely")
        case .complaint: return String(localized: "Explain a problem firmly but politely.", comment: "Tool card: Complaint")
        case .refund: return String(localized: "Ask for your money back and say why.", comment: "Tool card: Refund request")
        case .congratulations: return String(localized: "Congratulate someone on good news.", comment: "Tool card: Congrats")
        case .introduce: return String(localized: "Tell people who you are in a few lines.", comment: "Tool card: Introduce myself")
        case .birthday: return String(localized: "Write a warm birthday message.", comment: "Tool card: Birthday wish")
        case .socialPost: return String(localized: "Turn rough notes into a full post for LinkedIn, Facebook or Instagram.", comment: "Tool card: Social media post")
        }
    }
}
