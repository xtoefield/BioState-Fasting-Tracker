//
//  HydrationManager.swift
//  BioState
//
//  v2.1: Added history sections (grouped by day), date filtering,
//        and average daily intake — mirrors FastingManager pattern.
//

import SwiftUI

struct HydrationEntry: Identifiable, Codable {
    var id = UUID()
    let amount: Double      // always stored in ml internally
    let timestamp: Date
}

// Helper struct for history list sections
struct HydrationDaySection: Identifiable {
    var id: String { dayLabel }
    let dayLabel: String        // e.g. "Wednesday, April 9"
    let date: Date              // start-of-day for sorting
    let entries: [HydrationEntry]
    var totalMl: Double { entries.reduce(0) { $0 + $1.amount } }
}

class HydrationManager: ObservableObject {

    // MARK: - Published State
    @Published var entries: [HydrationEntry] = []
    @Published var useOz: Bool = false
    @Published var dailyGoalMl: Double = 2500

    // MARK: - History / Stats Filtering
    @Published var statsStartDate: Date = Date().addingTimeInterval(-86400 * 30)
    @Published var statsEndDate: Date   = Date()
    @Published var useDateFilter: Bool  = false

    // MARK: - Computed: Today
    var todayEntries: [HydrationEntry] {
        let start = Calendar.current.startOfDay(for: Date())
        return entries.filter { $0.timestamp >= start }
    }

    var todayTotalMl: Double { todayEntries.reduce(0) { $0 + $1.amount } }
    var todayTotalDisplay: Double { useOz ? mlToOz(todayTotalMl) : todayTotalMl }
    var dailyGoalDisplay: Double  { useOz ? mlToOz(dailyGoalMl)  : dailyGoalMl  }
    var progressFraction: Double  { guard dailyGoalMl > 0 else { return 0 }; return min(todayTotalMl / dailyGoalMl, 1.0) }
    var unitLabel: String         { useOz ? "oz" : "ml" }

    /// Signed % vs daily goal for today. Positive = above, negative = below.
    var todayGoalDeltaPercent: Double {
        guard dailyGoalMl > 0 else { return 0 }
        return ((todayTotalMl - dailyGoalMl) / dailyGoalMl) * 100
    }

    /// Signed % vs daily goal for any ml total.
    func goalDeltaPercent(forTotalMl ml: Double) -> Double {
        guard dailyGoalMl > 0 else { return 0 }
        return ((ml - dailyGoalMl) / dailyGoalMl) * 100
    }

    /// Human-readable label e.g. "↑ 14% above goal", "↓ 23% below goal", "✓ Goal met"
    func goalDeltaLabel(percent: Double) -> String {
        if abs(percent) < 1 { return "✓ Goal met" }
        let absVal = Int(abs(percent).rounded())
        return percent > 0 ? "↑ \(absVal)% above goal" : "↓ \(absVal)% below goal"
    }

    // MARK: - Computed: History (filtered)
    var filteredEntries: [HydrationEntry] {
        guard useDateFilter else { return entries }
        let start = Calendar.current.startOfDay(for: statsStartDate)
        let end   = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: statsEndDate)!
        return entries.filter { $0.timestamp >= start && $0.timestamp <= end }
    }

    /// Entries grouped by calendar day, newest day first
    var historySections: [HydrationDaySection] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: filteredEntries) { entry -> Date in
            cal.startOfDay(for: entry.timestamp)
        }
        return grouped.map { dayStart, dayEntries in
            let label = dayStart.formatted(.dateTime.weekday(.wide).month(.wide).day().year())
            return HydrationDaySection(
                dayLabel: label,
                date: dayStart,
                entries: dayEntries.sorted { $0.timestamp > $1.timestamp }
            )
        }
        .sorted { $0.date > $1.date }
    }

    /// Average ml per day across filtered range
    var averageDailyMl: Double {
        let sections = historySections
        guard !sections.isEmpty else { return 0 }
        let total = sections.reduce(0.0) { $0 + $1.totalMl }
        return total / Double(sections.count)
    }

    var averageDailyDisplay: Double { useOz ? mlToOz(averageDailyMl) : averageDailyMl }

    // MARK: - Quick-add presets (in ml)
    var quickAddPresets: [(label: String, ml: Double)] {
        useOz ? [("8 oz", 240), ("12 oz", 355), ("16 oz", 475), ("24 oz", 710)]
              : [("150 ml", 150), ("250 ml", 250), ("500 ml", 500), ("750 ml", 750)]
    }

    // MARK: - Init
    init() {
        load()
        useOz       = UserDefaults.standard.bool(forKey: "hydration_useOz")
        dailyGoalMl = UserDefaults.standard.double(forKey: "hydration_goalMl")
        if dailyGoalMl == 0 { dailyGoalMl = 2500 }
        resetFilter()
    }

    // MARK: - Actions
    func addEntry(amountInDisplayUnit: Double) {
        let ml = useOz ? ozToMl(amountInDisplayUnit) : amountInDisplayUnit
        guard ml > 0 else { return }
        entries.insert(HydrationEntry(amount: ml, timestamp: Date()), at: 0)
        save()
    }

    func deleteEntry(_ entry: HydrationEntry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }

    func setGoal(_ valueInDisplayUnit: Double) {
        dailyGoalMl = useOz ? ozToMl(valueInDisplayUnit) : valueInDisplayUnit
        UserDefaults.standard.set(dailyGoalMl, forKey: "hydration_goalMl")
    }

    func toggleUnit() {
        useOz.toggle()
        UserDefaults.standard.set(useOz, forKey: "hydration_useOz")
    }

    // MARK: - Filter
    func resetFilter() {
        useDateFilter = false
        if let oldest = entries.last, let newest = entries.first {
            statsStartDate = Calendar.current.startOfDay(for: oldest.timestamp)
            statsEndDate   = newest.timestamp
        } else {
            statsStartDate = Date().addingTimeInterval(-86400 * 30)
            statsEndDate   = Date()
        }
    }

    // MARK: - Persistence
    private func save() {
        if let encoded = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(encoded, forKey: "hydrationEntries")
        }
    }

    private func load() {
        if let data    = UserDefaults.standard.data(forKey: "hydrationEntries"),
           let decoded = try? JSONDecoder().decode([HydrationEntry].self, from: data) {
            self.entries = decoded
        }
    }

    // MARK: - Unit Helpers
    func mlToOz(_ ml: Double) -> Double { (ml / 29.5735).rounded(toPlaces: 1) }
    func ozToMl(_ oz: Double) -> Double { oz * 29.5735 }

    func displayAmount(_ ml: Double) -> String {
        useOz ? String(format: "%.1f oz", mlToOz(ml))
              : String(format: "%.0f ml", ml)
    }
}

extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let divisor = pow(10.0, Double(places))
        return (self * divisor).rounded() / divisor
    }
}
