//
//  NewProjectGuideView.swift
//  AiWriter — Features/NewProjectGuide
//

import SwiftUI

struct NewProjectGuideView: View {

    @StateObject private var viewModel = NewProjectGuideViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    NewProjectGuideHeader()
                    KeyVideoView(video: .newProject)
                    OwnKeyStepsList(steps: viewModel.viewState.steps)
                    KeyboardGuideTipsView(tips: viewModel.viewState.tips)
                }
                .padding(20)
            }
            .background(GlassBackdrop())
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.light)
    }
}

#Preview {
    NewProjectGuideView()
}
