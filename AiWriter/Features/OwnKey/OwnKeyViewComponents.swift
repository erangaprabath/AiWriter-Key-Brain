//
//  OwnKeyViewComponents.swift
//  AiWriter — Features/OwnKey
//

import SwiftUI
import Charts

// MARK: - Inputs shared by the components

/// What the key form needs from the screen.
struct OwnKeyFormInput {
    let draftKey: Binding<String>
    let isKeyVisible: Bool
    let isReplacing: Bool
    let canSubmit: Bool
}

struct OwnKeyActions {
    let onToggleVisibility: () -> Void
    let onPaste: (String) -> Void
    let onSubmit: () -> Void
    let onCancelReplace: () -> Void
    let onUseKey: () -> Void
    let onSelectModel: (String) -> Void
    let onRetryModels: () -> Void
    let onReplace: () -> Void
    let onRemove: () -> Void
    let onOpenKeyPage: () -> Void
    let onRetry: () -> Void
}

// MARK: - Header

struct OwnKeyHeaderView: View {
    var body: some View {
        ScreenHeader(
            pill: String(localized: "Bring your own key"),
            title: String(localized: "Use your own AI key"),
            subtitle: String(localized: "Connect Google Gemini, ChatGPT or both, then choose what AI tools run on. You can switch anytime. While your key is chosen, KIVO's AI service isn't used.")
        )
    }
}

// MARK: - Provider logos

/// The provider's mark, shown only next to that provider's own service:
/// • ChatGPT: OpenAI's official logo ("OpenAILogo", from openai.com/brand),
///   unchanged and never more prominent than KIVO's own branding.
/// • Gemini: Google's official Gemini sparkle ("GeminiLogo", rendered from the
///   file Google serves on gemini.google.com). Google's brand terms are behind
///   its Partner Marketing Hub; get Google's approval before release.
/// If an image set is missing, a neutral icon is shown instead.
struct ProviderLogo: View {
    let provider: AIProvider
    var size: CGFloat = 20

