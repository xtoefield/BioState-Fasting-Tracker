//
//  HydrationView.swift
//  BioState
//
//  v2: Added "Current Fast" summary card at the top when a fast is active,
//      showing hydration logged since the fast started.
//

import SwiftUI

struct HydrationView: View {
    @StateObject private var manager = HydrationManager()

    // Read-only fast context — injected from ContentView
    let fastingManager: FastingManager

    @State private var customAmount: String = ""
    @State private var showGoalEditor = false
    @State private var goalInput: String = ""
    @FocusState private var customFieldFocused: Bool

    // MARK: - Entries logged since fast started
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
                                .foregroundColor(.blue)
                                .font(.title3)

                            let total = manager.todayTotalDisplay
                            Text(manager.useOz
                                 ? String(format: "%.1f", total)
                                 : String(format: "%.0f", total))
                                .font(.system(size: 32, weight: .bold, design: .rounded))

                            Text(manager.unitLabel)
                                .font(.caption)
                                .foregroundColor(.secondary)

                            Text("of \(String(format: "%.0f", manager.dailyGoalDisplay)) \(manager.unitLabel)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(width: 200, height: 200)

                    if manager.progressFraction >= 1.0 {
                        Label(NSLocalizedString("goal_reached", comment: ""), systemImage: "checkmark.seal.fill")
                            .font(.subheadline).fontWeight(.semibold)
                            .foregroundColor(.green)
                            .padding(.horizontal, 16).padding(.vertical, 8)
                            .background(Color.green.opacity(0.1)).cornerRadius(20)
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
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)
                                }
                                .foregroundColor(.primary)
                            }
                        }
                        .padding(.horizontal)

                        HStack(spacing: 10) {
                            TextField(NSLocalizedString("custom_amount", comment: ""), text: $customAmount)
                                .keyboardType(.decimalPad)
                                .focused($customFieldFocused)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)

                            Button(action: {
                                if let val = Double(customAmount), val > 0 {
                                    manager.addEntry(amountInDisplayUnit: val)
                                    customAmount = ""
                                    customFieldFocused = false
                                }
                            }) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 36))
                                    .foregroundColor(.blue)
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
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .foregroundColor(.primary)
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
                                        .foregroundColor(
                                            isPartOfCurrentFast(entry) ? .blue : .blue.opacity(0.4)
                                        )
                                        .font(.caption)

                                    Text(manager.displayAmount(entry.amount))
                                        .font(.subheadline).fontWeight(.medium)

                                    if isPartOfCurrentFast(entry) {
                                        Text("during fast")
                                            .font(.caption2)
                                            .padding(.horizontal, 6).padding(.vertical, 2)
                                            .background(Color.blue.opacity(0.1))
                                            .foregroundColor(.blue)
                                            .cornerRadius(6)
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
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                                .padding(.horizontal)
                            }
                        }
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "drop.slash")
                                .font(.largeTitle).foregroundColor(.secondary)
                            Text(NSLocalizedString("no_entries_today", comment: ""))
                                .font(.subheadline).foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 20)
                    }

                    Color.clear.frame(height: 30)
                }
                .padding(.top)
            }
            .navigationTitle(NSLocalizedString("tab_hydration", comment: ""))
            .sheet(isPresented: $showGoalEditor) {
                GoalEditorSheet(
                    manager: manager,
                    goalInput: $goalInput,
                    isPresented: $showGoalEditor
                )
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
                    .font(.subheadline).fontWeight(.bold)
                    .foregroundColor(.blue)
                Spacer()
                Text("since \(fastStart.formatted(date: .omitted, time: .shortened))")
                    .font(.caption2).foregroundColor(.secondary)
            }

            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(totalDisplay)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(totalMl > 0 ? .blue : .secondary)
                    Text("logged this fast")
                        .font(.caption).foregroundColor(.secondary)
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
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.blue.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Goal Editor Sheet

struct GoalEditorSheet: View {
    @ObservedObject var manager: HydrationManager
    @Binding var goalInput: String
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 20) {
            Text(NSLocalizedString("set_daily_goal", comment: ""))
                .font(.headline).padding(.top, 24)

            HStack {
                TextField("2500", text: $goalInput)
                    .keyboardType(.numberPad)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .frame(width: 140).padding()
                    .background(Color(.systemGray6)).cornerRadius(12)

                Text(manager.unitLabel)
                    .font(.title2).foregroundColor(.secondary)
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
            .background(Color.blue).foregroundColor(.white)
            .cornerRadius(12).padding(.horizontal)

            Button(NSLocalizedString("cancel", comment: "")) { isPresented = false }
                .foregroundColor(.red).padding(.bottom)
        }
        .presentationDetents([.medium])
    }
}
