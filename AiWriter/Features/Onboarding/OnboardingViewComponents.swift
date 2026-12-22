//
//  OnboardingViewComponents.swift
//  AiWriter — Features/Onboarding
//

import SwiftUI

// MARK: - Background

struct OnboardingBackgroundView: View {
    var body: some View {
        ZStack(alignment: .top) {
            Theme.canvas
            Theme.canvasGlow
        }
        .ignoresSafeArea()
    }
}

// MARK: - Top bar + progress

struct OnboardingTopBar: View {
    let languageName: String
    let showsLanguage: Bool
    let showsSkip: Bool
    let onLanguage: () -> Void
    let onSkip: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            BrandLockup(size: 26)
            Spacer(minLength: 4)
            if showsLanguage {
                LanguagePickerButton(languageName: languageName, action: onLanguage)
                    .transition(.opacity)
            }
            Button("Skip", action: onSkip)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(minWidth: 44, minHeight: 44)
                .opacity(showsSkip ? 1 : 0)
                .disabled(!showsSkip)
                .accessibilityHidden(!showsSkip)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .animation(.easeInOut(duration: 0.2), value: showsLanguage)
    }
}

struct OnboardingProgressBar: View {
    let count: Int
    let index: Int

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.cardStroke)
                Capsule()
                    .fill(Theme.accent)
                    .frame(width: geo.size.width * CGFloat(index + 1) / CGFloat(max(count, 1)))
            }
        }
        .frame(height: 6)
        .padding(.horizontal, 24)
        .padding(.top, 6)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: index)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Page \(index + 1) of \(count)"))
    }
}

// MARK: - One step

struct OnboardingStepPage: View {
    let step: OnboardingStep
    let isActive: Bool
    let profile: OnboardingProfileState
    let languages: OnboardingLanguagesState
    let demo: OnboardingDemoState
    let summary: [OnboardingSummaryItem]
    let typingOptions: [TypingLanguage]
    let name: Binding<String>
    let onLanguage: (LanguageOption) -> Void
    var onHelp: (HelpGoal) -> Void = { _ in }
    let onTyping: (TypingLanguage) -> Void
    var tryRun: OnboardingTryRunState = .data(.idle)
    var asksAIConsent = false
    var tryActions = OnboardingTryActions()
    let onGoal: (WritingGoal) -> Void
    let onTone: (RefineMode) -> Void
    let quickToolLimitReached: Bool
    let onQuickTool: (QuickTool) -> Void
    var aiKey: OnboardingAIKeyState = .loading
    var onTranslate: (Language) -> Void = { _ in }
    /// Opens the AI keys screen on this provider's tab.
    var onKeySetup: (AIProvider) -> Void = { _ in }
    let onNext: () -> Void

    var body: some View {
        switch step {
        case .customize:
            VStack(alignment: .leading, spacing: 0) {
                header.padding(.horizontal, 24).padding(.top, 20)
                FitToHeight(designHeight: 470) {
                    KeyboardAppearanceView(layout: .embedded)
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 8)
            }
        default:
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    content
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var header: some View {
        OnboardingHeader(step: step, profile: profile)
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case .language:  OnboardingLanguageStep(state: languages, onSelect: onLanguage)
        case .name:      OnboardingNameStep(name: name, onSubmit: onNext)
        case .help:      OnboardingHelpStep(state: profile, onToggle: onHelp)
        case .typing:    OnboardingTypingStep(state: profile, options: typingOptions, onSelect: onTyping)
        case .tryIt:     OnboardingTryStep(state: demo, run: tryRun, asksAIConsent: asksAIConsent, actions: tryActions)
        case .translateTo: OnboardingTranslateStep(state: profile, onSelect: onTranslate)
        case .goals:     OnboardingGoalsStep(state: profile, onToggle: onGoal)
        case .tone:      OnboardingToneStep(state: profile, onSelect: onTone)
        case .quickTools: OnboardingQuickToolsStep(state: profile, limitReached: quickToolLimitReached, onToggle: onQuickTool)
        case .aiKey:     OnboardingAIKeyStep(state: aiKey, onKeySetup: onKeySetup)
        case .customize: EmptyView()
        case .ready:     OnboardingReadyStep(summary: summary, isActive: isActive)
        }
    }
}

// MARK: - Header (changes with the answers)

private struct OnboardingHeader: View {
    let step: OnboardingStep
    let profile: OnboardingProfileState

