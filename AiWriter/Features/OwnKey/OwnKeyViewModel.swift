//
//  OwnKeyViewModel.swift
//  AiWriter — Features/OwnKey
//
//  "Use your own AI key": the user connects Google Gemini, ChatGPT or both,
//  picks a model for each, and chooses what AI tools run on: KIVO AI,
//  Gemini or ChatGPT — one at a time, switchable anytime. A pasted key is
//  checked with its provider, then saved in the Keychain. While one of the
//  user's keys is chosen, KIVO's own AI service isn't used (see
//  RoutingRefineService).
//
//  Not built yet (see FeatureFlags.ownAPIKey): the Own Key plan isn't a real
//  App Store product, so its price here is a placeholder.
//

import Foundation
import Combine

// MARK: - Models

/// One provider in the picker at the top of the screen.
struct OwnKeyTab: Identifiable, Equatable {
    let provider: AIProvider
    /// A key is saved for this provider.
    let isConnected: Bool
    /// AI tools currently run on this provider's key.
    let isInUse: Bool

    var id: String { provider.id }
}

/// One choice in "AI tools use".
struct OwnKeyEngineOption: Identifiable, Equatable {
    let engine: AIEngine
    let title: String
    /// The model, or why it can't be chosen yet.
    let detail: String
    /// False for a provider without a saved key.
    let isAvailable: Bool
    let isSelected: Bool

    var id: String { engine.storedValue }
}

/// What AI tools run on, and the alternatives.
struct OwnKeyEngines: Equatable {
    let options: [OwnKeyEngineOption]

    var selected: OwnKeyEngineOption? { options.first(where: \.isSelected) }
}

/// What the screen shows about the selected provider's key.
struct OwnKeyConnection: Equatable {
    let provider: AIProvider
    /// First and last four characters; nil when no key is saved.
    let maskedKey: String?
    let savedAt: Date?
    /// The model requests go to.
    let model: String
    /// AI tools run on this key right now.
    let isInUse: Bool
    /// What AI tools run on instead, when this key isn't in use.
    let activeName: String

    var isConnected: Bool { maskedKey != nil }
}

/// The models the selected provider's key can use.
struct OwnKeyModels: Equatable {
    let provider: AIProvider
    let selected: String
    let recommended: String
    /// Recommended first, then the rest. Models that failed a test request
    /// are left out.
    let all: [String]
    /// The model being tested after the user tapped it.
    var checking: String? = nil
    /// The result of the last test, shown above the list.
    var notice: OwnKeyModelNotice? = nil
}

struct OwnKeyModelNotice: Equatable {
    let text: String
    let isProblem: Bool
}

/// Result of "Check and save key".
enum OwnKeySaveData: Equatable {
    case idle
    /// Saved, and AI tools now run on this provider.
    case saved(AIProvider)
    /// Saved, but a test request failed for a reason that isn't the model
    /// (no credit, rate limit…): the message says what to fix.
    case savedWithWarning(AIProvider, String)
}

struct OwnKeyStep: Identifiable {
    let id: Int
    let title: String
    let detail: String

    /// Getting a free Gemini key in Google AI Studio, step by step (as the
    /// site works in late 2026: free to start, no card, daily limits).
    static var freeGeminiGuide: [OwnKeyStep] {
        [
            OwnKeyStep(id: 1, title: String(localized: "Open Google AI Studio",
                                            comment: "Google AI Studio is Google's website for Gemini API keys; keep the name"),
                       detail: String(localized: "Sign in with your Google account, the one you use for Gmail or YouTube. It's free.")),
            OwnKeyStep(id: 2, title: String(localized: "Accept Google's terms",
                                            comment: "Getting a free Gemini key, step 2"),
                       detail: String(localized: "The first time, Google asks you to agree to its terms. Tick the box and continue.")),
            OwnKeyStep(id: 3, title: String(localized: "Tap Create API key",
                                            comment: "Create API key is the button name on Google AI Studio; keep it in English if the site is in English"),
                       detail: String(localized: "If a key is already listed, you can use that one. If not, name your key and pick a project. No project yet? Open the list and tap Create project.",
                                      comment: "Create project is a button name on Google AI Studio")),
            OwnKeyStep(id: 4, title: String(localized: "Copy your key",
                                            comment: "Getting a free Gemini key, step 4"),
                       detail: String(localized: "Tap the copy icon, two small squares, next to the key. Then close the page with the button in the top corner.",
                                      comment: "Copy is a button on Google AI Studio; the page is open inside KIVO")),
            OwnKeyStep(id: 5, title: String(localized: "Paste it in KIVO",
                                            comment: "Getting a free Gemini key, step 5"),
                       detail: String(localized: "Come back here and paste it. KIVO checks it right away."))
        ]
    }

