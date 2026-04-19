//
//  ContentView.swift
//  BioState
//
//  v2: TabView with Timer / Hydration / FAQ.
//      FastingManager wired to HydrationManager so hydration is
//      snapshotted on save. History rows show hydration for Pro users.
//

import SwiftUI

struct ContentView: View {
    @StateObject var manager        = FastingManager()
    @StateObject var hydrationMgr   = HydrationManager()
    @EnvironmentObject var storeManager: StoreManager
    @Environment(\.scenePhase) var scenePhase

    @State private var selectedMode = "Water"
    @State private var selectedTab  = 0

    // Popups
    @State private var showStopConfirmation = false
    @State private var showHistory          = false
    @State private var showEditTime         = false
    @State private var showPaywall          = false

    // End-fast sheet state
    @State private var selectedFeeling = "🔥 Great"
    @State private var notesInput      = ""
    @State private var tempStartDate   = Date()

    var body: some View {
        TabView(selection: $selectedTab) {

            // ── TAB 1: TIMER ─────────────────────────────────
            timerTab
                .tabItem {
                    Label(NSLocalizedString("tab_timer", comment: ""), systemImage: "timer")
                }
                .tag(0)

            // ── TAB 2: HYDRATION ──────────────────────────────
            // Pass fastingManager so the tab can show the active-fast card
            // and so saveFast() can snapshot hydration entries.
            HydrationView(fastingManager: manager, isPro: storeManager.isPro)
                .tabItem {
                    Label(NSLocalizedString("tab_hydration", comment: ""), systemImage: "drop.fill")
                }
                .tag(1)

            // ── TAB 3: FAQ ────────────────────────────────────
            FAQView()
                .tabItem {
                    Label(NSLocalizedString("tab_faq", comment: ""), systemImage: "questionmark.circle.fill")
                }
                .tag(2)
        }
        // Wire hydration manager into fasting manager on appear
        .onAppear {
            manager.hydrationManager = hydrationMgr
            manager.updateProStatus(storeManager.isPro)
        }
        .onChange(of: storeManager.isPro) { isPro in
            manager.updateProStatus(isPro)
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                manager.hydrationManager = hydrationMgr   // re-wire after background
                manager.updateProStatus(storeManager.isPro)
                manager.updateLiveActivity()
            }
        }
    }

    // MARK: - Timer Tab

    private var timerTab: some View {
        NavigationView {
            ZStack {
                Color(UIColor.systemBackground).edgesIgnoringSafeArea(.all)

                VStack(spacing: 20) {

                    // Header
                    HStack {
                        Button(action: { if !storeManager.isPro { showPaywall = true } }) {
                            Text(storeManager.isPro
                                 ? NSLocalizedString("pro_user", comment: "")
                                 : NSLocalizedString("get_pro", comment: ""))
                                .font(.caption2).fontWeight(.bold).padding(6)
                                .background(storeManager.isPro ? Color.green.opacity(0.1) : Color.blue)
                                .foregroundColor(storeManager.isPro ? .green : .white)
                                .cornerRadius(8)
                        }
                        .padding(.leading)

                        Spacer()

                        Button(action: {
                            if storeManager.isPro { showHistory = true }
                            else { showPaywall = true }
                        }) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.title2)
                                .foregroundColor(storeManager.isPro ? .primary : .gray)
                        }
                        .padding(.trailing)
                    }

                    // Mode picker / active label
                    if !manager.isFasting {
                        Picker(NSLocalizedString("tab_timer", comment: ""), selection: $selectedMode) {
                            Text(NSLocalizedString("water_fast", comment: "")).tag("Water")
                            Text(NSLocalizedString("dry_fast",   comment: "")).tag("Dry")
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.horizontal)
                    } else {
                        VStack(spacing: 5) {
                            Text(NSLocalizedString("biostate_active", comment: ""))
                                .font(.caption).fontWeight(.black).tracking(2).foregroundColor(.blue)
                            Text(String(format: NSLocalizedString("mode_label", comment: ""), manager.fastingType))
                                .font(.headline).foregroundColor(.secondary)
                        }
                    }

                    // Timer ring
                    ZStack {
                        Circle().stroke(Color.gray.opacity(0.1), lineWidth: 20)
                        Circle()
                            .trim(from: 0, to: CGFloat(min(manager.elapsedSeconds / 86400, 1.0)))
                            .stroke(
                                manager.fastingType == "Water" ? Color.blue : Color.orange,
                                style: StrokeStyle(lineWidth: 20, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .animation(.linear, value: manager.elapsedSeconds)

                        VStack {
                            let h = Int(manager.elapsedSeconds) / 3600
                            let m = (Int(manager.elapsedSeconds) % 3600) / 60
                            let s = Int(manager.elapsedSeconds) % 60
                            Text(String(format: "%02d:%02d:%02d", h, m, s))
                                .font(.system(size: 38, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Text(manager.isFasting
                                 ? NSLocalizedString("time_elapsed", comment: "")
                                 : NSLocalizedString("ready", comment: ""))
                                .font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .frame(width: 260, height: 260).padding()

                    // Edit start time button
                    if manager.isFasting {
                        Button(action: {
                            if let start = manager.startTime { tempStartDate = start; showEditTime = true }
                        }) {
                            HStack {
                                Text(String(format: NSLocalizedString("started_label", comment: ""),
                                            manager.startTime?.formatted(date: .omitted, time: .shortened) ?? ""))
                                Image(systemName: "pencil")
                            }
                            .font(.subheadline).foregroundColor(.blue)
                            .padding(.vertical, 8).padding(.horizontal, 16)
                            .background(Color.blue.opacity(0.1)).cornerRadius(20)
                        }
                    }

                    // Main action button
                    Button(action: {
                        if manager.isFasting { notesInput = ""; showStopConfirmation = true }
                        else { manager.toggleFast(type: selectedMode) }
                    }) {
                        Text(manager.isFasting
                             ? NSLocalizedString("end_fast", comment: "")
                             : NSLocalizedString("begin_fast", comment: ""))
                            .font(.title3).fontWeight(.bold)
                            .frame(maxWidth: .infinity).padding()
                            .background(manager.isFasting ? Color.red.opacity(0.9) : Color.blue)
                            .foregroundColor(.white).cornerRadius(15).shadow(radius: 5)
                    }
                    .padding(.horizontal, 30)

                    // Metabolic timeline
                    ScrollView {
                        VStack(alignment: .leading, spacing: 15) {
                            HStack {
                                Text(NSLocalizedString("metabolic_timeline", comment: ""))
                                    .font(.headline)
                                Spacer()
                            }
                            .padding(.horizontal).padding(.top)

                            ForEach(fastingStagesData) { stage in
                                FastingStageRow(
                                    stage: stage,
                                    elapsedSeconds: manager.elapsedSeconds,
                                    isFasting: manager.isFasting
                                )
                            }
                            Color.clear.frame(height: 50)
                        }
                    }
                }
            }
            .navigationBarHidden(true)

            // MARK: Sheets

            .sheet(isPresented: $showPaywall) { PaywallView() }

            .sheet(isPresented: $showHistory) {
                NavigationView { HistoryView(manager: manager) }
            }

            .sheet(isPresented: $showEditTime) {
                VStack(spacing: 20) {
                    Text(NSLocalizedString("edit_start_time", comment: "")).font(.headline).padding(.top)
                    DatePicker(
                        NSLocalizedString("start_time_label", comment: ""),
                        selection: $tempStartDate, in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(WheelDatePickerStyle()).labelsHidden().padding()

                    Button(NSLocalizedString("update_time", comment: "")) {
                        manager.updateStartTime(newDate: tempStartDate); showEditTime = false
                    }
                    .font(.headline).frame(maxWidth: .infinity).padding()
                    .background(Color.blue).foregroundColor(.white).cornerRadius(12).padding(.horizontal)

                    Button(NSLocalizedString("cancel", comment: "")) { showEditTime = false }
                        .foregroundColor(.red)
                }
                .presentationDetents([.medium])
            }

            .sheet(isPresented: $showStopConfirmation) {
                VStack(spacing: 20) {
                    Text(NSLocalizedString("fast_complete", comment: "")).font(.title).fontWeight(.bold)
                    Text(NSLocalizedString("how_do_you_feel", comment: "")).font(.headline).foregroundColor(.secondary)

                    HStack(spacing: 15) {
                        FeelingButton(emoji: "🔥", label: "Great", selected: $selectedFeeling)
                        FeelingButton(emoji: "😐", label: "Okay",  selected: $selectedFeeling)
                        FeelingButton(emoji: "😫", label: "Hard",  selected: $selectedFeeling)
                    }

                    TextField(NSLocalizedString("add_notes", comment: ""), text: $notesInput)
                        .padding().background(Color(.systemGray6)).cornerRadius(10).padding(.horizontal)

                    Button(action: {
                        manager.saveFast(feeling: selectedFeeling, notes: notesInput)
                        showStopConfirmation = false
                    }) {
                        Text(NSLocalizedString("save_to_history", comment: ""))
                            .font(.headline).frame(maxWidth: .infinity).padding()
                            .background(Color.blue).foregroundColor(.white).cornerRadius(12)
                    }.padding(.horizontal)

                    Button(action: { manager.discardFast(); showStopConfirmation = false }) {
                        Text(NSLocalizedString("discard_fast", comment: "")).font(.subheadline).foregroundColor(.red)
                    }.padding(.bottom)
                }
                .padding().presentationDetents([.medium, .large])
            }
        }
    }
}

// MARK: - History View

struct HistoryView: View {
    @ObservedObject var manager: FastingManager
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack {
            // Stats card
            VStack(spacing: 10) {
                Text(NSLocalizedString("average_fast", comment: ""))
                    .font(.caption).foregroundColor(.secondary).textCase(.uppercase)
                let avg = manager.averageDuration
                Text("\(Int(avg / 3600))h \((Int(avg) % 3600) / 60)m")
                    .font(.system(size: 34, weight: .bold, design: .rounded)).foregroundColor(.blue)
                if manager.useDateFilter {
                    Text("\(manager.statsStartDate.formatted(date: .abbreviated, time: .omitted)) – \(manager.statsEndDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption2).padding(4).background(Color.blue.opacity(0.1)).cornerRadius(4)
                } else {
                    Text(NSLocalizedString("all_time", comment: "")).font(.caption2).foregroundColor(.gray)
                }
            }
            .padding().frame(maxWidth: .infinity).background(Color(.systemGray6))

            // Filter
            DisclosureGroup(NSLocalizedString("filter_dates", comment: "")) {
                VStack {
                    DatePicker(NSLocalizedString("start_label", comment: ""), selection: $manager.statsStartDate, displayedComponents: .date)
                        .onChange(of: manager.statsStartDate) { newDate in
                            if manager.statsEndDate < newDate { manager.statsEndDate = newDate }
                        }
                    DatePicker(NSLocalizedString("end_label", comment: ""), selection: $manager.statsEndDate, in: manager.statsStartDate..., displayedComponents: .date)
                    HStack {
                        Button(NSLocalizedString("apply_filter", comment: "")) { manager.useDateFilter = true }.buttonStyle(.borderedProminent)
                        Button(NSLocalizedString("reset", comment: "")) { manager.resetFilter() }.buttonStyle(.bordered)
                    }.padding(.top, 5)
                }
            }
            .padding(.horizontal)

            // List
            List {
                ForEach(manager.historySections) { section in
                    Section(header: Text(section.monthName)) {
                        ForEach(section.fasts) { fast in
                            FastHistoryRow(fast: fast)
                        }
                    }
                }
            }
            .listStyle(InsetGroupedListStyle())
        }
        .navigationTitle(NSLocalizedString("history_title", comment: ""))
        .navigationBarItems(trailing: Button(NSLocalizedString("done", comment: "")) { dismiss() })
        .overlay(Group {
            if manager.history.isEmpty {
                Text(NSLocalizedString("no_fasts_yet", comment: "")).foregroundColor(.gray)
            }
        })
    }
}

// MARK: - Fast History Row
// Pro users already see this screen; hydrationMl shown when > 0.

struct FastHistoryRow: View {
    let fast: CompletedFast

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                VStack(alignment: .leading) {
                    Text("\(fast.type) Fast").font(.headline)
                    Text(fast.startTime.formatted(date: .numeric, time: .shortened))
                        .font(.caption).foregroundColor(.gray)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    let hours   = Int(fast.duration) / 3600
                    let minutes = (Int(fast.duration) % 3600) / 60
                    Text("\(hours)h \(minutes)m").fontWeight(.bold)
                    Text(fast.feeling).font(.caption)
                }
            }

            // Hydration summary — only shown if something was logged
            if fast.hydrationMl > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "drop.fill")
                        .font(.caption2).foregroundColor(.blue)
                    Text(formattedHydration(fast.hydrationMl))
                        .font(.caption).foregroundColor(.blue)
                    Text("logged")
                        .font(.caption).foregroundColor(.secondary)
                }
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Color.blue.opacity(0.08))
                .cornerRadius(8)
            }

            if let notes = fast.notes, !notes.isEmpty {
                Text(notes).font(.caption).foregroundColor(.secondary).italic().padding(.top, 2)
            }
        }
        .padding(.vertical, 4)
    }

    // Shows ml; if the user's HydrationManager is in oz mode we can't know here,
    // so we show both for clarity in history.
    private func formattedHydration(_ ml: Double) -> String {
        let oz = ml / 29.5735
        return String(format: "%.0f ml (%.1f oz)", ml, oz)
    }
}

