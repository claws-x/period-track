//
//  AuthManager.swift
//  PeriodTrack
//
//  Created by AIagent on 2026-03-03.
//

import Foundation
import LocalAuthentication

/// 认证管理器
class AuthManager: ObservableObject {
    @Published var isLocked = false
    @Published var biometricType: LABiometryType = .none
    
    func checkBiometricAvailability() {
        let context = LAContext()
        var error: NSError?
        
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            biometricType = context.biometryType
        } else {
            biometricType = .none
        }
    }
    
    func authenticate(completion: @escaping (Bool, Error?) -> Void) {
        let context = LAContext()
        context.localizedReason = "验证身份以访问隐私数据"
        
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: context.localizedReason) { success, error in
            DispatchQueue.main.async {
                if success {
                    self.isLocked = false
                    completion(true, nil)
                } else {
                    completion(false, error)
                }
            }
        }
    }
}
