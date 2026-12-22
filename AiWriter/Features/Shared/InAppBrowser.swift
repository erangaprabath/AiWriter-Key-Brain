//
//  InAppBrowser.swift
//  AiWriter — Features/Shared
//
//  Apple's in-app Safari view, so a page (like Google AI Studio's key page)
//  opens over Key Brain instead of switching to Safari. Its Done button closes
//  it and the user is right back where they were.
//
//  Presented with UIKit from the screen that asks for it, not as a SwiftUI
//  fullScreenCover: Safari dismisses itself on Done, and from inside a cover
//  that dismiss reached past the page and also closed the sheet under it
//  (onboarding's AI keys sheet).
//

import SwiftUI
import SafariServices

extension View {
    /// Shows `url` in the in-app Safari view while it isn't nil. `onDismiss`
    /// runs after the user taps Done.
    func inAppBrowser(url: Binding<URL?>, onDismiss: @escaping () -> Void = {}) -> some View {
        background(InAppBrowserPresenter(url: url, onDismiss: onDismiss).frame(width: 0, height: 0))
    }
}

private struct InAppBrowserPresenter: UIViewControllerRepresentable {
    @Binding var url: URL?
    let onDismiss: () -> Void

    func makeUIViewController(context: Context) -> UIViewController { UIViewController() }

    func updateUIViewController(_ host: UIViewController, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        if let url, coordinator.safari == nil {
            let safari = SFSafariViewController(url: url)
            safari.preferredControlTintColor = UIColor(Theme.accent)
            safari.dismissButtonStyle = .done
            safari.delegate = coordinator
            coordinator.safari = safari
            // Wait a turn so the host is in a window when it presents.
            DispatchQueue.main.async { host.present(safari, animated: true) }
        } else if url == nil, let safari = coordinator.safari {
            coordinator.safari = nil
            safari.dismiss(animated: true)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, SFSafariViewControllerDelegate {
        var parent: InAppBrowserPresenter
        var safari: SFSafariViewController?
        init(parent: InAppBrowserPresenter) { self.parent = parent }

        func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
            safari = nil
            parent.url = nil
            parent.onDismiss()
        }
    }
}
