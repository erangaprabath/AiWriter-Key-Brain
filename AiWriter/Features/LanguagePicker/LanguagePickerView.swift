//
//  LanguagePickerView.swift
//  AiWriter — Features/LanguagePicker
//

import SwiftUI

struct LanguagePickerView: View {

    @StateObject private var viewModel = LanguagePickerViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScreenHeader(
                        pill: String(localized: "Language", comment: "Settings section title"),
                        title: String(localized: "Choose your language"),
                        subtitle: String(localized: "Key Brain and its keyboard will use it. Your iPhone stays the same.")
                    )
                    LanguagePickerListView(state: viewModel.viewState.languages, onSelect: viewModel.select)
                }
                .padding(20)
            }
            .background(Theme.canvas.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task { viewModel.load() }
        }
    }
}

#Preview {
    LanguagePickerView()
}