    private var firstName: String? {
        if case .data(let profile) = profile { return profile.firstName }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionPill(text: pill.text, icon: pill.icon)
            Text(title)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .lineSpacing(1)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.body)
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var pill: (text: String, icon: String) {
        switch step {
        case .language:  return (String(localized: "Welcome", comment: "Onboarding step label"), "hand.wave")
        case .name:      return (String(localized: "About you", comment: "Onboarding step label"), "person")
        case .help:      return (String(localized: "What you need", comment: "Onboarding step label"), "sparkles")
        case .typing:    return (String(localized: "Your typing", comment: "Onboarding step label"), "character.bubble")
        case .tryIt:     return (String(localized: "Try it", comment: "Onboarding step label"), "hand.tap")
        case .translateTo: return (String(localized: "Translate", comment: "AI tool name"), "character.bubble")
        case .goals:     return (String(localized: "Your writing", comment: "Onboarding step label"), "pencil.line")
        case .tone:      return (String(localized: "Your tone", comment: "Onboarding summary: favourite tone"), "theatermasks")
        case .quickTools: return (String(localized: "Quick tools", comment: "Settings row: the tools on the keyboard's one-tap strip"), "bolt")
        case .aiKey:     return (String(localized: "Save money", comment: "Onboarding step label: using your own free AI key"), "key")
        case .customize: return (String(localized: "Your keyboard", comment: "Onboarding page 4 label above the title"), "paintpalette")
        case .ready:     return (String(localized: "All set", comment: "Onboarding step label"), "checkmark.seal")
        }
    }

    private var title: String {
        switch step {
        case .language:
            return String(localized: "Hi! Let's set up\nKey Brain for you.", comment: "Onboarding title; \\n is a deliberate line break")
        case .name:
            return String(localized: "What should\nwe call you?", comment: "Onboarding title; \\n is a deliberate line break")
        case .help:
            if let firstName {
                return String(localized: "Nice to meet you, \(firstName)!\nWhat do you want help with?",
                              comment: "Onboarding title; %@ is the person's first name; \\n is a deliberate line break")
            }
            return String(localized: "What do you want\nhelp with?", comment: "Onboarding title; \\n is a deliberate line break")
        case .typing:
            return String(localized: "How do you type?", comment: "Onboarding title")
        case .tryIt:
            return String(localized: "Now you try.", comment: "Onboarding title")
        case .translateTo:
            return String(localized: "Read messages\nin your language.", comment: "Onboarding title; \\n is a deliberate line break")
        case .goals:
            return String(localized: "What do you\nwrite most?", comment: "Onboarding title; \\n is a deliberate line break")
        case .tone:
            return String(localized: "How do you\nwant to sound?", comment: "Onboarding title; \\n is a deliberate line break")
        case .quickTools:
            return String(localized: "Pick your\nquick tools.", comment: "Onboarding title; \\n is a deliberate line break")
        case .aiKey:
            return String(localized: "Get a free\nGemini key.", comment: "Onboarding title; \\n is a deliberate line break. Gemini is Google's AI; keep the name")
        case .customize:
            return String(localized: "Make it yours.", comment: "Onboarding page 4 title")
        case .ready:
            if let firstName {
                return String(localized: "You're all set,\n\(firstName)! 🎉",
                              comment: "Onboarding title; %@ is the person's first name; \\n is a deliberate line break")
            }
            return String(localized: "You're all set! 🎉", comment: "Onboarding title")
        }
    }

    private var subtitle: String {
        switch step {
        case .language:
            return String(localized: "First, pick the language you want to use Key Brain in. It changes right away.")
        case .name:
            return String(localized: "Your name stays on this iPhone.")
        case .help:
            return String(localized: "Pick as many as you like. We'll set up Key Brain around them.",
                          comment: "Onboarding: subtitle under What do you want help with?")
        case .typing:
            return String(localized: "Pick how you write. Key Brain turns it into clear English.",
                          comment: "Onboarding: choose a typing style, e.g. Singlish, Spanish or English")
        case .tryIt:
            return String(localized: "Tap the key and watch Key Brain work. Change the text first if you like.",
                          comment: "Onboarding: subtitle of the hands-on demo, which has a ready-made example")
        case .translateTo:
            return String(localized: "Got a message you can't read well? Copy it and tap Translate on the keyboard. Which language should it be in?")
        case .goals:
            return String(localized: "Pick as many as you like.")
        case .tone:
            return String(localized: "This tone goes first on your keyboard. The others are always one tap away.")
        case .quickTools:
            return String(localized: "Up to 3 tools sit right on your keyboard, one tap away. We picked a start for you.")
        case .aiKey:
            return String(localized: "Run Key Brain on your own Google Gemini key. It's free to start and takes about 2 minutes.")
        case .customize:
            return String(localized: "Pick a layout and color. You can change these later in Settings.")
        case .ready:
            return String(localized: "Here's your Key Brain. Next, add the keyboard to your iPhone and start writing.")
        }
    }
}

// MARK: - Step: app language

private struct OnboardingLanguageStep: View {
    let state: OnboardingLanguagesState
    let onSelect: (LanguageOption) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let options):
            OnboardingLanguageGrid(options: options, onSelect: onSelect)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

private struct OnboardingLanguageGrid: View {
    let options: [LanguageOption]
    let onSelect: (LanguageOption) -> Void

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        VStack(spacing: 10) {
            if let sameAsIPhone = options.first(where: { $0.code == nil }) {
                OnboardingChoiceChip(title: sameAsIPhone.title, detail: sameAsIPhone.detail, icon: "iphone",
                                     isSelected: sameAsIPhone.isSelected) { onSelect(sameAsIPhone) }
            }
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(options.filter { $0.code != nil }) { option in
                    OnboardingChoiceChip(title: option.title, detail: option.detail,
                                         isSelected: option.isSelected) { onSelect(option) }
                }
            }
        }
    }
}

