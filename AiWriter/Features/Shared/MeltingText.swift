//
//  MeltingText.swift
//  AiWriter — Features/Shared
//
//  The app's signature animation: the old words blur away and the new ones
//  come in letter by letter, in the color of the tool that wrote them. On
//  iOS 17, which can't draw single letters, the whole text blurs over.
//

import SwiftUI

struct MeltingText: View {
    let from: String
    let to: String
    let tint: Color
    var onFinish: () -> Void = {}

    @State private var oldShown = 1.0
    @State private var newShown = 0.0
    @State private var hasSettled = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            Text(verbatim: from)
                .foregroundStyle(Theme.textPrimary)
                .modifier(Melt(shown: oldShown))
            Text(verbatim: to)
                .foregroundStyle(hasSettled ? Theme.textPrimary : tint)
                .modifier(Melt(shown: newShown))
        }
        .accessibilityHidden(true)
        .task {
            withAnimation(.easeIn(duration: 0.3)) { oldShown = 0 }
            try? await Task.sleep(for: .milliseconds(200))
            // Longer texts take a little longer, up to a point.
            let duration = min(0.7 + Double(to.count) * 0.006, 1.5)
            withAnimation(.easeOut(duration: duration)) { newShown = 1 }
            try? await Task.sleep(for: .seconds(duration))
            withAnimation(.easeInOut(duration: 0.35)) { hasSettled = true }
            try? await Task.sleep(for: .milliseconds(360))
            if !Task.isCancelled { onFinish() }
        }
    }
}

private struct Melt: ViewModifier {
    let shown: Double

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.textRenderer(MeltRenderer(shown: shown))
        } else {
            content.opacity(shown).blur(radius: (1 - shown) * 7)
        }
    }
}

/// Draws text letter by letter: blurred and a little low at first, then sharp.
@available(iOS 18.0, *)
private struct MeltRenderer: TextRenderer {
    /// 0 = nothing, 1 = all of it.
    var shown: Double

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    /// The share of the text that is changing at any moment.
    private static let window = 0.3

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        let count = layout.reduce(0) { $0 + $1.reduce(0) { $0 + $1.count } }
        var index = 0
        for line in layout {
            for run in line {
                for glyph in run {
                    let start = Double(index) / Double(max(count, 1)) * (1 - Self.window)
                    let progress = min(max((shown - start) / Self.window, 0), 1)
                    index += 1
                    if progress >= 1 {
                        context.draw(glyph)
                    } else if progress > 0 {
                        var copy = context
                        copy.opacity = progress
                        copy.addFilter(.blur(radius: (1 - progress) * 7))
                        copy.translateBy(x: 0, y: (1 - progress) * 7)
                        copy.draw(glyph)
                    }
                }
            }
        }
    }
}
