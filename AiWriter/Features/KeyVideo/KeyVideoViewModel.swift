//
//  KeyVideoViewModel.swift
//  AiWriter — Features/KeyVideo
//
//  Short silent videos that show how to get a Gemini key. They're drawn by the
//  app from a clock, not played from a file: sharp on every screen, in the
//  app's language, and no real account or key is ever shown.
//

import Foundation
import Combine

// MARK: - Models

enum KeyVideo {
    /// Getting the free key, from signing in to pasting it.
    /// A new Google account has no project yet, so it makes one on the way.
    case freeKey(needsBilling: Bool)
    /// Only the part on the API Keys page: naming the key and making a project.
    case newProject

    private static let keyAndProject: [KeyVideoChapter] =
        [.openDialog, .nameKey, .openProjects, .createProject, .nameProject, .createInProject]

    var chapters: [KeyVideoChapter] {
        switch self {
        case .freeKey(let needsBilling):
            return [.signIn, .terms] + Self.keyAndProject + (needsBilling ? [.billing, .copyPaid] : [.copy]) + [.paste]
        case .newProject:
            return Self.keyAndProject
        }
    }
}

enum KeyVideoChapter: String, Identifiable {
    /// `copyPaid`: the same step once billing is on.
    case signIn, terms, billing, copy, copyPaid, paste
    case openDialog, nameKey, openProjects, createProject, nameProject, createInProject

    var id: String { rawValue }

    var duration: Double {
        switch self {
        case .openDialog, .openProjects, .createProject, .createInProject: return 3.2
        case .nameKey: return 3.4
        default: return 4.6
        }
    }

    /// The line under the picture. The same words as the written steps.
    var caption: String {
        switch self {
        case .signIn: return String(localized: "Sign in with your Google account", comment: "Caption in the video about getting a Gemini key")
        case .terms: return String(localized: "Accept Google's terms", comment: "Getting a free Gemini key, step 2")
        case .openDialog:
            return String(localized: "Tap Create API key", comment: "Create API key is the button name on Google AI Studio; keep it in English if the site is in English")
        case .billing: return String(localized: "Turn on billing at Google", comment: "Own Key guide, shown in Europe and the UK")
        case .copy, .copyPaid: return String(localized: "Copy your key", comment: "Getting a free Gemini key, step 4")
        case .paste: return String(localized: "Paste it in KIVO", comment: "Getting a free Gemini key, step 5")
        case .nameKey: return String(localized: "Name your key", comment: "Video and guide about getting a Gemini key: typing a name for the key")
        case .openProjects: return String(localized: "Tap the project box", comment: "New project guide: the box on Google AI Studio that lists your projects")
        case .createProject: return String(localized: "Tap Create project", comment: "Create project is a button name on Google AI Studio; keep it in English")
        case .nameProject: return String(localized: "Give it a name", comment: "New project guide: naming the project")
        case .createInProject: return String(localized: "Create the key", comment: "New project guide: last step, makes the key inside the new project")
        }
    }
}

// MARK: - ViewState

struct KeyVideoViewState {
    let chapters: [KeyVideoChapter]
    /// Seconds played before `playingSince`.
    var elapsed: Double = 0
    /// Set while it plays.
    var playingSince: Date?
    /// The start picture shows until the first play.
    var hasStarted = false

    var duration: Double { chapters.reduce(0) { $0 + $1.duration } }
    var isPlaying: Bool { playingSince != nil }
    var isFinished: Bool { !isPlaying && elapsed >= duration }

    func time(at date: Date) -> Double {
        min(duration, elapsed + (playingSince.map { max(0, date.timeIntervalSince($0)) } ?? 0))
    }

    /// The chapter on screen and the seconds played in it.
    func position(at date: Date) -> (index: Int, time: Double) {
        var left = time(at: date)
        for (index, chapter) in chapters.enumerated() {
            if left < chapter.duration { return (index, left) }
            left -= chapter.duration
        }
        return (chapters.count - 1, chapters[chapters.count - 1].duration)
    }

    func start(of index: Int) -> Double { chapters.prefix(index).reduce(0) { $0 + $1.duration } }
}

// MARK: - ViewModel

@MainActor
final class KeyVideoViewModel: ObservableObject {

    @Published var viewState: KeyVideoViewState
    private var ending: Task<Void, Never>?

    init(video: KeyVideo) {
        viewState = KeyVideoViewState(chapters: video.chapters)
    }

    func togglePlay() { viewState.isPlaying ? pause() : play() }

    func play() {
        if viewState.isFinished { viewState.elapsed = 0 }
        viewState.hasStarted = true
        viewState.playingSince = Date()
        ending?.cancel()
        let left = viewState.duration - viewState.elapsed
        ending = Task { [weak self] in
            try? await Task.sleep(for: .seconds(left))
            guard !Task.isCancelled else { return }
            self?.pause()
        }
    }

    func pause() {
        ending?.cancel()
        guard viewState.isPlaying else { return }
        viewState.elapsed = viewState.time(at: Date())
        viewState.playingSince = nil
    }

    func next() { jump(to: viewState.position(at: Date()).index + 1) }

    /// Back to the start of this chapter, or the one before right after it began.
    func previous() {
        let now = viewState.position(at: Date())
        jump(to: now.time > 1 ? now.index : now.index - 1)
    }

    private func jump(to index: Int) {
        guard index < viewState.chapters.count else { return }
        let wasPlaying = viewState.isPlaying || viewState.isFinished
        pause()
        viewState.hasStarted = true
        viewState.elapsed = viewState.start(of: max(0, index))
        if wasPlaying { play() }
    }
}