// MARK: - Step: name

private struct OnboardingNameStep: View {
    let name: Binding<String>
    let onSubmit: () -> Void

    private var initial: String {
        name.wrappedValue.trimmingCharacters(in: .whitespaces).first.map { String($0).uppercased() } ?? "🙂"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                Text(verbatim: initial)
                    .font(.title.weight(.heavy))
                    .foregroundStyle(.white)
                    .frame(width: 60, height: 60)
                    .background(Theme.accent, in: Circle())
                    .shadow(color: Theme.accent.opacity(0.3), radius: 12, y: 6)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.3), value: initial)
                    .accessibilityHidden(true)

                TextField("Your first name", text: name)
                    .font(.title3.weight(.semibold))
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.continue)
                    .onSubmit(onSubmit)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 56)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
            }

            Label("Only kept on this iPhone. You can skip this.", systemImage: "lock.fill")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

// MARK: - Step: how they type

private struct OnboardingTypingStep: View {
    let state: OnboardingProfileState
    let options: [TypingLanguage]
    let onSelect: (TypingLanguage) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            OnboardingTypingDataView(selected: profile.typing, options: options, onSelect: onSelect)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

private struct OnboardingTypingDataView: View {
    let selected: TypingLanguage?
    let options: [TypingLanguage]
    let onSelect: (TypingLanguage) -> Void

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        VStack(spacing: 16) {
            if let selected {
                OnboardingSamplePreview(typing: selected)
                    .id(selected)
                    .transition(.asymmetric(insertion: .scale(scale: 0.96).combined(with: .opacity), removal: .opacity))
            }
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(options) { typing in
                    OnboardingChoiceChip(
                        title: typing == .english ? String(localized: "English") : typing.mixName,
                        detail: detail(for: typing),
                        isSelected: typing == selected
                    ) { onSelect(typing) }
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: selected)
        .sensoryFeedback(.selection, trigger: selected)
    }
}

extension OnboardingTypingDataView {
    /// "Sinhala" under Singlish; Spanish's own name only when it adds something.
    fileprivate func detail(for typing: TypingLanguage) -> String? {
        if typing == .english {
            return String(localized: "I already type in English", comment: "Onboarding: typing choice for people who write in English")
        }
        let name = typing.languageName
        return name.compare(typing.mixName, options: .caseInsensitive) == .orderedSame ? nil : name
    }
}

/// "You type … → Key Brain writes …", in their own kind of message.
private struct OnboardingSamplePreview: View {
    let typing: TypingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text(verbatim: typing == .english ? String(localized: "You type") : typing.mixName)
            } icon: {
                Image(systemName: "keyboard")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.textTertiary)
            Text(verbatim: typing.sample.typed)
                .font(.callout)
                .foregroundStyle(Theme.textSecondary)
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                Text(verbatim: typing.sample.english)
            }
            .font(.callout.weight(.semibold))
            .foregroundStyle(Theme.textPrimary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.accent.opacity(0.35), lineWidth: 1.5))
        .shadow(color: Theme.accent.opacity(0.14), radius: 18, x: 0, y: 10)
    }
}

// MARK: - Step: what they want help with

private struct OnboardingHelpStep: View {
    let state: OnboardingProfileState
    let onToggle: (HelpGoal) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            OnboardingHelpDataView(selected: profile.helpGoals, onToggle: onToggle)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

private struct OnboardingHelpDataView: View {
    let selected: [HelpGoal]
    let onToggle: (HelpGoal) -> Void

