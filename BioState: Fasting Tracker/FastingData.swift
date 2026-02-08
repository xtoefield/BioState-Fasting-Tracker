//
//  FastingData.swift
//  BioState
//

import Foundation

struct FastingStage: Identifiable {
    let id = UUID()
    let name: String
    let range: String      // e.g., "0 - 4 Hours"
    let description: String
    let startHour: Int
    let icon: String       // SF Symbol name
    let isWaterOnly: Bool  // If true, this stage is harder/requires hydration
}

let fastingStagesData = [
    FastingStage(
        name: "Anabolic State",
        range: "0 - 4 Hours",
        description: "Your body is digesting your last meal. Insulin levels are high, and your body is storing energy.",
        startHour: 0,
        icon: "fork.knife",
        isWaterOnly: false
    ),
    FastingStage(
        name: "Catabolic State",
        range: "4 - 16 Hours",
        description: "Blood sugar falls. Your body stops storing fat and starts looking for stored energy. You might feel hungry here.",
        startHour: 4,
        icon: "arrow.down.heart",
        isWaterOnly: false
    ),
    FastingStage(
        name: "Ketosis",
        range: "16 - 24 Hours",
        description: "Fat burning accelerates. Your liver starts producing ketones for fuel. Mental clarity often improves.",
        startHour: 16,
        icon: "flame.fill",
        isWaterOnly: false
    ),
    FastingStage(
        name: "Autophagy",
        range: "24 - 72 Hours",
        description: "Cellular cleanup mode. Your body recycles old, damaged cells. This is the 'anti-aging' phase.",
        startHour: 24,
        icon: "sparkles",
        isWaterOnly: true
    ),
    FastingStage(
        name: "Deep Reset",
        range: "72+ Hours",
        description: "Immune cell regeneration begins. Consult a doctor before maintaining this state long-term.",
        startHour: 72,
        icon: "shield.fill",
        isWaterOnly: true
    )
]//
//  FastingData.swift
//  BioState: Fasting Tracker
//
//  Created by xavier toefield on 1/9/26.
//

