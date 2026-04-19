//
//  HydrationView.swift
//  BioState
//
//  v2.1: Pro-gated history button in header.
//        HydrationHistoryView mirrors fasting history UX —
//        stats card, date filter, sections by day, expandable rows.
//

import SwiftUI

// MARK: - Main Hydration View

struct HydrationView: View {
    @StateObject private var manager = HydrationManager()

    let fastingManager: FastingManager

    // Injected so we can gate the history button
    var isPro: Bool

    @State private var customAmount: String = ""
    @State private var showGoalEditor  = false
    @State private var showHistory     = false
    @State private var showPaywall     = false
    @State private var goalInput: String = ""
    @FocusState private var customFieldFocused: Bool

    // MARK: - Fast-window helpers
    private var fastHydrationEntries: [HydrationEntry] {
        guard let start = fastingManager.startTime else { return [] }
        return manager.entries.filter { $0.timestamp >= start }
    }

    private var fastHydrationTotalMl: Double {
        fastHydrationEntries.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {

                    // ── UNIT TOGGLE ──────────────────────────────
                    HStack {
                        Spacer()
                        Picker("Unit", selection: Binding(
                            get: { manager.useOz },
                            set: { _ in manager.toggleUnit() }
                        )) {
                            Text("ml").tag(false)
                            Text("oz").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 120)
                        .padding(.trailing)
                    }

                    // ── ACTIVE FAST CARD ─────────────────────────
                    if fastingManager.isFasting, let start = fastingManager.startTime {
                        ActiveFastHydrationCard(
                            manager: manager,
                            totalMl: fastHydrationTotalMl,
                            entryCount: fastHydrationEntries.count,
                            fastStart: start
                        )
                        .padding(.horizontal)
                    }

                    // ── DAILY PROGRESS RING ──────────────────────
                    ZStack {
                        Circle()
                            .stroke(Color.blue.opacity(0.15), lineWidth: 18)

                        Circle()
                            .trim(from: 0, to: manager.progressFraction)
                            .stroke(
                                manager.progressFraction >= 1.0 ? Color.green : Color.blue,
                                style: StrokeStyle(lineWidth: 18, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .animation(.easeOut(duration: 0.5), value: manager.progressFraction)

                        VStack(spacing: 4) {
                            Image(systemName: "drop.fill")
                                .foregroundColor(.blue).font(.title3)

                            let total = manager.todayTotalDisplay
                            Text(manager.useOz
                                 ? String(format: "%.1f", total)
                                 : String(format: "%.0f", total))
                                .font(.system(size: 32, weight: .bold, design: .rounded))

                            Text(manager.unitLabel)
                                .font(.caption).foregroundColor(.secondary)

                            Text("of \(String(format: "%.0f", manager.dailyGoalDisplay)) \(manager.unitLabel)")
                                .font(.caption2).foregroundColor(.secondary)
                        }
                    }
                    .frame(width: 200, height: 200)

                    // Delta pill — shows below ring for all states
                    let delta = manager.todayGoalDeltaPercent
                    let deltaLabel = manager.goalDeltaLabel(percent: delta)
                    HStack(spacing: 6) {
                        if manager.todayTotalMl > 0 {
                            Text(deltaLabel)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.blue)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(20)
                        }
                    }

                    // ── QUICK ADD ────────────────────────────────
                    VStack(alignment: .leading, spacing: 12) {
                        Text(NSLocalizedString("quick_add", comment: ""))
                            .font(.headline).padding(.horizontal)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(manager.quickAddPresets, id: \.label) { preset in
                                Button(action: {
                                    manager.addEntry(amountInDisplayUnit: manager.useOz
                                                     ? manager.mlToOz(preset.ml)
                                                     : preset.ml)
                                }) {
                                    HStack {
                                        Image(systemName: "drop.fill").foregroundColor(.blue)
                                        Text(preset.label).fontWeight(.semibold)
                                    }
                                    .frame(maxWidth: .infinity).padding()
                                    .background(Color(.systemGray6)).cornerRadius(12)
                                }
                                .foregroundColor(.primary)
                            }
                        }
                        .padding(.horizontal)

                        HStack(spacing: 10) {
                            TextField(NSLocalizedString("custom_amount", comment: ""), text: $customAmount)
                                .keyboardType(.decimalPad)
                                .focused($customFieldFocused)
                                .padding().background(Color(.systemGray6)).cornerRadius(12)

                            Button(action: {
                                if let val = Double(customAmount), val > 0 {
                                    manager.addEntry(amountInDisplayUnit: val)
                                    customAmount = ""
                                    customFieldFocused = false
                                }
                            }) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 36)).foregroundColor(.blue)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // ── GOAL EDITOR ROW ──────────────────────────
                    Button(action: {
                        goalInput = String(format: "%.0f", manager.dailyGoalDisplay)
                        showGoalEditor = true
                    }) {
                        HStack {
                            Image(systemName: "target")
                            Text(NSLocalizedString("edit_goal", comment: ""))
                            Spacer()
                            Text("\(String(format: "%.0f", manager.dailyGoalDisplay)) \(manager.unitLabel)")
                                .foregroundColor(.secondary)
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary).font(.caption)
                        }
                        .padding().background(Color(.systemGray6)).cornerRadius(12).foregroundColor(.primary)
                    }
                    .padding(.horizontal)

                    // ── TODAY'S LOG ──────────────────────────────
                    if !manager.todayEntries.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(NSLocalizedString("todays_log", comment: ""))
                                .font(.headline).padding(.horizontal)

                            ForEach(manager.todayEntries) { entry in
                                HStack {
                                    Image(systemName: "drop.fill")
                                        .foregroundColor(isPartOfCurrentFast(entry) ? .blue : .blue.opacity(0.4))
                                        .font(.caption)

                                    Text(manager.displayAmount(entry.amount))
                                        .font(.subheadline).fontWeight(.medium)

                                    if isPartOfCurrentFast(entry) {
                                        Text("during fast")
                                            .font(.caption2)
                                            .padding(.horizontal, 6).padding(.vertical, 2)
                                            .background(Color.blue.opacity(0.1))
                                            .foregroundColor(.blue).cornerRadius(6)
                                    }

                                    Spacer()

                                    Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                        .font(.caption).foregroundColor(.secondary)

                                    Button(action: { manager.deleteEntry(entry) }) {
                                        Image(systemName: "trash")
                                            .foregroundColor(.red.opacity(0.7)).font(.caption)
                                    }
                                }
                                .padding(.horizontal).padding(.vertical, 8)
                                .background(Color(.systemGray6)).cornerRadius(10).padding(.horizontal)
                            }
                        }
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "drop.slash").font(.largeTitle).foregroundColor(.secondary)
                            Text(NSLocalizedString("no_entries_today", comment: ""))
                                .font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 20)
                    }

                    Color.clear.frame(height: 30)
                }
                .padding(.top)
            }
            .navigationTitle(NSLocalizedString("tab_hydration", comment: ""))
            // ── HISTORY BUTTON (Pro-gated, mirrors fasting history icon) ──
            .navigationBarItems(trailing:
                Button(action: {
                    if isPro { showHistory = true }
                    else      { showPaywall = true }
                }) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.title2)
                        .foregroundColor(isPro ? .primary : .gray)
                }
            )
            .sheet(isPresented: $showHistory) {
                NavigationView {
                    HydrationHistoryView(manager: manager)
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .sheet(isPresented: $showGoalEditor) {
                GoalEditorSheet(manager: manager, goalInput: $goalInput, isPresented: $showGoalEditor)
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { customFieldFocused = false }
                }
            }
        }
    }

    private func isPartOfCurrentFast(_ entry: HydrationEntry) -> Bool {
        guard fastingManager.isFasting, let start = fastingManager.startTime else { return false }
        return entry.timestamp >= start
    }
}

