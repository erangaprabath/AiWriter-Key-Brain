//
//  KeyboardAppearanceView.swift
//  AiWriter — Features/KeyboardAppearance
//

import SwiftUI

struct KeyboardAppearanceView: View {

    /// `.screen` for Settings (scrolls, has a title); `.embedded` for onboarding.
    enum Layout { case screen, embedded }

    var layout: Layout = .screen

    @StateObject private var viewModel = KeyboardAppearanceViewModel()

    var body: some View {
        Group {
            if layout == .screen {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Try the keyboard below, then choose a layout and color. Your choice applies the next time the keyboard opens.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        section
                    }
                    .padding(20)
                }
                .background(Theme.canvas.ignoresSafeArea())
                .navigationTitle("Keyboard appearance")
                .navigationBarTitleDisplayMode(.inline)
            } else {
                section
            }
        }
        .task { viewModel.load() }
    }

    private var section: some View {
        KeyboardAppearanceSectionView(
            state: viewModel.viewState.appearance,
            isCompact: layout == .embedded,
            keyboard: viewModel.previewKeyboard,
            editor: viewModel.previewEditor,
            onSelectStyle: viewModel.select(style:),
            onSelectTheme: viewModel.select(theme:)
        )
    }
}

#Preview {
    NavigationStack { KeyboardAppearanceView() }
}
