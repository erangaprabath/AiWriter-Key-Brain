//
//  ConversionHUDViewComponents.swift
//  KeyBrainMac — Features/ConversionHUD
//

import SwiftUI

// MARK: - Background

struct HUDBackground: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        shape
            .fill(LinearGradient(colors: [Color(hex: 0x231A4A), Theme.ink], startPoint: .top, endPoint: .bottom))
            .overlay(shape.strokeBorder(Color.white.opacity(0.1)))
            .shadow(color: .black.opacity(0.3), radius: 8, y: 3)
    }
}

// MARK: - Tool Section

struct ConversionHUDToolView: View {
    let state: HUDToolState

    var body: some View {
        switch state {
        case .loading:
            ConversionHUDToolLoadingView()
        case .data(let mode):
            ConversionHUDToolDataView(mode: mode)
        case .failure:
            ConversionHUDToolLoadingView()
        }
    }
}

private struct ConversionHUDToolLoadingView: View {
    var body: some View {
        BrandMark(size: 26)
    }
}

private struct ConversionHUDToolDataView: View {
    let mode: RefineMode

    var body: some View {
        ToolIcon(mode: mode, size: 18, color: Theme.accent)
            .frame(width: 26, height: 26)
            .background(Theme.accent.opacity(0.35), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

// MARK: - Status Section

struct ConversionHUDStatusView: View {
    let state: HUDStatusState
    let onUndo: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        switch state {
        case .loading:
            ConversionHUDLoadingView()
        case .data(let result):
            ConversionHUDDataView(result: result, onUndo: onUndo)
                .id(result.id)
        case .failure(let error):
            ConversionHUDFailureView(error: error, onOpenSettings: onOpenSettings)
        }
    }
}

// MARK: - Loading

private struct ConversionHUDLoadingView: View {
    var body: some View {
        HStack(spacing: 10) {
            Text("Working on it…")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
            ProgressView()
                .controlSize(.small)
                .tint(Theme.accentBright)
        }
    }
}

// MARK: - Data

private struct ConversionHUDDataView: View {
    let result: HUDResult
    let onUndo: () -> Void

    @State private var remaining: CGFloat = 1

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 15))
                .foregroundStyle(Color(hex: 0x4ADE80))
            Text(result.message)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
            if result.canUndo {
                Button(action: onUndo) {
                    HStack(spacing: 5) {
                        // How long Undo lasts.
                        Circle()
                            .trim(from: 0, to: remaining)
                            .stroke(Theme.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 10, height: 10)
                        Text("Undo")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                    }
                    .padding(.leading, 8)
                    .padding(.trailing, 10)
                    .padding(.vertical, 4)
                    .background(Color.white, in: Capsule())
                }
                .buttonStyle(.plain)
                .onAppear {
                    withAnimation(.linear(duration: result.undoSeconds)) { remaining = 0 }
                }
            }
        }
    }
}

// MARK: - Failure

private struct ConversionHUDFailureView: View {
    let error: Error
    let onOpenSettings: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14))
                .foregroundStyle(Color(hex: 0xFBBF24))
            Text(error.localizedDescription)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.92))
                .frame(maxWidth: 300, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            if ConversionError.needsSetup(error) {
                Button(action: onOpenSettings) {
                    Text("Fix in Settings")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.accent, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