    var body: some View {
        switch provider {
        case .openAI:
            Image("OpenAILogo")
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        case .gemini:
            if UIImage(named: "GeminiLogo") != nil {
                Image("GeminiLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: "diamond.fill")
                    .font(.system(size: size * 0.8, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: size, height: size)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// A logo on a plain white tile with clear space around it (OpenAI asks for
/// open space around its logo, and no busy backgrounds).
struct ProviderLogoTile: View {
    let provider: AIProvider
    var size: CGFloat = 34

    var body: some View {
        ProviderLogo(provider: provider, size: size * 0.56)
            .frame(width: size, height: size)
            .background(Color.white, in: RoundedRectangle(cornerRadius: size * 0.29, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: size * 0.29, style: .continuous).stroke(Glass.stroke, lineWidth: 1))
    }
}

// MARK: - Provider picker

struct OwnKeyProviderPicker: View {
    let tabs: [OwnKeyTab]
    let selected: AIProvider
    let onSelect: (AIProvider) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            OwnKeySectionTitle(text: String(localized: "Your keys"))
            HStack(spacing: 4) {
                ForEach(tabs) { tab in
                    OwnKeyProviderTabButton(tab: tab, isSelected: tab.provider == selected) {
                        onSelect(tab.provider)
                    }
                }
            }
            .padding(4)
            .background(Theme.keyboardBase, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

private struct OwnKeySectionTitle: View {
    let text: String

    var body: some View {
        Text(text.localizedUppercase)
            .font(.caption.weight(.semibold))
            .kerning(0.6)
            .foregroundStyle(Theme.textSecondary)
            .padding(.leading, 4)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - What AI tools use (loading / data / failure)

struct OwnKeyEnginesView: View {
    let state: OwnKeyEnginesState
    let onSelect: (AIEngine) -> Void

    var body: some View {
        switch state {
        case .loading:
            OwnKeyEnginesLoadingView()
        case .data(let engines):
            OwnKeyEnginesDataView(engines: engines, onSelect: onSelect)
        case .failure(let error):
            OwnKeyEnginesFailureView(error: error)
        }
    }
}

private struct OwnKeyEnginesLoadingView: View {
    var body: some View {
        BrandCard {
            ProgressView().frame(maxWidth: .infinity, minHeight: 150)
        }
    }
}

private struct OwnKeyEnginesDataView: View {
    let engines: OwnKeyEngines
    let onSelect: (AIEngine) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            OwnKeySectionTitle(text: String(localized: "AI tools use",
                                            comment: "Section title above the choice of KIVO AI, Gemini or ChatGPT"))
            VStack(spacing: 0) {
                ForEach(engines.options) { option in
                    OwnKeyEngineRow(option: option) { onSelect(option.engine) }
                    if option.id != engines.options.last?.id {
                        Divider().overlay(Theme.cardStroke).padding(.leading, 62)
                    }
                }
            }
            .background(Glass.fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Glass.stroke, lineWidth: 1))
            .shadow(color: Theme.shadowSoft, radius: 16, x: 0, y: 8)
        }
    }
}

private struct OwnKeyEngineRow: View {
    let option: OwnKeyEngineOption
    let action: () -> Void

    private var isModel: Bool { option.isAvailable && option.engine != .keyBrain }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Group {
                    switch option.engine {
                    case .keyBrain:
                        Image(systemName: "sparkles")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 34, height: 34)
                            .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    case .own(let provider):
                        ProviderLogoTile(provider: provider, size: 34)
                    }
                }
                .opacity(option.isAvailable ? 1 : 0.45)
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(option.isAvailable ? Theme.textPrimary : Theme.textTertiary)
                    Text(option.detail)
                        .font(isModel ? .system(.caption, design: .monospaced) : .caption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 8)
                Image(systemName: option.isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(option.isSelected ? Theme.accent : Theme.cardStroke)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!option.isAvailable)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(option.title), \(option.detail)")
        .accessibilityAddTraits(option.isSelected ? [.isSelected] : [])
    }
}

private struct OwnKeyEnginesFailureView: View {
    let error: Error

    var body: some View {
        Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Glass.fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct OwnKeyProviderTabButton: View {
    let tab: OwnKeyTab
    let isSelected: Bool
    let action: () -> Void

    private var status: String {
        if tab.isInUse { return String(localized: "in use", comment: "Accessibility status of an AI provider's key") }
        return tab.isConnected
            ? String(localized: "key saved", comment: "Accessibility status of an AI provider's key")
            : String(localized: "no key", comment: "Accessibility status of an AI provider's key")
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                ProviderLogo(provider: tab.provider, size: 16)
                    .opacity(isSelected ? 1 : 0.7)
                Text(tab.provider.shortName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isSelected ? Theme.textPrimary : Theme.textSecondary)
                if tab.isConnected {
                    Circle()
                        .fill(tab.isInUse ? Theme.success : Theme.textTertiary)
                        .frame(width: 7, height: 7)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Glass.fill : .clear)
                    .shadow(color: isSelected ? Theme.shadowSoft : .clear, radius: 4, x: 0, y: 2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(tab.provider.name), \(status)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - Connection section (loading / data / failure)

struct OwnKeyConnectionView: View {
    let state: OwnKeyConnectionState
    let save: OwnKeySaveState
    let models: OwnKeyModelsState
    let form: OwnKeyFormInput
    let steps: [OwnKeyStep]
    let actions: OwnKeyActions

    var body: some View {
        switch state {
        case .loading:
            OwnKeyConnectionLoadingView()
        case .data(let connection):
            OwnKeyConnectionDataView(connection: connection, save: save, models: models, form: form,
                                     steps: steps, actions: actions)
        case .failure(let error):
            OwnKeyConnectionFailureView(error: error, onRetry: actions.onRetry)
        }
    }
}

private struct OwnKeyConnectionLoadingView: View {
    var body: some View {
        BrandCard {
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 120)
        }
    }
}

private struct OwnKeyConnectionDataView: View {
    let connection: OwnKeyConnection
    let save: OwnKeySaveState
    let models: OwnKeyModelsState
    let form: OwnKeyFormInput
    let steps: [OwnKeyStep]
    let actions: OwnKeyActions

    var body: some View {
        VStack(spacing: 20) {
            if connection.isConnected && !form.isReplacing {
                OwnKeyConnectedCard(connection: connection, save: save, models: models, actions: actions)
            } else {
                OwnKeyFormCard(provider: connection.provider, save: save, form: form, actions: actions)
                OwnKeyStepsCard(provider: connection.provider, steps: steps,
                                onOpenKeyPage: actions.onOpenKeyPage)
            }
        }
    }
}

private struct OwnKeyConnectionFailureView: View {
    let error: Error
    let onRetry: () -> Void

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Couldn't read your saved key", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(error.localizedDescription)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Try again", action: onRetry)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: 44)
            }
        }
    }
}

// MARK: - Key form

private struct OwnKeyFormCard: View {
    let provider: AIProvider
    let save: OwnKeySaveState
    let form: OwnKeyFormInput
    let actions: OwnKeyActions

    private var isChecking: Bool {
        if case .loading = save { return true }
        return false
    }

    private var hasError: Bool {
        if case .failure = save { return true }
        return false
    }

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(form.isReplacing
                         ? String(localized: "New \(provider.keyName)", comment: "Title of the form for replacing a key, e.g. New Gemini API key")
                         : provider.keyName)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Spacer(minLength: 8)
                    PasteButton(payloadType: String.self) { strings in
                        let text = strings.first ?? ""
                        Task { @MainActor in actions.onPaste(text) }
                    }
                    .labelStyle(.titleAndIcon)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
                    .tint(Theme.accent)
                    .disabled(isChecking)
                }

                OwnKeyField(text: form.draftKey, isVisible: form.isKeyVisible, hasError: hasError,
                            isDisabled: isChecking,
                            onToggleVisibility: actions.onToggleVisibility, onSubmit: actions.onSubmit)

                OwnKeySaveStatusView(state: save)

                BrandButton(title: String(localized: "Check and save key"), systemImage: nil, kind: .accent,
                            isLoading: isChecking, action: actions.onSubmit)
                    .disabled(!form.canSubmit)

                if form.isReplacing {
                    Button(action: actions.onCancelReplace) {
                        Text("Keep my current key")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
            }
        }
    }
}

struct OwnKeyField: View {
    let text: Binding<String>
    let isVisible: Bool
    let hasError: Bool
    let isDisabled: Bool
    let onToggleVisibility: () -> Void
    let onSubmit: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Group {
                if isVisible {
                    TextField("Paste your key", text: text)
                } else {
                    SecureField("Paste your key", text: text)
                }
            }
            .font(.system(.body, design: .monospaced))
            .foregroundStyle(Theme.textPrimary)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .onSubmit(onSubmit)
            .disabled(isDisabled)
            .accessibilityLabel("API key")

            Button(action: onToggleVisibility) {
                Image(systemName: isVisible ? "eye.slash" : "eye")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(isVisible ? "Hide key" : "Show key")
        }
        .padding(.leading, 14)
        .frame(minHeight: 52)
        .background(Theme.canvas, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(hasError ? Theme.danger : Theme.cardStroke, lineWidth: hasError ? 1.5 : 1)
        )
    }
}

// MARK: - Save status (loading / data / failure)

struct OwnKeySaveStatusView: View {
    let state: OwnKeySaveState

    var body: some View {
        switch state {
        case .loading:
            OwnKeySaveLoadingView()
        case .data(let result):
            OwnKeySaveDataView(result: result)
        case .failure(let error):
            OwnKeySaveFailureView(error: error)
        }
    }
}

private struct OwnKeySaveLoadingView: View {
    var body: some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text("Checking your key…")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct OwnKeySaveDataView: View {
    let result: OwnKeySaveData

    var body: some View {
        switch result {
        case .idle:
            EmptyView()
        case .savedWithWarning(_, let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.danger)
                .fixedSize(horizontal: false, vertical: true)
        case .saved(let provider):
            Label("Key checked and saved. AI tools now use \(provider.shortName).", systemImage: "checkmark.circle.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.success)
        }
    }
}

private struct OwnKeySaveFailureView: View {
    let error: Error

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
            Text(error.localizedDescription)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.footnote)
        .foregroundStyle(Theme.danger)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - How to get a key

private struct OwnKeyStepsCard: View {
    let provider: AIProvider
    let steps: [OwnKeyStep]
    let onOpenKeyPage: () -> Void

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("How to get a key")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                if provider == .gemini {
                    KeyVideoView(video: .freeKey(needsBilling: GeminiKeyRules.needsPaidKey))
                }

                ForEach(steps) { step in
                    HStack(alignment: .top, spacing: 12) {
                        Text(step.id, format: .number)
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(Theme.ink, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(step.detail)
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }

                if provider == .gemini { NewProjectGuideLink() }

                BrandButton(title: String(localized: "Open \(provider.keyPageName)",
                                          comment: "Opens the page where the user creates an API key, e.g. Open Google AI Studio"),
                            kind: .secondary, action: onOpenKeyPage)
            }
        }
    }
}

// MARK: - Connected

private struct OwnKeyConnectedCard: View {
    let connection: OwnKeyConnection
    let save: OwnKeySaveState
    let models: OwnKeyModelsState
    let actions: OwnKeyActions

    @State private var confirmsRemoval = false
    @State private var showsModels = false

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    ProviderLogoTile(provider: connection.provider, size: 44)
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white, Theme.success)
                                .background(Circle().fill(.white).padding(1))
                                .offset(x: 5, y: 5)
                        }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Connected")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(connection.provider.name)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)

                OwnKeySavedKeyRow(maskedKey: connection.maskedKey ?? "", savedAt: connection.savedAt)

                OwnKeySaveStatusView(state: save)

                Divider().overlay(Theme.cardStroke)

                OwnKeyModelRow(model: connection.model) { showsModels = true }

                Divider().overlay(Theme.cardStroke)

                OwnKeyUsageView(connection: connection, onUseKey: actions.onUseKey)

                Divider().overlay(Theme.cardStroke)

                HStack {
                    Button(action: actions.onReplace) {
                        Label("Replace key", systemImage: "arrow.triangle.2.circlepath")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(minHeight: 44)
                    }
                    Spacer(minLength: 8)
                    Button { confirmsRemoval = true } label: {
                        Label("Remove key", systemImage: "trash")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.danger)
                            .frame(minHeight: 44)
                    }
                }
            }
        }
        .confirmationDialog("Remove your \(connection.provider.shortName) key?",
                            isPresented: $confirmsRemoval, titleVisibility: .visible) {
            Button("Remove key", role: .destructive, action: actions.onRemove)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It will be deleted from this device. You can add a key again anytime.")
        }
        .sheet(isPresented: $showsModels) {
            // Stays open while a picked model is tested; Done closes it.
            OwnKeyModelPickerSheet(provider: connection.provider, state: models,
                                   onSelect: actions.onSelectModel,
                                   onRetry: actions.onRetryModels)
        }
    }
}

