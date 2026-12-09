//
//  ToolPickerView.swift
//  KeyBrainMac — Features/ToolPicker
//

import SwiftUI

struct ToolPickerView: View {

    @ObservedObject var viewModel: ToolPickerViewModel

    var body: some View {
        ToolPickerToolsView(state: viewModel.viewState.tools,
                            onPick: viewModel.pick,
                            onHover: viewModel.highlight)
            .frame(width: 300)
            .background(ToolPickerBackground())
            .padding(10) // room for the shadow
    }
}