    static func all(for provider: AIProvider) -> [OwnKeyStep] {
        switch provider {
        case .gemini:
            return freeGeminiGuide
        case .openAI:
            return [
                OwnKeyStep(id: 1, title: String(localized: "Open \(provider.keyPageName)",
                                                comment: "Opens the page where the user creates an API key, e.g. Open Google AI Studio"),
                           detail: String(localized: "Sign in, then add at least $5 of credit under Billing. A ChatGPT Plus plan doesn't cover this.",
                                          comment: "Billing is a section name on the OpenAI Platform website. ChatGPT Plus is OpenAI's chat subscription")),
                OwnKeyStep(id: 2, title: String(localized: "Create a secret key"),
                           detail: String(localized: "Tap Create new secret key and copy it.",
                                          comment: "Create new secret key is the button name on the OpenAI Platform website")),
                OwnKeyStep(id: 3, title: String(localized: "Paste it here"),
                           detail: String(localized: "Come back to KIVO and tap Paste.",
                                          comment: "Paste is the system Paste button on this screen"))
            ]
        }
    }
}

struct OwnKeyNote: Identifiable {
    let id: String
    let icon: String
    let title: String
    let detail: String

    static func all(for provider: AIProvider) -> [OwnKeyNote] {
        let billing: String
        switch provider {
        case .gemini:
            billing = String(localized: "KIVO adds no AI charges. Google may charge your account, depending on your Gemini API plan.")
        case .openAI:
            billing = String(localized: "KIVO adds no AI charges. OpenAI charges your API account for what you use. A ChatGPT Plus subscription doesn't cover it.")
        }
        return [
            OwnKeyNote(
                id: "billing", icon: "creditcard",
                title: String(localized: "\(provider.company) bills you for AI use",
                              comment: "Argument is the AI company: Google or OpenAI"),
                detail: billing
            ),
            OwnKeyNote(
                id: "storage", icon: "lock.shield",
                title: String(localized: "Kept on this device"),
                detail: String(localized: "Your key is saved in the iOS Keychain and sent only to \(provider.company). We never see it.",
                               comment: "Argument is the AI company: Google or OpenAI")
            ),
            OwnKeyNote(
                id: "terms", icon: "doc.text",
                title: String(localized: "\(provider.company)'s terms apply",
                              comment: "Argument is the AI company: Google or OpenAI"),
                detail: String(localized: "While this key is in use, text you rewrite goes straight to \(provider.company) under your own account's terms. It doesn't pass through KIVO's AI service.",
                               comment: "Argument is the AI company: Google or OpenAI")
            )
        ]
    }
}

/// The lower-priced plan for people who bring their own key.
struct OwnKeyPlan: Equatable {
    /// Localized price, e.g. "$0.99".
    let price: String
    /// e.g. "per month".
    let period: String
    /// True when the user's current plan (Pro) already covers own-key use.
    let isIncluded: Bool
    /// True when the user is on the Own Key plan.
    var isCurrent: Bool = false
}

// MARK: - Plan source

protocol OwnKeyPlanProviding {
    func plan() async throws -> OwnKeyPlan
}

/// Placeholder until the Own Key product exists in App Store Connect and
/// RevenueCat. The real price must then come from the store, so it is shown
/// in each user's own currency.
struct PreviewOwnKeyPlanProvider: OwnKeyPlanProviding {
    func plan() async throws -> OwnKeyPlan {
        OwnKeyPlan(price: "$0.99",
                   period: String(localized: "per month", comment: "Billing period under the Own Key plan's price"),
                   isIncluded: SubscriptionManager.shared.isPro,
                   isCurrent: SubscriptionManager.shared.hasOwnKeyPlan)
    }
}

// MARK: - State Enums

enum OwnKeyEnginesState {
    case loading
    case data(OwnKeyEngines)
    case failure(Error)
}

