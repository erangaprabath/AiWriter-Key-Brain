//
//  ProfileView.swift
//  AiWriter — Features/Profile
//

import SwiftUI

/// The profile section at the top of Settings.
struct ProfileView: View {

    @StateObject private var viewModel = ProfileViewModel()
    @ObservedObject private var subscriptions = SubscriptionManager.shared
    @Environment(\.scenePhase) private var scenePhase

    private var plan: String {
        if subscriptions.isPro { return "KIVO Pro" }
        return subscriptions.hasOwnKeyPlan
            ? String(localized: "Own Key plan")
            : String(localized: "Free plan", comment: "Profile: the user has no paid plan")
    }

    var body: some View {
        ProfileSectionView(state: viewModel.viewState.profile, plan: plan, onRename: viewModel.rename)
            .onAppear(perform: viewModel.load)
            // The keyboard may have added to the numbers meanwhile.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { viewModel.load() }
            }
    }
}

#Preview {
    ProfileView().padding()
}