    var body: some View {
        VStack(spacing: 10) {
            ForEach(HelpGoal.allCases) { goal in
                OnboardingChoiceChip(
                    title: goal.title,
                    detail: goal.detail,
                    icon: goal.tool == nil ? "arrowshape.turn.up.left.fill" : nil,
                    tool: goal.tool,
                    isSelected: selected.contains(goal),
                    isMultiple: true
                ) { onToggle(goal) }
                .accessibilityIdentifier("onboarding.help.\(goal.rawValue)")
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}

// MARK: - Step: try it

/// What the "Try it" step can do.
struct OnboardingTryActions {
    var onSelect: (HelpGoal) -> Void = { _ in }
    var onInput: (String) -> Void = { _ in }
    var onRun: () -> Void = {}
    var onEdit: () -> Void = {}
    var onAllow: () -> Void = {}
    var onExample: () -> Void = {}
}

private struct OnboardingTryStep: View {
    let state: OnboardingDemoState
    let run: OnboardingTryRunState
    let asksAIConsent: Bool
    let actions: OnboardingTryActions

    var body: some View {
        switch state {
        case .loading:
            OnboardingTryWorkingView()
        case .data(let demo):
            OnboardingTryDataView(demo: demo, run: run, asksAIConsent: asksAIConsent, actions: actions)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

private struct OnboardingTryWorkingView: View {
    var body: some View {
        VStack(spacing: 12) {
            ProgressView().controlSize(.large).tint(Theme.accent)
            Text("Working on it…", comment: "Onboarding demo: the AI is converting the message")
                .font(.callout.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 140)
    }
}

private struct OnboardingTryDataView: View {
    let demo: OnboardingDemo
    let run: OnboardingTryRunState
    let asksAIConsent: Bool
    let actions: OnboardingTryActions

    private var current: OnboardingTry { demo.current }

    var body: some View {
        VStack(spacing: 16) {
            if demo.tries.count > 1 {
                OnboardingTryTabs(tries: demo.tries, selected: demo.selected, onSelect: actions.onSelect)
            }

            DemoCard(label: current.isReceivedMessage
                        ? String(localized: "A message you got", comment: "Onboarding demo: label on a message someone sent them")
                        : String(localized: "Your message", comment: "Onboarding demo: label on the typed message"),
                     labelIcon: current.isReceivedMessage ? "bubble.left" : "keyboard") {
                TextField("", text: Binding(get: { current.input }, set: actions.onInput), axis: .vertical)
                    .font(.callout)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2...6)
                    .accessibilityLabel(Text("Text to try", comment: "Onboarding demo: accessibility label of the editable example"))
                    .accessibilityIdentifier("onboarding.try.input")
            }
            .id(current.goal)

            OnboardingTryRunView(current: current, run: run, asksAIConsent: asksAIConsent, actions: actions)
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: demo.selected)
    }
}

/// One tab per thing they picked, named after its key.
private struct OnboardingTryTabs: View {
    let tries: [OnboardingTry]
    let selected: HelpGoal
    let onSelect: (HelpGoal) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(tries) { item in
                    let isSelected = item.goal == selected
                    Button { onSelect(item.goal) } label: {
                        HStack(spacing: 6) {
                            if let mode = item.toolMode {
                                ToolIcon(mode: mode, size: 18, color: isSelected ? .white : nil)
                            } else {
                                Image(systemName: "arrowshape.turn.up.left.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(isSelected ? .white : Theme.accent)
                            }
                            Text(verbatim: item.toolTitle)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(isSelected ? .white : Theme.textPrimary)
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(isSelected ? Theme.accent : Theme.card, in: Capsule())
                        .overlay(Capsule().stroke(isSelected ? Theme.accent : Theme.cardStroke, lineWidth: 1))
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                    .accessibilityIdentifier("onboarding.try.tab.\(item.goal.rawValue)")
                }
            }
            .padding(.vertical, 2)
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}

/// The key, Key Brain's answer, the AI question, or what went wrong.
private struct OnboardingTryRunView: View {
    let current: OnboardingTry
    let run: OnboardingTryRunState
    let asksAIConsent: Bool
    let actions: OnboardingTryActions

    var body: some View {
        switch run {
        case .loading:
            OnboardingTryWorkingView()
        case .data(.idle):
            if asksAIConsent {
                OnboardingTryConsentCard(onAllow: actions.onAllow, onExample: actions.onExample)
            } else {
                VStack(spacing: 10) {
                    OnboardingTryKey(current: current) {
                        UIApplication.shared.endEditing()
                        actions.onRun()
                    }
                    Text("Tap the key", comment: "Onboarding demo: hint under the tool key")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                }
            }
        case .data(.text(let input, let output, let isExample)):
            OnboardingTryResultCard(isExample: isExample, onEdit: actions.onEdit) {
                Text(OnboardingDemoChanges.highlighted(output, from: input, enabled: current.highlightsChanges))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .textSelection(.enabled)
            }
        case .data(.replies(let replies, let isExample)):
            OnboardingTryResultCard(isExample: isExample, onEdit: actions.onEdit) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(replies, id: \.self) { reply in
                        DemoBubble(text: reply, isOutgoing: true)
                    }
                }
            }
        case .failure(let error):
            VStack(spacing: 10) {
                Text(verbatim: error.localizedDescription)
                    .font(.callout)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if !(error is OnboardingTryError) {
                    Button(action: actions.onRun) {
                        Label("Try again", systemImage: "arrow.counterclockwise")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("onboarding.try.retry")
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

/// The big violet key, with Key Brain's icon for the tool.
private struct OnboardingTryKey: View {
    let current: OnboardingTry
    let action: () -> Void

    var body: some View {
        DemoToolButton(title: current.toolTitle, tool: current.toolMode, isReady: true, action: action)
            .accessibilityIdentifier("onboarding.try.run")
    }
}

/// Key Brain's answer, with a way back to the text.
private struct OnboardingTryResultCard<Content: View>: View {
    let isExample: Bool
    let onEdit: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 10) {
            DemoCard(label: isExample
                        ? String(localized: "Example", comment: "Onboarding demo: label on a ready-made answer shown without AI")
                        : String(localized: "Key Brain", comment: "Onboarding demo: label on the result"),
                     labelIcon: "sparkles", accent: true) {
                content
            }
            .overlay(alignment: .topTrailing) {
                SparkleBurst().offset(x: 8, y: -10)
            }
            .transition(.scale(scale: 0.9).combined(with: .opacity))

            Button(action: onEdit) {
                Label("Try other text", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: 44)
            }
            .accessibilityIdentifier("onboarding.try.edit")
        }
    }
}

/// Asked when the key is tapped before AI processing is allowed: the same
/// words as the AI processing screen.
private struct OnboardingTryConsentCard: View {
    let onAllow: () -> Void
    let onExample: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Allow AI processing?")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text("To rewrite, translate and reply, Key Brain AI sends your text to OpenAI's GPT models. With your own Gemini key, it goes to Google instead.",
                 comment: "AI consent screen: what happens to the user's text")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onAllow) {
                Text("Allow and try", comment: "Onboarding demo: allow AI processing and run the tool")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityIdentifier("onboarding.try.allow")
            Button(action: onExample) {
                Text("Not now, show an example", comment: "Onboarding demo: see a ready-made answer without AI")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .accessibilityIdentifier("onboarding.try.example")
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
    }
}

// MARK: - Step: goals

private struct OnboardingGoalsStep: View {
    let state: OnboardingProfileState
    let onToggle: (WritingGoal) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            VStack(spacing: 10) {
                ForEach(WritingGoal.allCases) { goal in
                    OnboardingChoiceChip(title: goal.title, emoji: goal.emoji,
                                         isSelected: profile.goals.contains(goal), isMultiple: true) { onToggle(goal) }
                }
            }
            .sensoryFeedback(.selection, trigger: profile.goals)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

// MARK: - Step: tone

private struct OnboardingToneStep: View {
    let state: OnboardingProfileState
    let onSelect: (RefineMode) -> Void

    private let tones: [RefineMode] = [.friendly, .formal, .confident, .casual, .positive, .relaxed, .direct, .worried]
    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    DemoBubble(text: OnboardingToneExample.original, isOutgoing: false)
                    DemoBubble(text: OnboardingToneExample.text(for: profile.tone), isOutgoing: true)
                        .id(profile.tone)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: profile.tone)

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(tones) { tone in
                        OnboardingChoiceChip(title: tone.title, tool: tone,
                                             isSelected: tone == profile.tone, singleLine: true) { onSelect(tone) }
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: profile.tone)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

// MARK: - Step: quick tools

private struct OnboardingQuickToolsStep: View {
    let state: OnboardingProfileState
    let limitReached: Bool
    let onToggle: (QuickTool) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            QuickToolsPicker(chosen: profile.keyboardQuickTools, limitReached: limitReached, onToggle: onToggle)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

// MARK: - Step: translate into (loading / data / failure)

private struct OnboardingTranslateStep: View {
    let state: OnboardingProfileState
    let onSelect: (Language) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            OnboardingTranslateDataView(selected: profile.translateLanguage, onSelect: onSelect)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

private struct OnboardingTranslateDataView: View {
    let selected: Language
    let onSelect: (Language) -> Void

    @State private var showsAll = false
    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    /// The 12 most likely first; the rest behind "More languages" (the
    /// selected one always shows).
    private var languages: [Language] {
        let choices = Language.translateChoices
        guard !showsAll else { return choices }
        var top = Array(choices.prefix(12))
        if !top.contains(selected) { top.insert(selected, at: 0) }
        return top
    }

    var body: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(languages) { language in
                    OnboardingChoiceChip(
                        title: language.displayName,
                        detail: language.nativeName == language.displayName ? nil : language.nativeName,
                        emoji: language.flag,
                        isSelected: language == selected
                    ) { onSelect(language) }
                }
            }
            if !showsAll {
                Button { withAnimation(.easeInOut(duration: 0.25)) { showsAll = true } } label: {
                    Label("More languages", systemImage: "chevron.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 44)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}

// MARK: - Step: free Gemini key (loading / data / failure)

private struct OnboardingAIKeyStep: View {
    let state: OnboardingAIKeyState
    let onKeySetup: (AIProvider) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let aiKey):
            OnboardingAIKeyDataView(aiKey: aiKey, onKeySetup: onKeySetup)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

private struct OnboardingAIKeyDataView: View {
    let aiKey: OnboardingAIKey
    let onKeySetup: (AIProvider) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let connected = aiKey.connected {
                OnboardingKeyConnectedCard(provider: connected)
            } else {
                OnboardingFreeKeyValueCard(planPrice: aiKey.planPrice, showsPlans: aiKey.showsPlans)
                OnboardingFreeKeyGuide(steps: aiKey.steps,
                                       onPaste: { onKeySetup(.gemini) })
                Text("Free keys have daily limits. On the free tier, Google may use what you send to improve its products.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                Button { onKeySetup(.openAI) } label: {
                    Label("Have a ChatGPT key instead?", systemImage: "key")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 44)
                }
            }
        }
    }
}

/// Why bring your own key: it's free from Google, and our lowest price.
private struct OnboardingFreeKeyValueCard: View {
    let planPrice: String?
    let showsPlans: Bool

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    ProviderLogoTile(provider: .gemini, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Free Gemini key", comment: "Onboarding card title: a free Google Gemini API key")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text("From Google. No card needed.")
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer(minLength: 0)
                    Text("Free", comment: "Badge: costs nothing")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Theme.success)
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .background(Theme.successSoft, in: Capsule())
                }
                VStack(alignment: .leading, spacing: 8) {
                    point(String(localized: "Every Key Brain tool and tone"))
                    point(String(localized: "Your text goes straight to Google, not through Key Brain"))
                    if showsPlans {
                        point(planPrice.map {
                            String(localized: "Our lowest price: \($0)",
                                   comment: "Onboarding: the Own Key plan's price, e.g. $0.99 per month")
                        } ?? String(localized: "Our lowest-price plan", comment: "Onboarding: the Own Key plan, when its price isn't known"))
                    }
                }
            }
        }
    }

    private func point(_ text: String) -> some View {
        Label {
            Text(text)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.success)
        }
    }
}

/// The real steps in Google AI Studio, then open it or paste the key.
private struct OnboardingFreeKeyGuide: View {
    let steps: [OwnKeyStep]
    let onPaste: () -> Void

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("How to get your free key")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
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
                // "Get my free key" at the bottom opens Google AI Studio.
                BrandButton(title: String(localized: "Already copied a key? Paste it",
                                          comment: "Onboarding button: add a Gemini key the user already copied"),
                            systemImage: "doc.on.clipboard", kind: .secondary, action: onPaste)
            }
        }
    }
}

private struct OnboardingKeyConnectedCard: View {
    let provider: AIProvider

    var body: some View {
        BrandCard {
            HStack(spacing: 12) {
                ProviderLogoTile(provider: provider, size: 44)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white, Theme.success)
                            .background(Circle().fill(.white).padding(1))
                            .offset(x: 5, y: 5)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(provider.shortName) connected",
                         comment: "Onboarding: the user's own AI key works; argument is Gemini or ChatGPT")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Key Brain will use your key for every tool.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Step: ready

private struct OnboardingReadyStep: View {
    let summary: [OnboardingSummaryItem]
    let isActive: Bool

    var body: some View {
        VStack(spacing: 0) {
            ForEach(summary) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.icon)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 34, height: 34)
                        .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: item.label)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textTertiary)
                        Text(verbatim: item.value)
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .accessibilityElement(children: .combine)
                if item.id != summary.last?.id {
                    Rectangle().fill(Theme.cardStroke).frame(height: 1).padding(.leading, 62)
                }
            }
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
        .shadow(color: Theme.shadowSoft, radius: 16, x: 0, y: 8)
        .overlay(alignment: .top) { ConfettiBurst(isActive: isActive).allowsHitTesting(false) }
        .sensoryFeedback(.success, trigger: isActive) { _, active in active }
    }
}

// MARK: - Controls

struct OnboardingControls: View {
    let isFirst: Bool
    let isLast: Bool
    /// The free key step with no key yet: "Get my free key" + a "Later" arrow.
    var asksForKey = false
    let onBack: () -> Void
    let onNext: () -> Void
    var onGetKey: () -> Void = {}

    var body: some View {
        HStack(spacing: 12) {
            if !isFirst {
                OnboardingSquareButton(systemImage: "chevron.left", action: onBack)
                    .accessibilityLabel("Back")
                .transition(.move(edge: .leading).combined(with: .opacity))
            }

            if asksForKey {
                BrandButton(
                    title: String(localized: "Get my free key",
                                  comment: "Onboarding button: opens Google AI Studio to get a free Gemini key"),
                    systemImage: "arrow.up.right",
                    kind: .accent,
                    action: onGetKey
                )
                // Later: the same square as Back, so the row stays even.
                OnboardingSquareButton(systemImage: "chevron.right", action: onNext)
                    .accessibilityLabel(Text("Later", comment: "Onboarding: move on without adding an AI key now"))
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                BrandButton(
                    title: isLast
                        ? String(localized: "Let's go", comment: "Onboarding button on the last step")
                        : String(localized: "Continue", comment: "Onboarding button: go to the next page"),
                    systemImage: "arrow.right",
                    kind: .accent,
                    action: onNext
                )
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: isFirst)
        .animation(.easeOut(duration: 0.2), value: asksForKey)
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }
}

// MARK: - Building blocks

/// The square keycap beside the onboarding's main button (Back, Later).
private struct OnboardingSquareButton: View {
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .flipsForRightToLeftLayoutDirection(true)
                .frame(width: 54, height: 54)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Theme.cardStroke, lineWidth: 1)
                )
        }
        .buttonStyle(KeycapButtonStyle(face: Theme.card, lip: Color(hex: 0xD9D4E6)))
    }
}

