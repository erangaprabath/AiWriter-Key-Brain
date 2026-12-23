//
//  KeyVideoViewComponents.swift
//  AiWriter — Features/KeyVideo
//
//  The player, and the drawn pages it shows. The pages follow Google AI Studio
//  on an iPhone (December 2026), with no logo, real account or key; Google's
//  button names stay in English because that's what people look for there.
//

import SwiftUI

// MARK: - Player

struct KeyVideoPlayerView: View {
    let viewState: KeyVideoViewState
    let date: Date
    let onTogglePlay: () -> Void
    let onPrevious: () -> Void
    let onNext: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let position = viewState.position(at: date)
        let chapter = viewState.chapters[position.index]
        VStack(spacing: 0) {
            // Reduce Motion: one still picture per step.
            KeyVideoPicture(chapter: chapter, time: reduceMotion ? chapter.duration : position.time)
                .overlay { if !viewState.hasStarted { KeyVideoStartOverlay(seconds: viewState.duration) } }
                .contentShape(Rectangle())
                .onTapGesture(perform: onTogglePlay)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Video guide", comment: "Accessibility label of the video that shows how to get a key"))
                .accessibilityValue(chapter.caption)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { onTogglePlay() }
                .accessibilityIdentifier("keyVideo.picture")

            VStack(alignment: .leading, spacing: 10) {
                KeyVideoProgress(viewState: viewState, position: position)
                HStack(alignment: .center, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(position.index + 1, format: .number).foregroundStyle(Theme.accent)
                        Text(chapter.caption)
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(3)
                            .minimumScaleFactor(0.8)
                    }
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .accessibilityHidden(true)

                    HStack(spacing: 0) {
                        control("backward.end.fill", String(localized: "Previous step", comment: "Video button"), "keyVideo.previous", onPrevious)
                        control(playSymbol, playLabel, "keyVideo.play", onTogglePlay)
                        control("forward.end.fill", String(localized: "Next step", comment: "Video button"), "keyVideo.next", onNext)
                            .disabled(position.index == viewState.chapters.count - 1)
                    }
                    // Player buttons keep the same order in every language.
                    .environment(\.layoutDirection, .leftToRight)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .padding(.leading, 16)
            .padding(.trailing, 6)
            .padding(.vertical, 12)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
    }

    private var playSymbol: String {
        viewState.isPlaying ? "pause.fill" : (viewState.isFinished ? "arrow.counterclockwise" : "play.fill")
    }

    private var playLabel: String {
        viewState.isPlaying ? String(localized: "Pause", comment: "Video button") : String(localized: "Play", comment: "Video button")
    }

    private func control(_ symbol: String, _ label: String, _ id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .tint(Theme.accent)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

private struct KeyVideoStartOverlay: View {
    let seconds: Double

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.indigoGlow, Theme.accent], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(spacing: 14) {
                Image(systemName: "play.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 64, height: 64)
                    .background(.white, in: Circle())
                Text("Watch how, \(Int(seconds.rounded())) seconds", comment: "On the start picture of a short video guide")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }
}

private struct KeyVideoProgress: View {
    let viewState: KeyVideoViewState
    let position: (index: Int, time: Double)

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(viewState.chapters.enumerated()), id: \.element.id) { index, chapter in
                let done = index < position.index ? 1 : (index == position.index ? position.time / chapter.duration : 0)
                Capsule().fill(Theme.cardStroke)
                    .overlay {
                        Capsule().fill(Theme.accent).scaleEffect(x: done, anchor: .leading)
                    }
                    .clipShape(Capsule())
                    .frame(height: 4)
            }
        }
        .padding(.trailing, 10)
        .accessibilityHidden(true)
    }
}

// MARK: - Clock helpers

/// 0 to 1 over `length` seconds from `start`, eased.
private func ease(_ time: Double, from start: Double, _ length: Double = 0.35) -> Double {
    let x = min(max((time - start) / length, 0), 1)
    return x * x * (3 - 2 * x)
}

private struct Tap {
    let time: Double
    let point: CGPoint
    init(_ time: Double, _ x: CGFloat, _ y: CGFloat) { self.time = time; point = CGPoint(x: x, y: y) }
}

