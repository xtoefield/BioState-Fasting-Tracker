//
//  HydrationManager.swift
//  BioState
//

import SwiftUI

struct HydrationEntry: Identifiable, Codable {
    var id = UUID()
    let amount: Double      // always stored in ml internally
    let timestamp: Date
}

class HydrationManager: ObservableObject {

    // MARK: - Published State
    @Published var entries: [HydrationEntry] = []
    @Published var useOz: Bool = false
    @Published var dailyGoalMl: Double = 2500  // ~84 oz default

    // MARK: - Computed
    var todayEntries: [HydrationEntry] {
        let start = Calendar.current.startOfDay(for: Date())
        return entries.filter { $0.timestamp >= start }
    }

    var todayTotalMl: Double {
        todayEntries.reduce(0) { $0 + $1.amount }
    }

    var todayTotalDisplay: Double {
        useOz ? mlToOz(todayTotalMl) : todayTotalMl
    }

    var dailyGoalDisplay: Double {
        useOz ? mlToOz(dailyGoalMl) : dailyGoalMl
    }

    var progressFraction: Double {
        guard dailyGoalMl > 0 else { return 0 }
        return min(todayTotalMl / dailyGoalMl, 1.0)
    }

    var unitLabel: String { useOz ? "oz" : "ml" }

    // MARK: - Quick-add presets (in ml)
    var quickAddPresets: [(label: String, ml: Double)] {
        if useOz {
            return [
                ("8 oz",  240),
                ("12 oz", 355),
                ("16 oz", 475),
                ("24 oz", 710)
            ]
        } else {
            return [
                ("150 ml", 150),
                ("250 ml", 250),
                ("500 ml", 500),
                ("750 ml", 750)
            ]
        }
    }

    // MARK: - Init
    init() {
        load()
        useOz = UserDefaults.standard.bool(forKey: "hydration_useOz")
        dailyGoalMl = UserDefaults.standard.double(forKey: "hydration_goalMl")
        if dailyGoalMl == 0 { dailyGoalMl = 2500 }
    }

    // MARK: - Actions
    func addEntry(amountInDisplayUnit: Double) {
        let ml = useOz ? ozToMl(amountInDisplayUnit) : amountInDisplayUnit
        guard ml > 0 else { return }
        let entry = HydrationEntry(amount: ml, timestamp: Date())
        entries.insert(entry, at: 0)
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

    // MARK: - Persistence
    private func save() {
        if let encoded = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(encoded, forKey: "hydrationEntries")
        }
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: "hydrationEntries"),
           let decoded = try? JSONDecoder().decode([HydrationEntry].self, from: data) {
            self.entries = decoded
        }
    }

    // MARK: - Unit Helpers
    func mlToOz(_ ml: Double) -> Double { (ml / 29.5735).rounded(toPlaces: 1) }
    func ozToMl(_ oz: Double) -> Double { oz * 29.5735 }

    func displayAmount(_ ml: Double) -> String {
        let val = useOz ? mlToOz(ml) : ml
        return useOz ? String(format: "%.1f oz", val) : String(format: "%.0f ml", val)
    }
}

extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let divisor = pow(10.0, Double(places))
        return (self * divisor).rounded() / divisor
    }
}
