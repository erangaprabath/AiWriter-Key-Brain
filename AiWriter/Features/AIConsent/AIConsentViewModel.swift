//
//  AIConsentViewModel.swift
//  AiWriter — Features/AIConsent
//
//  "Allow AI processing?" — explains, each on its own card, what Key Brain AI,
//  Google Gemini and OpenAI ChatGPT do with the user's text, then what is
//  sent and when, and records the user's choice before anything is sent
//  (App Review 5.1.1(i) / 5.1.2(i)).
//  All wording lives here so it can be kept in line with the privacy policy
//  (Website/privacy). Changing what's disclosed? Raise
//  AppSettingsStore.aiConsentVersion so everyone is asked again.
//

import Foundation
import Combine

// MARK: - Models

/// One AI service that can process the user's text, explained on its own
/// card: what it does, where the text goes, what happens to it.
struct AIConsentService: Identifiable {
    enum Badge {
        /// Key Brain's own mark.
        case brand
        /// The service's own logo (an asset in the app's catalog), drawn in
        /// its colors on a soft background.
        case logo(asset: String, colors: [UInt], background: UInt)
    }

    struct Fact: Identifiable {
        let id: String
        let label: String
        let text: String
    }

    let id: String
    let name: String
    let summary: String
    let badge: Badge
    let facts: [Fact]
    let policyTitle: String
    let policyURL: URL

    private static var doesLabel: String {
        String(localized: "What it does", comment: "AI consent screen: label on each AI service's card")
    }
    private static var goesLabel: String {
        String(localized: "Where your text goes", comment: "AI consent screen: label on each AI service's card")
    }
    private static var happensLabel: String {
        String(localized: "What happens to it", comment: "AI consent screen: label on each AI service's card (what happens to the user's text)")
    }

    static var all: [AIConsentService] { [keyBrain, chatGPT, gemini] }

    static var keyBrain: AIConsentService {
        AIConsentService(
            id: "keybrain", name: "Key Brain AI",
            summary: String(localized: "Key Brain's own AI service", comment: "AI consent screen: what Key Brain AI is"),
            badge: .brand,
            facts: [
                Fact(id: "does", label: doesLabel,
                     text: String(localized: "Rewrites, translates and writes replies when you haven't chosen your own AI key.",
                                  comment: "AI consent screen, Key Brain AI card: what it does")),
                Fact(id: "goes", label: goesLabel,
                     text: String(localized: "To Key Brain's server, which passes it to OpenAI's GPT models to create your result.",
                                  comment: "AI consent screen, Key Brain AI card: where the text goes")),
                Fact(id: "happens", label: happensLabel,
                     text: String(localized: "Key Brain doesn't store your text, and it's never used to train AI models.",
                                  comment: "AI consent screen, Key Brain AI card: what happens to the text")),
            ],
            policyTitle: String(localized: "Key Brain Privacy Policy", comment: "AI consent screen: link to Key Brain's privacy policy"),
            policyURL: AppLinks.privacyPolicy
        )
    }

    static var gemini: AIConsentService {
        AIConsentService(
            id: "gemini", name: "Google Gemini",
            summary: String(localized: "Google's AI, through the Gemini API", comment: "AI consent screen: what Google Gemini is"),
            badge: .logo(asset: "logo.gemini", colors: [0x4796E3, 0x9168C0, 0xD96570], background: 0xF1F3FE),
            facts: [
                Fact(id: "does", label: doesLabel,
                     text: String(localized: "Used only if you add your own Gemini key.",
                                  comment: "AI consent screen, Google Gemini card: what it does")),
                Fact(id: "goes", label: goesLabel,
                     text: String(localized: "Straight from your iPhone to Google, only when you use your own Gemini key.",
                                  comment: "AI consent screen, Google Gemini card: where the text goes")),
                Fact(id: "happens", label: happensLabel,
                     text: String(localized: "Your Google account's Gemini API terms apply. On a paid plan, Google doesn't use it for training; with a free key, Google may use it to improve its products.",
                                  comment: "AI consent screen, Google Gemini card: what Google does with the text")),
            ],
            policyTitle: AIProvider.gemini.dataPolicyTitle,
            policyURL: AIProvider.gemini.dataPolicyURL
        )
    }

