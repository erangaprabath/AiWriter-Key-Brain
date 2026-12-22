//
//  RefundRequest.swift
//  AiWriter — Services
//
//  "Request a refund" (complaints.md #1: "refund refused", "charged after
//  cancelling"). Apple's own refund sheet for the latest Key Brain purchase;
//  with no purchase on this Apple Account (or if the sheet can't open),
//  Apple's reportaproblem.apple.com page instead.
//

import StoreKit
import SwiftUI

@MainActor
enum RefundRequest {

    static func start(openURL: OpenURLAction) async {
        guard let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let transaction = await latestPurchase() else {
            openURL(AppLinks.requestRefund)
            return
        }
        do {
            _ = try await transaction.beginRefundRequest(in: scene)
        } catch {
            openURL(AppLinks.requestRefund)
        }
    }

    /// The newest verified subscription or purchase this Apple Account has for Key Brain.
    private static func latestPurchase() async -> StoreKit.Transaction? {
        var latest: StoreKit.Transaction?
        for await result in StoreKit.Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if latest == nil || transaction.purchaseDate > latest!.purchaseDate { latest = transaction }
        }
        return latest
    }
}