/// Whether AI tools run on this key, and a one-tap switch to it.
private struct OwnKeyUsageView: View {
    let connection: OwnKeyConnection
    let onUseKey: () -> Void

    var body: some View {
        if connection.isInUse {
            Label("AI tools use this key", systemImage: "bolt.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.success)
                .frame(minHeight: 44, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("Not in use. AI tools use \(connection.activeName) now.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                BrandButton(title: String(localized: "Use \(connection.provider.shortName) for AI tools",
                                          comment: "Argument is Gemini or ChatGPT"),
                            systemImage: nil,
                            kind: .accent, action: onUseKey)
            }
        }
    }
}

// MARK: - Model

private struct OwnKeyModelRow: View {
    let model: String
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Model")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(model)
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 8)
                Text("Change", comment: "Opens the list of AI models to pick a different one")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Model, \(model). Change")
    }
}

struct OwnKeyModelPickerSheet: View {
    let provider: AIProvider
    let state: OwnKeyModelsState
    let onSelect: (String) -> Void
    let onRetry: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("The text models your \(provider.shortName) key can use. Tapping one sends it a tiny test request first, and models that don't work are removed. Smaller models are faster and cost less; larger ones write better.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    OwnKeyModelsView(state: state, onSelect: onSelect, onRetry: onRetry)
                }
                .padding(20)
            }
            .background(GlassBackdrop())
            .navigationTitle("Choose a model")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.light)
    }
}

