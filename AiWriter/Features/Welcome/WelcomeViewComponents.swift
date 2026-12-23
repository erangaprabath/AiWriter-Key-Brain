//
//  WelcomeViewComponents.swift
//  AiWriter — Features/Welcome
//

import SwiftUI

// MARK: - Demo (loading / data / failure)

struct WelcomeDemoView: View {
    let state: WelcomeDemoState
    var scale: CGFloat = 1

    var body: some View {
        demo
            .scaleEffect(scale)
            .frame(height: WelcomeDemoDataView.height * scale)
    }

    @ViewBuilder
    private var demo: some View {
        switch state {
        case .loading:
            WelcomeDemoLoadingView()
        case .data(let demo):
            WelcomeDemoDataView(demo: demo)
        case .failure:
            // Only a decoration: the text and buttons below still work.
            EmptyView()
        }
    }
}

private struct WelcomeDemoLoadingView: View {
    var body: some View {
        Color.clear.frame(height: WelcomeDemoDataView.height)
    }
}

private struct WelcomeDemoDataView: View {
    static let height: CGFloat = 332

    let demo: WelcomeDemo

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floats = false

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            VStack(spacing: 18) {
                WelcomeMessageField(demo: demo)
                FloatingKeyboard(pressedKey: demo.pressedKey)
            }
            .rotation3DEffect(.degrees(13), axis: (x: 1, y: -0.35, z: 0), perspective: 0.5)
            .rotationEffect(.degrees(floats ? 4.4 : 2.6))
            .offset(y: floats ? -7 : 5)
            .frame(maxWidth: 400)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.top, 14)

            KeyCharacterView(mood: demo.mood, size: 190)
                .offset(x: -14, y: 14)
        }
        .frame(height: Self.height)
        // Letters run left to right on this keyboard, in every language.
        .environment(\.layoutDirection, .leftToRight)
        .dynamicTypeSize(...DynamicTypeSize.large)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) { floats = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(demo.typed) → \(demo.english)"))
    }
}

/// The message being typed, then its English.
private struct WelcomeMessageField: View {
    let demo: WelcomeDemo

    var body: some View {
        HStack(spacing: 10) {
            ZStack(alignment: .leading) {
                // Keeps two lines free, so the field never changes height.
                Text(verbatim: "\n").hidden()
                if demo.phase == .done {
                    MeltingText(from: demo.typed, to: demo.english, tint: Theme.accent)
                } else {
                    Text(verbatim: demo.text)
                        .foregroundStyle(demo.phase == .working ? Theme.accent : Theme.textPrimary)
                        .opacity(demo.phase == .working ? 0.6 : 1)
                }
            }
            .font(.subheadline.weight(.semibold))
            .lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "arrow.up")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Theme.ink, in: Circle())
        }
        .padding(.leading, 18)
        .padding(.trailing, 9)
        .padding(.vertical, 8)
        .background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Glass.stroke, lineWidth: 1))
    }
}

private struct FloatingKeyboard: View {
    let pressedKey: Character?

    private static let rows = ["qwertyuiop", "asdfghjkl", "zxcvbnm"].map(Array.init)
    private static let gap: CGFloat = 5

    var body: some View {
        GeometryReader { geo in
            let key = (geo.size.width - 9 * Self.gap) / 10
            VStack(spacing: Self.gap + 2) {
                ForEach(Self.rows, id: \.self) { row in
                    HStack(spacing: Self.gap) {
                        ForEach(row, id: \.self) { letter in
                            cap(String(letter), isPressed: pressedKey == letter)
                                .frame(width: key)
                        }
                    }
                }
                cap("", isPressed: pressedKey == " ")
                    .frame(width: key * 6 + Self.gap * 5)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: 4 * 34 + 3 * (Self.gap + 2))
        .padding(12)
        .background(.white.opacity(0.5), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Glass.stroke, lineWidth: 1.5))
        // The keyboard's thickness, then its shadow on the ground.
        .background(Color(hex: 0xBDB0EE), in: RoundedRectangle(cornerRadius: 22, style: .continuous).offset(y: 6))
        .shadow(color: Color(hex: 0x3E2496, alpha: 0.2), radius: 22, x: 0, y: 18)
    }

    private func cap(_ letter: String, isPressed: Bool) -> some View {
        Text(verbatim: letter)
            .font(.footnote.weight(.medium))
            .foregroundStyle(isPressed ? .white : Theme.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 34)
            .background(isPressed ? Theme.accent : .white.opacity(0.92), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .offset(y: isPressed ? 2 : 0)
            .animation(.easeOut(duration: isPressed ? 0.04 : 0.28), value: isPressed)
    }
}

// MARK: - Text and buttons

struct WelcomeTextView: View {
    let onContinue: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            EmphasizedTitle(String(localized: "Your words,\nonly better", comment: "Welcome screen headline; \\n is a deliberate line break; the last word is shown in italics"),
                            size: 38)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text("Fix, translate and rewrite in every app, right from your keyboard.", comment: "Welcome screen text")
                .font(.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)

            VStack(spacing: 2) {
                BrandButton(title: String(localized: "Continue", comment: "Onboarding button: go to the next page"),
                            systemImage: nil, action: onContinue)
                    .accessibilityIdentifier("welcome.continue")
                Button(action: onSkip) {
                    Text("Skip for now", comment: "Welcome screen: skips the setup questions")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("welcome.skip")
            }
            .padding(.top, 10)
        }
    }
}
