//
//  OnboardingViewComponents.swift
//  AiWriter — Features/Onboarding
//

import SwiftUI

// MARK: - Background

struct OnboardingBackgroundView: View {
    var body: some View {
        GlassBackdrop()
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
        // One row has to fit; the page itself grows with any text size.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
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
    var onProblem: (WritingProblem) -> Void = { _ in }
    let onTyping: (TypingLanguage) -> Void
    var tryRun: OnboardingTryRunState = .data(.idle)
    var asksAIConsent = false
    var tryActions = OnboardingTryActions()
    let onGoal: (WritingGoal) -> Void
    let onTone: (RefineMode) -> Void
    var quickToolsLimitReached = false
    var quickToolGroup: KeyboardToolGroup = .tools
    var onQuickToolGroup: (KeyboardToolGroup) -> Void = { _ in }
    var onQuickTool: (QuickTool) -> Void = { _ in }
    let keyboardDemo: OnboardingKeyboardDemo
    let onReplayDemo: () -> Void
    let onNext: () -> Void

    var body: some View {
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
        // Cards fade out above the buttons instead of being cut off.
        .mask {
            VStack(spacing: 0) {
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 22)
            }
        }
    }

    private var header: some View {
        OnboardingHeader(step: step, profile: profile)
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case .language:  OnboardingLanguageStep(state: languages, onSelect: onLanguage)
        case .problems:  OnboardingProblemsStep(state: profile, onToggle: onProblem)
        case .places:    OnboardingPlacesStep(state: profile, onToggle: onGoal)
        case .turningPoint: OnboardingTurningPointStep(state: profile, isActive: isActive)
        case .twoWays:   OnboardingTwoWaysStep(state: profile, demo: keyboardDemo, onReplay: onReplayDemo)
        case .typing:    OnboardingTypingStep(state: profile, options: typingOptions, onSelect: onTyping)
        case .tryIt:     OnboardingTryStep(state: demo, run: tryRun, asksAIConsent: asksAIConsent, actions: tryActions)
        case .tone:      OnboardingToneStep(state: profile, onSelect: onTone)
        case .quickTools: OnboardingQuickToolsStep(state: profile, limitReached: quickToolsLimitReached,
                                                   group: quickToolGroup, onGroup: onQuickToolGroup, onToggle: onQuickTool)
        case .name:      OnboardingNameStep(name: name, isActive: isActive, onSubmit: onNext)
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
            EmphasizedTitle(title)
                .lineSpacing(1)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)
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
        case .name:      return (String(localized: "Nice to meet you", comment: "Onboarding step label"), "person")
        case .problems:  return (String(localized: "About you", comment: "Onboarding step label"), "person")
        case .places:    return (String(localized: "Your writing", comment: "Onboarding step label"), "pencil.line")
        case .turningPoint: return (String(localized: "Good news", comment: "Onboarding step label"), "sun.max")
        case .twoWays:   return (String(localized: "See the difference", comment: "Onboarding step label"), "sparkles")
        case .typing:    return (String(localized: "Your typing", comment: "Onboarding step label"), "character.bubble")
        case .tryIt:     return (String(localized: "Try it", comment: "Onboarding step label"), "hand.tap")
        case .tone:      return (String(localized: "Your tone", comment: "Onboarding summary: favourite tone"), "theatermasks")
        case .quickTools: return (String(localized: "Quick tools", comment: "Settings row: the tools on the keyboard's one-tap strip"), "bolt")
        case .ready:     return (String(localized: "All set", comment: "Onboarding step label"), "checkmark.seal")
        }
    }

    private var title: String {
        switch step {
        case .language:
            return String(localized: "Hi! Let's set up\nKIVO for you.", comment: "Onboarding title; \\n is a deliberate line break")
        case .name:
            return String(localized: "What should\nwe call you?", comment: "Onboarding title; \\n is a deliberate line break")
        case .problems:
            return String(localized: "Which of these\nsound like you?", comment: "Onboarding title; \\n is a deliberate line break")
        case .places:
            return String(localized: "Where does it\nhappen most?", comment: "Onboarding title; \\n is a deliberate line break")
        case .turningPoint:
            return String(localized: "The problem was\nnever you.", comment: "Onboarding title; \\n is a deliberate line break")
        case .twoWays:
            return String(localized: "Same message,\ntwo ways.", comment: "Onboarding title; \\n is a deliberate line break")
        case .typing:
            return String(localized: "How do you type?", comment: "Onboarding title")
        case .tryIt:
            return String(localized: "Now you try.", comment: "Onboarding title")
        case .tone:
            return String(localized: "How do you\nwant to sound?", comment: "Onboarding title; \\n is a deliberate line break")
        case .quickTools:
            return String(localized: "Pick your\nquick tools.", comment: "Onboarding title; \\n is a deliberate line break")
        case .ready:
            if let firstName {
                return String(localized: "You're all set,\n\(firstName)!",
                              comment: "Onboarding title; %@ is the person's first name; \\n is a deliberate line break")
            }
            return String(localized: "You're all set!", comment: "Onboarding title")
        }
    }

    private var subtitle: String {
        switch step {
        case .language:
            return String(localized: "First, pick the language you want to use KIVO in. It changes right away.")
        case .name:
            return String(localized: "Your name stays on this iPhone.")
        case .problems:
            return String(localized: "Pick all that fit. We'll set up KIVO around them.",
                          comment: "Onboarding: subtitle under Which of these sound like you?")
        case .places:
            return String(localized: "Pick as many as you like.")
        case .turningPoint:
            return String(localized: "Your ideas are good. You just never had help right where you type.",
                          comment: "Onboarding: subtitle under The problem was never you")
        case .twoWays:
            return String(localized: "You mean the same thing. It just lands better.",
                          comment: "Onboarding: subtitle under Same message, two ways")
        case .typing:
            return String(localized: "Pick how you write. KIVO turns it into clear English.",
                          comment: "Onboarding: choose a typing style, e.g. Singlish, Spanish or English")
        case .tryIt:
            return String(localized: "Tap the key and watch KIVO work. Change the text first if you like.",
                          comment: "Onboarding: subtitle of the hands-on demo, which has a ready-made example")
        case .tone:
            return String(localized: "This tone goes first on your keyboard. The others are always one tap away.")
        case .quickTools:
            return String(localized: "Choose up to 3 tools to keep on your keyboard, one tap away. The rest are always in the ✦ panel.")
        case .ready:
            return String(localized: "Here's your KIVO. Next, add the keyboard to your iPhone and start writing.")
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

    var body: some View {
        VStack(spacing: 10) {
            if let sameAsIPhone = options.first(where: { $0.code == nil }) {
                OnboardingChoiceCard(title: sameAsIPhone.title, detail: sameAsIPhone.detail, icon: .symbol("iphone"),
                                     isSelected: sameAsIPhone.isSelected) { onSelect(sameAsIPhone) }
            }
            OnboardingCardGrid {
                ForEach(options.filter { $0.code != nil }) { option in
                    OnboardingChoiceCard(title: option.title, detail: option.detail,
                                         icon: .language(option.title),
                                         isSelected: option.isSelected, style: .compact) { onSelect(option) }
                }
            }
        }
    }
}

// MARK: - Step: name

private struct OnboardingNameStep: View {
    let name: Binding<String>
    let isActive: Bool
    let onSubmit: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        // The key stands on the card and reads along as they type.
        VStack(alignment: .leading, spacing: 0) {
            OnboardingKeyCharacter(mood: isFocused ? .read : .idle, isActive: isActive)
            VStack(alignment: .leading, spacing: 12) {
                TextField("Your first name", text: name)
                    .font(.title2.weight(.semibold))
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.continue)
                    .focused($isFocused)
                    .onSubmit(onSubmit)
                    .frame(minHeight: 44)
                Divider().overlay(Theme.cardStroke)
                Label("Only kept on this iPhone. You can skip this.", systemImage: "lock.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(18)
            .glassCard()
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
        }
    }
}

/// The key character standing on the card below it. Drawn only on the page
/// they're on.
private struct OnboardingKeyCharacter: View {
    let mood: KeyMood
    let isActive: Bool
    private static let size: CGFloat = 104

    var body: some View {
        Group {
            if isActive { KeyCharacterView(mood: mood, size: Self.size) } else { Color.clear }
        }
        .frame(width: Self.size, height: Self.size)
        .padding(.leading, 8)
        .padding(.top, -14)
        .padding(.bottom, -12)
        .zIndex(1)
        .accessibilityHidden(true)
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

    var body: some View {
        VStack(spacing: 16) {
            if let selected {
                OnboardingSamplePreview(typing: selected)
                    .id(selected)
                    .transition(.asymmetric(insertion: .scale(scale: 0.96).combined(with: .opacity), removal: .opacity))
            }
            OnboardingCardGrid {
                ForEach(options) { typing in
                    OnboardingChoiceCard(
                        title: typing == .english ? String(localized: "English") : typing.mixName,
                        detail: detail(for: typing),
                        icon: .language(AppLanguage.nativeName(typing.languageCode)),
                        isSelected: typing == selected,
                        style: .compact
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

/// "You type … → KIVO writes …", in their own kind of message.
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
        .glassCard()
    }
}

// MARK: - Step: what gets in their way (loading / data / failure)

private struct OnboardingProblemsStep: View {
    let state: OnboardingProfileState
    let onToggle: (WritingProblem) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            OnboardingProblemsDataView(selected: profile.problems ?? [], onToggle: onToggle)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

private struct OnboardingProblemsDataView: View {
    let selected: [WritingProblem]
    let onToggle: (WritingProblem) -> Void

    var body: some View {
        VStack(spacing: 10) {
            ForEach(WritingProblem.allCases) { problem in
                OnboardingChoiceCard(title: problem.title, detail: problem.about, icon: .symbol(problem.icon), tint: problem.tint,
                                     isSelected: selected.contains(problem), isMultiple: true) { onToggle(problem) }
                    .accessibilityIdentifier("onboarding.problem.\(problem.rawValue)")
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}

// MARK: - Step: the turning point (loading / data / failure)

private struct OnboardingTurningPointStep: View {
    let state: OnboardingProfileState
    let isActive: Bool

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            OnboardingTurningPointDataView(turningPoint: OnboardingTurningPoint(profile: profile), tone: profile.tone,
                                           isActive: isActive)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

private struct OnboardingTurningPointDataView: View {
    let turningPoint: OnboardingTurningPoint
    let tone: RefineMode
    let isActive: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 0) {
            OnboardingKeyCharacter(mood: .done, isActive: isActive)
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: turningPoint.fact.figure)
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Theme.accent)
                Text(verbatim: turningPoint.fact.text)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(verbatim: turningPoint.fact.source)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, 4)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("onboarding.turningPoint.fact")
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("From now on", comment: "Onboarding: heading above what KIVO does about the problems they picked")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                ForEach(turningPoint.answers) { problem in
                    HStack(spacing: 12) {
                        OnboardingIconCircle(tint: tint(for: problem)) { icon(for: problem) }
                        Text(verbatim: answer(to: problem))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .accessibilityElement(children: .combine)
                }
                }
                .padding(.vertical, 5)
                .glassCard()
            }
        }
    }

    private func tint(for problem: WritingProblem) -> Color {
        problem == .soundsRude ? tone.iconTint(dark: false) : problem.tint
    }

    @ViewBuilder
    private func icon(for problem: WritingProblem) -> some View {
        switch problem {
        case .grammarWorry: ToolIcon(mode: .grammar, size: 24)
        case .rereading:    ToolIcon(mode: .improve, size: 24)
        case .soundsRude:   ToolIcon(mode: tone, size: 24)
        case .ownLanguage:  ToolIcon(mode: .transliterate, size: 24)
        case .otherApps:
            Image(systemName: "keyboard").font(.body.weight(.semibold)).foregroundStyle(problem.tint)
        }
    }

    private func answer(to problem: WritingProblem) -> String {
        switch problem {
        case .grammarWorry:
            return String(localized: "One tap fixes your grammar and spelling.", comment: "Onboarding: what KIVO does about a problem")
        case .rereading:
            return String(localized: "One tap makes it clear, so you can just send it.", comment: "Onboarding: what KIVO does about a problem")
        case .soundsRude:
            return String(localized: "Pick a tone, and it sounds the way you mean it.", comment: "Onboarding: what KIVO does about a problem")
        case .ownLanguage:
            return String(localized: "Type in your own language and get natural English.", comment: "Onboarding: what KIVO does about a problem")
        case .otherApps:
            return String(localized: "It's all on your keyboard. No more switching apps.", comment: "Onboarding: what KIVO does about a problem")
        }
    }
}

// MARK: - Step: same message, two ways (loading / data / failure)

private struct OnboardingTwoWaysStep: View {
    let state: OnboardingProfileState
    let demo: OnboardingKeyboardDemo
    let onReplay: () -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            OnboardingTwoWaysDataView(example: OnboardingTwoWays(profile: profile), editor: demo.editor,
                                      keyboard: demo.keyboard, onReplay: onReplay)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

/// Their kind of message in a chat field, on KIVO's real keyboard.
private struct OnboardingTwoWaysDataView: View {
    let example: OnboardingTwoWays
    @ObservedObject var editor: PreviewTextEditor
    let keyboard: KeyboardViewModel
    let onReplay: () -> Void

    private var isBetter: Bool { editor.text == example.better }

    var body: some View {
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                message
                // Laid out as wide as the smallest iPhone, then scaled to the
                // card, so the strip looks like it does in real use.
                GeometryReader { geo in
                    let scale = min(1, max(geo.size.width, 1) / 375)
                    KeyboardView(viewModel: keyboard)
                        .frame(width: geo.size.width / scale, height: geo.size.height / scale)
                        .scaleEffect(scale, anchor: .topLeading)
                }
                    .frame(height: 250)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(isBetter ? Theme.accent.opacity(0.5) : Theme.cardStroke, lineWidth: isBetter ? 1.5 : 1))
            .shadow(color: isBetter ? Theme.accent.opacity(0.22) : Theme.shadowSoft, radius: 20, x: 0, y: 10)

            Button(action: onReplay) {
                Label("Watch again", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: 44)
            }
            .opacity(isBetter ? 1 : 0)
            .disabled(!isBetter)
            .accessibilityIdentifier("onboarding.twoWays.replay")
        }
        // A tall field pushes the keyboard off a small screen.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: isBetter)
        .sensoryFeedback(.success, trigger: isBetter) { _, better in better }
    }

    private var message: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(verbatim: isBetter
                     ? String(localized: "With KIVO", comment: "Onboarding: label on the improved message")
                     : String(localized: "Typed in a hurry", comment: "Onboarding: label on a rough message"))
            } icon: {
                Image(systemName: isBetter ? "sparkles" : "keyboard")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(isBetter ? Theme.success : Theme.textTertiary)

            // The longer text holds the height, so the keyboard stays put.
            Text(verbatim: example.better)
                .font(.callout.weight(.semibold))
                .hidden()
                .accessibilityHidden(true)
                .overlay(alignment: .topLeading) {
                    Text(verbatim: editor.text)
                        .font(.callout.weight(isBetter ? .semibold : .regular))
                        .foregroundStyle(isBetter ? Theme.textPrimary : Theme.textSecondary)
                        .id(isBetter)
                        .transition(.opacity)
                }
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Glass.fill)
        .overlay(alignment: .topTrailing) {
            if isBetter { SparkleBurst().padding(.top, 18).padding(.trailing, 22) }
        }
        .accessibilityElement(children: .combine)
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
                        .background(isSelected ? Theme.ink : Glass.fill, in: Capsule())
                        .overlay(Capsule().stroke(isSelected ? Theme.ink : Glass.stroke, lineWidth: 1))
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

/// The key, KIVO's answer, the AI question, or what went wrong.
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

/// The big violet key, with KIVO's icon for the tool.
private struct OnboardingTryKey: View {
    let current: OnboardingTry
    let action: () -> Void

    var body: some View {
        DemoToolButton(title: current.toolTitle, tool: current.toolMode, isReady: true, action: action)
            .accessibilityIdentifier("onboarding.try.run")
    }
}

/// KIVO's answer, with a way back to the text.
private struct OnboardingTryResultCard<Content: View>: View {
    let isExample: Bool
    let onEdit: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 10) {
            DemoCard(label: isExample
                        ? String(localized: "Example", comment: "Onboarding demo: label on a ready-made answer shown without AI")
                        : String(localized: "KIVO", comment: "Onboarding demo: label on the result"),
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
            Text("To rewrite, translate and reply, KIVO AI sends your text to OpenAI's GPT models. With your own Gemini key, it goes to Google instead.",
                 comment: "AI consent screen: what happens to the user's text")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onAllow) {
                Text("Allow and try", comment: "Onboarding demo: allow AI processing and run the tool")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Theme.ink, in: Capsule())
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
        .padding(18)
        .glassCard()
    }
}

// MARK: - Step: where it happens most

private struct OnboardingPlacesStep: View {
    let state: OnboardingProfileState
    let onToggle: (WritingGoal) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            VStack(spacing: 10) {
                ForEach(WritingGoal.allCases) { goal in
                    OnboardingChoiceCard(title: goal.title, detail: goal.about, icon: .symbol(goal.icon), tint: goal.tint,
                                         isSelected: profile.goals.contains(goal), isMultiple: true) { onToggle(goal) }
                        .accessibilityIdentifier("onboarding.place.\(goal.rawValue)")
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

                OnboardingCardGrid {
                    ForEach(tones) { tone in
                        OnboardingChoiceCard(title: tone.title, detail: QuickTool.mode(tone).about,
                                             icon: .tool(tone), tint: tone.iconTint(dark: false),
                                             isSelected: tone == profile.tone, style: .tile) { onSelect(tone) }
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: profile.tone)
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

// MARK: - Step: quick tools (the same cards as in the Tools tab)

private struct OnboardingQuickToolsStep: View {
    let state: OnboardingProfileState
    let limitReached: Bool
    let group: KeyboardToolGroup
    let onGroup: (KeyboardToolGroup) -> Void
    let onToggle: (QuickTool) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 160)
        case .data(let profile):
            KeyboardToolsListView(state: .data(KeyboardToolsList(chosen: profile.keyboardQuickTools,
                                                                 // No "back to the default" here.
                                                                 isDefault: true, limitReached: limitReached)),
                                  group: group, showsLabel: true, onGroup: onGroup, onToggle: onToggle, onReset: {})
        case .failure(let error):
            OnboardingFailureView(error: error)
        }
    }
}

// MARK: - Step: ready

private struct OnboardingReadyStep: View {
    let summary: [OnboardingSummaryItem]
    let isActive: Bool

    var body: some View {
        VStack(spacing: 0) {
            // The key jumps when they get here, standing on the summary card.
            KeyCharacterView(mood: isActive ? .done : .idle, size: 170)
                .padding(.top, -34)
                .padding(.bottom, -20)
                .zIndex(1)
            card
        }
        .overlay(alignment: .top) { ConfettiBurst(isActive: isActive).allowsHitTesting(false) }
        .sensoryFeedback(.success, trigger: isActive) { _, active in active }
    }

    private var card: some View {
        VStack(spacing: 0) {
            ForEach(summary) { item in
                HStack(spacing: 12) {
                    OnboardingIconCircle(tint: Theme.accent) {
                        Image(systemName: item.icon)
                            .font(.body.weight(.semibold))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(Theme.accent)
                    }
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
                    Rectangle().fill(Theme.cardStroke).frame(height: 1).padding(.leading, 70)
                }
            }
        }
        .glassCard()
    }
}

// MARK: - Controls

struct OnboardingControls: View {
    let isFirst: Bool
    let isLast: Bool
    let onBack: () -> Void
    let onNext: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            if !isFirst {
                OnboardingSquareButton(systemImage: "chevron.left", action: onBack)
                    .accessibilityLabel("Back")
                .transition(.move(edge: .leading).combined(with: .opacity))
            }

            BrandButton(
                title: isLast
                    ? String(localized: "Let's go", comment: "Onboarding button on the last step")
                    : String(localized: "Continue", comment: "Onboarding button: go to the next page"),
                systemImage: "arrow.right",
                kind: .accent,
                action: onNext
            )
            .accessibilityIdentifier("onboarding.next")
        }
        // One row has to fit; the page itself grows with any text size.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: isFirst)
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }
}

// MARK: - Building blocks

/// The round button beside the onboarding's main button (Back).
private struct OnboardingSquareButton: View {
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .flipsForRightToLeftLayoutDirection(true)
                .frame(width: 56, height: 56)
                .background(.white.opacity(0.75), in: Circle())
                .overlay(Circle().stroke(Glass.stroke, lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(PillButtonStyle())
    }
}

/// An answer to pick: the same card as in the Tools tab. A colored round icon,
/// the name, one plain sentence, and a black check once it's chosen.
private struct OnboardingChoiceCard: View {
    enum Icon {
        case symbol(String)
        case tool(RefineMode)
        /// A language's first letter, in its own script.
        case letter(String)

        /// The first letter of the language's own name. Arabic and Urdu start
        /// with a plain stroke, so they get a letter people recognize.
        static func language(_ name: String) -> Icon {
            if name.hasPrefix("ال") { return .letter(String(name.dropFirst(2).prefix(1))) }
            if name.hasPrefix("ا") { return .letter("ے") }
            return .letter(String(name.prefix(1)))
        }
    }
    enum Style {
        /// Full width, the check at the end.
        case row
        /// Half width, the words under the icon.
        case tile
        /// Half width, the words beside the icon.
        case compact
    }

    let title: String
    var detail: String? = nil
    let icon: Icon
    var tint: Color = Theme.accent
    let isSelected: Bool
    var isMultiple = false
    var style: Style = .row
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private var radius: CGFloat { style == .row ? Glass.cardRadius : Glass.tileRadius }

    var body: some View {
        Button(action: action) {
            content
                .padding(style == .compact ? 12 : 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: style == .tile ? .topLeading : .leading)
                .glassCard(radius: radius)
                .overlay {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(Theme.ink, lineWidth: 1.5)
                        .opacity(isSelected ? 1 : 0)
                }
                // No room beside the words on a small card: on its corner.
                .overlay(alignment: .topTrailing) {
                    if style == .compact, isSelected {
                        check.offset(x: 5, y: -5).transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.3, dampingFraction: 0.75), value: isSelected)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    @ViewBuilder
    private var content: some View {
        // One column at accessibility text sizes, so every card is a row.
        if style == .tile, !typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    circle(size: 42)
                    Spacer(minLength: 0)
                    check
                }
                words
            }
        } else {
            HStack(spacing: style == .compact ? 10 : 12) {
                if !typeSize.isAccessibilitySize { circle(size: style == .compact ? 36 : 46) }
                words
                Spacer(minLength: 0)
                if style != .compact { check }
            }
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: title)
                .font(style == .compact ? .subheadline.weight(.semibold) : .headline)
                .foregroundStyle(Theme.textPrimary)
                .minimumScaleFactor(style == .compact ? 0.8 : 1)
            if let detail {
                Text(verbatim: detail)
                    .font(style == .compact ? .caption : .footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func circle(size: CGFloat) -> some View {
        Group {
            switch icon {
            case .symbol(let name):
                Image(systemName: name).font(.system(size: size * 0.4, weight: .semibold)).symbolRenderingMode(.hierarchical)
            case .tool(let mode):
                ToolIcon(mode: mode, size: size * 0.56)
            case .letter(let letter):
                Text(verbatim: letter).font(.system(size: size * 0.44, weight: .semibold))
            }
        }
        .foregroundStyle(tint)
        .frame(width: size, height: size)
        .background(tint.opacity(0.12), in: Circle())
        .accessibilityHidden(true)
    }

    private var check: some View {
        Image(systemName: isSelected ? "checkmark" : "plus")
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(isSelected ? .white : Theme.textPrimary)
            .opacity(isSelected || isMultiple ? 1 : 0)
            .contentTransition(.symbolEffect(.replace))
            .frame(width: style == .compact ? 22 : 30, height: style == .compact ? 22 : 30)
            .background(isSelected ? Theme.ink : .white, in: Circle())
            // One answer only: an empty ring, like a radio button.
            .overlay(Circle().strokeBorder(Theme.textTertiary.opacity(0.45), lineWidth: 1.5)
                .opacity(isSelected || isMultiple ? 0 : 1))
            .accessibilityHidden(true)
    }
}

/// Two columns, or one at accessibility text sizes.
private struct OnboardingCardGrid<Content: View>: View {
    @ViewBuilder var content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 1 : 2),
                  spacing: 10) { content }
    }
}

/// A round tinted icon, as on the cards.
private struct OnboardingIconCircle<Icon: View>: View {
    let tint: Color
    @ViewBuilder var icon: Icon

    var body: some View {
        icon
            .frame(width: 42, height: 42)
            .background(tint.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
    }
}

private extension WritingProblem {
    var tint: Color {
        switch self {
        case .grammarWorry: return RefineMode.grammar.iconTint(dark: false)
        case .rereading: return RefineMode.improve.iconTint(dark: false)
        case .soundsRude: return RefineMode.friendly.iconTint(dark: false)
        case .ownLanguage: return RefineMode.transliterate.iconTint(dark: false)
        case .otherApps: return RefineMode.rephrase.iconTint(dark: false)
        }
    }

    var about: String {
        switch self {
        case .grammarWorry: return String(localized: "You're never quite sure it's correct.", comment: "Onboarding card: under I worry about my grammar")
        case .rereading: return String(localized: "Even a short message takes a long time.", comment: "Onboarding card: under I read it again and again before I send it")
        case .soundsRude: return String(localized: "You mean it nicely, but it may not read that way.", comment: "Onboarding card: under I worry it sounds rude")
        case .ownLanguage: return String(localized: "The right English words don't come fast enough.", comment: "Onboarding card: under I say it better in my own language")
        case .otherApps: return String(localized: "Copy, fix, copy back. Every single time.", comment: "Onboarding card: under I paste it into another app to fix it first")
        }
    }
}

private extension WritingGoal {
    var tint: Color {
        switch self {
        case .work: return RefineMode.formal.iconTint(dark: false)
        case .email: return RefineMode.casual.iconTint(dark: false)
        case .friends: return RefineMode.friendly.iconTint(dark: false)
        case .social: return RefineMode.confident.iconTint(dark: false)
        case .study: return RefineMode.improve.iconTint(dark: false)
        case .customers: return RefineMode.relaxed.iconTint(dark: false)
        case .jobs: return RefineMode.summarize.iconTint(dark: false)
        }
    }

    var about: String {
        switch self {
        case .work: return String(localized: "Chats with your team and your boss.", comment: "Onboarding card: under Work messages")
        case .email: return String(localized: "From a quick note to a formal letter.", comment: "Onboarding card: under Emails")
        case .friends: return String(localized: "Plans, jokes and everyday news.", comment: "Onboarding card: under Chats with friends & family")
        case .social: return String(localized: "Captions, comments and posts.", comment: "Onboarding card: under Social media posts")
        case .study: return String(localized: "Essays, reports and notes to teachers.", comment: "Onboarding card: under Studies & assignments")
        case .customers: return String(localized: "Answers, offers and updates.", comment: "Onboarding card: under Customer messages")
        case .jobs: return String(localized: "Your CV, cover letters and interview emails.", comment: "Onboarding card: under Job applications")
        }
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
        .glassCard()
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
                    isOutgoing ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Glass.fill),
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

// MARK: - Demo: what changed

/// Marks the words KIVO changed in the grammar demo, so the fixes are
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
