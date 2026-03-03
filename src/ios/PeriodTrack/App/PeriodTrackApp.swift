//
//  PeriodTrackApp.swift
//  PeriodTrack
//
//  Created by AIagent on 2026-03-03.
//

import SwiftUI

@main
struct PeriodTrackApp: App {
    @StateObject private var cycleManager = CycleManager()
    @StateObject private var authManager = AuthManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(cycleManager)
                .environmentObject(authManager)
                .onAppear {
                    setupApp()
                }
        }
    }
    
    private func setupApp() {
        // 检查 Face ID 可用性
        authManager.checkBiometricAvailability()
        
        // 加载周期数据
        cycleManager.loadCycles()
    }
}
