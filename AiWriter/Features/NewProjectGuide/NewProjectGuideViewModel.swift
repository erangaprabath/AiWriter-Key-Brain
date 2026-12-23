//
//  NewProjectGuideViewModel.swift
//  AiWriter — Features/NewProjectGuide
//
//  Google keeps every key in a project. New accounts get one by itself;
//  people who already used Google Cloud don't, and have to make or import one
//  (aistudio.google.com/docs/api-key).
//

import Foundation
import Combine

// MARK: - ViewState

struct NewProjectGuideViewState {
    let steps: [OwnKeyStep] = [
        OwnKeyStep(id: 1, title: KeyVideoChapter.openDialog.caption,
                   detail: String(localized: "It's at the top of the API Keys page in Google AI Studio.", comment: "New project guide, step 1")),
        OwnKeyStep(id: 2, title: KeyVideoChapter.nameKey.caption,
                   detail: String(localized: "Any name works, for example KIVO.", comment: "New project guide, step 2: naming the key")),
        OwnKeyStep(id: 3, title: KeyVideoChapter.openProjects.caption,
                   detail: String(localized: "It's under Choose an imported project. It may say No Cloud Projects Available.", comment: "New project guide, step 3")),
        OwnKeyStep(id: 4, title: KeyVideoChapter.createProject.caption,
                   detail: String(localized: "It's in the list that opens, below Import project.", comment: "New project guide, step 4")),
        OwnKeyStep(id: 5, title: KeyVideoChapter.nameProject.caption,
                   detail: String(localized: "Any name works, for example KIVO. Then tap Create project.", comment: "New project guide, step 5")),
        OwnKeyStep(id: 6, title: KeyVideoChapter.createInProject.caption,
                   detail: String(localized: "Pick your new project if it isn't chosen yet, then tap Create key. Copy the key and come back here.", comment: "New project guide, step 6"))
    ]

    let tips: [KeyboardGuideStep] = [
        KeyboardGuideStep(id: 201, symbol: "square.and.arrow.down",
                          title: String(localized: "Your project isn't in the list?", comment: "New project guide, help"),
                          detail: String(localized: "Tap Import project in the same list, or Import projects at the bottom of the API Keys page.",
                                         comment: "Dashboard, Projects and Import projects are names on Google AI Studio; keep them in English")),
        KeyboardGuideStep(id: 202, symbol: "nosign",
                          title: String(localized: "Can't tap Create API key?", comment: "New project guide, help"),
                          detail: String(localized: "A work or school account may not allow it. Try your own Google account.",
                                         comment: "New project guide, help"))
    ]
}

// MARK: - ViewModel

@MainActor
final class NewProjectGuideViewModel: ObservableObject {
    @Published var viewState = NewProjectGuideViewState()
}
