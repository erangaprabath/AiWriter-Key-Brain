//
//  HumanizationViewComponents.swift
//  AiWriter — Features/Humanization
//

import SwiftUI

// MARK: - What it changes

struct HumanizeBenefitsView: View {
    let benefits: [HumanizeBenefit]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: String(localized: "What changes", comment: "Section title: what Humanize changes in your text"))
            VStack(alignment: .leading, spacing: 12) {
                ForEach(benefits) { benefit in
                    HStack(spacing: 12) {
                        Image(systemName: benefit.icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 32, height: 32)
                            .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        Text(benefit.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.cardStroke, lineWidth: 1))
        }
    }
}

// MARK: - Pinned action bar

struct HumanizeActionBar: View {
    let isRunning: Bool
    let action: () -> Void

    var body: some View {
        BrandButton(title: String(localized: "Humanize text"), systemImage: "person.wave.2",
                    kind: .accent, isLoading: isRunning, action: action)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(
                LinearGradient(colors: [Theme.canvas.opacity(0), Theme.canvas],
                               startPoint: .top, endPoint: .center)
                    .ignoresSafeArea()
            )
    }
}
