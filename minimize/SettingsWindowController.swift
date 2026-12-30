//
//  SettingsWindowController.swift
//  minimize
//
//  自建无标题栏深色窗口承载 SwiftUI 设置页。
//  不使用 SwiftUI 的 Settings 场景：该场景会按「内容高度 + 标题栏高度」强制窗口外框，
//  无法得到与设计稿一致的 480×297 无标题栏窗口。
//

import AppKit
import SwiftUI

final class SettingsWindowController: NSObject, NSWindowDelegate {
    static let shared = SettingsWindowController()

    private var window: NSWindow?

    private override init() {
        super.init()
    }

    /// 显示设置窗口（首次调用时创建），并把应用切换为前台可激活状态
    func show(gestureConfig: AppGestureConfig) {
        if window == nil {
            window = makeWindow(gestureConfig: gestureConfig)
        }
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func makeWindow(gestureConfig: AppGestureConfig) -> NSWindow {
        let contentRect = NSRect(x: 0, y: 0,
                                 width: SettingsTheme.windowWidth,
                                 height: SettingsTheme.generalContentHeight)
        let window = NSWindow(contentRect: contentRect,
                              styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                              backing: .buffered,
                              defer: false)

        // NSHostingView 直接作为 contentView 时，会按「内容高度 + 标题栏高度」反过来撑高窗口；
        // 这里用普通 NSView 作容器，并关闭 hostingView 的尺寸约束，窗口尺寸完全交给 SettingsWindowSizer 控制。
        let hostingView = NSHostingView(rootView: SettingsView(gestureConfig: gestureConfig))
        hostingView.frame = contentRect
        hostingView.autoresizingMask = [.width, .height]
        hostingView.sizingOptions = []
        let container = NSView(frame: contentRect)
        container.autoresizingMask = [.width, .height]
        container.addSubview(hostingView)

        window.contentView = container
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.title = "偏好设置"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.isMovableByWindowBackground = true
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = SettingsTheme.windowBackgroundNSColor
        window.isOpaque = true
        window.hasShadow = true
        window.center()
        return window
    }

    // MARK: - NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        // 关闭设置窗口后回到菜单栏后台应用，不占用 Dock
        NSApp.setActivationPolicy(.accessory)
    }
}