// MARK: - Models list (loading / data / failure)

struct OwnKeyModelsView: View {
    let state: OwnKeyModelsState
    let onSelect: (String) -> Void
    let onRetry: () -> Void

    var body: some View {
        switch state {
        case .loading:
            OwnKeyModelsLoadingView()
        case .data(let models):
            OwnKeyModelsDataView(models: models, onSelect: onSelect)
        case .failure(let error):
            OwnKeyModelsFailureView(error: error, onRetry: onRetry)
        }
    }
}

private struct OwnKeyModelsLoadingView: View {
    var body: some View {
        HStack(spacing: 10) {
            ProgressView()
            Text("Loading your models…")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
    }
}

private struct OwnKeyModelsDataView: View {
    let models: OwnKeyModels
    let onSelect: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let notice = models.notice {
                Label(notice.text, systemImage: notice.isProblem ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(notice.isProblem ? Theme.danger : Theme.success)
                    .fixedSize(horizontal: false, vertical: true)
            }
            OwnKeyModelRows(models: models, onSelect: onSelect)
        }
    }
}

private struct OwnKeyModelRows: View {
    let models: OwnKeyModels
    let onSelect: (String) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(models.all, id: \.self) { model in
                Button { onSelect(model) } label: {
                    HStack(spacing: 10) {
                        Text(model)
                            .font(.system(.callout, design: .monospaced))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        if model == models.recommended {
                            Text("Recommended")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Theme.pillText)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Theme.pillBackground, in: Capsule())
                        }
                        Spacer(minLength: 8)
                        if model == models.checking {
                            ProgressView().controlSize(.small)
                        } else if model == models.selected {
                            Image(systemName: "checkmark")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(models.checking != nil)
                .accessibilityAddTraits(model == models.selected ? [.isSelected] : [])
                .accessibilityValue(model == models.checking ? "Testing" : "")

                if model != models.all.last {
                    Divider().overlay(Theme.cardStroke).padding(.leading, 16)
                }
            }
        }
        .background(Glass.fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Glass.stroke, lineWidth: 1))
    }
}