private extension KeyVideoChapter {
    /// Where the finger taps, on the 320 × 280 page.
    var taps: [Tap] {
        switch self {
        case .signIn: return [Tap(3.3, 252, 204)]
        case .terms: return [Tap(1.6, 38, 168), Tap(3.4, 238, 214)]
        case .billing: return [Tap(1.8, 256, 226)]
        case .copy, .copyPaid: return [Tap(1.5, 166, 164), Tap(3.6, 24, 18)]
        case .paste: return [Tap(1.4, 76, 120)]
        case .openDialog: return [Tap(1.6, 252, 62)]
        case .nameKey: return [Tap(0.9, 120, 120)]
        case .openProjects: return [Tap(1.6, 160, 174)]
        case .createProject: return [Tap(1.8, 100, 233)]
        case .nameProject: return [Tap(3.4, 246, 184)]
        case .createInProject: return [Tap(1.5, 260, 220)]
        }
    }
}

// MARK: - Picture

/// One moment of the video, drawn at 320 × 280 and scaled to the width it gets.
struct KeyVideoPicture: View {
    let chapter: KeyVideoChapter
    let time: Double

    static let size = CGSize(width: 320, height: 280)

    var body: some View {
        Color.clear
            .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    KeyVideoPage(chapter: chapter, time: time)
                        .frame(width: Self.size.width, height: Self.size.height)
                        .scaleEffect(proxy.size.width / Self.size.width, anchor: .topLeading)
                }
            }
            .clipped()
            // A picture of a web page: same size and direction everywhere.
            .environment(\.layoutDirection, .leftToRight)
            .dynamicTypeSize(.large)
    }
}

/// Google AI Studio's plain look.
private enum Site {
    static let page = Color(hex: 0xFCFCFC)
    static let text = Color(hex: 0x1F1F1F)
    static let muted = Color(hex: 0x6B6B6B)
    static let line = Color(hex: 0xE3E3E3)
    static let border = Color(hex: 0xA8A8A8)
    static let fill = Color(hex: 0xF0F0F0)
    static let link = Color(hex: 0x0B6BCB)
}

private struct KeyVideoPage: View {
    let chapter: KeyVideoChapter
    let time: Double

    var body: some View {
        ZStack(alignment: .topLeading) {
            chapter == .paste ? Theme.softViolet : Site.page
            if chapter == .paste { appBar } else { browserBar }
            content
            KeyVideoFinger(taps: chapter.taps, time: time)
        }
    }

    private var isCopying: Bool { chapter == .copy || chapter == .copyPaid }

    // MARK: Bars

