//
//  WelcomeView.swift
//  AiWriter — Features/Welcome
//

import SwiftUI

struct WelcomeView: View {

    @StateObject private var viewModel = WelcomeViewModel()
    @ObservedObject private var language = AppLanguageCenter.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showLanguages = false

    let onContinue: () -> Void
    let onSkip: () -> Void

    var body: some View {
        ZStack {
            GlassBackdrop(isAnimated: true)

            GeometryReader { geo in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        // Smaller on a small iPhone, so both buttons stay on screen.
                        WelcomeDemoView(state: viewModel.viewState.demo, scale: geo.size.height < 640 ? 0.8 : 1)
                        Spacer(minLength: 16)
                        WelcomeTextView(onContinue: onContinue, onSkip: onSkip)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 8)
                    .frame(minHeight: geo.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .safeAreaInset(edge: .top) {
                HStack {
                    Spacer()
                    LanguagePickerButton(languageName: AppLanguage.nativeName(language.code)) { showLanguages = true }
                }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .padding(.horizontal, 20)
            }
        }
        .task { await viewModel.play(isStill: reduceMotion) }
        .sheet(isPresented: $showLanguages) { LanguagePickerView() }
        .preferredColorScheme(.light)
    }
}

#Preview {
    WelcomeView(onContinue: {}, onSkip: {})
}
