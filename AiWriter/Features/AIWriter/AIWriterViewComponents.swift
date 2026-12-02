//
//  AIWriterViewComponents.swift
//  AiWriter — Features/AIWriter
//

import SwiftUI

enum ResultAnchor {
    static let id = "result"
}

// MARK: - Top bar

struct DashboardTopBar: View {
    let greeting: HomeGreeting
    let isPro: Bool
    let onUpgrade: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 10) {
                BrandMark(size: 36)
                Text(verbatim: "Key Brain")
                    .font(.headline.weight(.heavy))
                    .fontWidth(.expanded)
                    .foregroundStyle(Theme.textPrimary)
                Spacer(minLength: 8)
                // Tester builds (Diawi) don't show plans at all.
                if !TestBuild.isActive {
                    ProBadge(isPro: isPro, onUpgrade: onUpgrade)
                }
            }

            HomeGreetingView(greeting: greeting)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }
}

/// "🌙 Good evening" small, then the name big (or the greeting big when
/// there's no name).
private struct HomeGreetingView: View {
    let greeting: HomeGreeting

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let name = greeting.name {
                label(greeting.text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Text(verbatim: name)
                    .font(.system(size: 34, weight: .heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            } else {
                label(greeting.text)
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func label(_ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: greeting.symbol)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Theme.accent)
            Text(text)
        }
    }
}

private struct ProBadge: View {
    let isPro: Bool
    let onUpgrade: () -> Void

    var body: some View {
        if isPro {
            Label("Pro", systemImage: "crown.fill")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Theme.proGradient, in: Capsule())
                .accessibilityLabel("Key Brain Pro is active")
        } else {
            Button(action: onUpgrade) {
                Label("Get Pro", systemImage: "crown.fill")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .background(Theme.proGradient, in: Capsule())
                    .shadow(color: Theme.accent.opacity(0.3), radius: 8, x: 0, y: 4)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressScaleStyle())
        }
    }
}

// MARK: - Keyboard setup banner (loading / data / failure)

struct DashboardSetupBannerView: View {
    let state: DashboardSetupState
    let onOpen: () -> Void

    var body: some View {
        switch state {
        case .loading:
            // Status is read synchronously on appear; nothing to show meanwhile.
            EmptyView()
        case .data(let status):
            DashboardSetupBannerDataView(status: status, onOpen: onOpen)
        case .failure(let error):
            DashboardSetupBannerFailureView(error: error, onOpen: onOpen)
        }
    }
}

private struct DashboardSetupBannerDataView: View {
    let status: KeyboardSetupStatus
    let onOpen: () -> Void

    var body: some View {
        if !status.isComplete {
            Button(action: onOpen) {
                HStack(spacing: 14) {
                    Image(systemName: status.isAdded ? "lock.open.fill" : "keyboard.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(status.isAdded ? "Allow Full Access" : "Add the Key Brain keyboard")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(status.isAdded
                             ? "Needed for AI tools inside other apps."
                             : "Use these tools in any app you type in.")
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(14)
                .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.accent.opacity(0.2), lineWidth: 1))
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityHint("Opens the setup guide")
        }
    }
}

private struct DashboardSetupBannerFailureView: View {
    let error: Error
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
    }
}

// MARK: - Signature: Singlish → English

struct SignatureActionCard: View {
    let isRunning: Bool
    let onConvert: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: "star.fill").font(.caption2)
                Text("SIGNATURE").font(.caption2.weight(.heavy)).kerning(1.2)
            }
            .foregroundStyle(Theme.onDarkSecondary)

            VStack(alignment: .leading, spacing: 6) {
                Text("Type the way you think")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                Text("Singlish, Hinglish, Arabizi or any mix. We detect it and give you natural English.")
                    .font(.footnote)
                    .foregroundStyle(Theme.onDarkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            BrandButton(title: String(localized: "Convert to English"), systemImage: "arrow.right",
                        kind: .light, isLoading: isRunning, action: onConvert)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                Theme.heroGradient
                Theme.heroGlow.opacity(0.7)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.ink.opacity(0.18), radius: 18, x: 0, y: 10)
    }
}

// MARK: - Quick actions grid

struct DashboardQuickActions: View {
    let modes: [RefineMode]
    let running: RefineMode?
    let onSelect: (RefineMode) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: String(localized: "Quick actions"),
                          caption: String(localized: "One tap", comment: "Caption: each quick action runs with a single tap"))
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(modes) { mode in
                    ActionTile(mode: mode, isRunning: running == mode) { onSelect(mode) }
                }
            }
        }
    }
}

// MARK: - Translate row

struct DashboardTranslateRow: View {
    let onSelect: (Language) -> Void
    let onMore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: String(localized: "Translate"))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Language.quick) { language in
                        LanguageChip(flag: language.flag, name: language.displayName) { onSelect(language) }
                    }
                    Button(action: onMore) {
                        Label("More", systemImage: "ellipsis")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .padding(.horizontal, 14)
                            .frame(height: 44)
                            .background(Theme.softViolet, in: Capsule())
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel("More languages")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 2)
            }
            .padding(.horizontal, -20)
        }
    }
}

// MARK: - Language picker

struct LanguagePickerSheet: View {
    let onSelect: (Language) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var languages: [Language] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return Language.all }
        return Language.all.filter {
            $0.displayName.localizedCaseInsensitiveContains(trimmed) || $0.name.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            List(languages) { language in
                Button {
                    onSelect(language)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        Text(language.flag).font(.title3).accessibilityHidden(true)
                        Text(language.displayName).foregroundStyle(Theme.textPrimary)
                        Spacer()
                    }
                    .frame(minHeight: 36)
                }
            }
            .overlay {
                if languages.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search languages")
            .navigationTitle("Translate to")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