// MARK: - Hydration History View

struct HydrationHistoryView: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) var dismiss
    @State private var expandedDays: Set<String> = []

    var body: some View {
        VStack(spacing: 0) {

            // ── STATS CARD ───────────────────────────────────
            VStack(spacing: 10) {
                Text("Daily Average")
                    .font(.caption).foregroundColor(.secondary).textCase(.uppercase)

                let avg = manager.averageDailyDisplay
                Text(manager.useOz
                     ? String(format: "%.1f oz", avg)
                     : String(format: "%.0f ml", avg))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.blue)

                if manager.useDateFilter {
                    Text("\(manager.statsStartDate.formatted(date: .abbreviated, time: .omitted)) – \(manager.statsEndDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption2).padding(4)
                        .background(Color.blue.opacity(0.1)).cornerRadius(4)
                } else {
                    Text(NSLocalizedString("all_time", comment: ""))
                        .font(.caption2).foregroundColor(.gray)
                }
            }
            .padding().frame(maxWidth: .infinity)
            .background(Color(.systemGray6))

            // ── DATE FILTER ──────────────────────────────────
            DisclosureGroup(NSLocalizedString("filter_dates", comment: "")) {
                VStack {
                    DatePicker(NSLocalizedString("start_label", comment: ""),
                               selection: $manager.statsStartDate,
                               displayedComponents: .date)
                        .onChange(of: manager.statsStartDate) { newDate in
                            if manager.statsEndDate < newDate { manager.statsEndDate = newDate }
                        }

                    DatePicker(NSLocalizedString("end_label", comment: ""),
                               selection: $manager.statsEndDate,
                               in: manager.statsStartDate...,
                               displayedComponents: .date)

                    HStack {
                        Button(NSLocalizedString("apply_filter", comment: "")) {
                            manager.useDateFilter = true
                        }
                        .buttonStyle(.borderedProminent)

                        Button(NSLocalizedString("reset", comment: "")) {
                            manager.resetFilter()
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.top, 5)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            // ── HISTORY LIST ─────────────────────────────────
            if manager.historySections.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "drop.slash")
                        .font(.system(size: 40)).foregroundColor(.secondary)
                    Text("No hydration history yet.")
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                List {
                    ForEach(manager.historySections) { section in
                        HydrationDaySectionRow(
                            section: section,
                            manager: manager,
                            isExpanded: expandedDays.contains(section.id),
                            onToggle: {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    if expandedDays.contains(section.id) {
                                        expandedDays.remove(section.id)
                                    } else {
                                        expandedDays.insert(section.id)
                                    }
                                }
                            }
                        )
                        // Remove default list row insets for cleaner look
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                }
                .listStyle(InsetGroupedListStyle())
            }
        }
        .navigationTitle("Hydration History")
        .navigationBarItems(trailing:
            Button(NSLocalizedString("done", comment: "")) { dismiss() }
        )
    }
}

