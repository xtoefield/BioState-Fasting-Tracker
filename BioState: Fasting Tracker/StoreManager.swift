//
//  StoreManager.swift
//  BioState
//

import Foundation
import StoreKit

// This class handles all communication with Apple's servers
@MainActor
class StoreManager: ObservableObject {
    
    // !!! IMPORTANT !!!
    // You MUST create this Product ID in App Store Connect later.
    // Go to App Store Connect -> Monetization -> In-App Purchases -> Create
    // Type: Non-Consumable
    // Product ID: com.biostate.pro.lifetime
    // Price: Tier 10 ($9.99)
    let productID = "com.biostate.pro.lifetime"
    
    @Published var products: [Product] = []
    @Published var purchasedProductIDs: Set<String> = []
    @Published var isLoading = false
    
    // This is the variable your app checks to see if features should be unlocked
    var isPro: Bool {
        return purchasedProductIDs.contains(productID)
    }
    
    init() {
        // When app launches, check if they already bought it
        Task { await updatePurchasedProducts() }
    }
    
    // 1. Fetch the Price and Info from Apple
    func loadProducts() async {
        do {
            let storeProducts = try await Product.products(for: [productID])
            self.products = storeProducts
        } catch {
            print("Failed to load products: \(error)")
        }
    }
    
    // 2. Buy the Product
    func purchase() async {
        guard let product = products.first else { return }
        
        isLoading = true
        do {
            let result = try await product.purchase()
            
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    // Purchase successful!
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
    
    // 3. Check what the user owns (Also handles "Restore Purchases")
    func updatePurchasedProducts() async {
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.revocationDate == nil {
                self.purchasedProductIDs.insert(transaction.productID)
            }
        }
    }
    
    // 4. Required "Restore" button logic
    func restorePurchases() async {
        try? await AppStore.sync()
        await updatePurchasedProducts()
    }
}//
//  StoreManager.swift
//  BioState
//
//  Created by xavier toefield on 1/26/26.
//

