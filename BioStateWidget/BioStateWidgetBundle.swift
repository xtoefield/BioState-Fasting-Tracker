//
//  BioStateWidgetBundle.swift
//  BioStateWidget
//

import WidgetKit
import SwiftUI
import ActivityKit

@main
struct BioStateWidgetBundle: WidgetBundle {
    var body: some Widget {
        BioStateLiveActivity()
    }
}

struct BioStateLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FastingAttributes.self) { context in
            // ============================================
            //  LOCK SCREEN UI
            // ============================================
            
            // 1. CREATE A SCHEDULE
            // Instead of updating every minute (which iOS might stop),
            // we calculate the EXACT time the stage changes.
            let now = Date()
            let start = context.state.startTime
            
            // The exact moments the name needs to change
            // FIXED: Added +1 second buffer to ensure integer math rounds up correctly
            let transitions = [
                start.addingTimeInterval(4 * 3600 + 1),   // Anabolic -> Catabolic
                start.addingTimeInterval(16 * 3600 + 1),  // Catabolic -> Ketosis
                start.addingTimeInterval(24 * 3600 + 1),  // Ketosis -> Autophagy
                start.addingTimeInterval(72 * 3600 + 1)   // Autophagy -> Deep Reset
            ]
            
            // Create a timeline that includes NOW plus the future transition times
            let schedule = [now] + transitions.filter { $0 > now }

            // 2. TIMELINE VIEW WITH EXPLICIT SCHEDULE
            TimelineView(.explicit(schedule)) { timelineContext in
                
                // Calculate stage based on the timeline's update date
                let stageName = getStageName(startTime: context.state.startTime, now: timelineContext.date)
                let isWater = context.state.fastingType == "Water"
                
                HStack {
                    VStack(alignment: .leading) {
                        HStack {
                            Image(systemName: isWater ? "drop.fill" : "flame.fill")
                                .foregroundColor(isWater ? .blue : .orange)
                            
                            // 3. STAGE NAME
                            // This will update automatically at the scheduled times
                            Text(stageName)
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                        }
                        
                        Text("\(context.state.fastingType) Fast")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // 4. TIMER
                    // Standard iOS timer (always accurate)
                    Text(timerInterval: context.state.startTime...Date().addingTimeInterval(86400 * 3), countsDown: false)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(isWater ? .blue : .orange)
                }
                .padding()
                .activityBackgroundTint(Color.black.opacity(0.8))
            }
            
        } dynamicIsland: { context in
            // ============================================
            //  DYNAMIC ISLAND UI
            // ============================================
            
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.fastingType, systemImage: context.state.fastingType == "Water" ? "drop.fill" : "flame.fill")
                        .font(.caption)
                        .foregroundColor(context.state.fastingType == "Water" ? .blue : .orange)
                }
                
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.state.startTime...Date().addingTimeInterval(86400 * 3), countsDown: false)
                        .monospacedDigit()
                        .font(.title2)
                        .foregroundColor(context.state.fastingType == "Water" ? .blue : .orange)
                }
                
                DynamicIslandExpandedRegion(.bottom) {
                    // Use the same Schedule logic for the Island
                    let start = context.state.startTime
                    // FIXED: Added +1 second buffer here too
                    let transitions = [
                        start.addingTimeInterval(4 * 3600 + 1),
                        start.addingTimeInterval(16 * 3600 + 1),
                        start.addingTimeInterval(24 * 3600 + 1),
                        start.addingTimeInterval(72 * 3600 + 1)
                    ]
                    let schedule = [Date()] + transitions.filter { $0 > Date() }
                    
                    TimelineView(.explicit(schedule)) { timelineContext in
                        let stageName = getStageName(startTime: context.state.startTime, now: timelineContext.date)
                        
                        Text("Current Phase: \(stageName)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                
            } compactLeading: {
                Image(systemName: context.state.fastingType == "Water" ? "drop.fill" : "flame.fill")
                    .foregroundColor(context.state.fastingType == "Water" ? .blue : .orange)
            } compactTrailing: {
                Text(timerInterval: context.state.startTime...Date().addingTimeInterval(86400 * 3), countsDown: false)
                    .monospacedDigit()
                    .frame(width: 40)
                    .font(.caption2)
                    .foregroundColor(context.state.fastingType == "Water" ? .blue : .orange)
            } minimal: {
                Image(systemName: "timer")
                    .foregroundColor(context.state.fastingType == "Water" ? .blue : .orange)
            }
        }
    }
    
    // ============================================
    //  LOGIC: INTERNAL CALCULATOR
    // ============================================
    func getStageName(startTime: Date, now: Date) -> String {
        let elapsedSeconds = now.timeIntervalSince(startTime)
        let hours = Int(elapsedSeconds / 3600)
        
        if hours < 4 {
            return "Anabolic State"
        } else if hours < 16 {
            return "Catabolic State"
        } else if hours < 24 {
            return "Ketosis"
        } else if hours < 72 {
            return "Autophagy"
        } else {
            return "Deep Reset"
        }
    }
}
