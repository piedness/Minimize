//
//  AccessibilityPermission.swift
//  minimize
//

import AppKit
import ApplicationServices

/// 辅助功能（Accessibility）授权状态与引导入口
enum AccessibilityPermission {
    /// 本次启动是否已经触发过系统授权弹窗
    private static var hasPrompted = false

    /// 当前进程是否已获得辅助功能授权
    static var isGranted: Bool { AXIsProcessTrusted() }

    /// 未授权时触发系统弹窗（每次启动只触发一次）
    static func requestPromptIfNeeded() {
        guard !isGranted, !hasPrompted else { return }
        hasPrompted = true
        let options: NSDictionary = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ]
        AXIsProcessTrustedWithOptions(options)
    }

    /// 重新引导授权：再次触发系统授权提示（如尚未授权），并打开系统设置的「隐私与安全性 → 辅助功能」页面
    static func guideToAuthorize() {
        let options: NSDictionary = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ]
        AXIsProcessTrustedWithOptions(options)

        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
