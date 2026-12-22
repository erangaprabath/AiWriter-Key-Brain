//
//  KeyboardLanguagesView.swift
//  AiWriter — Features/KeyboardLanguages
//

import SwiftUI

struct KeyboardLanguagesView: View {

    @StateObject private var viewModel = KeyboardLanguagesViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Type these languages right on the Key Brain keyboard. The language key beside 123 switches between the ones you turn on.",
                     comment: "Intro on the Keyboard languages screen; 123 is the key caption")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                KeyboardLanguagesSectionView(state: viewModel.viewState.languages,
                                             onToggle: viewModel.toggle,
                                             onStyle: viewModel.chooseStyle)
            }
            .padding(20)
        }
        .background(Theme.canvas.ignoresSafeArea())
        .navigationTitle(Text("Keyboard languages", comment: "Settings screen and row: the languages the keyboard types"))
        .navigationBarTitleDisplayMode(.inline)
        .task { viewModel.load() }
    }
}

#Preview {
    NavigationStack { KeyboardLanguagesView() }
}
