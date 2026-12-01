import Foundation
import LocalAuthentication
import SwiftUI

/// 简单门禁：启动时、或切后台超过 `relockAfter` 秒回来时，要求 Face ID / 指纹 / 密码。
/// 设备不支持（或用户没设密码）时自动放行，不会把自己锁在外面。
final class AppLock: ObservableObject {
    @Published private(set) var isLocked: Bool

    private var backgroundedAt: Date?
    private var isUnlocking = false

    init() {
        isLocked = AppConfig.requiresFaceID
    }

    /// 跟随 SwiftUI 的 scenePhase
    func handle(_ phase: ScenePhase) {
        switch phase {
        case .background:
            backgroundedAt = Date()
        case .active:
            if let leftAt = backgroundedAt {
                backgroundedAt = nil
                if Date().timeIntervalSince(leftAt) > AppConfig.relockAfter {
                    isLocked = true
                }
            }
            if isLocked {
                unlock()
            }
        default:
            break
        }
    }

    func unlock() {
        guard isLocked, !isUnlocking else { return }
        isUnlocking = true

        let context = LAContext()
        context.localizedCancelTitle = "取消"
        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            // 没设密码 / 设备不支持：不要把人锁在外面
            finish(success: true)
            return
        }

        context.evaluatePolicy(.deviceOwnerAuthentication,
                               localizedReason: "查看血糖相关数据前需要验证身份") { [weak self] success, _ in
            self?.finish(success: success)
        }
    }

    private func finish(success: Bool) {
        DispatchQueue.main.async {
            if success {
                self.isLocked = false
            }
            self.isUnlocking = false
        }
    }
}
