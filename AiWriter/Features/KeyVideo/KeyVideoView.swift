//
//  KeyVideoView.swift
//  AiWriter — Features/KeyVideo
//

import SwiftUI

struct KeyVideoView: View {

    @StateObject private var viewModel: KeyVideoViewModel
    @Environment(\.scenePhase) private var scenePhase

    /// Playing started: small screens scroll the whole player into view.
    private let onPlay: () -> Void

    init(video: KeyVideo, onPlay: @escaping () -> Void = {}) {
        self.onPlay = onPlay
        _viewModel = StateObject(wrappedValue: KeyVideoViewModel(video: video))
    }

    var body: some View {
        TimelineView(.animation(paused: !viewModel.viewState.isPlaying)) { context in
            KeyVideoPlayerView(viewState: viewModel.viewState,
                               date: viewModel.viewState.isPlaying ? context.date : Date(),
                               onTogglePlay: viewModel.togglePlay,
                               onPrevious: viewModel.previous,
                               onNext: viewModel.next)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { viewModel.pause() }
        }
        .onDisappear(perform: viewModel.pause)
        .onChange(of: viewModel.viewState.isPlaying) { _, isPlaying in
            if isPlaying { onPlay() }
        }
    }
}

#Preview {
    KeyVideoView(video: .freeKey(needsBilling: false)).padding()
}