enum OwnKeyConnectionState {
    case loading
    case data(OwnKeyConnection)
    case failure(Error)
}

/// `loading` = the key is being checked with the provider.
enum OwnKeySaveState {
    case loading
    case data(OwnKeySaveData)
    case failure(Error)
}

enum OwnKeyModelsState {
    case loading
    case data(OwnKeyModels)
    case failure(Error)
}

struct OwnKeyUsageDay: Identifiable, Equatable {
    let date: Date
    let usage: OwnKeyUsage
    var id: Date { date }
}

struct OwnKeyUsageSummary: Equatable {
    let provider: AIProvider
    let today: OwnKeyUsage
    let month: OwnKeyUsage
    /// The last 7 days, oldest first, for the chart.
    var week: [OwnKeyUsageDay] = []
}

enum OwnKeyUsageState {
    case loading
    case data(OwnKeyUsageSummary)
    case failure(Error)
}

enum OwnKeyPlanState {
    case loading
    case data(OwnKeyPlan)
    case failure(Error)
}

// MARK: - ViewState

struct OwnKeyViewState {
    /// The provider being viewed.
    var provider: AIProvider = .gemini
    var tabs: [OwnKeyTab] = AIProvider.allCases.map { OwnKeyTab(provider: $0, isConnected: false, isInUse: false) }
    var engines: OwnKeyEnginesState = .loading
    var connection: OwnKeyConnectionState = .loading
    var save: OwnKeySaveState = .data(.idle)
    var models: OwnKeyModelsState = .loading
    var plan: OwnKeyPlanState = .loading
    /// Today's and this month's tokens with this provider's key (this iPhone).
    var usage: OwnKeyUsageState = .loading

    // Key form
    var draftKey: String = ""
    var isKeyVisible: Bool = false
    /// True while entering a new key over a saved one.
    var isReplacing: Bool = false
    /// True after the user closes the key page: a "Paste your key" card shows
    /// at the top, so copy → Done → Paste is all it takes.
    var offersPasteFromKeyPage: Bool = false

    var steps: [OwnKeyStep] { OwnKeyStep.all(for: provider) }
    var notes: [OwnKeyNote] { OwnKeyNote.all(for: provider) }

    /// The draft without the spaces and line breaks a paste often brings along.
    var cleanedDraft: String { draftKey.trimmingCharacters(in: .whitespacesAndNewlines) }

    var isChecking: Bool {
        if case .loading = save { return true }
        return false
    }

    var canSubmit: Bool { !isChecking && cleanedDraft.count >= OwnKeyViewModel.minimumKeyLength }
}

// MARK: - ViewModel

@MainActor
final class OwnKeyViewModel: ObservableObject {

    @Published var viewState = OwnKeyViewState()

    /// Real keys are longer (Gemini's are 39 characters); this only stops
    /// obvious slips before asking the provider.
    static let minimumKeyLength = 20

    private let store: OwnKeyStoring
    private let validator: OwnKeyValidating
    private let settings: AppSettingsStore
    private let plans: OwnKeyPlanProviding
    private var checkTask: Task<Void, Never>?
    private var modelsTask: Task<Void, Never>?
    private var modelCheckTask: Task<Void, Never>?
    private var didChooseStartTab = false
    /// Open on this provider's tab (from onboarding), whatever is saved.
    private let startProvider: AIProvider?

    /// Defaults are resolved here (on the main actor), not in the signature.
    init(store: OwnKeyStoring? = nil,
         validator: OwnKeyValidating? = nil,
         settings: AppSettingsStore? = nil,
         plans: OwnKeyPlanProviding? = nil,
         startProvider: AIProvider? = nil) {
        self.startProvider = startProvider
        self.store = store ?? KeychainOwnKeyStore()
        self.validator = validator ?? RemoteOwnKeyValidator()
        self.settings = settings ?? .shared
        self.plans = plans ?? StoreOwnKeyPlanProvider()
    }

    // MARK: - Load

    func load() async {
        chooseStartTab()
        loadConnection()
        loadUsage()
        refreshModels()
        await loadPlan()
    }

