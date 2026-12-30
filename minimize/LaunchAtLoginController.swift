//
//  LaunchAtLoginController.swift
//  minimize
//
//  开机自启动（登录项）状态管理，基于 ServiceManagement 的 SMAppService.mainApp。
//

import Foundation
import Combine
import ServiceManagement

/// 管理「开机自启动」开关：读取/注册/注销当前 App 的登录项，并暴露需要用户确认等状态
final class LaunchAtLoginController: ObservableObject {
    enum State: Equatable {
        /// 已开启
        case enabled
        /// 未开启
        case disabled
        /// 已注册，但用户在「系统设置 → 登录项」里关闭了它，需要用户重新允许
        case requiresApproval
    }

    @Published private(set) var state: State = .disabled
    /// 注册/注销失败时的错误提示（展示后置空）
    @Published var errorMessage: String?

    var isEnabled: Bool { state == .enabled }

    init() {
        refresh()
    }

    /// 与系统实际状态同步（App 激活、设置页出现时调用）
    func refresh() {
        switch SMAppService.mainApp.status {
        case .enabled:
            state = .enabled
        case .requiresApproval:
            state = .requiresApproval
        case .notRegistered, .notFound:
            state = .disabled
        @unknown default:
            state = .disabled
        }
    }

    /// 开启开机自启动；若系统需要用户在「登录项」中确认，则直接打开对应设置页
    func enable() {
        if SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
            refresh()
            return
        }
        do {
            try SMAppService.mainApp.register()
        } catch {
            errorMessage = "无法开启开机自启动：\(error.localizedDescription)"
        }
        refresh()
        if state == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    /// 关闭开机自启动
    func disable() {
        do {
            try SMAppService.mainApp.unregister()
        } catch {
            errorMessage = "无法关闭开机自启动：\(error.localizedDescription)"
        }
        refresh()
    }
}
