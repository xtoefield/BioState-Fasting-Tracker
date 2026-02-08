//
//  FastingManager.swift
//  BioState
//

import SwiftUI
import UserNotifications
import ActivityKit

struct CompletedFast: Identifiable, Codable {
    var id = UUID()
    let startTime: Date
    let endTime: Date
    let duration: TimeInterval
    let type: String
    let feeling: String
    var notes: String?
}

// Helper struct for List Sections
struct FastingMonthSection: Identifiable {
    var id: String { monthName }
    let monthName: String
    let fasts: [CompletedFast]
}

class FastingManager: ObservableObject {
    @Published var isFasting: Bool = false
    @Published var startTime: Date?
    @Published var elapsedSeconds: TimeInterval = 0
    @Published var fastingType: String = "Water"
    
    @Published var history: [CompletedFast] = []
    
    // Stats Filtering
    @Published var statsStartDate: Date = Date().addingTimeInterval(-86400 * 30)
    @Published var statsEndDate: Date = Date()
    @Published var useDateFilter: Bool = false
    
    // MARK: - Pro Status (New)
    // We store this here so the logic knows whether to spawn widgets
    var isPro: Bool = false
    
    private var currentActivity: Activity<FastingAttributes>?
    private var timer: Timer?
    
    init() {
        requestNotificationPermission()
        
        if let savedHistory = UserDefaults.standard.data(forKey: "fastHistory"),
           let decoded = try? JSONDecoder().decode([CompletedFast].self, from: savedHistory) {
            self.history = decoded
        }
        
        self.isFasting = UserDefaults.standard.bool(forKey: "isFasting")
        
        if isFasting {
            if let savedDate = UserDefaults.standard.object(forKey: "startTime") as? Date {
                self.startTime = savedDate
                self.calculateElapsed()
                startTimer()
                // We check on launch, but we might not know isPro yet.
                // ContentView will sync isPro shortly after launch.
                checkAndRestartLiveActivity()
            }
        } else {
            self.elapsedSeconds = 0
            self.startTime = nil
        }
    }
    
    // MARK: - Computed Stats & History Logic
    