    /// Opens on the key that is in use, else on a saved key, else on Gemini.
    private func chooseStartTab() {
        guard !didChooseStartTab else { return }
        didChooseStartTab = true
        if let startProvider {
            viewState.provider = startProvider
        } else if let inUse = activeProvider() {
            viewState.provider = inUse
        } else if let saved = AIProvider.allCases.first(where: hasKey) {
            viewState.provider = saved
        }
    }

    func loadConnection() {
        let provider = viewState.provider
        let active = activeProvider()
        viewState.tabs = AIProvider.allCases.map {
            OwnKeyTab(provider: $0, isConnected: hasKey($0), isInUse: $0 == active)
        }
        viewState.engines = .data(makeEngines(active: active))
        do {
            let saved = try store.savedKey(for: provider)
            viewState.connection = .data(OwnKeyConnection(
                provider: provider,
                maskedKey: saved?.masked,
                savedAt: saved?.savedAt,
                model: OwnKeyRouting.model(for: provider, settings: settings),
                isInUse: provider == active,
                activeName: active?.shortName ?? "KIVO AI"
            ))
        } catch {
            viewState.connection = .failure(error)
        }
    }

    private func loadPlan() async {
        viewState.plan = .loading
        do {
            viewState.plan = .data(try await plans.plan())
        } catch {
            viewState.plan = .failure(error)
        }
    }

    // MARK: - Provider

    /// Re-reads the token totals (the keyboard adds to them too).
    func loadUsage() {
        let provider = viewState.provider
        let summary = OwnKeyUsageStore.summary(for: provider)
        let week = OwnKeyUsageStore.daily(for: provider).map { OwnKeyUsageDay(date: $0.date, usage: $0.usage) }
        viewState.usage = .data(OwnKeyUsageSummary(provider: provider, today: summary.today, month: summary.month, week: week))
    }

    func select(_ provider: AIProvider) {
        guard provider != viewState.provider else { return }
        defer { loadUsage() }
        checkTask?.cancel()
        modelCheckTask?.cancel()
        viewState.provider = provider
        viewState.draftKey = ""
        viewState.isKeyVisible = false
        viewState.isReplacing = false
        viewState.offersPasteFromKeyPage = false
        viewState.save = .data(.idle)
        loadConnection()
        refreshModels()
    }

    // MARK: - Key form

    func updateDraft(_ text: String) {
        viewState.draftKey = text
        // Typing again clears the last error.
        if case .failure = viewState.save { viewState.save = .data(.idle) }
    }