private struct OwnKeyModelsFailureView: View {
    let error: Error
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Couldn't load your models", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text(error.localizedDescription)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Try again", action: onRetry)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Glass.fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Glass.stroke, lineWidth: 1))
    }
}

private struct OwnKeySavedKeyRow: View {
    let maskedKey: String
    let savedAt: Date?

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "key.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.accent)
            Text(maskedKey)
                .font(.system(.callout, design: .monospaced))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityLabel("Saved key ending in \(String(maskedKey.suffix(4)))")
            Spacer(minLength: 8)
            if let savedAt {
                Text("Added \(savedAt.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(Theme.canvas, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Good to know

struct OwnKeyNotesView: View {
    let notes: [OwnKeyNote]
    let provider: AIProvider

    var body: some View {
        BrandCard(padding: 20) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Good to know")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                ForEach(notes) { note in
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: note.icon)
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 40, height: 40)
                            .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(note.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(note.detail)
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }

                Link(destination: provider.dataPolicyURL) {
                    Label(provider.dataPolicyTitle, systemImage: "arrow.up.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 44)
                }
            }
        }
    }
}

// MARK: - Own Key plan (loading / data / failure)

struct OwnKeyPlanView: View {
    let state: OwnKeyPlanState

    var body: some View {
        switch state {
        case .loading:
            OwnKeyPlanLoadingView()
        case .data(let plan):
            OwnKeyPlanDataView(plan: plan)
        case .failure(let error):
            OwnKeyPlanFailureView(error: error)
        }
    }
}