    /// The page opens inside KIVO; the check mark closes it.
    private var browserBar: some View {
        ZStack {
            Color.white
            Text(verbatim: "aistudio.google.com").font(.system(size: 12, weight: .medium)).foregroundStyle(Site.text)
            Image(systemName: "checkmark")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Site.text)
                .frame(width: 26, height: 26)
                .overlay(Circle().stroke(Site.line, lineWidth: 1))
                .scaleEffect(isCopying ? press(3.6) : 1)
                .position(x: 24, y: 18)
        }
        .frame(width: 320, height: 36)
        .overlay(alignment: .bottom) { Site.line.frame(height: 0.5) }
    }

    private var appBar: some View {
        HStack(spacing: 6) {
            BrandMark(size: 20)
            Text(verbatim: "KIVO").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.textPrimary)
        }
        .frame(width: 320, height: 36)
        .background(Color.white)
    }

    // MARK: Pages

    @ViewBuilder private var content: some View {
        switch chapter {
        case .signIn: signIn
        case .terms: terms
        case .billing:
            let shown = ease(time, from: 2.1)
            behind(shown) { keyList(showsKey: true) }
            billingDialog.modifier(Appear(shown))
        case .copy, .copyPaid: keyList(showsKey: true)
        case .paste: paste
        case .openDialog:
            let shown = ease(time, from: 1.8)
            behind(shown) { keyList(showsKey: false) }
            keyDialog(name: Self.defaultKeyName, project: nil).modifier(Appear(shown))
        case .nameKey:
            behind(1) { keyList(showsKey: false) }
            // Google fills in a name; it's replaced with the keyboard's.
            keyDialog(name: time < 1 ? Self.defaultKeyName : typed("KIVO", from: 1.1, speed: 7), project: nil,
                      isNaming: time > 0.9)
        case .openProjects:
            behind(1) { keyList(showsKey: false) }
            keyDialog(project: nil, isOpen: time > 1.7)
            projectMenu.modifier(Appear(ease(time, from: 1.8)))
        case .createProject:
            behind(1) { keyList(showsKey: false) }
            keyDialog(project: nil, isOpen: true)
            projectMenu
        case .nameProject:
            behind(1) { keyList(showsKey: false) }
            projectDialog
        case .createInProject:
            let shown = 1 - ease(time, from: 1.7)
            behind(shown) { keyList(showsKey: time > 1.8) }
            keyDialog(project: "KIVO", tap: 1.5).opacity(shown)
        }
    }

    /// The page goes out of focus behind a dialog.
    private func behind<Content: View>(_ amount: Double, @ViewBuilder content: () -> Content) -> some View {
        content().blur(radius: 5 * amount).opacity(1 - 0.5 * amount)
    }

    private var signIn: some View {
        card(y: 60, height: 180) {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 34)).foregroundStyle(Site.muted)
                .position(x: 144, y: 32)
            Text(verbatim: "Sign in").font(.system(size: 15, weight: .bold)).position(x: 144, y: 64)
            field(typed("you@example.com", from: 0.7, speed: 9), width: 256).position(x: 144, y: 98)
            button("Next", width: 72, tap: 3.3).position(x: 236, y: 144)
        }
    }

    private var terms: some View {
        card(y: 56, height: 190) {
            Text(verbatim: "Terms of Service").font(.system(size: 14, weight: .bold)).position(x: 78, y: 22)
            lines([250, 236, 252, 190]).offset(x: 16, y: 40)
            HStack(spacing: 8) {
                Image(systemName: time > 1.6 ? "checkmark.square.fill" : "square")
                    .font(.system(size: 17)).foregroundStyle(time > 1.6 ? Site.link : Site.muted)
                Text(verbatim: "I agree").font(.system(size: 12, weight: .medium))
            }
            .position(x: 50, y: 112)
            button("Continue", width: 92, tap: 3.4, isOn: time > 1.6).position(x: 222, y: 158)
        }
    }

    private func keyList(showsKey: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            Text(verbatim: "API Keys").font(.system(size: 18, weight: .semibold)).position(x: 52, y: 62)
            siteButton("Create API key", width: 104, tap: chapter == .openDialog ? 1.6 : nil)
                .position(x: 252, y: 62)
            select("All projects", width: 292).position(x: 160, y: 98)
            HStack(spacing: 8) {
                Text(verbatim: "Group by").font(.system(size: 10))
                Text(verbatim: "\u{2022} API Key").frame(width: 70, height: 24)
                    .background(Site.fill, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Site.border, lineWidth: 1))
                Text(verbatim: "Project").frame(width: 58, height: 24)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Site.line, lineWidth: 1))
            }
            .font(.system(size: 11, weight: .medium))
            .fixedSize()
            .position(x: 110, y: 128)
            if showsKey { keyCard } else { emptyList }
        }
        .foregroundStyle(Site.text)
        .frame(width: 320, height: 280, alignment: .topLeading)
    }

    private var keyCard: some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 4) {
                // Only dots: never the end of a real key.
                Text(verbatim: "••••••••").foregroundStyle(Site.link)
                Text(verbatim: "KIVO").foregroundStyle(Site.muted)
            }
            .font(.system(size: 10))
            .fixedSize()
            .position(x: 50, y: 20)
            ForEach(Array(["square.on.square", "dollarsign.circle", "chart.bar.fill", "cylinder.split.1x2", "ellipsis"].enumerated()),
                    id: \.offset) { index, symbol in
                Image(systemName: symbol)
                    .font(.system(size: 12))
                    .rotationEffect(.degrees(symbol == "ellipsis" ? 90 : 0))
                    .scaleEffect(isCopying && index == 0 ? 1.15 * press(1.5) : 1)
                    .foregroundStyle(isCopying ? (index == 0 ? Theme.accent : Site.muted.opacity(0.5)) : Site.text)
                    .position(x: 152 + CGFloat(index) * 29, y: 18)
            }
            Site.line.frame(width: 264, height: 1).offset(x: 14, y: 40)
            row("Project", "KIVO").position(x: 146, y: 56)
            if chapter != .copyPaid {
                row("Billing tier", "Set up billing", isHighlighted: chapter == .billing).position(x: 146, y: 80)
                Text(verbatim: "Free tier").font(.system(size: 9)).foregroundStyle(Site.muted).fixedSize().position(x: 258, y: 95)
            }
        }
        .frame(width: 292, height: 108, alignment: .topLeading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Site.line, lineWidth: 1))
        .offset(x: 14, y: 146)
    }

    private func row(_ name: String, _ link: String, isHighlighted: Bool = false) -> some View {
        HStack {
            Text(verbatim: name).foregroundStyle(Site.muted)
            Spacer()
            Text(verbatim: link).fontWeight(isHighlighted ? .bold : .regular).foregroundStyle(Site.link)
        }
        .font(.system(size: 11))
        .frame(width: 264)
    }

    private var emptyList: some View {
        VStack(spacing: 7) {
            Text(verbatim: "Can't find your API keys here?").font(.system(size: 11, weight: .semibold))
            lines([240, 210])
            siteButton("Import projects", width: 104).padding(.top, 4)
        }
        .frame(width: 320)
        .position(x: 160, y: 206)
    }

    /// The name Google suggests.
    private static let defaultKeyName = "Gemini API Key"

    /// `project` nil: this account has none yet.
    private func keyDialog(name: String = "KIVO", project: String?, isNaming: Bool = false,
                           isOpen: Bool = false, tap: Double? = nil) -> some View {
        dialog(title: "Create a new key", y: 44, height: 214) {
            label("Name your key", y: 52)
            field(name, width: 260, isActive: isNaming).position(x: 144, y: 76)
            label("Choose an imported project", y: 106)
            select(project ?? "No Cloud Projects Available", width: 260, isOpen: isOpen).position(x: 144, y: 130)
            Text(verbatim: "Cancel").font(.system(size: 11, weight: .medium)).position(x: 162, y: 176)
            siteButton("Create key", width: 80, tap: tap, isOn: project != nil).position(x: 234, y: 176)
        }
    }

    private var projectMenu: some View {
        VStack(spacing: 2) {
            menuRow("icloud.and.arrow.down", "Import project", isHighlighted: time <= 1 || chapter != .createProject)
            menuRow("plus", "Create project", isHighlighted: time > 1 && chapter == .createProject)
        }
        .padding(4)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Site.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
        .position(x: 160, y: 219)
    }

    private func menuRow(_ symbol: String, _ title: String, isHighlighted: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).frame(width: 16)
            Text(verbatim: title)
            Spacer()
        }
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(Site.text)
        .padding(.horizontal, 6)
        .frame(width: 250, height: 27)
        .background(isHighlighted ? Site.fill : .clear, in: RoundedRectangle(cornerRadius: 4))
    }

    private var projectDialog: some View {
        dialog(title: "Create a new project", y: 64, height: 156) {
            label("Name your project", y: 52)
            let name = typed("KIVO", from: 0.9, speed: 6)
            field(name.isEmpty ? "Gemini Project" : name, width: 260, isPlaceholder: name.isEmpty).position(x: 144, y: 76)
            Text(verbatim: "Cancel").font(.system(size: 11, weight: .medium)).position(x: 146, y: 120)
            siteButton("Create project", width: 98, tap: 3.4).position(x: 225, y: 120)
        }
    }

    /// Google's payment pages differ by country, so this is only a sketch.
    private var billingDialog: some View {
        dialog(title: "Set up billing", y: 84, height: 112) {
            HStack(spacing: 10) {
                Image(systemName: "creditcard.fill").font(.system(size: 20))
                RoundedRectangle(cornerRadius: 3).fill(Site.line).frame(width: 150, height: 7)
                Image(systemName: "checkmark.circle.fill").font(.system(size: 18)).foregroundStyle(Theme.success)
                    .opacity(ease(time, from: 3))
            }
            .frame(width: 260, height: 44)
            .background(Site.fill, in: RoundedRectangle(cornerRadius: 8))
            .position(x: 144, y: 72)
        }
    }

    private var paste: some View {
        card(y: 60, height: 180) {
            Text(verbatim: "Gemini API").font(.system(size: 14, weight: .bold)).position(x: 56, y: 24)
            Label { Text("Paste") } icon: { Image(systemName: "doc.on.clipboard") }
                .font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(width: 92, height: 32)
                .background(Theme.accent, in: Capsule())
                .scaleEffect(press(1.4))
                .position(x: 62, y: 60)
            field(time > 1.6 ? "••••••••••••••••••••" : "", width: 256).position(x: 144, y: 106)
            Label {
                Text("Your key works", comment: "Own Key guide, last screen title")
            } icon: { Image(systemName: "checkmark.circle.fill") }
                .font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.success)
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(width: 256, alignment: .leading)
                .modifier(Appear(ease(time, from: 2.6)))
                .position(x: 144, y: 150)
        }
    }

    // MARK: Pieces

    private func card<Content: View>(y: CGFloat, height: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        ZStack(alignment: .topLeading) { content() }
            .foregroundStyle(Theme.textPrimary)
            .frame(width: 288, height: height, alignment: .topLeading)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Site.line, lineWidth: 1))
            .offset(x: 16, y: y)
    }

    private func dialog<Content: View>(title: String, y: CGFloat, height: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        ZStack(alignment: .topLeading) {
            Text(verbatim: title).font(.system(size: 13, weight: .semibold)).frame(width: 260, alignment: .leading).position(x: 144, y: 24)
            Image(systemName: "xmark").font(.system(size: 11)).position(x: 264, y: 24)
            content()
        }
        .foregroundStyle(Site.text)
        .frame(width: 288, height: height, alignment: .topLeading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Site.line, lineWidth: 1.5))
        .shadow(color: .black.opacity(0.1), radius: 12, y: 6)
        .offset(x: 16, y: y)
    }

    private func label(_ text: String, y: CGFloat) -> some View {
        Text(verbatim: text).font(.system(size: 10)).frame(width: 260, alignment: .leading).position(x: 144, y: y)
    }

    private func select(_ text: String, width: CGFloat, isOpen: Bool = false) -> some View {
        HStack {
            Text(verbatim: text)
            Spacer()
            Image(systemName: isOpen ? "chevron.up" : "chevron.down").font(.system(size: 9, weight: .medium))
        }
        .font(.system(size: 12))
        .foregroundStyle(Site.text)
        .padding(.horizontal, 8)
        .frame(width: width, height: 27)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(isOpen ? Site.text.opacity(0.6) : Site.line, lineWidth: 1))
    }

    /// Google AI Studio's white button.
    private func siteButton(_ title: String, width: CGFloat, tap: Double? = nil, isOn: Bool = true) -> some View {
        Text(verbatim: title)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(isOn ? Site.text : Site.muted.opacity(0.7))
            .frame(width: width, height: 27)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Site.line, lineWidth: 1))
            .shadow(color: .black.opacity(isOn ? 0.06 : 0), radius: 1.5, y: 1)
            .scaleEffect(tap.map(press) ?? 1)
    }

    /// The dark button on the sign-in and terms sketches.
    private func button(_ title: String, width: CGFloat, tap: Double, isOn: Bool = true) -> some View {
        Text(verbatim: title)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: width, height: 32)
            .background(isOn ? Site.link : Site.muted.opacity(0.5), in: Capsule())
            .scaleEffect(press(tap))
    }

    private func field(_ text: String, width: CGFloat, isActive: Bool = true, isPlaceholder: Bool = false) -> some View {
        Text(verbatim: text.isEmpty ? " " : text)
            .font(.system(size: 12))
            .foregroundStyle(isPlaceholder ? Site.muted : Site.text)
            .padding(.horizontal, 8)
            .frame(width: width, height: chapter == .signIn || chapter == .paste ? 36 : 28, alignment: .leading)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isActive ? Site.border : Site.line, lineWidth: 1))
    }

    private func lines(_ widths: [CGFloat]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(widths.enumerated()), id: \.offset) { _, width in
                RoundedRectangle(cornerRadius: 3).fill(Site.line).frame(width: width, height: 6)
            }
        }
    }

    private func typed(_ text: String, from start: Double, speed: Double) -> String {
        String(text.prefix(Int(max(0, (time - start) * speed))))
    }

    /// Dips for a moment when it's tapped.
    private func press(_ tap: Double) -> Double {
        let x = (time - tap) / 0.25
        return x > 0 && x < 1 ? 1 - 0.08 * sin(x * .pi) : 1
    }
}

