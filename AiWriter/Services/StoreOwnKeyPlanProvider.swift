//
//  StoreOwnKeyPlanProvider.swift
//  AiWriter — Services
//
//  The Own Key plan's real price, from the App Store via RevenueCat, for the
//  plan card on Settings ▸ Your own AI key.
//

import Foundation
import RevenueCat

enum OwnKeyPlanError: LocalizedError {
    case notOnSale

    var errorDescription: String? {
        String(localized: "The Own Key plan isn't available right now.")
    }
}

struct StoreOwnKeyPlanProvider: OwnKeyPlanProviding {

    func plan() async throws -> OwnKeyPlan {
        let manager = SubscriptionManager.shared
        guard RevenueCatConfig.isConfigured else {
            return try await PreviewOwnKeyPlanProvider().plan()
        }
        let packages = try await manager.offerings().current?.availablePackages ?? []
        guard let package = packages.first(where: {
            RevenueCatConfig.isOwnKey(packageID: $0.identifier, productID: $0.storeProduct.productIdentifier)
        }) else { throw OwnKeyPlanError.notOnSale }

        let product = package.storeProduct
        return OwnKeyPlan(price: product.localizedPriceString,
                          period: Self.period(product.subscriptionPeriod),
                          isIncluded: manager.isPro,
                          isCurrent: manager.hasOwnKeyPlan)
    }

    /// "per month", "every 3 months"… One whole phrase per unit so each
    /// language can word (and pluralize) it its own way.
    private static func period(_ period: SubscriptionPeriod?) -> String {
        guard let period else {
            return String(localized: "once", comment: "Billing period shown under the price of a one-time purchase")
        }
        let count = period.value
        switch period.unit {
        case .day:
            return count == 1
                ? String(localized: "per day", comment: "Billing period under the Own Key plan's price")
                : String(localized: "every \(count) days", comment: "Billing period under the Own Key plan's price; count is 2 or more")
        case .week:
            return count == 1
                ? String(localized: "per week", comment: "Billing period under the Own Key plan's price")
                : String(localized: "every \(count) weeks", comment: "Billing period under the Own Key plan's price; count is 2 or more")
        case .month:
            return count == 1
                ? String(localized: "per month", comment: "Billing period under the Own Key plan's price")
                : String(localized: "every \(count) months", comment: "Billing period under the Own Key plan's price; count is 2 or more")
        case .year:
            return count == 1
                ? String(localized: "per year", comment: "Billing period under the Own Key plan's price")
                : String(localized: "every \(count) years", comment: "Billing period under the Own Key plan's price; count is 2 or more")
        @unknown default:
            return count == 1
                ? String(localized: "per period", comment: "Billing period under the Own Key plan's price")
                : String(localized: "every \(count) periods", comment: "Billing period under the Own Key plan's price; count is 2 or more")
        }
    }
}
