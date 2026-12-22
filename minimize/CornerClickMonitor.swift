//
//  CornerClickMonitor.swift
//  macOSextension
//
//  Created by piednes on 2026-06-14.
//

import AppKit
import Combine
import CoreGraphics

final class CornerClickMonitor: ObservableObject {
    @Published var isEnabled: Bool = true {
        didSet {
            guard !isEnabled else { return }
            cancelPendingShow()
            pendingClick?.timer.invalidate()
            pendingClick = nil
            isHovering = false
            hoveredScreen = nil
            badge.hideImmediately()
        }
    }

    private let doubleClickInterval: TimeInterval = 0.3
    /// 悬停意图延迟：短暂过滤「只是路过角落」的指针，避免徽标误闪
    private let hoverIntentDelay: TimeInterval = 0.07
    private var globalClickMonitor: Any?
    private var globalMoveMonitor: Any?

    private let gestureConfig: AppGestureConfig
    private let badge = CornerBadgeController()
    private var isHovering = false
    private var hoveredScreen: NSScreen?
    private var pendingShowWorkItem: DispatchWorkItem?

    // 双击检测状态
    private struct PendingClick {
        let screen: NSScreen
        let frontApp: NSRunningApplication
        let bundleID: String
        let timer: Timer
    }
    private var pendingClick: PendingClick?

    init(gestureConfig: AppGestureConfig) {
        self.gestureConfig = gestureConfig
        requestAccessibilityPermission()
        startMonitoring()
    }

    deinit { stopMonitoring() }