private struct Appear: ViewModifier {
    let amount: Double
    init(_ amount: Double) { self.amount = amount }
    func body(content: Content) -> some View {
        content.opacity(amount).scaleEffect(0.94 + 0.06 * amount)
    }
}

/// A dot that glides to each place and taps it.
private struct KeyVideoFinger: View {
    let taps: [Tap]
    let time: Double

    var body: some View {
        ZStack {
            ForEach(Array(taps.enumerated()), id: \.offset) { _, tap in
                let ring = min(max((time - tap.time) / 0.5, 0), 1)
                Circle().stroke(Theme.accent, lineWidth: 2)
                    .frame(width: 26 + 26 * ring, height: 26 + 26 * ring)
                    .opacity(ring > 0 && ring < 1 ? 1 - ring : 0)
                    .position(tap.point)
            }
            Circle().fill(Theme.ink.opacity(0.35))
                .overlay(Circle().stroke(.white, lineWidth: 2))
                .frame(width: 26, height: 26)
                .shadow(color: Theme.ink.opacity(0.3), radius: 4, y: 2)
                .opacity(ease(time, from: 0.2) * (1 - ease(time, from: (taps.last?.time ?? 0) + 0.6)))
                .position(point)
        }
        .frame(width: 320, height: 280)
    }

    private var point: CGPoint {
        var current = CGPoint(x: 160, y: 262)
        for tap in taps {
            let p = ease(time, from: tap.time - 0.9, 0.75)
            current = CGPoint(x: current.x + (tap.point.x - current.x) * p, y: current.y + (tap.point.y - current.y) * p)
        }
        return current
    }
}
