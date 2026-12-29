//
//  MinimizeApp.swift
//  minimize
//
//  Created by piednes on 2026-12-22.
//

import SwiftUI

/// 设置窗口的场景 id：`Window` 是单实例场景，重复 `openWindow(id:)` 只会把已打开的窗口带到前台
private let settingsWindowID = "settings"

@main
struct MinimizeApp: App {
    @StateObject private var gestureConfig: AppGestureConfig
    @StateObject private var monitor: CornerClickMonitor

    init() {
        NSApplication.shared.setActivationPolicy(.accessory)
        let gc = AppGestureConfig()
        _gestureConfig = StateObject(wrappedValue: gc)
        _monitor = StateObject(wrappedValue: CornerClickMonitor(gestureConfig: gc))
    }

    var body: some Scene {
        MenuBarExtra(monitor.isEnabled ? "已启用" : "已暂停",
                     systemImage: monitor.isEnabled ? "xmark.square.fill" : "xmark.square") {
            Toggle("启用", isOn: $monitor.isEnabled)
            Divider()
            OpenSettingsMenuItem()
            Divider()
            Button("退出 Minimize") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
        .menuBarExtraStyle(.menu)

        // 设置窗口用 `Window` + `.windowStyle(.hiddenTitleBar)`，而不是 `Settings` 场景：
        // `Settings` 场景的标题栏样式由 SwiftUI 托管，实测会在窗口布局阶段把
        // `titlebarAppearsTransparent` 反复复位（窗口出现后首秒约 4 次），头部因此出现色带；
        // `hiddenTitleBar` 是 SwiftUI 原生样式，实测从一开始就是透明标题栏，无需对抗。
        // 代价是失去 `SettingsLink`，菜单项改用 `openWindow(id:)`（见 `OpenSettingsMenuItem`）。
        Window("偏好设置", id: settingsWindowID) {
            SettingsView(gestureConfig: gestureConfig)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        // `Window` 场景默认会在启动时自动打开；菜单栏 App 必须禁止，只允许从菜单项显式打开
        .defaultLaunchBehavior(.suppressed)
    }
}

/// 菜单栏里的「设置…」：替代只对 `Settings` 场景生效的 `SettingsLink`
private struct OpenSettingsMenuItem: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button {
            openWindow(id: settingsWindowID)
        } label: {
            Text("设置…")
        }
        .keyboardShortcut(",", modifiers: .command)
    }
}