/// A selectable card used for languages, typing, goals and tones.
private struct OnboardingChoiceChip: View {
    let title: String
    var detail: String? = nil
    var emoji: String? = nil
    var icon: String? = nil
    /// A tool or tone: shows Key Brain's own icon for it.
    var tool: RefineMode? = nil
    let isSelected: Bool
    var isMultiple = false
    /// Short labels (tones) stay on one line and shrink a little instead.
    var singleLine = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let tool {
                    ToolIcon(mode: tool, size: 24, color: isSelected ? .white : nil)
                } else if let emoji {
                    Text(verbatim: emoji).font(.title3)
                } else if let icon {
                    Image(systemName: icon)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? .white : Theme.accent)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(isSelected ? .white : Theme.textPrimary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(singleLine ? 1 : nil)
                        .minimumScaleFactor(singleLine ? 0.7 : 1)
                        .fixedSize(horizontal: false, vertical: !singleLine)
                    if let detail {
                        Text(verbatim: detail)
                            .font(.caption)
                            .foregroundStyle(isSelected ? .white.opacity(0.85) : Theme.textSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: 0)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                } else if isMultiple {
                    Image(systemName: "plus.circle")
                        .font(.body)
                        .foregroundStyle(Theme.cardStroke)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
            .background(isSelected ? Theme.accent : Theme.card,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? Theme.accent : Theme.cardStroke, lineWidth: 1)
            )
            .shadow(color: isSelected ? Theme.accent.opacity(0.25) : .clear, radius: 10, y: 5)
            .scaleEffect(isSelected ? 1.02 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

private struct OnboardingFailureView: View {
    let error: Error

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle")
            Text(error.localizedDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
    }
}

private struct DemoCard<Content: View>: View {
    let label: String
    let labelIcon: String
    var accent: Bool = false
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(verbatim: label)
            } icon: {
                Image(systemName: labelIcon)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(accent ? Theme.success : Theme.textTertiary)
            content
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(accent ? Theme.accent.opacity(0.35) : Theme.cardStroke, lineWidth: accent ? 1.5 : 1)
        )
        .shadow(color: accent ? Theme.accent.opacity(0.14) : Theme.shadowSoft, radius: 18, x: 0, y: 10)
    }
}

/// The big violet tool key; it breathes when it's ready to be tapped.
private struct DemoToolButton: View {
    let title: String
    /// nil: Reply, which has a symbol instead of a tool icon.
    let tool: RefineMode?
    let isReady: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        Button(action: action) {
            Label {
                Text(verbatim: title)
            } icon: {
                if let tool {
                    ToolIcon(mode: tool, size: 26, color: .white)
                } else {
                    Image(systemName: "arrowshape.turn.up.left.fill")
                }
            }
            .font(.title3.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 28).padding(.vertical, 16)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.accent))
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.keyLipViolet).offset(y: 5)
            )
            .shadow(color: Theme.accent.opacity(isReady ? 0.45 : 0), radius: pulse ? 22 : 8, y: 8)
            .scaleEffect(isReady && pulse && !reduceMotion ? 1.06 : 1)
        }
        .buttonStyle(PressScaleStyle())
        .onChange(of: isReady, initial: true) { _, ready in
            guard ready, !reduceMotion else { pulse = false; return }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

private struct DemoBubble: View {
    let text: String
    let isOutgoing: Bool

    var body: some View {
        HStack {
            if isOutgoing { Spacer(minLength: 40) }
            Text(verbatim: text)
                .font(.callout.weight(isOutgoing ? .medium : .regular))
                .foregroundStyle(isOutgoing ? .white : Theme.textPrimary)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(
                    isOutgoing ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.card),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(isOutgoing ? .clear : Theme.cardStroke, lineWidth: 1)
                )
                .shadow(color: isOutgoing ? Theme.accent.opacity(0.25) : Theme.shadowSoft, radius: 14, x: 0, y: 8)
                .fixedSize(horizontal: false, vertical: true)
            if !isOutgoing { Spacer(minLength: 40) }
        }
    }
}

