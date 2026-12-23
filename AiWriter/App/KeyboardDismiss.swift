//
//  KeyboardDismiss.swift
//  AiWriter — App
//
//  Tap anywhere outside a field to dismiss the software keyboard.
//

import SwiftUI
import UIKit

extension UIApplication {
    func endEditing() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

/// A tappable canvas background that dismisses the keyboard. Place content on
/// top (with a transparent background) so taps on empty areas fall through.
struct KeyboardDismissBackground: View {
    var isAnimated = false

    var body: some View {
        GlassBackdrop(isAnimated: isAnimated)
            .contentShape(Rectangle())
            .onTapGesture { UIApplication.shared.endEditing() }
    }
}
