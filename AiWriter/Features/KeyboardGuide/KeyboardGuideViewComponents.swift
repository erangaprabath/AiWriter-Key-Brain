//
//  KeyboardGuideViewComponents.swift
//  AiWriter — Features/KeyboardGuide
//

import SwiftUI

// MARK: - Status Section (loading / data / failure)

struct KeyboardGuideStatusSectionView: View {
    let state: KeyboardSetupStatusState

    var body: some View {
        switch state {
        case .loading:
            KeyboardGuideStatusLoadingView()
        case .data(let status):
            KeyboardGuideStatusDataView(status: status)
        case .failure(let error):
            KeyboardGuideStatusFailureView(error: error)
        }
    }
}

private struct KeyboardGuideStatusLoadingView: View {
    var body: some View {
        BrandCard {
            HStack { ProgressView(); Text("Checking setup…").foregroundStyle(Theme.textSecondary) }
                .frame(maxWidth: .infinity, minHeight: 60)
        }
    }
}

private struct KeyboardGuideStatusDataView: View {
    let status: KeyboardSetupStatus

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionPill(text: status.isComplete
                                ? String(localized: "All set", comment: "Keyboard setup is complete")
                                : String(localized: "Your setup", comment: "Label over the keyboard setup checklist"),
                            icon: status.isComplete ? "checkmark.seal.fill" : "list.bullet")
                StatusRow(title: String(localized: "Keyboard added"), isOn: status.isAdded)
                StatusRow(title: String(localized: "Full Access allowed"), isOn: status.hasFullAccess,
                          hint: status.hasFullAccess ? nil : String(localized: "Confirmed once you open Key Brain in any app."))
                if status.isAdded && !status.hasFullAccess {
                    KeyboardGuideFullAccessCheck()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: status)
        }
    }
}

/// Opening the keyboard is the only way to confirm Full Access, so the
/// guide offers a box to open it right here.
private struct KeyboardGuideFullAccessCheck: View {
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Already turned it on? Tap the box below, hold 🌐 and choose Key Brain to confirm.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            TextField("Tap here, then switch to Key Brain", text: $text)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Theme.canvas, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.accent.opacity(0.5), lineWidth: 1.5))
        }
        .padding(.top, 4)
    }
}

private struct StatusRow: View {
    let title: String
    let isOn: Bool
    var hint: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isOn ? Theme.accent : Theme.textSecondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                if let hint {
                    Text(hint).font(.caption2).foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

private struct KeyboardGuideStatusFailureView: View {
    let error: Error

    var body: some View {
        BrandCard {
            Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                .font(.caption).foregroundStyle(.red)
                .frame(maxWidth: .infinity, minHeight: 60)
        }
    }
}

// MARK: - Steps

struct KeyboardGuideStepsView: View {
    let steps: [KeyboardGuideStep]

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 16) {
                SectionPill(text: String(localized: "Step by step"), icon: "list.number")
                ForEach(steps) { step in
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            Circle().fill(Theme.accent).frame(width: 28, height: 28)
                            Text(step.id, format: .number).font(.caption.weight(.bold)).foregroundStyle(.white)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Label(step.title, systemImage: step.symbol)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(step.detail)
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }
}

// MARK: - Open Settings button

struct OpenSettingsButton: View {
    let action: () -> Void

    var body: some View {
        BrandButton(title: String(localized: "Open Settings"), systemImage: "arrow.up.right", kind: .accent, action: action)
    }
}

// MARK: - Continue (first launch)

struct KeyboardGuideContinueButton: View {
    let action: () -> Void

    var body: some View {
        BrandButton(title: String(localized: "Continue to Key Brain"), systemImage: "arrow.right", kind: .secondary, action: action)
    }
}

// MARK: - Tips

struct KeyboardGuideTipsView: View {
    let tips: [KeyboardGuideStep]

    var body: some View {
        BrandCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionPill(text: String(localized: "Tips"), icon: "lightbulb")
                ForEach(tips) { tip in
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Theme.softViolet).frame(width: 34, height: 34)
                            Image(systemName: tip.symbol).foregroundStyle(Theme.accent)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tip.title).font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(tip.detail).font(.caption).foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }
}