// MARK: - Fasting Stage Row

struct FastingStageRow: View {
    let stage: FastingStage
    let elapsedSeconds: TimeInterval
    let isFasting: Bool

    var body: some View {
        HStack(alignment: .top) {
            let currentHour = Int(elapsedSeconds / 3600)
            let duration    = getStageDurationInt(stage)
            let isActive    = isFasting && currentHour >= stage.startHour && currentHour < (stage.startHour + duration)
            let isPast      = isFasting && currentHour >= (stage.startHour + duration)

            Image(systemName: stage.icon)
                .font(.title2).frame(width: 30)
                .foregroundColor(isActive ? .blue : .gray)

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(stage.name).font(.headline)
                        .foregroundColor(isActive ? .primary : .secondary)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        if isFasting {
                            if isActive {
                                Text(NSLocalizedString("active_now", comment: ""))
                                    .font(.caption).fontWeight(.bold).foregroundColor(.green)
                            } else if isPast {
                                Text(NSLocalizedString("completed", comment: ""))
                                    .font(.caption).foregroundColor(.gray)
                            } else {
                                let hoursUntil = stage.startHour - currentHour
                                Text(String(format: NSLocalizedString("in_hours", comment: ""), hoursUntil))
                                    .font(.caption).fontWeight(.bold).foregroundColor(.blue)
                            }
                        } else {
                            Text(String(format: NSLocalizedString("starts_at_hour", comment: ""), stage.startHour))
                                .font(.caption).foregroundColor(.secondary)
                        }
                        Text(String(format: NSLocalizedString("duration_hours", comment: ""), duration))
                            .font(.caption2).foregroundColor(.gray)
                    }
                }
                if isActive {
                    Text(NSLocalizedString("current_state", comment: ""))
                        .font(.system(size: 10, weight: .bold)).foregroundColor(.blue)
                        .padding(4).background(Color.blue.opacity(0.1)).cornerRadius(4)
                }
                Text(stage.description).font(.caption).foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding().background(Color(.systemGray6)).cornerRadius(12).padding(.horizontal)
        .opacity((isFasting && Int(elapsedSeconds / 3600) >= (stage.startHour + getStageDurationInt(stage))) ? 0.5 : 1.0)
    }

    func getStageDurationInt(_ stage: FastingStage) -> Int {
        switch stage.startHour {
        case 0: return 4; case 4: return 12; case 16: return 8; case 24: return 48; default: return 100
        }
    }
}

// MARK: - Feeling Button

struct FeelingButton: View {
    let emoji: String
    let label: String
    @Binding var selected: String
    var body: some View {
        Button(action: { selected = "\(emoji) \(label)" }) {
            VStack {
                Text(emoji).font(.largeTitle)
                Text(label).font(.caption)
            }
            .frame(width: 80, height: 80)
            .background(selected == "\(emoji) \(label)" ? Color.blue.opacity(0.1) : Color.gray.opacity(0.1))
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(selected == "\(emoji) \(label)" ? Color.blue : Color.clear, lineWidth: 2))
        }.foregroundColor(.primary)
    }
}
