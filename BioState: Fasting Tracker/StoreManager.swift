//
//  StoreManager.swift
//  BioState
//
//  v2.1: Added redeemOfferCode() to present Apple's native offer code
//        redemption sheet. Wired to a "Redeem Offer Code" button in PaywallView.
//

import Foundation
import StoreKit

@MainActor
class StoreManager: ObservableObject {

    let productID = "com.biostate.pro.lifetime"

    @Published var products: [Product] = []
    @Published var purchasedProductIDs: Set<String> = []
    @Published var isLoading = false

    var isPro: Bool {
        return purchasedProductIDs.contains(productID)
    }

    init() {
        Task { await updatePurchasedProducts() }
    }

    // MARK: - Load Products
    func loadProducts() async {
        do {
            let storeProducts = try await Product.products(for: [productID])
            self.products = storeProducts
        } catch {
            print("Failed to load products: \(error)")
        }
    }

    // MARK: - Purchase
    func purchase() async {
        guard let product = products.first else { return }

        isLoading = true
        do {
            let result = try await product.purchase()

            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await updatePurchasedProducts()
                    await transaction.finish()
                case .unverified:
                    break
                }
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            print("Purchase failed: \(error)")
        }
        isLoading = false
    }

    // MARK: - Restore Purchases
    func restorePurchases() async {
        try? await AppStore.sync()
        await updatePurchasedProducts()
    }

    // MARK: - Offer Code Redemption
    /// Presents Apple's native offer code redemption sheet.
    /// After the user redeems, updatePurchasedProducts() picks up the new entitlement.
    func redeemOfferCode() {
        // AppStore.presentOfferCodeRedeemSheet() requires a UIWindowScene.
        // We grab the active foreground scene to present the sheet.
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
        else { return }

        Task {
            do {
                try await AppStore.presentOfferCodeRedeemSheet(in: scene)
                // After the sheet dismisses, refresh entitlements in case they redeemed.
                await updatePurchasedProducts()
            } catch {
                print("Offer code redemption error: \(error)")
            }
        }
    }

    // MARK: - Update Entitlements
    func updatePurchasedProducts() async {
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.revocationDate == nil {
                self.purchasedProductIDs.insert(transaction.productID)
            }
        }
    }
}
