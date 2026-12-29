//
//  LaunchAtLogin.swift
//  minimize
//

import AppKit
import Combine
import ServiceManagement

/// 开机（登录）自启动：对 `SMAppService.mainApp` 的轻量封装
///
/// 系统是唯一的状态来源：开关只读取 `SMAppService.mainApp.status`，
/// 切换时调用 `register()` / `unregister()` 后再刷新，不在 UserDefaults 里另存一份，
/// 这样用户在「系统设置 → 通用 → 登录项与扩展」里手动改动后，开关也能如实反映。
@MainActor
final class LaunchAtLogin: ObservableObject {
    /// 登录项当前是否生效（已注册且用户允许）
    @Published private(set) var isEnabled = false

    /// 已注册但被用户在系统设置里关闭，需要用户去「登录项」页面手动允许
    @Published private(set) var requiresApproval = false

    private let service = SMAppService.mainApp

    init() {
        refresh()
    }

    /// 重新读取系统里的登录项状态（打开设置页、App 重新激活时调用）
    func refresh() {
        let status = service.status
        isEnabled = status == .enabled
        requiresApproval = status == .requiresApproval
    }

    /// 切换开机自启动；失败时保持系统真实状态，不假装成功
    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                if service.status == .requiresApproval {
                    // 已注册但被用户在系统设置里关闭：注册不会重新生效，直接引导去「登录项」允许
                    openLoginItemsSettings()
                } else if service.status != .enabled {
                    try service.register()
                    if service.status == .requiresApproval {
                        openLoginItemsSettings()
                    }
                }
            } else if service.status != .notRegistered {
                try service.unregister()
            }
        } catch {
            NSLog("Minimize: 更新开机自启动失败 - %@", error.localizedDescription)
        }
        refresh()
    }

    /// 打开「系统设置 → 通用 → 登录项与扩展」
    private func openLoginItemsSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