// MARK: - Day Section Row (expandable)

struct HydrationDaySectionRow: View {
    let section: HydrationDaySection
    @ObservedObject var manager: HydrationManager
    let isExpanded: Bool
    let onToggle: () -> Void

    var body: some View {
        VStack(spacing: 0) {

            // ── SUMMARY ROW (always visible) ──────────────────
            Button(action: onToggle) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(section.dayLabel)
                            .font(.headline).foregroundColor(.primary)
                        Text("\(section.entries.count) \(section.entries.count == 1 ? "entry" : "entries")")
                            .font(.caption).foregroundColor(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 3) {
                        Text(manager.displayAmount(section.totalMl))
                            .font(.headline).fontWeight(.bold).foregroundColor(.blue)

                        // Above / below goal indicator
                        let pct = manager.goalDeltaPercent(forTotalMl: section.totalMl)
                        Text(manager.goalDeltaLabel(percent: pct))
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.secondary).font(.caption).padding(.leading, 6)
                }
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)

            // ── EXPANDED INDIVIDUAL ENTRIES ───────────────────
            if isExpanded {
                Divider().padding(.vertical, 4)

                ForEach(section.entries) { entry in
                    HStack {
                        Image(systemName: "drop.fill")
                            .foregroundColor(.blue.opacity(0.7)).font(.caption)

                        Text(manager.displayAmount(entry.amount))
                            .font(.subheadline)

                        Spacer()

                        Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                            .font(.caption).foregroundColor(.secondary)

                        Button(action: { manager.deleteEntry(entry) }) {
                            Image(systemName: "trash")
                                .foregroundColor(.red.opacity(0.6)).font(.caption)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 5)
                    .padding(.leading, 8)
                }
            }
        }
    }
}

// MARK: - Active Fast Hydration Card

struct ActiveFastHydrationCard: View {
    @ObservedObject var manager: HydrationManager
    let totalMl: Double
    let entryCount: Int
    let fastStart: Date

    var totalDisplay: String {
        manager.useOz
            ? String(format: "%.1f oz", manager.mlToOz(totalMl))
            : String(format: "%.0f ml", totalMl)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Current Fast", systemImage: "bolt.heart.fill")
                    .font(.subheadline).fontWeight(.bold).foregroundColor(.blue)
                Spacer()
                Text("since \(fastStart.formatted(date: .omitted, time: .shortened))")
                    .font(.caption2).foregroundColor(.secondary)
            }

            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(totalDisplay)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(totalMl > 0 ? .blue : .secondary)
                    Text("logged this fast").font(.caption).foregroundColor(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(entryCount)")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(entryCount > 0 ? .blue : .secondary)
                    Text(entryCount == 1 ? "drink" : "drinks")
                        .font(.caption).foregroundColor(.secondary)
                }
            }

            if totalMl == 0 {
                Text("Log your first drink during this fast 💧")
                    .font(.caption).foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.blue.opacity(0.07))
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.blue.opacity(0.2), lineWidth: 1))
    }
}

// MARK: - Goal Editor Sheet

struct GoalEditorSheet: View {
    @ObservedObject var manager: HydrationManager
    @Binding var goalInput: String
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 20) {
            Text(NSLocalizedString("set_daily_goal", comment: "")).font(.headline).padding(.top, 24)

            HStack {
                TextField("2500", text: $goalInput)
                    .keyboardType(.numberPad)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .frame(width: 140).padding()
                    .background(Color(.systemGray6)).cornerRadius(12)
                Text(manager.unitLabel).font(.title2).foregroundColor(.secondary)
            }

            Text(manager.useOz
                 ? NSLocalizedString("goal_hint_oz", comment: "")
                 : NSLocalizedString("goal_hint_ml", comment: ""))
                .font(.caption).foregroundColor(.secondary)

            Button(NSLocalizedString("save_goal", comment: "")) {
                if let val = Double(goalInput), val > 0 { manager.setGoal(val) }
                isPresented = false
            }
            .font(.headline).frame(maxWidth: .infinity).padding()
            .background(Color.blue).foregroundColor(.white).cornerRadius(12).padding(.horizontal)

            Button(NSLocalizedString("cancel", comment: "")) { isPresented = false }
                .foregroundColor(.red).padding(.bottom)
        }
        .presentationDetents([.medium])
    }
}
