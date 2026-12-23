//
//  ProfileViewComponents.swift
//  AiWriter — Features/Profile
//

import SwiftUI

// MARK: - Profile (loading / data / failure)

struct ProfileSectionView: View {
    let state: ProfileState
    let plan: String
    let onRename: (String) -> Void

    var body: some View {
        switch state {
        case .loading:
            ProfileLoadingView()
        case .data(let profile):
            ProfileDataView(profile: profile, plan: plan, onRename: onRename)
        case .failure(let error):
            ProfileFailureView(error: error)
        }
    }
}

private struct ProfileLoadingView: View {
    var body: some View {
        ProgressView()
            .frame(maxWidth: .infinity, minHeight: 200)
            .glassCard()
    }
}

private struct ProfileFailureView: View {
    let error: Error

    var body: some View {
        Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)
            .frame(maxWidth: .infinity, minHeight: 80)
            .glassCard()
    }
}

private struct ProfileDataView: View {
    let profile: Profile
    let plan: String
    let onRename: (String) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 16) {
                ProfileNameRow(greeting: profile.greeting, name: profile.name, plan: plan, onRename: onRename)
                Divider().overlay(Theme.cardStroke)
                ProfileScoreRow(score: profile.stats.score, change: profile.stats.change)
                // One under the other at accessibility text sizes.
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 10))
                    : AnyLayout(HStackLayout(spacing: 10))
                layout {
                    ProfileStatTile(icon: "checkmark.circle.fill", tint: Theme.success,
                                    value: profile.stats.requests.formatted(.number.locale(AppLanguage.locale)),
                                    title: String(localized: "Successful requests", comment: "Profile: AI requests that gave a result"),
                                    note: String(localized: "App and keyboard", comment: "Profile: under the number of successful requests"))
                    ProfileStatTile(icon: "circle.hexagongrid.fill", tint: Theme.accent,
                                    value: profile.tokensThisMonth > 0
                                        ? profile.tokensThisMonth.formatted(.number.notation(.compactName).locale(AppLanguage.locale))
                                        : "–",
                                    title: String(localized: "Tokens this month", comment: "Profile: AI tokens used this month"),
                                    note: String(localized: "With your own AI key", comment: "Profile: tokens are only counted for the user's own Gemini or ChatGPT key"))
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .glassCard()

            Group {
                if let since = profile.stats.since {
                    Text("Counted on this iPhone since \(since.formatted(.dateTime.day().month().year().locale(AppLanguage.locale))). Only numbers are saved, never your text.",
                         comment: "Profile footnote; the argument is a date")
                } else {
                    Text("Counted on this iPhone. Only numbers are saved, never your text.", comment: "Profile footnote before anything was counted")
                }
            }
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - Name

private struct ProfileNameRow: View {
    let greeting: String
    let name: String?
    let plan: String
    let onRename: (String) -> Void

    @State private var isRenaming = false
    @State private var draft = ""

    var body: some View {
        Button {
            draft = name ?? ""
            isRenaming = true
        } label: {
            HStack(spacing: 14) {
                Group {
                    if let initial = name?.first {
                        Text(verbatim: String(initial).uppercased()).font(.title2.weight(.bold))
                    } else {
                        Image(systemName: "person.fill").font(.title3)
                    }
                }
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Theme.ink, in: Circle())
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: greeting)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Text(verbatim: name ?? String(localized: "Add your name", comment: "Profile: no name yet; tap to type it"))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(2)
                    Text(verbatim: plan)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.textSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "pencil")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityIdentifier("profile.name")
        .alert(Text("Your name", comment: "Title of the box for typing the user's name"), isPresented: $isRenaming) {
            TextField(String(localized: "Your name", comment: "Title of the box for typing the user's name"), text: $draft)
                .textContentType(.givenName)
            Button(String(localized: "Save", comment: "Button: keep the typed name")) { onRename(draft) }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - Score

private struct ProfileScoreRow: View {
    let score: Int?
    let change: Int?
    @Environment(\.dynamicTypeSize) private var typeSize

    private var level: String {
        switch score ?? 0 {
        case 95...: return String(localized: "Excellent", comment: "Writing score level: 95 to 100")
        case 85...: return String(localized: "Very good", comment: "Writing score level: 85 to 94")
        case 70...: return String(localized: "Good", comment: "Writing score level: 70 to 84")
        default: return String(localized: "Keep going", comment: "Writing score level: under 70")
        }
    }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 16))
        layout {
            ProfileScoreRing(score: score)
            VStack(alignment: .leading, spacing: 3) {
                Text("Writing score", comment: "Profile: 0 to 100, how many words were right before Fix Grammar")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                if let score {
                    Text(verbatim: level)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("\(score)% of your words were already right in your latest Fix Grammar texts.",
                         comment: "Profile: explains the writing score")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                    if let change, change != 0 {
                        Label {
                            Text("\(change.formatted(.number.sign(strategy: .always()).locale(AppLanguage.locale))) compared to your earlier texts",
                                 comment: "Profile: change of the writing score; the argument is a signed number such as +6")
                        } icon: {
                            Image(systemName: change > 0 ? "arrow.up.right" : "arrow.down.right")
                        }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(change > 0 ? Theme.success : Theme.textSecondary)
                        .padding(.top, 2)
                    }
                } else {
                    Text("Use Fix Grammar on 3 texts to get your score. It goes up as you make fewer mistakes.",
                         comment: "Profile: no writing score yet")
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("profile.score")
    }
}

private struct ProfileScoreRing: View {
    let score: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: CGFloat = 0

    private var target: CGFloat { CGFloat(score ?? 0) / 100 }

    var body: some View {
        ZStack {
            Circle().stroke(Theme.accent.opacity(0.14), lineWidth: 9)
            Circle()
                .trim(from: 0, to: shown)
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(verbatim: score.map { $0.formatted(.number.locale(AppLanguage.locale)) } ?? "–")
                .font(.title2.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .frame(width: 78, height: 78)
        .padding(5)
        .onAppear { fill() }
        .onChange(of: score) { fill() }
    }

    private func fill() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.9)) { shown = target }
    }
}

// MARK: - Number tile

private struct ProfileStatTile: View {
    let icon: String
    let tint: Color
    let value: String
    let title: String
    let note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(verbatim: value)
                .font(.title2.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
                .contentTransition(.numericText())
            Text(verbatim: title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text(verbatim: note)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .background(Glass.fill, in: RoundedRectangle(cornerRadius: Glass.tileRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