private struct OwnKeyPlanLoadingView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(Theme.softViolet)
            .frame(height: 120)
            .overlay(ProgressView())
    }
}

private struct OwnKeyPlanDataView: View {
    let plan: OwnKeyPlan

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    SectionPill(text: String(localized: "Own Key plan"), icon: "key.fill")
                    Text("Pay less with your own key")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(plan.price)
                        .font(.title.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(plan.period)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                .accessibilityElement(children: .combine)
            }

            Text("Every KIVO tool, running on your own key. KIVO AI isn't included. KIVO Pro includes own keys at no extra cost.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if plan.isIncluded {
                Label("Included in your Pro plan", systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.success)
            } else if plan.isCurrent {
                Label("This is your plan", systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.success)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.lightCardTint, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Glass.stroke, lineWidth: 1))
    }
}

private struct OwnKeyPlanFailureView: View {
    let error: Error

    var body: some View {
        Label("The Own Key plan's price couldn't be loaded. \(error.localizedDescription)",
              systemImage: "exclamationmark.triangle")
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

// MARK: - Token usage (loading / data / failure)

/// "Usage on this iPhone": requests and tokens today and this month.
struct OwnKeyUsageSectionView: View {
    let state: OwnKeyUsageState
    let onOpenProvider: () -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 80)
        case .data(let summary):
            OwnKeyUsageCard(summary: summary, onOpenProvider: onOpenProvider)
        case .failure:
            EmptyView()
        }
    }
}

private struct OwnKeyUsageCard: View {
    let summary: OwnKeyUsageSummary
    let onOpenProvider: () -> Void

    private var tint: Color { summary.provider == .gemini ? Color(hex: 0x4F7CF7) : Color(hex: 0x10A37F) }

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 16) {
                // Header: the month's total, big.
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Token usage", comment: "AI keys screen: tokens used with the user's own key")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .accessibilityAddTraits(.isHeader)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(summary.month.totalTokens, format: .number.notation(.compactName))
                                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                                .contentTransition(.numericText())
                            Text("this month", comment: "After the month's token total, e.g. 8.1K this month")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    Spacer()
                    Label(String(localized: "On this iPhone", comment: "AI keys screen: the usage counts only this device's requests"),
                          systemImage: "iphone")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                }

                OwnKeyUsageChart(week: summary.week, tint: tint)
                    .frame(height: 140)

                HStack(spacing: 10) {
                    OwnKeyUsageStat(title: String(localized: "Today"),
                                    value: summary.today.totalTokens.formatted(.number.notation(.compactName)),
                                    detail: String(localized: "tokens", comment: "Unit under a token count"))
                    OwnKeyUsageStat(title: String(localized: "Requests", comment: "Token usage stat: how many AI requests this month"),
                                    value: summary.month.requests.formatted(),
                                    detail: String(localized: "This month", comment: "Token usage period"))
                    OwnKeyUsageStat(title: String(localized: "Average", comment: "Token usage stat: tokens per request"),
                                    value: (summary.month.requests > 0 ? summary.month.totalTokens / summary.month.requests : 0)
                                        .formatted(.number.notation(.compactName)),
                                    detail: String(localized: "per request", comment: "Under an average token count"))
                }

                Text(summary.provider == .gemini
                     ? String(localized: "Counts KIVO's requests only. Free Gemini keys have daily limits; Google AI Studio shows your whole account.")
                     : String(localized: "Counts KIVO's requests only. OpenAI's usage page shows your whole account and what it costs."))
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onOpenProvider) {
                    Label(summary.provider == .gemini
                          ? String(localized: "Open Google AI Studio", comment: "Google AI Studio is Google's website for Gemini API keys; keep the name")
                          : String(localized: "Open OpenAI usage", comment: "Button: open the OpenAI Platform usage page"),
                          systemImage: "arrow.up.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 44)
                }
            }
        }
    }
}

