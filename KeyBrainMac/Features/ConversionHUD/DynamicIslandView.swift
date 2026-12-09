//
//  DynamicIslandView.swift
//  KeyBrainMac — Features/ConversionHUD
//
//  The Dynamic Island: a black shape that grows out of the notch.
//  Closed: the size of the notch (invisible against it).
//  Working: wings on both sides of the notch — the tool on the left, a
//  violet activity wave on the right.
//  Done / error: drops down below the notch with the result and Undo.
//

import SwiftUI

struct DynamicIslandView: View {

    @ObservedObject var viewModel: ConversionHUDViewModel

    var body: some View {
        DynamicIslandShellView(state: viewModel.viewState.island) { metrics in
            DynamicIslandContentView(metrics: metrics,
                                     tool: viewModel.viewState.tool,
                                     status: viewModel.viewState.status,
                                     onUndo: viewModel.undo,
                                     onOpenSettings: viewModel.openSettings)
        }
        .frame(width: IslandPanel.size.width, height: IslandPanel.size.height, alignment: .top)
        .environment(\.colorScheme, .dark)
    }
}
