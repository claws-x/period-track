//
//  CycleManager.swift
//  PeriodTrack
//
//  Created by AIagent on 2026-03-03.
//

import Foundation

/// 周期管理器
class CycleManager: ObservableObject {
    // MARK: - Published Properties
    @Published var cycles: [Cycle] = []
    @Published var currentCycle: Cycle?
    @Published var nextPeriodPrediction: Date?
    @Published var ovulationPrediction: Date?
    
    // MARK: - Constants
    private let cyclesKey = "menstrual_cycles"
    private let averageCycleLength = 28 // 平均周期长度 (天)
    
    // MARK: - Initialization
    init() {
        loadCycles()
    }
    
    // MARK: - Cycle Management
    func startPeriod() {
        let newCycle = Cycle(
            startDate: Date(),
            endDate: nil,
            flowLevel: .medium
        )
        cycles.insert(newCycle, at: 0)
        currentCycle = newCycle
        saveCycles()
        updatePredictions()
    }
    
    func endPeriod() {
        if let index = cycles.firstIndex(where: { $0.endDate == nil }) {
            cycles[index].endDate = Date()
            currentCycle = nil
            saveCycles()
            updatePredictions()
        }
    }
    
    func updateFlowLevel(_ level: FlowLevel) {
        if let index = cycles.firstIndex(where: { $0.endDate == nil }) {
            cycles[index].flowLevel = level
            saveCycles()
        }
    }
    
    // MARK: - Predictions
    func updatePredictions() {
        guard let lastPeriod = cycles.first?.startDate else {
            nextPeriodPrediction = nil
            ovulationPrediction = nil
            return
        }
        
        // 计算平均周期长度
        let avgLength = calculateAverageCycleLength()
        
        // 预测下次经期
        nextPeriodPrediction = Calendar.current.date(byAdding: .day, value: avgLength, to: lastPeriod)
        
        // 预测排卵期 (下次经期前 14 天)
        if let nextPeriod = nextPeriodPrediction {
            ovulationPrediction = Calendar.current.date(byAdding: .day, value: -14, to: nextPeriod)
        }
    }
    
    func calculateAverageCycleLength() -> Int {
        guard cycles.count >= 2 else {
            return averageCycleLength
        }
        
        var totalLength = 0
        var count = 0
        
        for i in 0..<(cycles.count - 1) {
            if let start1 = cycles[i].startDate,
               let start2 = cycles[i + 1].startDate {
                let length = Calendar.current.dateComponents([.day], from: start1, to: start2).day ?? 0
                totalLength += length
                count += 1
            }
        }
        
        return count > 0 ? totalLength / count : averageCycleLength
    }
    
    // MARK: - Persistence
    func loadCycles() {
        guard let data = UserDefaults.standard.data(forKey: cyclesKey),
              let loadedCycles = try? JSONDecoder().decode([Cycle].self, from: data) else {
            return
        }
        cycles = loadedCycles
        
        // 设置当前周期
        if let ongoingCycle = cycles.first(where: { $0.endDate == nil }) {
            currentCycle = ongoingCycle
        }
        
        updatePredictions()
    }
    
    func saveCycles() {
        if let data = try? JSONEncoder().encode(cycles) {
            UserDefaults.standard.set(data, forKey: cyclesKey)
        }
    }
    
    // MARK: - Statistics
    var averageCycleLengthText: String {
        "\(calculateAverageCycleLength()) 天"
    }
    
    var lastPeriodDateText: String {
        guard let lastPeriod = cycles.first?.startDate else {
            return "无记录"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: lastPeriod)
    }
}

// MARK: - Data Models
struct Cycle: Identifiable, Codable {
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
    let severity: Int // 1-5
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
