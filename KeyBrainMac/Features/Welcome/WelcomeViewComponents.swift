//
//  WelcomeViewComponents.swift
//  KeyBrainMac — Features/Welcome
//

import SwiftUI

// MARK: - Chrome

struct WelcomeBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Color(nsColor: .windowBackgroundColor)
            RadialGradient(colors: [Theme.accent.opacity(0.16), .clear],
                           center: .top, startRadius: 0, endRadius: 360)
                .frame(height: 300)
        }
        .ignoresSafeArea()
    }
}

struct WelcomeHeader: View {
    var body: some View {
        VStack(spacing: 10) {
            AppIconArtwork(size: 72)
                .shadow(color: Theme.accent.opacity(0.35), radius: 14, y: 6)
            Text("Welcome to Key Brain")
                .font(.system(size: 24, weight: .heavy))
                .fontWidth(.expanded)
            Text("Type in your own language in any app. Press a shortcut.\nIt becomes natural English, right where you typed it.")
                .font(.system(size: 13))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 34)
        .padding(.bottom, 22)
    }
}

struct WelcomeFooter: View {
    let onDone: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "menubar.arrow.up.rectangle")
                .foregroundStyle(.secondary)
            Text("Key Brain lives in your menu bar. Open it anytime from the \(Image(systemName: "character.bubble")) icon.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
            Button("Done", action: onDone)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 20)
    }
}

/// One numbered step: a card with a status badge.
private struct StepCard<Trailing: View, Content: View>: View {
    let number: Int
    let title: String
    let detail: String
    let isDone: Bool
    @ViewBuilder var trailing: Trailing
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                StepBadge(number: number, isDone: isDone)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 14, weight: .semibold))
                    Text(detail)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                trailing
            }
            content
        }
        .padding(16)
        .background(.background.opacity(0.75), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(isDone ? Color.green.opacity(0.35) : Color.primary.opacity(0.08)))
        .animation(.easeOut(duration: 0.2), value: isDone)
    }
}

private struct StepBadge: View {
    let number: Int
    let isDone: Bool

    var body: some View {
        ZStack {
            Circle().fill(isDone ? Color.green : Theme.accent)
            if isDone {
                Image(systemName: "checkmark").font(.system(size: 12, weight: .bold))
            } else {
                Text("\(number)").font(.system(size: 13, weight: .bold))
            }
        }
        .foregroundStyle(.white)
        .frame(width: 26, height: 26)
    }
}

private struct DoneLabel: View {
    let text: String
    var body: some View {
        Label(text, systemImage: "checkmark.circle.fill")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.green)
    }
}

// MARK: - Step 1: Permission

struct WelcomePermissionStep: View {
    let state: WelcomePermissionState
    let onAllow: () -> Void

    var body: some View {
        switch state {
        case .loading:
            WelcomePermissionLoadingView()
        case .data(let granted):
            WelcomePermissionDataView(granted: granted, onAllow: onAllow)
        case .failure(let error):
            WelcomeStepFailureView(number: 1, error: error, retryTitle: nil, onRetry: nil)
        }
    }
}

private struct WelcomePermissionLoadingView: View {
    var body: some View {
        StepCard(number: 1, title: "Allow Accessibility", detail: "Checking…", isDone: false) {
            ProgressView().controlSize(.small)
        } content: { EmptyView() }
    }
}

private struct WelcomePermissionDataView: View {
    let granted: Bool
    let onAllow: () -> Void

    var body: some View {
        StepCard(number: 1, title: "Allow Accessibility",
                 detail: "So Key Brain can read and replace the text in the field you're typing in. "
                     + "It only reads when you press the shortcut, and never reads password fields.",
                 isDone: granted) {
            if granted {
                DoneLabel(text: "Allowed")
            } else {
                Button("Open System Settings", action: onAllow)
            }
        } content: {
            if !granted {
                Text("In Privacy & Security › Accessibility, turn on **Key Brain**. This window updates by itself.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 38)
            }
        }
    }
}

// MARK: - Step 2: AI key

struct WelcomeKeyStep: View {
    let state: WelcomeKeyState
    let onSelectProvider: (AIProvider) -> Void
    let onSave: (String) -> Void
    let onDismissError: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        switch state {
        case .loading:
            WelcomeKeyLoadingView()
        case .data(let info):
            WelcomeKeyDataView(info: info, onSelectProvider: onSelectProvider,
                               onSave: onSave, onOpenSettings: onOpenSettings)
        case .failure(let error):
            WelcomeStepFailureView(number: 2, error: error, retryTitle: "Try Again", onRetry: onDismissError)
        }
    }
}

