//
//  AIConsentViewComponents.swift
//  AiWriter — Features/AIConsent
//

import SwiftUI

struct AIConsentBackgroundView: View {
    var body: some View {
        ZStack(alignment: .top) {
            Theme.canvas
            Theme.canvasGlow
        }
        .ignoresSafeArea()
    }
}

struct AIConsentHeaderView: View {
    var body: some View {
        VStack(spacing: 18) {
            ZStack(alignment: .bottomTrailing) {
                BrandMark(size: 72)
                Image(systemName: "lock.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Theme.accent, in: Circle())
                    .overlay(Circle().stroke(.white, lineWidth: 3))
                    .offset(x: 10, y: 8)
            }
            .accessibilityHidden(true)

            VStack(spacing: 8) {
                Text("Allow AI processing?")
                    .font(.title.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text("To rewrite, translate and reply, Key Brain AI sends your text to OpenAI's GPT models. With your own Gemini key, it goes to Google instead.",
                     comment: "AI consent screen subtitle. Key Brain AI is the app's built-in AI; GPT is OpenAI's models; Gemini is Google's")
                    .font(.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// Who handles the text, one card per AI service, so each can be read on
/// its own (App Review asks for the recipients to be named up front).
struct AIConsentServicesView: View {
    let services: [AIConsentService]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Who receives your text", comment: "AI consent screen: heading above the list of AI services")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            ForEach(services) { service in
                AIConsentServiceCard(service: service)
            }
        }
    }
}

struct AIConsentServiceCard: View {
    let service: AIConsentService

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                AIConsentServiceBadge(badge: service.badge)
                VStack(alignment: .leading, spacing: 2) {
                    // Service names: not translated.
                    Text(verbatim: service.name)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(service.summary)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 12) {
                ForEach(service.facts) { fact in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(fact.label)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.accent)
                        Text(fact.text)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }

            Link(destination: service.policyURL) {
                Label(service.policyTitle, systemImage: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: 32)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
        .shadow(color: Theme.shadowSoft, radius: 16, x: 0, y: 8)
    }
}

struct AIConsentServiceBadge: View {
    let badge: AIConsentService.Badge

    var body: some View {
        Group {
            switch badge {
            case .brand:
                BrandMark(size: 44)
            case let .logo(asset, colors, background):
                Image(asset)
                    .resizable()
                    .renderingMode(.template)
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(LinearGradient(colors: colors.map { Color(hex: $0) },
                                                     startPoint: .bottomLeading, endPoint: .topTrailing))
                    .frame(width: 44, height: 44)
                    .background(Color(hex: background), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .accessibilityHidden(true)
    }
}

struct AIConsentPointsView: View {
    let points: [AIConsentPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(points) { point in
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: point.icon)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 40, height: 40)
                        .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(point.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(point.detail)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
        .shadow(color: Theme.shadowSoft, radius: 16, x: 0, y: 8)
    }
}

struct AIConsentPolicyLink: View {
    var body: some View {
        Link(destination: AppLinks.privacyPolicy) {
            Label("Read the Privacy Policy", systemImage: "arrow.up.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
        }
    }
}

struct AIConsentActionsView: View {
    let primaryTitle: String
    let secondaryTitle: String
    let isSecondaryDestructive: Bool
    var asksAgreement = true
    let onAllow: () -> Void
    let onDecline: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            // What the button agrees to, right above it.
            if asksAgreement {
                Text("By tapping I agree, you allow Key Brain AI, Google Gemini and OpenAI ChatGPT to process your text as described above.",
                     comment: "AI consent screen, above the I agree button. 'I agree' is that button's title; the others are AI service names")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 4)
            }
            BrandButton(title: primaryTitle, systemImage: nil, kind: .accent, action: onAllow)
            Button(action: onDecline) {
                Text(secondaryTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isSecondaryDestructive ? Theme.danger : Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 8)
        // Solid behind the buttons and the note (so scrolled text never shows
        // through), fading in just above them.
        .background(alignment: .top) {
            VStack(spacing: 0) {
                LinearGradient(colors: [Theme.canvas.opacity(0), Theme.canvas], startPoint: .top, endPoint: .bottom)
                    .frame(height: 24)
                Theme.canvas
            }
            .padding(.top, -24)
            .ignoresSafeArea()
        }
    }
}
