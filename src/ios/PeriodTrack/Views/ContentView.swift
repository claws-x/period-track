//
//  ContentView.swift
//  PeriodTrack
//
//  Created by AIagent on 2026-03-03.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var cycleManager: CycleManager
    @EnvironmentObject var authManager: AuthManager
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Image(systemName: "calendar")
                    Text("首页")
                }
                .tag(0)
            
            StatisticsView()
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("统计")
                }
                .tag(1)
            
            SettingsView()
                .tabItem {
                    Image(systemName: "gearshape.fill")
                    Text("设置")
                }
                .tag(2)
        }
        .accentColor(Color(hex: "#FF69B4"))
    }
}

// MARK: - Home View
struct HomeView: View {
    @EnvironmentObject var cycleManager: CycleManager
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // 当前状态
                if let currentCycle = cycleManager.currentCycle {
                    CurrentPeriodView(cycle: currentCycle)
                } else {
                    StartPeriodButton()
                }
                
                // 预测信息
                PredictionsView()
            }
            .padding()
            .navigationTitle("周期追踪")
        }
    }
}

struct CurrentPeriodView: View {
    let cycle: Cycle
    
    var body: some View {
        VStack(spacing: 16) {
            Text("经期中")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("开始于 \(cycle.startDate, style: .date)")
                .foregroundColor(.secondary)
            
            // 流量选择
            FlowLevelPicker()
        }
        .padding()
        .background(Color.red.opacity(0.1))
        .cornerRadius(12)
    }
}

struct StartPeriodButton: View {
    @EnvironmentObject var cycleManager: CycleManager
    
    var body: some View {
        Button(action: {
            cycleManager.startPeriod()
        }) {
            Text("开始经期")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .cornerRadius(12)
        }
    }
}

struct FlowLevelPicker: View {
    @EnvironmentObject var cycleManager: CycleManager
    @State private var selectedLevel: FlowLevel = .medium
    
    var body: some View {
        Picker("流量", selection: $selectedLevel) {
            Text("少").tag(FlowLevel.light)
            Text("中").tag(FlowLevel.medium)
            Text("多").tag(FlowLevel.heavy)
        }
        .pickerStyle(.segmented)
        .onChange(of: selectedLevel) { newLevel in
            cycleManager.updateFlowLevel(newLevel)
        }
    }
}

struct PredictionsView: View {
    @EnvironmentObject var cycleManager: CycleManager
    
    var body: some View {
        VStack(spacing: 16) {
            PredictionRow(
                title: "下次经期",
                date: cycleManager.nextPeriodPrediction,
                icon: "calendar"
            )
            
            PredictionRow(
                title: "排卵期",
                date: cycleManager.ovulationPrediction,
                icon: "heart"
            )
        }
        .padding()
        .background(Color.purple.opacity(0.1))
        .cornerRadius(12)
    }
}

struct PredictionRow: View {
    let title: String
    let date: Date?
    let icon: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.purple)
            
            VStack(alignment: .leading) {
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                
                if let date = date {
                    Text(date, style: .date)
                        .foregroundColor(.secondary)
                } else {
                    Text("数据不足")
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
    }
}

// MARK: - Statistics View
struct StatisticsView: View {
    @EnvironmentObject var cycleManager: CycleManager
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("周期统计")) {
                    StatRow(title: "平均周期", value: cycleManager.averageCycleLengthText)
                    StatRow(title: "上次经期", value: cycleManager.lastPeriodDateText)
                }
            }
            .navigationTitle("统计")
        }
    }
}

struct StatRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Settings View
struct SettingsView: View {
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("关于")) {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("设置")
        }
    }
}

// MARK: - Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

#Preview {
    ContentView()
        .environmentObject(CycleManager())
        .environmentObject(AuthManager())
}
