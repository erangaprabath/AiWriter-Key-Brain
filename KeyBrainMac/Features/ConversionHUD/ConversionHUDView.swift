//
//  ConversionHUDView.swift
//  KeyBrainMac — Features/ConversionHUD
//
//  A dark brand capsule (Key Brain's ink and violet), the same in light and
//  dark mode, so it reads over any app.
//

import SwiftUI

struct ConversionHUDView: View {

    @ObservedObject var viewModel: ConversionHUDViewModel

    var body: some View {
        HStack(spacing: 10) {
            ConversionHUDToolView(state: viewModel.viewState.tool)
            ConversionHUDStatusView(state: viewModel.viewState.status,
                                    onUndo: viewModel.undo,
                                    onOpenSettings: viewModel.openSettings)
        }
        .padding(.leading, 10)
        .padding(.trailing, 12)
        .padding(.vertical, 9)
        .background(HUDBackground())
        .environment(\.colorScheme, .dark)
        .fixedSize()
        .padding(8) // room for the shadow
    }
}
