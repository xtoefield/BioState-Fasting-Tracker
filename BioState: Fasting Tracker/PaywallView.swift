//
//  PaywallView.swift
//  BioState
//
//  v2.1: Added "Redeem Offer Code" button below Restore Purchases.
//        Calls StoreManager.redeemOfferCode() which presents Apple's
//        native offer code redemption sheet (AppStore.presentOfferCodeRedeemSheet).
//

import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject var storeManager: StoreManager
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)

            VStack(spacing: 30) {

                // 1. Icon
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 70))
                    .foregroundColor(.blue)
                    .padding(.top, 50)
                    .shadow(color: .blue.opacity(0.5), radius: 20, x: 0, y: 0)

                VStack(spacing: 10) {
                    Text(NSLocalizedString("unlock_pro", comment: ""))
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    Text(NSLocalizedString("one_time_purchase", comment: ""))
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }

                // 2. Features List
                VStack(alignment: .leading, spacing: 20) {
                    FeatureRow(icon: "iphone.gen3",      text: NSLocalizedString("lock_screen_widgets", comment: ""))
                    FeatureRow(icon: "island.circle.fill", text: NSLocalizedString("live_activities", comment: ""))
                    FeatureRow(icon: "chart.bar.fill",   text: NSLocalizedString("unlimited_history", comment: ""))
                    FeatureRow(icon: "drop.fill",        text: "Hydration History & Stats")
                    FeatureRow(icon: "heart.fill",       text: NSLocalizedString("support_indie", comment: ""))
                }
                .padding(.vertical, 20)

                Spacer()

                // 3. Buy Button
                if let product = storeManager.products.first {
                    Button(action: {
                        Task { await storeManager.purchase() }
                    }) {
                        VStack(spacing: 4) {
                            Text(NSLocalizedString("unlock_forever", comment: ""))
                                .font(.headline)
                                .fontWeight(.bold)
                            Text(product.displayPrice)
                                .font(.caption)
                                .opacity(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(16)
                        .shadow(radius: 5)
                    }
                    .padding(.horizontal, 30)
                } else {
                    VStack {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        Text(NSLocalizedString("loading_price", comment: ""))
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    .onAppear {
                        Task { await storeManager.loadProducts() }
                    }
                }

                // 4. Restore Purchases
                Button(NSLocalizedString("restore_purchases", comment: "")) {
                    Task { await storeManager.restorePurchases() }
                }
                .font(.caption)
                .foregroundColor(.gray)

                // 5. Redeem Offer Code (v2.1)
                Button(action: {
                    storeManager.redeemOfferCode()
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "tag.fill")
                            .font(.caption)
                        Text("Redeem Offer Code")
                            .font(.caption)
                    }
                    .foregroundColor(.blue)
                }
                .padding(.bottom, 24)
            }
            .padding()
        }
        // Auto-dismiss on purchase
        .onChange(of: storeManager.isPro) { oldValue, newValue in
            if newValue { dismiss() }
        }
    }
}

// MARK: - Feature Row
struct FeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .font(.title3)
                .frame(width: 30)
            Text(text)
                .foregroundColor(.white)
                .font(.body)
                .fontWeight(.medium)
        }
    }
}