    var filteredHistory: [CompletedFast] {
        if !useDateFilter {
            return history
        } else {
            let start = Calendar.current.startOfDay(for: statsStartDate)
            let end = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: statsEndDate)!
            return history.filter { fast in
                fast.endTime >= start && fast.endTime <= end
            }
        }
    }
    
    var averageDuration: TimeInterval {
        let list = filteredHistory
        if list.isEmpty { return 0 }
        let total = list.reduce(0) { $0 + $1.duration }
        return total / Double(list.count)
    }
    
    var historySections: [FastingMonthSection] {
        let list = filteredHistory
        let grouped = Dictionary(grouping: list) { (fast) -> String in
            fast.endTime.formatted(.dateTime.month(.wide).year())
        }
        return grouped.map { key, value in
            FastingMonthSection(monthName: key, fasts: value)
        }.sorted { (section1, section2) -> Bool in
            guard let date1 = section1.fasts.first?.endTime,
                  let date2 = section2.fasts.first?.endTime else { return false }
            return date1 > date2
        }
    }
    
    // Smart Reset Logic
    func resetFilter() {
        useDateFilter = false
        if let oldestFast = history.last, let newestFast = history.first {
            statsStartDate = oldestFast.startTime
            statsEndDate = newestFast.endTime
        } else {
            statsStartDate = Date().addingTimeInterval(-86400 * 30)
            statsEndDate = Date()
        }
    }
    
    // MARK: - Actions
    
    func toggleFast(type: String) {
        if isFasting { stopFast() } else { startFast(type: type) }
    }
    
    private func startFast(type: String) {
        isFasting = true
        startTime = Date()
        fastingType = type
        saveState()
        startTimer()
        scheduleMilestoneNotifications()
        
        // FIX: Only start Live Activity if user is Pro
        if isPro {
            startLiveActivity()
        }
    }
    
    func updateStartTime(newDate: Date) {
        guard newDate < Date() else { return }
        startTime = newDate
        saveState()
        calculateElapsed()
        scheduleMilestoneNotifications()
        
        // FIX: Only restart if Pro
        if isPro {
            startLiveActivity()
        }
    }
    
    func saveFast(feeling: String, notes: String) {
        guard let start = startTime else { return }
        let end = Date()
        let duration = end.timeIntervalSince(start)
        
        let newFast = CompletedFast(
            startTime: start,
            endTime: end,
            duration: duration,
            type: fastingType,
            feeling: feeling,
            notes: notes.isEmpty ? nil : notes
        )
        
        history.insert(newFast, at: 0)
        
        if let encoded = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(encoded, forKey: "fastHistory")
        }
        stopFast()
    }
    
    func discardFast() { stopFast() }
    
    private func stopFast() {
        isFasting = false
        timer?.invalidate()
        elapsedSeconds = 0
        startTime = nil
        UserDefaults.standard.set(false, forKey: "isFasting")
        UserDefaults.standard.removeObject(forKey: "startTime")
        cancelNotifications()
        endLiveActivity()
    }
    
    private func saveState() {
        UserDefaults.standard.set(true, forKey: "isFasting")
        UserDefaults.standard.set(startTime, forKey: "startTime")
        UserDefaults.standard.set(fastingType, forKey: "fastingType")
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            self.calculateElapsed()
        }
    }
    
    private func calculateElapsed() {
        guard let start = startTime else { return }
        elapsedSeconds = Date().timeIntervalSince(start)
    }
    
    // MARK: - LIVE ACTIVITY
    
    // Called by ContentView when StoreManager loads or changes status
    func updateProStatus(_ status: Bool) {
        self.isPro = status
        
        // If user just bought Pro and is already fasting, start the widget!
        if isPro && isFasting && currentActivity == nil {
            startLiveActivity()
        }
    }

    private func startLiveActivity() {
        // Double Check: Safety Guard
        guard isPro else { return }
        
        endLiveActivity()
        guard let start = startTime else { return }
        
        let attributes = FastingAttributes()
        let state = FastingAttributes.ContentState(
            startTime: start,
            fastingType: fastingType,
            currentStage: "Active"
        )
        
        let content = ActivityContent(state: state, staleDate: nil)
        
        do {
            currentActivity = try Activity.request(attributes: attributes, content: content, pushType: nil)
        } catch {
            print("Error starting Live Activity: \(error.localizedDescription)")
        }
    }
    
    func updateLiveActivity() {
        // Guard Check: Don't update if not Pro
        guard isPro else { return }
        guard let start = startTime else { return }
        
        if currentActivity == nil {
            checkAndRestartLiveActivity()
        }
        
        // Double check after restart attempt
        if currentActivity == nil {
            if isPro { startLiveActivity() }
            return
        }
        
        let state = FastingAttributes.ContentState(
            startTime: start,
            fastingType: fastingType,
            currentStage: "Active"
        )
        let content = ActivityContent(state: state, staleDate: nil)
        
        Task {
            await currentActivity?.update(content)
        }
    }
    
    private func checkAndRestartLiveActivity() {
        guard isFasting else { return }
        // Note: On app launch, isPro might be false for a split second before StoreManager loads.
        // That is okay; updateProStatus() will catch it a moment later.
        
        if let activity = currentActivity, (activity.activityState == .dismissed || activity.activityState == .ended) {
            currentActivity = nil
        }
        
        if currentActivity == nil {
            if let existing = Activity<FastingAttributes>.activities.first {
                self.currentActivity = existing
            } else {
                // Only start a NEW one if Pro
                if isPro {
                    startLiveActivity()
                }
            }
        }
    }
    
    private func endLiveActivity() {
        Task {
            for activity in Activity<FastingAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            self.currentActivity = nil
        }
    }
    
    // MARK: - Notifications
    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    private func scheduleMilestoneNotifications() {
        guard let start = startTime else { return }
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        
        let milestones: [(Int, String)] = [
            (12, "You've entered the Catabolic State."),
            (16, "Ketosis Activated 🔥."),
            (18, "18 Hours! Great daily goal reached."),
            (24, "Autophagy Started 🧬."),
            (48, "48 Hours achieved.")
        ]
        
        for (hour, message) in milestones {
            let target = start.addingTimeInterval(TimeInterval(hour * 3600))
            if target.timeIntervalSinceNow > 0 {
                let content = UNMutableNotificationContent()
                content.title = "BioState Update"
                content.body = message
                content.sound = .default
                
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: target.timeIntervalSinceNow, repeats: false)
                center.add(UNNotificationRequest(identifier: "fast_\(hour)", content: content, trigger: trigger))
            }
        }
    }
    
    private func cancelNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