    private func requestAccessibilityPermission() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options)
    }

    private func startMonitoring() {
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: .rightMouseDown) { [weak self] _ in
            self?.handleRightClick(at: NSEvent.mouseLocation)
        }
        globalMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            self?.handleMouseMoved(at: NSEvent.mouseLocation)
        }
    }

    private func stopMonitoring() {
        if let globalClickMonitor { NSEvent.removeMonitor(globalClickMonitor) }
        if let globalMoveMonitor { NSEvent.removeMonitor(globalMoveMonitor) }
        globalClickMonitor = nil
        globalMoveMonitor = nil
    }

    // MARK: - 悬停

    private func handleMouseMoved(at location: NSPoint) {
        guard isEnabled, let screen = screen(containing: location) else {
            setHovering(false)
            return
        }
        // 已在触发区内时放宽离开判定，形成迟滞，避免指针停在边界时徽标反复闪烁
        let slack = (isHovering && screen === hoveredScreen) ? CornerBadgeMetrics.exitSlack : 0
        setHovering(isInTopRightCorner(location, of: screen, slack: slack), on: screen)
    }

    private func setHovering(_ hovering: Bool, on screen: NSScreen? = nil) {
        if hovering == isHovering {
            // 同一触发区内跨屏移动：把徽标迁移到新屏幕
            if hovering, let screen, screen !== hoveredScreen {
                hoveredScreen = screen
                cancelPendingShow()
                badge.showPreview(on: screen, kind: previewKind())
            }
            return
        }

        isHovering = hovering
        if hovering, let screen {
            hoveredScreen = screen
            let work = DispatchWorkItem { [weak self] in
                guard let self, self.isHovering, self.isEnabled else { return }
                self.pendingShowWorkItem = nil
                self.badge.showPreview(on: screen, kind: self.previewKind())
            }
            pendingShowWorkItem?.cancel()
            pendingShowWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + hoverIntentDelay, execute: work)
        } else {
            hoveredScreen = nil
            cancelPendingShow()
            badge.hide()
        }
    }

    private func cancelPendingShow() {
        pendingShowWorkItem?.cancel()
        pendingShowWorkItem = nil
    }

    /// 悬停预览应显示的图标：取当前前台 App 的「单击右键」设定
    private func previewKind() -> CornerBadgeKind {
        let bundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
        return CornerBadgeKind(mode: gestureConfig.singleClickMode(for: bundleID))
    }

    // MARK: - 点击

    private func handleRightClick(at location: NSPoint) {
        guard isEnabled,
              let screen = screen(containing: location),
              isInTopRightCorner(location, of: screen) else { return }

        guard let frontApp = NSWorkspace.shared.frontmostApplication,
              let bundleID = frontApp.bundleIdentifier else { return }

        // 若悬停意图延迟尚未触发，点击会直接让徽标以按压态出现
        cancelPendingShow()

        // 双击检测
        if let pending = pendingClick {
            pending.timer.invalidate()
            pendingClick = nil
            let mode = gestureConfig.doubleClickMode(for: bundleID)
            // 第二下只做按压回弹，图标切换留给结果反馈，避免预览图标在半途闪烁
            badge.press(on: screen)
            execute(mode: mode, on: screen, app: frontApp, bundleID: bundleID)
        } else {
            let mode = gestureConfig.singleClickMode(for: bundleID)
            badge.press(on: screen, kind: CornerBadgeKind(mode: mode))
            let timer = Timer.scheduledTimer(withTimeInterval: doubleClickInterval, repeats: false) { [weak self] _ in
                guard let self, let pending = self.pendingClick else { return }
                self.pendingClick = nil
                guard self.isEnabled else { return }
                self.execute(mode: self.gestureConfig.singleClickMode(for: pending.bundleID),
                             on: pending.screen, app: pending.frontApp, bundleID: pending.bundleID)
            }
            pendingClick = PendingClick(screen: screen, frontApp: frontApp,
                                        bundleID: bundleID, timer: timer)
        }
    }

    private func execute(mode: AppGestureConfig.Mode, on screen: NSScreen,
                         app: NSRunningApplication, bundleID: String) {
        // 结果反馈与动作同时触发：图标切换为实际执行的动作，并播放回弹与光环
        badge.showResult(CornerBadgeKind(mode: mode), on: screen)

        switch mode {
        case .ignore:
            break
        case .minimize:
            minimizeFocusedWindow(of: app)
            focusNextWindow()
        case .close:
            closeFocusedWindow(of: app)
            focusNextWindow()
        }

        refreshPreviewAfterAction()
    }

    /// 动作执行、下一个窗口获得焦点后，把徽标预览更新为新的前台 App 对应的手势
    private func refreshPreviewAfterAction() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) { [weak self] in
            guard let self, self.isHovering, self.isEnabled else { return }
            self.badge.updatePreviewKind(self.previewKind())
        }
    }

    // MARK: - 屏幕与触发区

    private func screen(containing point: NSPoint) -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) }
    }

    private func isInTopRightCorner(_ point: NSPoint, of screen: NSScreen, slack: CGFloat = 0) -> Bool {
        let frame = screen.frame
        let reach = CornerBadgeMetrics.hitZoneSize + slack
        return point.x >= frame.maxX - reach && point.y >= frame.maxY - reach
    }

    // MARK: - 窗口操作

    private func closeFocusedWindow(of app: NSRunningApplication) {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        var focusedWindow: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &focusedWindow) == .success,
              let window = focusedWindow else { return }

        var closeButton: CFTypeRef?
        if AXUIElementCopyAttributeValue(window as! AXUIElement, kAXCloseButtonAttribute as CFString, &closeButton) == .success,
           let button = closeButton {
            AXUIElementPerformAction(button as! AXUIElement, kAXPressAction as CFString)
            return
        }
        sendCommandW(to: app.processIdentifier)
    }

    private func minimizeFocusedWindow(of app: NSRunningApplication) {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        var focusedWindow: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &focusedWindow) == .success,
              let window = focusedWindow else { return }

        var minimizeButton: CFTypeRef?
        if AXUIElementCopyAttributeValue(window as! AXUIElement, kAXMinimizeButtonAttribute as CFString, &minimizeButton) == .success,
           let button = minimizeButton {
            AXUIElementPerformAction(button as! AXUIElement, kAXPressAction as CFString)
            return
        }
        AXUIElementSetAttributeValue(window as! AXUIElement, kAXMinimizedAttribute as CFString, kCFBooleanTrue)
    }

    private func sendCommandW(to pid: pid_t) {
        let src = CGEventSource(stateID: .hidSystemState)
        let down = CGEvent(keyboardEventSource: src, virtualKey: 0x0D, keyDown: true)
        let up = CGEvent(keyboardEventSource: src, virtualKey: 0x0D, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.postToPid(pid)
        up?.postToPid(pid)
    }

    private func focusNextWindow() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            guard let infos = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
                    as? [[String: Any]] else { return }
            let ourPID = ProcessInfo.processInfo.processIdentifier
            for info in infos {
                guard
                    let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                    pid != ourPID,
                    let app = NSRunningApplication(processIdentifier: pid),
                    app.activationPolicy == .regular,
                    let bounds = info[kCGWindowBounds as String] as? [String: CGFloat],
                    let w = bounds["Width"], w >= 100,
                    let h = bounds["Height"], h >= 50,
                    let layer = info[kCGWindowLayer as String] as? Int,
                    layer == 0,
                    let alpha = info[kCGWindowAlpha as String] as? Double,
                    alpha >= 0.9
                else { continue }
                app.activate(options: .activateIgnoringOtherApps)
                return
            }
        }
    }
}