    func paste(_ text: String) {
        updateDraft(text.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    // MARK: - Key page round trip

    /// The in-app key page was closed: offer one-tap Paste.
    func keyPageClosed() {
        viewState.offersPasteFromKeyPage = true
    }

    func dismissPasteFromKeyPage() {
        viewState.offersPasteFromKeyPage = false
    }

    /// Paste from the card shown after the key page. A key with the right
    /// shape is checked and saved straight away; anything else stays in the
    /// field with a hint, so nothing that isn't a key is sent anywhere.
    func pasteFromKeyPage(_ text: String) {
        viewState.offersPasteFromKeyPage = false
        paste(text)
        if viewState.provider.looksLikeKey(viewState.cleanedDraft) {
            submit()
        } else {
            viewState.save = .failure(OwnKeyError.malformed)
        }
    }

    func toggleKeyVisibility() {
        viewState.isKeyVisible.toggle()
    }

    /// Checks the key with the provider, saves it, and makes AI tools use it.
    func submit() {
        guard !viewState.isChecking else { return }
        let key = viewState.cleanedDraft
        guard key.count >= Self.minimumKeyLength, !key.contains(where: \.isWhitespace) else {
            viewState.save = .failure(OwnKeyError.malformed)
            return
        }

        let provider = viewState.provider
        viewState.save = .loading
        checkTask = Task { [weak self] in
            guard let self else { return }
            do {
                let models = try await validator.availableModels(for: key, provider: provider)
                try Task.checkCancellation()
                try store.save(key, for: provider)
                // A new key may reach different models: forget old test results.
                settings.clearUnsupportedOwnKeyModels(for: provider)
                rememberModels(models, for: provider)
                // Make sure the model AI tools will use answers with this key.
                let warning = await findWorkingModel(provider: provider, key: key)
                try Task.checkCancellation()
                // A newly added key is the one the user wants to use.
                settings.aiEngine = .own(provider)
                viewState.draftKey = ""
                viewState.isKeyVisible = false
                viewState.isReplacing = false
                viewState.offersPasteFromKeyPage = false
                viewState.save = .data(warning.map { .savedWithWarning(provider, $0) } ?? .saved(provider))
                viewState.models = .data(makeModels(for: provider))
                loadConnection()
            } catch is CancellationError {
                viewState.save = .data(.idle)
            } catch {
                viewState.save = .failure(error)
            }
        }
    }

    // MARK: - Saved key

    // MARK: - What AI tools use

    /// Switches AI tools to KIVO AI, Gemini or ChatGPT. A provider can be
    /// chosen only once its key is saved.
    func selectEngine(_ engine: AIEngine) {
        if let provider = engine.provider, !hasKey(provider) { return }
        // Own Key plan: KIVO AI isn't included.
        if engine == .keyBrain && !OwnKeyRouting.keyBrainAIAllowed(settings: settings) { return }
        settings.aiEngine = engine
        viewState.save = .data(.idle)
        // Show the chosen key's details below.
        if let provider = engine.provider, provider != viewState.provider {
            select(provider)
        } else {
            loadConnection()
        }
    }

    /// "Use Gemini for AI tools" on the selected key's card.
    func useSelectedKey() {
        selectEngine(.own(viewState.provider))
    }

    func startReplacing() {
        viewState.draftKey = ""
        viewState.isKeyVisible = false
        viewState.save = .data(.idle)
        viewState.isReplacing = true
    }

    func cancelReplacing() {
        checkTask?.cancel()
        viewState.draftKey = ""
        viewState.isKeyVisible = false
        viewState.save = .data(.idle)
        viewState.isReplacing = false
        viewState.offersPasteFromKeyPage = false
    }

    func remove() {
        let provider = viewState.provider
        do {
            try store.remove(for: provider)
            if settings.aiEngine == .own(provider) { settings.aiEngine = .keyBrain }
            settings.setOwnKeyModel(nil, for: provider)
            settings.setOwnKeyModels([], for: provider)
            settings.clearUnsupportedOwnKeyModels(for: provider)
            viewState.save = .data(.idle)
            viewState.models = .loading
            loadConnection()
        } catch {
            viewState.save = .failure(error)
        }
    }

    // MARK: - Models

    /// Tests `model` with a tiny request, then uses it. A model that fails
    /// for its own reasons is removed from the list; the current one stays.
    func selectModel(_ model: String) {
        let provider = viewState.provider
        guard case .data(var models) = viewState.models, models.checking == nil, model != models.selected,
              let saved = (try? store.savedKey(for: provider)) ?? nil else { return }
        models.checking = model
        models.notice = nil
        viewState.models = .data(models)

        modelCheckTask?.cancel()
        modelCheckTask = Task { [weak self] in
            guard let self else { return }
            var notice: OwnKeyModelNotice
            do {
                try await validator.checkModel(model, key: saved.key, provider: provider)
                guard !Task.isCancelled else { return }
                use(model, for: provider)
                notice = OwnKeyModelNotice(text: String(localized: "Now using \(model).",
                                                       comment: "Argument is an AI model id, e.g. gemini-flash-latest"),
                                           isProblem: false)
            } catch is CancellationError {
                return
            } catch let error as OwnKeyError where error.isModelProblem {
                settings.markOwnKeyModelUnsupported(model, for: provider)
                notice = OwnKeyModelNotice(text: String(localized: "\(model) doesn't work with your key, so it was removed from the list.",
                                                       comment: "Argument is an AI model id, e.g. gemini-flash-latest"),
                                           isProblem: true)
            } catch {
                notice = OwnKeyModelNotice(text: error.localizedDescription, isProblem: true)
            }
            guard provider == viewState.provider else { return }
            var updated = makeModels(for: provider)
            updated.notice = notice
            viewState.models = .data(updated)
            loadConnection()
        }
    }

    /// Picking the recommended model keeps following the recommendation.
    private func use(_ model: String, for provider: AIProvider) {
        let recommended = OwnKeyRouting.recommendedModel(for: provider,
                                                         available: OwnKeyRouting.usableModels(for: provider, settings: settings))
        settings.setOwnKeyModel(model == recommended ? nil : model, for: provider)
    }

    /// Tests the model AI tools would use; if the model itself fails, tries
    /// the next recommended ones (up to three). Returns a warning when the
    /// test fails for another reason (credit, limits, connection).
    private func findWorkingModel(provider: AIProvider, key: String) async -> String? {
        for _ in 0..<3 {
            let model = OwnKeyRouting.model(for: provider, settings: settings)
            do {
                try await validator.checkModel(model, key: key, provider: provider)
                return nil
            } catch let error as OwnKeyError where error.isModelProblem {
                settings.markOwnKeyModelUnsupported(model, for: provider)
                if settings.ownKeyModel(for: provider) == model { settings.setOwnKeyModel(nil, for: provider) }
            } catch is CancellationError {
                return nil
            } catch {
                return String(localized: "Key saved, but a test request failed: \(error.localizedDescription)",
                              comment: "Argument is an error message")
            }
        }
        return String(localized: "Key saved, but the recommended models didn't answer. Pick a model below.")
    }

    /// Asks the provider which models the saved key can use. The last known
    /// list is shown straight away while the fresh one loads.
    func refreshModels() {
        modelsTask?.cancel()
        let provider = viewState.provider
        guard let saved = (try? store.savedKey(for: provider)) ?? nil else {
            viewState.models = .loading
            return
        }
        let cached = settings.ownKeyModels(for: provider)
        viewState.models = cached.isEmpty ? .loading : .data(makeModels(for: provider))

        modelsTask = Task { [weak self] in
            guard let self else { return }
            do {
                let models = try await validator.availableModels(for: saved.key, provider: provider)
                guard !Task.isCancelled, provider == viewState.provider else { return }
                rememberModels(models, for: provider)
                // Keep a test result on screen while the list refreshes.
                var updated = makeModels(for: provider)
                if case .data(let shown) = viewState.models { updated.notice = shown.notice }
                viewState.models = .data(updated)
                loadConnection()
            } catch is CancellationError {
                // superseded by another provider or refresh
            } catch {
                guard !Task.isCancelled, provider == viewState.provider, cached.isEmpty else { return }
                viewState.models = .failure(error)
            }
        }
    }

    // MARK: - Helpers

    private func activeProvider() -> AIProvider? {
        OwnKeyRouting.activeProvider(store: store, settings: settings)
    }

    private func hasKey(_ provider: AIProvider) -> Bool {
        ((try? store.savedKey(for: provider)) ?? nil) != nil
    }

    private func makeEngines(active: AIProvider?) -> OwnKeyEngines {
        let keyBrainAllowed = OwnKeyRouting.keyBrainAIAllowed(settings: settings)
        var options = [OwnKeyEngineOption(
            engine: .keyBrain, title: "KIVO AI",
            detail: keyBrainAllowed
                ? String(localized: "Included with KIVO")
                : String(localized: "Pro only · not in your Own Key plan"),
            isAvailable: keyBrainAllowed, isSelected: active == nil && keyBrainAllowed
        )]
        for provider in AIProvider.allCases {
            let saved = hasKey(provider)
            options.append(OwnKeyEngineOption(
                engine: .own(provider), title: provider.name,
                detail: saved ? OwnKeyRouting.model(for: provider, settings: settings)
                             : String(localized: "Add a key below to use it"),
                isAvailable: saved, isSelected: provider == active
            ))
        }
        return OwnKeyEngines(options: options)
    }

    /// Saves the key's model list; a picked model the key can no longer use is dropped.
    private func rememberModels(_ models: [String], for provider: AIProvider) {
        settings.setOwnKeyModels(models, for: provider)
        if let picked = settings.ownKeyModel(for: provider), !models.isEmpty, !models.contains(picked) {
            settings.setOwnKeyModel(nil, for: provider)
        }
    }

    /// The list for the picker: only models the key lists and that haven't
    /// failed a test, recommended first.
    private func makeModels(for provider: AIProvider) -> OwnKeyModels {
        let usable = OwnKeyRouting.usableModels(for: provider, settings: settings)
        let recommended = OwnKeyRouting.recommendedModel(for: provider, available: usable)
        let selected = OwnKeyRouting.model(for: provider, settings: settings)
        var all = [recommended]
        for model in [selected] + usable.sorted(by: >) where !all.contains(model) {
            all.append(model)
        }
        return OwnKeyModels(provider: provider, selected: selected, recommended: recommended, all: all)
    }
}