    static var chatGPT: AIConsentService {
        AIConsentService(
            id: "chatgpt", name: "OpenAI ChatGPT",
            summary: String(localized: "OpenAI's GPT models, through the OpenAI API", comment: "AI consent screen: what OpenAI ChatGPT is"),
            badge: .logo(asset: "logo.openai", colors: [0x000000], background: 0xF2F2F2),
            facts: [
                Fact(id: "does", label: doesLabel,
                     text: String(localized: "Runs Key Brain AI, and your own ChatGPT key if you add one.",
                                  comment: "AI consent screen, OpenAI ChatGPT card: what it does")),
                Fact(id: "goes", label: goesLabel,
                     text: String(localized: "To OpenAI: through Key Brain's server for Key Brain AI, or straight from your iPhone with your own key.",
                                  comment: "AI consent screen, OpenAI ChatGPT card: where the text goes")),
                Fact(id: "happens", label: happensLabel,
                     text: String(localized: "OpenAI doesn't use it to train its models and may keep it for up to 30 days only to check for abuse.",
                                  comment: "AI consent screen, OpenAI ChatGPT card: what OpenAI does with the text")),
            ],
            policyTitle: AIProvider.openAI.dataPolicyTitle,
            policyURL: AIProvider.openAI.dataPolicyURL
        )
    }
}

struct AIConsentPoint: Identifiable {
    let id: String
    let icon: String
    let title: String
    let detail: String

    static let all: [AIConsentPoint] = [
        AIConsentPoint(
            id: "what", icon: "doc.text",
            title: String(localized: "What's sent", comment: "AI consent screen heading: what data is sent to the AI companies"),
            detail: String(localized: "The text you're working on, a message you copied (only when you tap Reply, Simplify or Translate), and the tool you chose with its options, like a tone or language. No name, email, contacts or device ID.",
                           comment: "AI consent screen: the data sent to Google and OpenAI. Reply, Simplify and Translate are tool names")
        ),
        AIConsentPoint(
            id: "when", icon: "hand.tap",
            title: String(localized: "Only when you use an AI tool", comment: "AI consent screen heading: when text is sent"),
            detail: String(localized: "Text is sent when you tap a tool, or press Return with English on Return turned on. Typing alone never leaves your device.",
                           comment: "AI consent screen: when text is sent. 'English on Return' is a setting name")
        ),
        AIConsentPoint(
            id: "backup", icon: "arrow.triangle.2.circlepath",
            title: String(localized: "If one is busy", comment: "AI consent screen heading: what happens when an AI service is down"),
            detail: String(localized: "If the service for your own key is busy, Key Brain may try your other key or Key Brain AI, so your tool still works.",
                           comment: "AI consent screen: the backup when the user's own Gemini/ChatGPT key's service is down")
        ),
        AIConsentPoint(
            id: "choice", icon: "switch.2",
            title: String(localized: "Your choice", comment: "AI consent screen heading: the user can change their decision"),
            detail: String(localized: "Change this anytime in Settings › AI processing. If you don't agree, AI tools stay off and the keyboard still types.",
                           comment: "AI consent screen. 'Settings › AI processing' is where the choice is changed in the app")
        ),
    ]
}

/// Where the consent screen is shown — changes the buttons.
enum AIConsentContext {
    /// First-launch step.
    case onboarding
    /// Just-in-time, when a tool needs the AI service.
    case prompt
    /// From Settings, to review or change the choice.
    case settings
}

// MARK: - ViewState

struct AIConsentViewState {
    let services: [AIConsentService] = AIConsentService.all
    let points: [AIConsentPoint] = AIConsentPoint.all
    var status: AIConsent = .unknown
    var context: AIConsentContext = .prompt

    var primaryTitle: String {
        context == .settings && status == .granted
            ? String(localized: "Keep allowed", comment: "Button: keep allowing AI processing")
            : String(localized: "I agree", comment: "Button on the AI consent screen: agree to send text to Google and OpenAI for AI processing")
    }

    var secondaryTitle: String {
        if context == .settings && status == .granted { return String(localized: "Turn off AI processing") }
        return String(localized: "Not now", comment: "Button: decline AI processing for now")
    }

    var isSecondaryDestructive: Bool { context == .settings && status == .granted }

    /// The button asks for agreement (not "Keep allowed" in Settings).
    var asksAgreement: Bool { !(context == .settings && status == .granted) }
}

// MARK: - ViewModel

@MainActor
final class AIConsentViewModel: ObservableObject {

    @Published var viewState = AIConsentViewState()

    private let center: AIConsentCenter

    init(context: AIConsentContext, center: AIConsentCenter? = nil) {
        self.center = center ?? .shared
        viewState.context = context
        viewState.status = self.center.status
    }

    func allow() {
        center.set(.granted)
        viewState.status = .granted
    }

    func decline() {
        center.set(.declined)
        viewState.status = .declined
    }
}