/// A little ✦ pop on the result card.
private struct SparkleBurst: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { index in
                SparkleShape()
                    .fill(index == 1 ? Theme.accent : Color(hex: 0xE070B8))
                    .frame(width: CGFloat(18 - index * 4), height: CGFloat(18 - index * 4))
                    .offset(x: CGFloat(index * 14 - 14), y: CGFloat(index % 2 == 0 ? -8 : 6))
                    .scaleEffect(shown ? 1 : 0.1)
                    .opacity(shown ? 1 : 0)
                    .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.5).delay(Double(index) * 0.08), value: shown)
            }
        }
        .onAppear { shown = true }
        .accessibilityHidden(true)
    }
}

/// Confetti that bursts out once when the last step appears.
private struct ConfettiBurst: View {
    let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var launched = false
    @State private var faded = false

    private static let colors: [Color] = [Theme.accent, Color(hex: 0xE070B8), Color(hex: 0xFFC94D), Color(hex: 0x4ADE80), Color(hex: 0x5AC8FA)]

    /// Fixed pieces (no randomness), spread like a fan.
    private static let pieces: [(dx: CGFloat, dy: CGFloat, spin: Double, color: Int, size: CGFloat)] = (0..<26).map { index in
        let angle = (Double(index) / 26.0) * .pi * 2
        let reach = 110.0 + Double((index * 37) % 70)
        return (CGFloat(cos(angle) * reach), CGFloat(sin(angle) * reach * 0.7 - 40),
                Double((index * 53) % 360), index % colors.count, CGFloat(6 + (index * 5) % 6))
    }

