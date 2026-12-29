//
//  SettingsWindowConfigurator.swift
//  minimize
//

import SwiftUI
import AppKit

/// 收尾配置承载设置页的 NSWindow：
/// 1. 允许拖动窗口背景 —— 标题栏已由 `.windowStyle(.hiddenTitleBar)` 隐藏，内容区也要能拖动窗口；
/// 2. 窗口关闭后把 App 切回 `.accessory`（只剩菜单栏图标）。
///
/// 标题栏外观（透明、无标题文字、内容延伸到红绿灯区域）全部交给场景的
/// `.windowStyle(.hiddenTitleBar)`，这里不再手动设置 —— 之前用 `Settings` 场景时，
/// SwiftUI 会在窗口布局阶段反复复位 `titlebarAppearsTransparent`，只能靠 KVO / 通知反复改回；
/// 换用 `hiddenTitleBar` 后实测从一开始就是透明标题栏，不需要再对抗。
struct SettingsWindowConfigurator: NSViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView {
        let view = WindowReaderView()
        view.onWindowChange = { context.coordinator.attach(to: $0) }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    final class Coordinator: NSObject {
        private weak var window: NSWindow?

        func attach(to window: NSWindow) {
            // 窗口复用时不要重复注册观察者
            guard self.window !== window else { return }
            self.window = window

            window.isMovableByWindowBackground = true

            NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                guard let self, self.window != nil else { return }
                self.window = nil
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }

    /// 仅用于监听挂载到窗口的时机，不参与命中测试
    private final class WindowReaderView: NSView {
        var onWindowChange: ((NSWindow) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window { onWindowChange?(window) }
        }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}
