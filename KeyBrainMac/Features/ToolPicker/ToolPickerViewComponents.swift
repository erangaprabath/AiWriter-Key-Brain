//
//  ToolPickerViewComponents.swift
//  KeyBrainMac — Features/ToolPicker
//

import SwiftUI

// MARK: - Background

struct ToolPickerBackground: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        shape
            .fill(.regularMaterial)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.08)))
            .shadow(color: .black.opacity(0.22), radius: 14, y: 6)
    }
}

// MARK: - Tools Section

struct ToolPickerToolsView: View {

    let state: ToolsState
    let onPick: (RefineMode) -> Void
    let onHover: (Int) -> Void

    var body: some View {
        switch state {
        case .loading:
            ToolPickerLoadingView()
        case .data(let list):
            ToolPickerDataView(list: list, onPick: onPick, onHover: onHover)
        case .failure(let error):
            ToolPickerFailureView(error: error)
        }
    }
}

// MARK: - Loading

private struct ToolPickerLoadingView: View {
    var body: some View {
        ProgressView().controlSize(.small).frame(maxWidth: .infinity, minHeight: 80)
    }
}

// MARK: - Data

private struct ToolPickerDataView: View {
    let list: ToolList
    let onPick: (RefineMode) -> Void
    let onHover: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ToolPickerHeader(shortcut: list.shortcut)
            Divider().padding(.horizontal, 10)
            VStack(spacing: 2) {
                ForEach(Array(list.tools.enumerated()), id: \.element) { index, mode in
                    ToolPickerRow(number: index + 1, mode: mode, isHighlighted: index == list.highlighted,
                                  action: { onPick(mode) })
                        .onHover { inside in if inside { onHover(index) } }
                }
            }
            .padding(6)
            Divider().padding(.horizontal, 10)
            ToolPickerFooter()
        }
    }
}

private struct ToolPickerHeader: View {
    let shortcut: String

    var body: some View {
        HStack(spacing: 8) {
            BrandMark(size: 20)
            Text(verbatim: "Key Brain")
                .font(.system(size: 13, weight: .heavy))
                .fontWidth(.expanded)
            Spacer()
            Text(shortcut)
                .font(.system(size: 11, weight: .medium).monospaced())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
    }
}

private struct ToolPickerRow: View {
    let number: Int
    let mode: RefineMode
    let isHighlighted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ToolIcon(mode: mode, size: 22, color: isHighlighted ? .white : nil)
                VStack(alignment: .leading, spacing: 1) {
                    Text(mode.title)
                        .font(.system(size: 13, weight: .semibold))
                    Text(MacRefineEngine.subtitle(for: mode))
                        .font(.system(size: 11))
                        .foregroundStyle(isHighlighted ? .white.opacity(0.8) : .secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Keycap(label: "\(number)", inverted: isHighlighted)
            }
            .foregroundStyle(isHighlighted ? .white : .primary)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(isHighlighted ? Theme.accent : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct ToolPickerFooter: View {
    var body: some View {
        HStack(spacing: 12) {
            hint("↑↓", "move")
            hint("↩", "run")
            hint("esc", "close")
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Keycap(label: key, inverted: false)
            Text(label).font(.system(size: 11)).foregroundStyle(.secondary)
        }
    }
}

/// A small key, for number and keyboard hints.
struct Keycap: View {
    let label: String
    var inverted: Bool = false

    var body: some View {
        Text(label)
            .font(.system(size: 10, weight: .semibold).monospacedDigit())
            .foregroundStyle(inverted ? Theme.accent : .secondary)
            .padding(.horizontal, 5)
            .frame(minWidth: 18, minHeight: 17)
            .background(inverted ? Color.white : Color.primary.opacity(0.07),
                        in: RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}

// MARK: - Failure

private struct ToolPickerFailureView: View {
    let error: Error

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle")
            Text(error.localizedDescription).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 80)
    }
}
