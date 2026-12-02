//
//  QuickToolsView.swift
//  AiWriter — Features/QuickTools
//

import SwiftUI

struct QuickToolsView: View {

    @StateObject private var viewModel = QuickToolsViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Choose up to 3 tools to keep on your keyboard, one tap away. The rest are always in the ✦ panel.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                QuickToolsSectionView(state: viewModel.viewState.selection,
                                      onToggle: viewModel.toggle,
                                      onReset: viewModel.reset)
            }
            .padding(20)
        }
        .background(Theme.canvas.ignoresSafeArea())
        .navigationTitle("Quick tools")
        .navigationBarTitleDisplayMode(.inline)
        .task { viewModel.load() }
    }
}

#Preview {
    NavigationStack { QuickToolsView() }
}