    var body: some View {
        ZStack {
            ForEach(Array(Self.pieces.enumerated()), id: \.offset) { _, piece in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Self.colors[piece.color])
                    .frame(width: piece.size, height: piece.size * 1.8)
                    .rotationEffect(.degrees(launched ? piece.spin : 0))
                    .offset(x: launched ? piece.dx : 0, y: launched ? piece.dy : 0)
                    .opacity(launched && !faded ? 1 : 0)
            }
        }
        .frame(height: 1)
        .onChange(of: isActive, initial: true) { _, active in
            guard active, !reduceMotion, !launched else { return }
            withAnimation(.spring(response: 0.7, dampingFraction: 0.65)) { launched = true }
            withAnimation(.easeIn(duration: 0.6).delay(1.0)) { faded = true }
        }
        .accessibilityHidden(true)
    }
}

/// Lays content out at `designHeight` and scales it down to fit smaller
/// screens, so it never crowds the copy on an iPhone SE.
struct FitToHeight<Content: View>: View {
    let designHeight: CGFloat
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { geo in
            let scale = min(1, geo.size.height / designHeight)
            content
                .frame(width: geo.size.width / max(scale, 0.01), height: designHeight)
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

// MARK: - Demo: what changed

/// Marks the words Key Brain changed in the grammar demo, so the fixes are
/// easy to spot ("has went" → "went", "were their" → "was there").
enum OnboardingDemoChanges {
    static func highlighted(_ output: String, from input: String, enabled: Bool) -> AttributedString {
        var text = AttributedString(output)
        guard enabled else { return text }
        let before = Set(words(in: input))
        var searchStart = text.startIndex
        for word in output.split(separator: " ").map(String.init) {
            guard let range = text[searchStart...].range(of: word) else { continue }
            searchStart = range.upperBound
            // A word that wasn't there before is a fix; capitals and added
            // punctuation count too ("i" → "I", "yesterday" → "yesterday,").
            if !before.contains(word) {
                text[range].foregroundColor = Theme.accent
                text[range].underlineStyle = .single
            }
        }
        return text
    }

    private static func words(in text: String) -> [String] {
        text.split(separator: " ").map(String.init)
    }
}
