//
//  WorkspaceStore.swift
//  AiWriter — App
//
//  The working document shared across the AI Writer, Editing and Humanization
//  tabs — the text you're editing plus any imported file attachments.
//

import Foundation
import Combine

struct Attachment: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let sizeText: String
    let symbol: String
}

@MainActor
final class WorkspaceStore: ObservableObject {

    static let shared = WorkspaceStore()

    @Published var text: String = String(localized: "With nothing but a steely determination and a heart full of purpose, he embarked on a journey to distant lands, eager to share the knowledge and peace that had transformed his own.",
                                         comment: "Sample text pre-filled in the editor so first-time users can try the AI tools; translate freely")
    @Published var attachments: [Attachment] = []

    func append(_ addition: String) {
        let trimmed = addition.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if text.isEmpty {
            text = trimmed
        } else {
            text += "\n\n" + trimmed
        }
    }

    func addAttachment(_ attachment: Attachment) {
        attachments.append(attachment)
    }

    func removeAttachment(_ attachment: Attachment) {
        attachments.removeAll { $0.id == attachment.id }
    }
}
