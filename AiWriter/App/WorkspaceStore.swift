//
//  WorkspaceStore.swift
//  AiWriter — App
//
//  The working document shared across the AI Writer, Editing and Humanization
//  tabs — the text you're editing plus any imported file attachments.
//  The text is kept on this iPhone (UserDefaults, the app's own, not the
//  keyboard's App Group) a moment after each change, so closing the app or
//  iOS ending it in the background never loses a draft.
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

    /// Starts with the Write tab's signature tool's example (a grammar mistake
    /// for Fix Grammar, Singlish for To English…), so one tap shows what it does.
    @Published var text: String

    /// The example put in the editor, while it's still untouched.
    private var sample: String
    private let defaults: UserDefaults
    private var saving: AnyCancellable?

    static let draftKey = "workspace.draft"
    /// Longer drafts are kept up to here (a pasted book shouldn't fill UserDefaults).
    private static let maxSaved = 100_000

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let example = SignatureTool.current().example
        sample = example
        // Their last draft, even an empty one (they cleared it on purpose);
        // the example only the first time.
        text = defaults.string(forKey: Self.draftKey) ?? example
        saving = $text
            .dropFirst()
            .debounce(for: .milliseconds(400), scheduler: RunLoop.main)
            .sink { [weak self] in self?.save($0) }
    }

    /// Saves now (also called when the app goes to the background). The
    /// untouched example isn't a draft, so it isn't saved.
    func save(_ value: String? = nil) {
        let value = value ?? text
        if value == sample {
            defaults.removeObject(forKey: Self.draftKey)
        } else {
            defaults.set(String(value.prefix(Self.maxSaved)), forKey: Self.draftKey)
        }
    }

    /// The signature tool changed (onboarding answers): swap in its example,
    /// unless they've written their own text.
    func refreshSample(_ example: String) {
        guard text == sample, example != sample else { return }
        text = example
        sample = example
    }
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
