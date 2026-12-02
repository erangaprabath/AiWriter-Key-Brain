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
                    .font(.system(size: 14, weight: .bold))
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
                Text("Key Brain uses an external AI service to rewrite, translate and polish your text.")
                    .font(.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct AIConsentPointsView: View {
    let points: [AIConsentPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(points) { point in
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: point.icon)
                        .font(.system(size: 16, weight: .semibold))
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
    let onAllow: () -> Void
    let onDecline: () -> Void

    var body: some View {
        VStack(spacing: 6) {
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
        .background(
            LinearGradient(colors: [Theme.canvas.opacity(0), Theme.canvas], startPoint: .top, endPoint: .center)
                .ignoresSafeArea()
        )
    }
}