private struct WelcomeKeyLoadingView: View {
    var body: some View {
        StepCard(number: 2, title: "Add your AI key",
                 detail: "Checking your key with the provider…", isDone: false) {
            ProgressView().controlSize(.small)
        } content: { EmptyView() }
    }
}

private struct WelcomeKeyDataView: View {
    let info: WelcomeKeyInfo
    let onSelectProvider: (AIProvider) -> Void
    let onSave: (String) -> Void
    let onOpenSettings: () -> Void

    @State private var draft = ""

    var body: some View {
        StepCard(number: 2, title: "Add your AI key",
                 detail: "Key Brain runs on your own Gemini or ChatGPT key. It stays in this Mac's Keychain, "
                     + "and your text goes straight to Google or OpenAI.",
                 isDone: info.isDone) {
            if info.hasKey {
                DoneLabel(text: "\(info.provider.shortName) key saved")
            } else if info.isTestMode {
                DoneLabel(text: "Test mode")
            }
        } content: {
            if !info.hasKey {
                VStack(alignment: .leading, spacing: 10) {
                    Picker("AI", selection: Binding(get: { info.provider }, set: onSelectProvider)) {
                        ForEach(AIProvider.allCases) { Text($0.shortName).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 220)
                    HStack {
                        SecureField(info.provider.keyName, text: $draft, prompt: Text("Paste your \(info.provider.keyName)"))
                            .textFieldStyle(.roundedBorder)
                        Button("Save") {
                            onSave(draft)
                            draft = ""
                        }
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    HStack(spacing: 14) {
                        Link("Get a free key from \(info.provider.keyPageName) ↗", destination: info.provider.keyPageURL)
                        if info.isTestMode {
                            Text("Test mode is on, so you can skip this for now.")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.system(size: 12))
                }
                .padding(.leading, 38)
            }
        }
    }
}

// MARK: - Step 3: Practice

struct WelcomePracticeStep: View {
    let state: WelcomePracticeState

    var body: some View {
        switch state {
        case .loading:
            ProgressView().controlSize(.small).frame(maxWidth: .infinity, minHeight: 80)
        case .data(let practice):
            WelcomePracticeDataView(practice: practice)
        case .failure(let error):
            WelcomeStepFailureView(number: 3, error: error, retryTitle: nil, onRetry: nil)
        }
    }
}

private struct WelcomePracticeDataView: View {
    let practice: WelcomePractice

    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        StepCard(number: 3, title: "Try it here",
                 detail: practice.ready
                     ? "Click in the box, then press the shortcut. Select a few words first to convert only those."
                     : "Finish steps 1 and 2 first, then press the shortcut in this box.",
                 isDone: practice.converted) {
            if practice.converted {
                DoneLabel(text: "That's it!")
            } else {
                ShortcutKeys(shortcut: practice.shortcut)
            }
        } content: {
            TextEditor(text: $text)
                .font(.system(size: 14))
                .scrollContentBackground(.hidden)
                .padding(8)
                .frame(height: 64)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(focused ? Theme.accent : Color.primary.opacity(0.12), lineWidth: focused ? 2 : 1))
                .focused($focused)
                .padding(.leading, 38)
                .onAppear { if text.isEmpty { text = practice.sample } }
        }
    }
}

/// "⌃ Space" as keycaps.
struct ShortcutKeys: View {
    let shortcut: Shortcut

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                Text(part)
                    .font(.system(size: 12, weight: .semibold))
                    .padding(.horizontal, 7)
                    .frame(minWidth: 24, minHeight: 22)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.primary.opacity(0.15)))
            }
        }
    }

    private var parts: [String] {
        let symbols = shortcut.displayString.dropLast(shortcut.keyLabel.count).map(String.init)
        return symbols + [shortcut.keyLabel]
    }
}

// MARK: - Failure

private struct WelcomeStepFailureView: View {
    let number: Int
    let error: Error
    let retryTitle: String?
    let onRetry: (() -> Void)?

    var body: some View {
        StepCard(number: number, title: "Something went wrong", detail: error.localizedDescription, isDone: false) {
            if let retryTitle, let onRetry {
                Button(retryTitle, action: onRetry)
            }
        } content: { EmptyView() }
    }
}
