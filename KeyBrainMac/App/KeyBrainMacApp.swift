//
//  KeyBrainMacApp.swift
//  KeyBrainMac — App
//
//  Key Brain for Mac: a menu-bar app (no Dock icon, LSUIElement). Type in
//  any app, press ⌃Space, and the text becomes English right where it is.
//

import AppKit
import SwiftUI

@main
struct KeyBrainMacApp: App {

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var menuBar = MenuBarViewModel()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(viewModel: menuBar)
        } label: {
            MenuBarLabel(state: menuBar.viewState.status)
        }
        .menuBarExtraStyle(.menu)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        AppCoordinator.shared.start()
    }
}
