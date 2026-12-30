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

    /// 悬停意图延迟：短暂过滤「只是路过角落」的指针，避免徽标误闪
    private let hoverIntentDelay: TimeInterval = 0.07
    /// 判定双击时允许的指针位移（同一角落内的轻微抖动）
    private let doubleClickSlop: CGFloat = 8
    private var globalClickMonitor: Any?
    private var globalMoveMonitor: Any?
    private var appActivationObserver: AnyCancellable?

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
        let mode: AppGestureConfig.Mode
        let location: NSPoint
        let timer: Timer
    }
    private var pendingClick: PendingClick?

    init(gestureConfig: AppGestureConfig) {
        self.gestureConfig = gestureConfig
        AccessibilityPermission.requestPromptIfNeeded()
        startMonitoring()
        observeFrontmostAppChanges()
    }

    deinit {
        stopMonitoring()
        appActivationObserver?.cancel()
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

    /// 悬停期间前台 App 变化（如 Cmd+Tab）时同步预览图标，避免图标与实际执行的动作不一致
    private func observeFrontmostAppChanges() {
        appActivationObserver = NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didActivateApplicationNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self, self.isEnabled, self.isHovering else { return }
                self.badge.updatePreviewKind(self.previewKind())
            }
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

    /// 悬停预览应显示的图标：取当前手势目标 App 的「单击右键」设定
    private func previewKind() -> CornerBadgeKind {
        let bundleID = targetApp()?.bundleIdentifier
            ?? NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
        return CornerBadgeKind(mode: gestureConfig.singleClickMode(for: bundleID))
    }

    // MARK: - 点击

    private func handleRightClick(at location: NSPoint) {
        guard isEnabled,
              let screen = screen(containing: location),
              isInTopRightCorner(location, of: screen) else { return }

        // 目标 App 不一定是「前台 App」：最上层窗口处于灰色未激活态时，前台 App 自己没有可用窗口，
        // 需要以下层最上层可见窗口的所属 App 为目标（见 targetApp()）
        guard let frontApp = targetApp(),
              let bundleID = frontApp.bundleIdentifier else { return }

        // 若悬停意图延迟尚未触发，点击会直接让徽标以按压态出现
        cancelPendingShow()

        // 双击检测：必须是同一屏幕、同一 App 且位置相近的第二击
        if let pending = pendingClick,
           isDoubleClick(pending, screen: screen, location: location, app: frontApp) {
            pending.timer.invalidate()
            pendingClick = nil
            let mode = gestureConfig.doubleClickMode(for: bundleID)
            // 第二下只做按压回弹，图标切换留给结果反馈，避免预览图标在半途闪烁
            badge.press(on: screen)
            execute(mode: mode, on: screen, app: frontApp, bundleID: bundleID)
            return
        }

        // 不符合双击条件：放弃上一次待定的单击，以本次点击重新开始计时
        if let pending = pendingClick {
            pending.timer.invalidate()
            pendingClick = nil
        }

        let mode = gestureConfig.singleClickMode(for: bundleID)
        badge.press(on: screen, kind: CornerBadgeKind(mode: mode))

        // 使用 common 模式，避免右键同时弹出菜单时主线程进入 event tracking 导致计时器停摆
        let timer = Timer(timeInterval: NSEvent.doubleClickInterval, repeats: false) { [weak self] _ in
            guard let self, let pending = self.pendingClick else { return }
            self.pendingClick = nil
            guard self.isEnabled else { return }
            self.execute(mode: pending.mode, on: pending.screen,
                         app: pending.frontApp, bundleID: pending.bundleID)
        }
        RunLoop.main.add(timer, forMode: .common)
        pendingClick = PendingClick(screen: screen, frontApp: frontApp, bundleID: bundleID,
                                    mode: mode, location: location, timer: timer)
    }

    private func isDoubleClick(_ pending: PendingClick, screen: NSScreen,
                               location: NSPoint, app: NSRunningApplication) -> Bool {
        guard pending.screen === screen,
              pending.frontApp.processIdentifier == app.processIdentifier else { return false }
        let dx = location.x - pending.location.x
        let dy = location.y - pending.location.y
        return (dx * dx + dy * dy).squareRoot() <= doubleClickSlop
    }

    private func execute(mode: AppGestureConfig.Mode, on screen: NSScreen,
                         app: NSRunningApplication, bundleID: String) {
        switch mode {
        case .ignore:
            badge.showResult(.ignore, on: screen)
        case .minimize, .close:
            guard AccessibilityPermission.isGranted else {
                // 未授权时明确反馈失败，不再切换焦点，避免「窗口没动、焦点却被切走」
                badge.showResult(.denied, on: screen)
                AccessibilityPermission.requestPromptIfNeeded()
                refreshPreviewAfterAction()
                return
            }
            // 结果反馈与动作同时触发：图标切换为实际执行的动作，并播放回弹与光环
            let succeeded = mode == .minimize
                ? minimizeFocusedWindow(of: app)
                : closeFocusedWindow(of: app)
            badge.showResult(succeeded ? CornerBadgeKind(mode: mode) : .denied, on: screen)
            if succeeded { focusNextWindow(excluding: app) }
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

    /// 将 CFTypeRef 安全转换为 AXUIElement，避免异常返回值强制转换导致崩溃
    private func axElement(_ value: CFTypeRef?) -> AXUIElement? {
        guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    /// 当前手势的目标 App。
    ///
    /// 不能只看 `frontmostApplication`：当最上层窗口是灰色未激活态时（例如前台 App 的窗口已全部最小化/关闭，
    /// 或前台是 Finder 桌面），前台 App 并没有可操作的窗口；此时必须以下层最上层可见窗口的所属 App 为目标，
    /// 否则 `focusedWindow` 为 nil → 动作返回 false → `focusNextWindow` 不执行，焦点永远切不下去。
    private func targetApp() -> NSRunningApplication? {
        let ourPID = ProcessInfo.processInfo.processIdentifier
        if let front = NSWorkspace.shared.frontmostApplication {
            // 本 App 自己在前台（设置窗 / 菜单栏交互）时不做手势
            guard front.processIdentifier != ourPID else { return nil }
            // 前台 App 必须真的在屏上有一扇常规窗口，且能取到 AX 窗口，才以它为目标。
            // 仅凭 AX 判断不可靠：例如访达只显示桌面时（菜单栏是「访达」、最上层窗口是别的 App 的灰色窗口），
            // AX 仍可能返回桌面元素，导致误把访达当成目标、动作失败卡死。
            if hasOnScreenNormalWindow(front), focusedWindow(of: front) != nil { return front }
        }
        return topmostWindowApp(excluding: ourPID)
    }

    /// 在屏的「普通 App 标准窗口」列表（CGWindowList 按前到后排序）
    private func onScreenNormalWindows() -> [[String: Any]] {
        guard let infos = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                      kCGNullWindowID) as? [[String: Any]] else { return [] }
        let ourPID = ProcessInfo.processInfo.processIdentifier
        return infos.filter { info in
            guard
                let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                pid != ourPID,
                (info[kCGWindowIsOnscreen as String] as? Bool) ?? true,
                let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
                let alpha = info[kCGWindowAlpha as String] as? Double, alpha >= 0.9,
                let bounds = info[kCGWindowBounds as String] as? [String: CGFloat],
                let w = bounds["Width"], w >= 100,
                let h = bounds["Height"], h >= 50,
                let app = NSRunningApplication(processIdentifier: pid),
                !app.isTerminated, !app.isHidden,
                app.activationPolicy == .regular
            else { return false }
            return true
        }
    }

    private func hasOnScreenNormalWindow(_ app: NSRunningApplication) -> Bool {
        onScreenNormalWindows().contains {
            ($0[kCGWindowOwnerPID as String] as? pid_t) == app.processIdentifier
        }
    }

    /// 屏幕最上层一个「普通 App 的标准窗口」的所属 App（CGWindowList 按前到后排序）
    private func topmostWindowApp(excluding excludedPID: pid_t? = nil) -> NSRunningApplication? {
        for info in onScreenNormalWindows() {
            guard let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                  pid != excludedPID,
                  let app = NSRunningApplication(processIdentifier: pid) else { continue }
            return app
        }
        return nil
    }

    private func focusedWindow(of app: NSRunningApplication) -> AXUIElement? {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        // 优先取焦点窗口 / 主窗口；灰色未激活的 App 可能两者都取不到，再退回到它的第一个未最小化窗口
        for attribute in [kAXFocusedWindowAttribute, kAXMainWindowAttribute] {
            var value: CFTypeRef?
            guard AXUIElementCopyAttributeValue(axApp, attribute as CFString, &value) == .success,
                  let window = axElement(value), !isMinimized(window) else { continue }
            return window
        }
        var windows: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &windows) == .success,
              let list = windows as? [AXUIElement] else { return nil }
        return list.first { !isMinimized($0) }
    }

    private func isMinimized(_ window: AXUIElement) -> Bool {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXMinimizedAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == CFBooleanGetTypeID() else { return false }
        return CFBooleanGetValue((value as! CFBoolean))
    }

    private func closeFocusedWindow(of app: NSRunningApplication) -> Bool {
        guard let window = focusedWindow(of: app) else { return false }

        var closeButton: CFTypeRef?
        if AXUIElementCopyAttributeValue(window, kAXCloseButtonAttribute as CFString, &closeButton) == .success,
           let button = axElement(closeButton),
           AXUIElementPerformAction(button, kAXPressAction as CFString) == .success {
            return true
        }
        return sendCommandW(to: app.processIdentifier)
    }

    private func minimizeFocusedWindow(of app: NSRunningApplication) -> Bool {
        guard let window = focusedWindow(of: app) else { return false }

        var minimizeButton: CFTypeRef?
        if AXUIElementCopyAttributeValue(window, kAXMinimizeButtonAttribute as CFString, &minimizeButton) == .success,
           let button = axElement(minimizeButton),
           AXUIElementPerformAction(button, kAXPressAction as CFString) == .success {
            return true
        }
        return AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanTrue) == .success
    }

    private func sendCommandW(to pid: pid_t) -> Bool {
        let src = CGEventSource(stateID: .hidSystemState)
        guard let down = CGEvent(keyboardEventSource: src, virtualKey: 0x0D, keyDown: true),
              let up = CGEvent(keyboardEventSource: src, virtualKey: 0x0D, keyDown: false) else {
            return false
        }
        down.flags = .maskCommand
        up.flags = .maskCommand
        down.postToPid(pid)
        up.postToPid(pid)
        return true
    }

    /// 动作执行后把焦点交给下一个窗口。
    /// - 同一 App 还有其他窗口时，系统会自动聚焦它的下一扇窗，此时不做任何事；
    /// - 只有前台 App 已经没有任何可用窗口（最上层窗口变成灰色未激活态）时，才主动激活下方最上层窗口的 App。
    ///   被操作的 App 必须排除：最小化/关闭动画期间它的窗口仍留在在屏窗口列表里，不排除会重新激活它自己。
    private func focusNextWindow(excluding app: NSRunningApplication) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { [weak self] in
            guard let self, self.isEnabled else { return }
            let ourPID = ProcessInfo.processInfo.processIdentifier
            if let front = NSWorkspace.shared.frontmostApplication,
               front.processIdentifier != ourPID,
               self.hasOnScreenNormalWindow(front),
               self.focusedWindow(of: front) != nil {
                return
            }
            guard let next = self.topmostWindowApp(excluding: app.processIdentifier) else { return }
            self.makeFrontmost(next)
        }
    }

    /// 把目标 App 提到前台。
    /// macOS 14 起 App 激活是协作式的：本 App 是 accessory 且几乎从不处于 active，
    /// 直接 `NSRunningApplication.activate(options:)` 可能被系统静默拒绝（返回 false），导致最上层窗口停在灰色态。
    /// 这里优先通过辅助功能把目标 App 的 `kAXFrontmostAttribute` 置为 true，失败再回退到 activate。
    private func makeFrontmost(_ app: NSRunningApplication) {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        if AXUIElementSetAttributeValue(axApp, kAXFrontmostAttribute as CFString, kCFBooleanTrue) == .success {
            return
        }
        _ = app.activate(options: [])
    }
}
