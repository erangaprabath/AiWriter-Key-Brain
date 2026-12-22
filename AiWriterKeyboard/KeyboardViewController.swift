//
//  KeyboardViewController.swift
//  AiWriterKeyboard
//
//  Entry point for the custom keyboard. Hosts the SwiftUI KeyboardView inside
//  the input view and wires it to the text document proxy.
//

import UIKit
import SwiftUI

final class KeyboardViewController: UIInputViewController {

    private var viewModel: KeyboardViewModel?
    private var hostingController: UIHostingController<KeyboardView>?

    /// An input view that allows the iOS key click (UIDevice.playInputClick).
    override func loadView() {
        view = KeyClickInputView(frame: .zero, inputViewStyle: .keyboard)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // Crash, hang and memory reports from iOS (the keyboard's own, since
        // iOS ends keyboards that use too much memory).
        MetricsReporter.start()
        // The language picked in the app (shared through the App Group).
        AppLanguage.refresh()
        setUpKeyboard()
    }

    private func setUpKeyboard() {
        let editor = DocumentProxyEditor(proxy: textDocumentProxy, controller: self)
        let viewModel = KeyboardViewModel(editor: editor)
        self.viewModel = viewModel

        let rootView = KeyboardView(viewModel: viewModel, usesSystemBackdrop: true)
        let hosting = UIHostingController(rootView: rootView)
        // No safe-area insets inside the keyboard: they left strips where the
        // system keyboard's edge showed through.
        hosting.safeAreaRegions = []
        self.hostingController = hosting

        addChild(hosting)
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        hosting.view.backgroundColor = .clear
        view.addSubview(hosting.view)

        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hosting.didMove(toParent: self)

        // One fixed height for both styles, so opening the AI panel never makes
        // the keyboard jump (quick strip + four rows of keys).
        let heightConstraint = view.heightAnchor.constraint(equalToConstant: 264)
        heightConstraint.priority = .required - 1
        heightConstraint.isActive = true
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        AppSettingsStore.shared.keyboardHasFullAccess = hasFullAccess
        // The keyboard needs Full Access for network calls and the App Group.
        if hasFullAccess { RemoteConfigStore.shared.refreshIfStale() }
        AppLanguage.refresh()
        viewModel?.reloadSettings()
        viewModel?.refreshContext()
    }

    /// iOS is close to ending the keyboard for its memory use: note how much it
    /// was using, so a "keyboard keeps switching back" report can be traced.
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        DiagnosticsLog.recordMemoryWarning()
    }

    /// Keep the preview in sync as the user types with another keyboard / moves
    /// the cursor in the host field.
    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        viewModel?.scheduleContextRefresh()
    }

    /// Cursor moved (space-bar trackpad or a tap in the field): refresh suggestions.
    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        viewModel?.scheduleContextRefresh()
    }
}

/// Plays the system key click when the user has Keyboard Clicks on.
final class KeyClickInputView: UIInputView, UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}
