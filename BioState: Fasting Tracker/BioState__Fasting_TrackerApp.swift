//
//  BioState__Fasting_TrackerApp.swift
//  BioState: Fasting Tracker
//

import SwiftUI

@main
struct BioState__Fasting_TrackerApp: App {
    // Initialize the StoreManager
    @StateObject var storeManager = StoreManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                // Make it available to all views
                .environmentObject(storeManager)
        }
    }
}
