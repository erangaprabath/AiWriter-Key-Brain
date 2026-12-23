//
//  KeyboardToolsView.swift
//  AiWriter — Features/KeyboardTools
//
//  The Tools tab: the keyboard on top, then a card per tool that says what it
//  does and puts it on the keyboard's one-tap strip.
//

import SwiftUI

struct KeyboardToolsView: View {

    @StateObject private var viewModel = KeyboardToolsViewModel()
    /// The real keyboard, so an added tool shows up on it right away.
    @StateObject private var preview = KeyboardAppearanceViewModel()

    var body: some View {
        FixedHeaderScrollView(title: String(localized: "Tools")) {
            VStack(alignment: .leading, spacing: 14) {
                KeyboardToolsPreview(keyboard: preview.previewKeyboard, chosen: viewModel.chosen)

                KeyboardToolsListView(state: viewModel.viewState.tools,
                                      group: viewModel.viewState.group,
                                      onGroup: viewModel.choose,
                                      onToggle: { tool in
                                          viewModel.toggle(tool)
                                          preview.load()
                                      },
                                      onReset: {
                                          viewModel.reset()
                                          preview.load()
                                      })
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(GlassBackdrop())
        // Also after a change made elsewhere (keyboard colors, their tone).
        .onAppear {
            viewModel.load()
            preview.load()
        }
    }
}

#Preview {
    KeyboardToolsView()
}
