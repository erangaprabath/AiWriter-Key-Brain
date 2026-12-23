//
//  NewProjectGuideViewComponents.swift
//  AiWriter — Features/NewProjectGuide
//

import SwiftUI

struct NewProjectGuideHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            EmphasizedTitle(String(localized: "Create a new project", comment: "Title of the guide about making a project on Google AI Studio"), size: 28, style: .title)
                .accessibilityAddTraits(.isHeader)
            Text("Google keeps each key in a project, a bit like a folder. If Google already made one for you, you can use that.",
                 comment: "New project guide, under the title")
                .font(.body)
                .foregroundStyle(Theme.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Opens the guide from the key steps.
struct NewProjectGuideLink: View {
    @State private var showsGuide = false

    var body: some View {
        Button { showsGuide = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "folder.badge.plus")
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 34)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Google asks for a project?", comment: "Opens the guide about making a project on Google AI Studio")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("See how to create a new one", comment: "Under “Google asks for a project?”; a new project on Google AI Studio")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .background(Theme.softViolet, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("newProjectGuide.open")
        .sheet(isPresented: $showsGuide) { NewProjectGuideView() }
    }
}
