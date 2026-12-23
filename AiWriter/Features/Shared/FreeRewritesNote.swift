//
//  FreeRewritesNote.swift
//  AiWriter — Features/Shared
//
//  A one-line note under the editor on Write, Tools and Humanize: how many
//  free rewrites are left before the paywall, so it never arrives as a
//  surprise (complaints.md #1). Hidden for anyone with a plan, a trial or the
//  Own Key plan, and in test builds.
//

import SwiftUI

struct FreeRewritesNote: View {
    /// One centered line without a card (the Write tab).
    var isCompact = false
    @ObservedObject private var gate = FirstWinGate.shared
    @ObservedObject private var subscriptions = SubscriptionManager.shared

    var body: some View {
        if !subscriptions.hasAccess {
            HStack(spacing: 8) {
                Image(systemName: gate.freeRunsLeft > 0 ? "sparkles" : "lock.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)

                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .contentTransition(.numericText())
                    .fixedSize(horizontal: false, vertical: true)

                if !isCompact { Spacer(minLength: 4) }

                Button(String(localized: "See plans", comment: "Button next to the free rewrites count; opens the paywall")) {
                    gate.showPlans()
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
                .accessibilityIdentifier("freeRewrites.seePlans")
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity)
            .background(isCompact ? .clear : Theme.softViolet, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .animation(.easeOut(duration: 0.2), value: gate.freeRunsLeft)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("freeRewrites.note")
        }
    }

    private var message: String {
        switch gate.freeRunsLeft {
        case 0:
            return String(localized: "Your free rewrites are used up",
                          comment: "Note under the editor when the user has no free rewrites left")
        case 1:
            return String(localized: "1 free rewrite left",
                          comment: "Note under the editor when exactly one free rewrite is left")
        default:
            return String(localized: "\(gate.freeRunsLeft) free rewrites left",
                          comment: "Note under the editor; the number of free rewrites left before the paywall; needs plural forms")
        }
    }
}

#Preview {
    FreeRewritesNote().padding()
}