/// The last 7 days as bars: tokens sent (lighter) and received (full color),
/// today highlighted.
private struct OwnKeyUsageChart: View {
    let week: [OwnKeyUsageDay]
    let tint: Color

    private var isEmpty: Bool { week.allSatisfy { $0.usage.totalTokens == 0 } }

    var body: some View {
        Chart {
            ForEach(week) { day in
                let isToday = Calendar.current.isDateInToday(day.date)
                BarMark(x: .value("Day", day.date, unit: .day), y: .value("Tokens", day.usage.inputTokens))
                    .foregroundStyle(by: .value("Kind", String(localized: "Sent", comment: "Chart legend: tokens sent to the AI")))
                    .opacity(isToday ? 1 : 0.75)
                    .cornerRadius(4)
                BarMark(x: .value("Day", day.date, unit: .day), y: .value("Tokens", day.usage.outputTokens))
                    .foregroundStyle(by: .value("Kind", String(localized: "Received", comment: "Chart legend: tokens the AI sent back")))
                    .opacity(isToday ? 1 : 0.75)
                    .cornerRadius(4)
            }
        }
        .chartForegroundStyleScale([
            String(localized: "Sent", comment: "Chart legend: tokens sent to the AI"): tint.opacity(0.45),
            String(localized: "Received", comment: "Chart legend: tokens the AI sent back"): tint
        ])
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                AxisValueLabel {
                    if let tokens = value.as(Int.self) { Text(tokens, format: .number.notation(.compactName)) }
                }
            }
        }
        .chartLegend(position: .top, alignment: .trailing)
        .overlay {
            if isEmpty {
                Text("No requests in the last 7 days", comment: "Shown on the empty token usage chart")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .accessibilityLabel(String(localized: "Tokens per day, last 7 days", comment: "VoiceOver label of the token usage chart"))
    }
}

private struct OwnKeyUsageStat: View {
    let title: String
    let value: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(Theme.textPrimary)
            Text(detail)
                .font(.caption2)
                .foregroundStyle(Theme.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.softViolet.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Paste after the key page

/// Shown when the user comes back from the key page: Apple's Paste button
/// (no "Allow Paste?" question) pastes the copied key, and KIVO checks
/// and saves it straight away.
struct OwnKeyPasteFromPageView: View {
    let provider: AIProvider
    let onPaste: (String) -> Void
    let onOpenAgain: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Copied your key?", comment: "Card after the user closes Google AI Studio or OpenAI Platform")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(String(localized: "Tap Paste. KIVO checks your \(provider.keyName) and saves it.",
                                    comment: "Card after the key page; the argument is e.g. Gemini API key"))
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(String(localized: "Not now"))
                    .accessibilityIdentifier("ownKey.pasteFromPage.dismiss")
                }

                PasteButton(payloadType: String.self) { strings in
                    let text = strings.joined()
                    Task { @MainActor in onPaste(text) }
                }
                .labelStyle(.titleAndIcon)
                .buttonBorderShape(.capsule)
                .tint(Theme.accent)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("ownKey.pasteFromPage.paste")

                Button(action: onOpenAgain) {
                    Text(String(localized: "Open \(provider.keyPageName) again",
                                comment: "The argument is Google AI Studio or OpenAI Platform"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier("ownKey.pasteFromPage.openAgain")
            }
        }
        .accessibilityIdentifier("ownKey.pasteFromPage")
    }
}
