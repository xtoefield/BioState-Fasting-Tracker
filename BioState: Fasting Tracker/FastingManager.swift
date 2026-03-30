//
//  FastingManager.swift
//  BioState
//
//  v2: CompletedFast now snapshots hydrationMl at save time.
//      FastingManager accepts a HydrationManager reference for the snapshot query.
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
    // v2: total ml logged during this fast window (0 if none tracked)
    var hydrationMl: Double = 0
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

    // MARK: - Pro Status
    var isPro: Bool = false

    // MARK: - Hydration reference (injected from ContentView)
    weak var hydrationManager: HydrationManager?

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
                checkAndRestartLiveActivity()
            }
        } else {
            self.elapsedSeconds = 0
            self.startTime = nil
        }
    }

    // MARK: - Computed Stats & History

    var filteredHistory: [CompletedFast] {
        if !useDateFilter { return history }
        let start = Calendar.current.startOfDay(for: statsStartDate)
        let end   = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: statsEndDate)!
        return history.filter { $0.endTime >= start && $0.endTime <= end }
    }

    var averageDuration: TimeInterval {
        let list = filteredHistory
        if list.isEmpty { return 0 }
        return list.reduce(0) { $0 + $1.duration } / Double(list.count)
    }

    var historySections: [FastingMonthSection] {
        let grouped = Dictionary(grouping: filteredHistory) { fast in
            fast.endTime.formatted(.dateTime.month(.wide).year())
        }
        return grouped.map { key, value in
            FastingMonthSection(monthName: key, fasts: value)
        }.sorted {
            guard let d1 = $0.fasts.first?.endTime,
                  let d2 = $1.fasts.first?.endTime else { return false }
            return d1 > d2
        }
    }

    func resetFilter() {
        useDateFilter = false
        if let oldest = history.last, let newest = history.first {
            statsStartDate = oldest.startTime
            statsEndDate   = newest.endTime
        } else {
            statsStartDate = Date().addingTimeInterval(-86400 * 30)
            statsEndDate   = Date()
        }
    }

    // MARK: - Actions

    func toggleFast(type: String) {
        if isFasting { stopFast() } else { startFast(type: type) }
    }

    private func startFast(type: String) {
        isFasting    = true
        startTime    = Date()
        fastingType  = type
        saveState()
        startTimer()
        scheduleMilestoneNotifications()
        if isPro { startLiveActivity() }
    }

    func updateStartTime(newDate: Date) {
        guard newDate < Date() else { return }
        startTime = newDate
        saveState()
        calculateElapsed()
        scheduleMilestoneNotifications()
        if isPro { startLiveActivity() }
    }

    /// Called from the End Fast sheet. Snapshots hydration for this fast window.
    func saveFast(feeling: String, notes: String) {
        guard let start = startTime else { return }
        let end      = Date()
        let duration = end.timeIntervalSince(start)

        // Snapshot hydration logged during this fast's window
        let hydrationMl = hydrationManager?
            .entries
            .filter { $0.timestamp >= start && $0.timestamp <= end }
            .reduce(0) { $0 + $1.amount } ?? 0

        let newFast = CompletedFast(
            startTime:   start,
            endTime:     end,
            duration:    duration,
            type:        fastingType,
            feeling:     feeling,
            notes:       notes.isEmpty ? nil : notes,
            hydrationMl: hydrationMl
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
        startTime      = nil
        UserDefaults.standard.set(false, forKey: "isFasting")
        UserDefaults.standard.removeObject(forKey: "startTime")
        cancelNotifications()
        endLiveActivity()
    }

    private func saveState() {
        UserDefaults.standard.set(true,        forKey: "isFasting")
        UserDefaults.standard.set(startTime,   forKey: "startTime")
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

    // MARK: - Pro Status

    func updateProStatus(_ status: Bool) {
        self.isPro = status
        if isPro && isFasting && currentActivity == nil {
            startLiveActivity()
        }
    }

    // MARK: - Live Activity

    private func startLiveActivity() {
        guard isPro else { return }
        endLiveActivity()
        guard let start = startTime else { return }

        let attributes = FastingAttributes()
        let state = FastingAttributes.ContentState(
            startTime:    start,
            fastingType:  fastingType,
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
        guard isPro, let start = startTime else { return }
        if currentActivity == nil { checkAndRestartLiveActivity() }
        if currentActivity == nil { if isPro { startLiveActivity() }; return }

        let state = FastingAttributes.ContentState(
            startTime:    start,
            fastingType:  fastingType,
            currentStage: "Active"
        )
        let content = ActivityContent(state: state, staleDate: nil)
        Task { await currentActivity?.update(content) }
    }

    private func checkAndRestartLiveActivity() {
        guard isFasting else { return }
        if let activity = currentActivity,
           (activity.activityState == .dismissed || activity.activityState == .ended) {
            currentActivity = nil
        }
        if currentActivity == nil {
            if let existing = Activity<FastingAttributes>.activities.first {
                self.currentActivity = existing
            } else if isPro {
                startLiveActivity()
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
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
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
            guard target.timeIntervalSinceNow > 0 else { continue }
            let content      = UNMutableNotificationContent()
            content.title    = "BioState Update"
            content.body     = message
            content.sound    = .default
            let trigger      = UNTimeIntervalNotificationTrigger(
                timeInterval: target.timeIntervalSinceNow, repeats: false)
            center.add(UNNotificationRequest(
                identifier: "fast_\(hour)", content: content, trigger: trigger))
        }
    }

    private func cancelNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
