//
//  DynamicIslandViewComponents.swift
//  KeyBrainMac — Features/ConversionHUD
//

import SwiftUI

// MARK: - Shell (notch metrics)

struct DynamicIslandShellView<Content: View>: View {
    let state: IslandState
    @ViewBuilder let content: (IslandMetrics) -> Content

    var body: some View {
        switch state {
        case .loading:
            Color.clear
        case .data(let metrics):
            content(metrics)
        case .failure:
            Color.clear
        }
    }
}

// MARK: - Layout

private enum IslandLayout: Equatable {
    case closed, compact, expanded
}

private enum IslandSize {
    /// Width of each wing beside the notch in the compact island.
    static let wing: CGFloat = 96
    /// The little outward curves where the island meets the top of the screen.
    static let ear: CGFloat = 9

    static func size(_ layout: IslandLayout, _ metrics: IslandMetrics) -> CGSize {
        switch layout {
        case .closed:
            return metrics.hasNotch
                ? CGSize(width: metrics.notchWidth, height: metrics.notchHeight)
                : CGSize(width: metrics.notchWidth, height: 0)
        case .compact:
            return CGSize(width: metrics.notchWidth + wing * 2, height: metrics.notchHeight)
        case .expanded:
            return CGSize(width: max(metrics.notchWidth + wing * 2, 420), height: metrics.notchHeight + 76)
        }
    }
}

// MARK: - Content

struct DynamicIslandContentView: View {
    let metrics: IslandMetrics
    let tool: HUDToolState
    let status: HUDStatusState
    let onUndo: () -> Void
    let onOpenSettings: () -> Void

    private var layout: IslandLayout {
        guard metrics.isOpen else { return .closed }
        if case .loading = status { return .compact }
        return .expanded
    }

    var body: some View {
        let size = IslandSize.size(layout, metrics)
        ZStack(alignment: .top) {
            IslandShape(ear: IslandSize.ear, bottomRadius: layout == .expanded ? 24 : 13)
                .fill(Color.black)
                .frame(width: size.width + IslandSize.ear * 2, height: size.height)
                .shadow(color: .black.opacity(layout == .expanded ? 0.35 : 0), radius: 12, y: 6)

            Group {
                switch layout {
                case .closed:
                    EmptyView()
                case .compact:
                    IslandCompactView(metrics: metrics, tool: tool)
                        .transition(.opacity.combined(with: .scale(scale: 0.85, anchor: .top)))
                case .expanded:
                    IslandExpandedView(metrics: metrics, tool: tool, status: status,
                                       onUndo: onUndo, onOpenSettings: onOpenSettings)
                        .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .top)))
                }
            }
            .frame(width: size.width, height: size.height, alignment: .top)
            .clipped()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: layout)
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: metrics)
    }
}

// MARK: - Compact (working)

private struct IslandCompactView: View {
    let metrics: IslandMetrics
    let tool: HUDToolState

    var body: some View {
        HStack(spacing: 0) {
            HStack(spacing: 6) {
                IslandToolIcon(tool: tool, size: 18)
                Text(toolTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            .frame(width: IslandSize.wing, alignment: .leading)
            .padding(.leading, 12)

            Spacer(minLength: metrics.notchWidth - 24)

            ActivityWave()
                .frame(width: 30, height: 14)
                .frame(width: IslandSize.wing - 12, alignment: .trailing)
                .padding(.trailing, 14)
        }
        .frame(height: metrics.notchHeight)
    }

    private var toolTitle: String {
        if case .data(let mode) = tool { return mode.title }
        return "Key Brain"
    }
}

/// Violet bars that move like a voice wave while the AI works.
private struct ActivityWave: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 3) {
                ForEach(0..<5, id: \.self) { index in
                    let phase = sin(time * 7 + Double(index) * 0.9)
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.accentBright, Theme.accent],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 3, height: 5 + 9 * CGFloat((phase + 1) / 2))
                }
            }
        }
    }
}

// MARK: - Expanded (done / error)

