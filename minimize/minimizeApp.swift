//
//  minimizeApp.swift
//  minimize
//
//  Created by piednes on 2026-12-22.
//

import SwiftUI

@main
struct minimizeApp: App {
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
            Button("设置…") {
                SettingsWindowController.shared.show(gestureConfig: gestureConfig)
            }
            .keyboardShortcut(",", modifiers: .command)
            Divider()
            Button("退出 Minimize") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
        .menuBarExtraStyle(.menu)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("设置…") {
                    SettingsWindowController.shared.show(gestureConfig: gestureConfig)
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}
