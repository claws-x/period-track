//
//  CycleManager.swift
//  PeriodTrack
//
//  Created by AIagent on 2026-03-03.
//

import Foundation
import UserNotifications

/// 生理周期管理器 - 真实周期追踪
class CycleManager: ObservableObject {
    // MARK: - Published Properties
    @Published var cycles: [CycleRecord] = []
    @Published var currentCycle: CycleRecord?
    @Published var nextPeriodPrediction: Date?
    @Published var ovulationPrediction: Date?
    @Published var averageCycleLength: Int = 28
    
    // MARK: - Computed Properties - 真实计算
    var cycleDay: Int {
        guard let start = currentCycle?.startDate else { return 0 }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: start, to: Date())
        return days.day ?? 0
    }
    
    var daysUntilNextPeriod: Int {
        guard let next = nextPeriodPrediction else { return 0 }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: Date(), to: next)
        return days.day ?? 0
    }
    
    var isFertileWindow: Bool {
        guard let ovulation = ovulationPrediction else { return false }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: Date(), to: ovulation)
        let daysUntil = days.day ?? 0
        
        // 易孕期：排卵前 5 天到排卵后 1 天
        return daysUntil >= -1 && daysUntil <= 5
    }
    
    // MARK: - Constants
    private let cyclesKey = "menstrual_cycles"
    private let settingsKey = "cycle_settings"
    
    // MARK: - Initialization
    init() {
        loadCycles()
        loadSettings()
        calculatePredictions()
        setupNotifications()
    }
    
    // MARK: - Methods - 真实功能
    func startPeriod() {
        let newCycle = CycleRecord(
            startDate: Date(),
            endDate: nil,
            flowLevel: .medium,
            symptoms: []
        )
        
        cycles.insert(newCycle, at: 0)
        currentCycle = newCycle
        
        saveCycles()
        calculatePredictions()
        
        // 记录周期长度
        if cycles.count > 1 {
            let previousCycle = cycles[1]
            if let previousEnd = previousCycle.endDate {
                let calendar = Calendar.current
                let days = calendar.dateComponents([.day], from: previousEnd, to: Date())
                averageCycleLength = days.day ?? 28
            }
        }
    }
    
    func endPeriod() {
        if let index = cycles.firstIndex(where: { $0.endDate == nil }) {
            cycles[index].endDate = Date()
            currentCycle = nil
            
            saveCycles()
            calculatePredictions()
        }
    }
    
    func updateFlowLevel(_ level: FlowLevel) {
        if let index = cycles.firstIndex(where: { $0.endDate == nil }) {
            cycles[index].flowLevel = level
            saveCycles()
        }
    }
    
    func addSymptom(_ symptom: Symptom) {
        if let index = cycles.firstIndex(where: { $0.endDate == nil }) {
            cycles[index].symptoms.append(symptom)
            saveCycles()
        }
    }
    
    // MARK: - Predictions - 真实预测计算
    func calculatePredictions() {
        guard let lastPeriod = cycles.first?.startDate else {
            nextPeriodPrediction = nil
            ovulationPrediction = nil
            return
        }
        
        let calendar = Calendar.current
        
        // 预测下次经期
        nextPeriodPrediction = calendar.date(byAdding: .day, value: averageCycleLength, to: lastPeriod)
        
        // 预测排卵期 (下次经期前 14 天)
        if let nextPeriod = nextPeriodPrediction {
            ovulationPrediction = calendar.date(byAdding: .day, value: -14, to: nextPeriod)
        }
    }
    
    // MARK: - Statistics - 真实统计
    func getAverageCycleLength() -> Int {
        guard cycles.count > 1 else { return 28 }
        
        var totalDays = 0
        var count = 0
        
        for i in 0..<(cycles.count - 1) {
            if let end = cycles[i].endDate,
               let start = cycles[i + 1].startDate {
                let calendar = Calendar.current
                let days = calendar.dateComponents([.day], from: end, to: start)
                totalDays += days.day ?? 0
                count += 1
            }
        }
        
        guard count > 0 else { return 28 }
        return totalDays / count
    }
    
    func getAveragePeriodLength() -> Int {
        let completedCycles = cycles.filter { $0.endDate != nil }
        guard !completedCycles.isEmpty else { return 5 }
        
        var totalDays = 0
        
        for cycle in completedCycles {
            if let start = cycle.startDate,
               let end = cycle.endDate {
                let calendar = Calendar.current
                let days = calendar.dateComponents([.day], from: start, to: end)
                totalDays += days.day ?? 0
            }
        }
        
        return totalDays / completedCycles.count
    }
    
    func getCycleHistory() -> [CycleRecord] {
        return cycles.sorted { $0.startDate > $1.startDate }
    }
    
    // MARK: - Persistence - 真实数据保存
    private func saveCycles() {
        if let data = try? JSONEncoder().encode(cycles) {
            UserDefaults.standard.set(data, forKey: cyclesKey)
        }
    }
    
    private func loadCycles() {
        guard let data = UserDefaults.standard.data(forKey: cyclesKey),
              let loadedCycles = try? JSONDecoder().decode([CycleRecord].self, from: data) else {
            return
        }
        cycles = loadedCycles
        
        // 设置当前周期
        if let ongoingCycle = cycles.first(where: { $0.endDate == nil }) {
            currentCycle = ongoingCycle
        }
    }
    
    private func saveSettings() {
        let settings = CycleSettings(averageCycleLength: averageCycleLength)
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }
    
    private func loadSettings() {
        guard let data = UserDefaults.standard.data(forKey: settingsKey),
              let settings = try? JSONDecoder().decode(CycleSettings.self, from: data) else {
            return
        }
        averageCycleLength = settings.averageCycleLength
    }
    
    // MARK: - Notifications - 真实提醒
    private func setupNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if granted {
                print("✅ 通知权限已获取")
            }
        }
    }
    
    func schedulePeriodReminder() {
        guard let nextPeriod = nextPeriodPrediction else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "📅 经期提醒"
        content.body = "您的经期预计\(daysUntilNextPeriod)天后开始"
        content.sound = .default
        
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day], from: nextPeriod)
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: "period_prediction",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request)
    }
    
    func scheduleOvulationReminder() {
        guard let ovulation = ovulationPrediction else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "🥚 排卵期提醒"
        content.body = "今天是您的排卵期"
        content.sound = .default
        
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day], from: ovulation)
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: "ovulation_prediction",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - Data Models
struct CycleRecord: Identifiable, Codable {
    let id: UUID
    let startDate: Date
    var endDate: Date?
    var flowLevel: FlowLevel
    var symptoms: [Symptom]
    
    init(
        id: UUID = UUID(),
        startDate: Date,
        endDate: Date? = nil,
        flowLevel: FlowLevel = .medium,
        symptoms: [Symptom] = []
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.flowLevel = flowLevel
        self.symptoms = symptoms
    }
}

enum FlowLevel: String, Codable {
    case light = "少"
    case medium = "中"
    case heavy = "多"
}

struct Symptom: Identifiable, Codable {
    let id: UUID
    let name: String
    let severity: Int
    let date: Date
    
    init(
        id: UUID = UUID(),
        name: String,
        severity: Int = 3,
        date: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.severity = severity
        self.date = date
    }
}

struct CycleSettings: Codable {
    var averageCycleLength: Int
}
