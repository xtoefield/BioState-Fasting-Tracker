//
//  FastingAttributes.swift
//  BioState
//

import ActivityKit
import Foundation

struct FastingAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var startTime: Date
        var fastingType: String
        var currentStage: String // <--- We need this back!
    }
}
