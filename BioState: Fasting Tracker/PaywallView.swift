//
//  PaywallView.swift
//  BioState
//

import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject var storeManager: StoreManager
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            // Background
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 30) {
                // 1. Icon
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 70))
                    .foregroundColor(.blue)
                    .padding(.top, 50)
                    .shadow(color: .blue.opacity(0.5), radius: 20, x: 0, y: 0)
                
                VStack(spacing: 10) {
                    Text("Unlock BioState Pro")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("One-time purchase. Lifetime access.")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                
                // 2. Features List
                VStack(alignment: .leading, spacing: 20) {
                    FeatureRow(icon: "iphone.gen3", text: "Lock Screen Widgets")
                    FeatureRow(icon: "island.circle.fill", text: "Live Activities")
                    FeatureRow(icon: "chart.bar.fill", text: "Unlimited History")
                    FeatureRow(icon: "heart.fill", text: "Support Indie Development")
                }
                .padding(.vertical, 20)
                
                Spacer()
                
                // 3. Buy Button
                if let product = storeManager.products.first {
                    Button(action: {
                        Task { await storeManager.purchase() }
                    }) {
                        VStack(spacing: 4) {
                            Text("Unlock Forever")
                                .font(.headline)
                                .fontWeight(.bold)
                            Text(product.displayPrice) // Automatically formats to local currency ($9.99)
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
                    // Loading State
                    VStack {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        Text("Loading price...")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    .onAppear {
                        Task { await storeManager.loadProducts() }
                    }
                }
                
                // 4. Restore Button (MANDATORY for Apple Review)
                Button("Restore Purchases") {
                    Task { await storeManager.restorePurchases() }
                }
                .font(.caption)
                .foregroundColor(.gray)
                .padding(.bottom, 20)
            }
            .padding()
        }
        // Auto-dismiss if they buy it (Updated for iOS 17+ to remove warnings)
        .onChange(of: storeManager.isPro) { oldValue, newValue in
            if newValue { dismiss() }
        }
    }
}

// Helper View for the features list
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
