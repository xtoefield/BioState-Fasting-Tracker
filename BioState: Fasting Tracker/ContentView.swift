//
//  ContentView.swift
//  BioState
//

import SwiftUI

struct ContentView: View {
    @StateObject var manager = FastingManager()
    @EnvironmentObject var storeManager: StoreManager
    @Environment(\.scenePhase) var scenePhase

    @State private var selectedMode = "Water"
    
    // Popups
    @State private var showStopConfirmation = false
    @State private var showHistory = false
    @State private var showEditTime = false
    
    // PAYWALL STATE
    @State private var showPaywall = false
    
    // Save Fast Logic
    @State private var selectedFeeling = "🔥 Great"
    @State private var notesInput = ""
    @State private var tempStartDate = Date()
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(UIColor.systemBackground).edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 20) {
                    
                    // 1. HEADER
                    HStack {
                        // PRO BADGE
                        Button(action: {
                             if !storeManager.isPro { showPaywall = true }
                        }) {
                            Text(storeManager.isPro ? "PRO USER" : "GET PRO")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(6)
                                .background(storeManager.isPro ? Color.green.opacity(0.1) : Color.blue)
                                .foregroundColor(storeManager.isPro ? .green : .white)
                                .cornerRadius(8)
                        }
                        .padding(.leading)
                        
                        Spacer()
                        
                        // HISTORY BUTTON (LOCKED FEATURE)
                        Button(action: {
                            if storeManager.isPro {
                                showHistory = true
                            } else {
                                showPaywall = true
                            }
                        }) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.title2)
                                .foregroundColor(storeManager.isPro ? .primary : .gray)
                        }
                        .padding(.trailing)
                    }
                    
                    if !manager.isFasting {
                        Picker("Mode", selection: $selectedMode) {
                            Text("Water Fast").tag("Water")
                            Text("Dry Fast").tag("Dry")
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.horizontal)
                    } else {
                        VStack(spacing: 5) {
                            Text("BIOSTATE ACTIVE")
                                .font(.caption)
                                .fontWeight(.black)
                                .tracking(2)
                                .foregroundColor(.blue)
                            Text("Mode: \(manager.fastingType)")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    // 2. TIMER DISPLAY
                    ZStack {
                        Circle()
                            .stroke(Color.gray.opacity(0.1), lineWidth: 20)
                        
                        Circle()
                            .trim(from: 0, to: CGFloat(min(manager.elapsedSeconds / 86400, 1.0)))
                            .stroke(
                                manager.fastingType == "Water" ? Color.blue : Color.orange,
                                style: StrokeStyle(lineWidth: 20, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .animation(.linear, value: manager.elapsedSeconds)
                        
                        VStack {
                            let hours = Int(manager.elapsedSeconds) / 3600
                            let minutes = (Int(manager.elapsedSeconds) % 3600) / 60
                            let seconds = Int(manager.elapsedSeconds) % 60
                            
                            Text(String(format: "%02d:%02d:%02d", hours, minutes, seconds))
                                .font(.system(size: 38, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            
                            Text(manager.isFasting ? "Time Elapsed" : "Ready")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(width: 260, height: 260)
                    .padding()
                    
                    // 3. EDIT START TIME BUTTON
                    if manager.isFasting {
                        Button(action: {
                            if let start = manager.startTime {
                                tempStartDate = start
                                showEditTime = true
                            }
                        }) {
                            HStack {
                                Text("Started: \(manager.startTime?.formatted(date: .omitted, time: .shortened) ?? "")")
                                Image(systemName: "pencil")
                            }
                            .font(.subheadline)
                            .foregroundColor(.blue)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 16)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(20)
                        }
                    }
                    
                    // 4. MAIN ACTION BUTTON
                    Button(action: {
                        if manager.isFasting {
                            notesInput = ""
                            showStopConfirmation = true
                        } else {
                            manager.toggleFast(type: selectedMode)
                        }
                    }) {
                        Text(manager.isFasting ? "End Fast" : "Begin Fast")
                            .font(.title3)
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(manager.isFasting ? Color.red.opacity(0.9) : Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(15)
                            .shadow(radius: 5)
                    }
                    .padding(.horizontal, 30)
                    
                    // 5. METABOLIC LIST
                    ScrollView {
                        VStack(alignment: .leading, spacing: 15) {
                            HStack {
                                Text("Metabolic Timeline")
                                    .font(.headline)
                                Spacer()
                            }
                            .padding(.horizontal)
                            .padding(.top)
                            
                            ForEach(fastingStagesData) { stage in
                                FastingStageRow(stage: stage, elapsedSeconds: manager.elapsedSeconds, isFasting: manager.isFasting)
                            }
                            
                            Color.clear.frame(height: 50)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            
            // --- POPUPS ---
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            
            .sheet(isPresented: $showHistory) {
                NavigationView {
                    HistoryView(manager: manager)
                }
            }
            
            .sheet(isPresented: $showEditTime) {
                VStack(spacing: 20) {
                    Text("Edit Start Time").font(.headline).padding(.top)
                    DatePicker("Start Time", selection: $tempStartDate, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(WheelDatePickerStyle()).labelsHidden().padding()
                    Button("Update Time") {
                        manager.updateStartTime(newDate: tempStartDate)
                        showEditTime = false
                    }
                    .font(.headline).frame(maxWidth: .infinity).padding().background(Color.blue).foregroundColor(.white).cornerRadius(12).padding(.horizontal)
                    Button("Cancel") { showEditTime = false }.foregroundColor(.red)
                }
                .presentationDetents([.medium])
            }
            
            .sheet(isPresented: $showStopConfirmation) {
                VStack(spacing: 20) {
                    Text("Fast Complete").font(.title).fontWeight(.bold)
                    Text("How do you feel?").font(.headline).foregroundColor(.secondary)
                    
                    HStack(spacing: 15) {
                        FeelingButton(emoji: "🔥", label: "Great", selected: $selectedFeeling)
                        FeelingButton(emoji: "😐", label: "Okay", selected: $selectedFeeling)
                        FeelingButton(emoji: "😫", label: "Hard", selected: $selectedFeeling)
                    }
                    
                    TextField("Add optional notes...", text: $notesInput)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)
                        .padding(.horizontal)
                    
                    Button(action: {
                        manager.saveFast(feeling: selectedFeeling, notes: notesInput)
                        showStopConfirmation = false
                    }) {
                        Text("Save to History").font(.headline).frame(maxWidth: .infinity).padding().background(Color.blue).foregroundColor(.white).cornerRadius(12)
                    }.padding(.horizontal)
                    
                    Button(action: {
                        manager.discardFast()
                        showStopConfirmation = false
                    }) {
                        Text("Discard Fast").font(.subheadline).foregroundColor(.red)
                    }.padding(.bottom)
                }
                .padding().presentationDetents([.medium, .large])
            }
        }
        // FIX: Sync Pro Status
        .onChange(of: storeManager.isPro) { isPro in
            manager.updateProStatus(isPro)
        }
        // FIX: Ensure manager has correct status on appear
        .onAppear {
            manager.updateProStatus(storeManager.isPro)
        }
        // App Lifecycle
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                // Ensure status is fresh
                manager.updateProStatus(storeManager.isPro)
                manager.updateLiveActivity()
            }
        }
    }
}

// --- SUBVIEWS ---

struct HistoryView: View {
    @ObservedObject var manager: FastingManager
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack {
            // A. STATS CARD
            VStack(spacing: 10) {
                Text("Average Fast")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                
                let avg = manager.averageDuration
                Text("\(Int(avg / 3600))h \((Int(avg) % 3600) / 60)m")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.blue)
                
                if manager.useDateFilter {
                    Text("\(manager.statsStartDate.formatted(date: .abbreviated, time: .omitted)) - \(manager.statsEndDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption2)
                        .padding(4)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                } else {
                    Text("All Time")
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray6))
            
            // B. FILTER CONTROLS
            DisclosureGroup("Filter Dates") {
                VStack {
                    DatePicker("Start", selection: $manager.statsStartDate, displayedComponents: .date)
                        .onChange(of: manager.statsStartDate) { newDate in
                            if manager.statsEndDate < newDate {
                                manager.statsEndDate = newDate
                            }
                        }
                    
                    DatePicker("End", selection: $manager.statsEndDate, in: manager.statsStartDate..., displayedComponents: .date)
                    
                    HStack {
                        Button("Apply Filter") { manager.useDateFilter = true }
                            .buttonStyle(.borderedProminent)
                        
                        Button("Reset") { manager.resetFilter() }
                            .buttonStyle(.bordered)
                    }
                    .padding(.top, 5)
                }
            }
            .padding(.horizontal)
            
            // C. HISTORY LIST
            List {
                ForEach(manager.historySections) { section in
                    Section(header: Text(section.monthName)) {
                        ForEach(section.fasts) { fast in
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text("\(fast.type) Fast")
                                            .font(.headline)
                                        Text(fast.startTime.formatted(date: .numeric, time: .shortened))
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing) {
                                        let hours = Int(fast.duration) / 3600
                                        let minutes = (Int(fast.duration) % 3600) / 60
                                        Text("\(hours)h \(minutes)m")
                                            .fontWeight(.bold)
                                        Text(fast.feeling)
                                            .font(.caption)
                                    }
                                }
                                if let notes = fast.notes, !notes.isEmpty {
                                    Text(notes)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .italic()
                                        .padding(.top, 2)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .listStyle(InsetGroupedListStyle())
        }
        .navigationTitle("History")
        .navigationBarItems(trailing: Button("Done") { dismiss() })
        .overlay(Group {
            if manager.history.isEmpty { Text("No fasts completed yet.").foregroundColor(.gray) }
        })
    }
}

struct FastingStageRow: View {
    let stage: FastingStage
    let elapsedSeconds: TimeInterval
    let isFasting: Bool
    
    var body: some View {
        HStack(alignment: .top) {
            let currentHour = Int(elapsedSeconds / 3600)
            let duration = getStageDurationInt(stage)
            
            let isActive = isFasting && currentHour >= stage.startHour && currentHour < (stage.startHour + duration)
            let isPast = isFasting && currentHour >= (stage.startHour + duration)
            
            Image(systemName: stage.icon)
                .font(.title2)
                .frame(width: 30)
                .foregroundColor(isActive ? .blue : .gray)
            
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(stage.name)
                        .font(.headline)
                        .foregroundColor(isActive ? .primary : .secondary)
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 2) {
                        if isFasting {
                            if isActive {
                                Text("Active Now")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                            } else if isPast {
                                Text("Completed")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            } else {
                                let hoursUntil = stage.startHour - currentHour
                                Text("In \(hoursUntil) hrs")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.blue)
                            }
                        } else {
                            Text("Starts at Hour \(stage.startHour)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Text("\(duration)h Duration")
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                }
                
                if isActive {
                    Text("CURRENT STATE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.blue)
                        .padding(4)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                }
                
                Text(stage.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
        .opacity((isFasting && Int(elapsedSeconds / 3600) >= (stage.startHour + getStageDurationInt(stage))) ? 0.5 : 1.0)
    }
    
    func getStageDurationInt(_ stage: FastingStage) -> Int {
        switch stage.startHour {
        case 0: return 4; case 4: return 12; case 16: return 8; case 24: return 48; default: return 100
        }
    }
}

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
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected == "\(emoji) \(label)" ? Color.blue : Color.clear, lineWidth: 2))
        }.foregroundColor(.primary)
    }
}