private struct IslandExpandedView: View {
    let metrics: IslandMetrics
    let tool: HUDToolState
    let status: HUDStatusState
    let onUndo: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // The top strip sits beside the notch.
            HStack {
                HStack(spacing: 5) {
                    BrandMark(size: 14)
                    Text(verbatim: "Key Brain")
                        .font(.system(size: 11, weight: .bold))
                        .fontWidth(.expanded)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                IslandStatusDot(status: status)
            }
            .padding(.horizontal, 20)
            .frame(height: metrics.notchHeight)

            switch status {
            case .loading:
                EmptyView()
            case .data(let result):
                IslandResultRow(tool: tool, result: result, onUndo: onUndo)
                    .id(result.id)
            case .failure(let error):
                IslandErrorRow(error: error, onOpenSettings: onOpenSettings)
            }
        }
    }
}

private struct IslandStatusDot: View {
    let status: HUDStatusState

    var body: some View {
        switch status {
        case .loading:
            EmptyView()
        case .data:
            label("Done", color: Color(hex: 0x4ADE80))
        case .failure:
            label("Stopped", color: Color(hex: 0xFBBF24))
        }
    }

    private func label(_ text: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text).font(.system(size: 11, weight: .semibold)).foregroundStyle(color)
        }
    }
}

private struct IslandResultRow: View {
    let tool: HUDToolState
    let result: HUDResult
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            IslandToolIcon(tool: tool, size: 22)
                .frame(width: 38, height: 38)
                .background(Theme.accent.opacity(0.3), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(result.message)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                if !result.preview.isEmpty {
                    Text(result.preview)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer(minLength: 8)
            if result.canUndo {
                IslandUndoButton(seconds: result.undoSeconds, action: onUndo)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 4)
    }
}

private struct IslandErrorRow: View {
    let error: Error
    let onOpenSettings: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 17))
                .foregroundStyle(Color(hex: 0xFBBF24))
                .frame(width: 38, height: 38)
                .background(Color(hex: 0xFBBF24).opacity(0.16), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            Text(error.localizedDescription)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            if ConversionError.needsSetup(error) {
                Button(action: onOpenSettings) {
                    Text("Fix")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Theme.accent, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 4)
    }
}

/// White "Undo" capsule with a violet ring that runs down while Undo lasts.
private struct IslandUndoButton: View {
    let seconds: Double
    let action: () -> Void

    @State private var remaining: CGFloat = 1

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .trim(from: 0, to: remaining)
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 12, height: 12)
                Text("Undo")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.ink)
            }
            .padding(.leading, 9)
            .padding(.trailing, 12)
            .padding(.vertical, 6)
            .background(Color.white, in: Capsule())
        }
        .buttonStyle(.plain)
        .onAppear { withAnimation(.linear(duration: seconds)) { remaining = 0 } }
    }
}

private struct IslandToolIcon: View {
    let tool: HUDToolState
    let size: CGFloat

    var body: some View {
        switch tool {
        case .data(let mode):
            ToolIcon(mode: mode, size: size)
        case .loading, .failure:
            BrandMark(size: size)
        }
    }
}

// MARK: - Shape

/// The island's outline: flush with the top of the screen, with small
/// outward curves ("ears") where it meets the edge, like the real notch,
/// and round bottom corners.
struct IslandShape: Shape {
    var ear: CGFloat
    var bottomRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(ear, bottomRadius) }
        set { ear = newValue.first; bottomRadius = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let e = min(ear, h / 2)
        let r = min(bottomRadius, (w - 2 * e) / 2, max(h - e, 0))
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 0))
        path.addQuadCurve(to: CGPoint(x: e, y: e), control: CGPoint(x: e, y: 0))
        path.addLine(to: CGPoint(x: e, y: h - r))
        path.addQuadCurve(to: CGPoint(x: e + r, y: h), control: CGPoint(x: e, y: h))
        path.addLine(to: CGPoint(x: w - e - r, y: h))
        path.addQuadCurve(to: CGPoint(x: w - e, y: h - r), control: CGPoint(x: w - e, y: h))
        path.addLine(to: CGPoint(x: w - e, y: e))
        path.addQuadCurve(to: CGPoint(x: w, y: 0), control: CGPoint(x: w - e, y: 0))
        path.closeSubpath()
        return path
    }
}
