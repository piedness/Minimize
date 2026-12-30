//
//  SettingsView.swift
//  macOSextension
//
//  Created by piednes on 2026-06-17.
//

import SwiftUI
import AppKit
import Combine

// MARK: - 外观

/// 设置窗口的配色与尺寸，对齐深色设计稿：
/// 底色 #1F1F1F、浮层 #292929、描边 #3E3E3E / #474747，语义色为蓝 / 琥珀 / 粉 / 绿。
enum SettingsTheme {
    // MARK: 颜色
    static let windowBackground = Color(hex: 0x1F1F1F)
    static let windowBackgroundNSColor = NSColor(srgbRed: 31.0 / 255.0,
                                                green: 31.0 / 255.0,
                                                blue: 31.0 / 255.0,
                                                alpha: 1)
    /// 浮层底色：分段控件容器、选中标签页、问号按钮
    static let surface = Color(hex: 0x292929)
    /// 窗口与按钮描边
    static let border = Color(hex: 0x3E3E3E)
    /// 选中标签页描边
    static let surfaceBorder = Color(hex: 0x474747)
    /// 主强调色（选中标签页图标与文字）
    static let accent = Color(hex: 0x90B6E6)
    static let textPrimary = Color(hex: 0xFFFFFF)
    /// 行标签、权限文字、说明文字
    static let textSecondary = Color(hex: 0xB1B1B1)
    /// 分段控件未选中项
    static let textTertiary = Color(hex: 0xB4B4B4)
    /// 列表列头等弱提示文字
    static let textMuted = Color(hex: 0x8A8A8A)
    static let green = Color(hex: 0xA0C367)
    static let amber = Color(hex: 0xE3A344)
    static let pink = Color(hex: 0xE39997)
    static let separator = Color(hex: 0x2C2C2C)
    static let rowHover = Color(hex: 0x262626)

    // MARK: 尺寸（pt）
    /// 窗口为横版金色比例：高 = 宽 × 0.618（480 × 297 ≈ 0.618）
    static let windowWidth: CGFloat = 480
    static let generalContentHeight: CGFloat = 297
    static let appsContentHeight: CGFloat = 297

    /// 标题
    static let titleTopInset: CGFloat = 10
    static let titleHeight: CGFloat = 20
    /// 标签页
    static let tabTopGap: CGFloat = 12.5
    static let tabSlotWidth: CGFloat = 96
    static let tabHeight: CGFloat = 44
    static let tabVisualWidth: CGFloat = 76
    static let tabCornerRadius: CGFloat = 8
    /// 两列布局：左侧标签右对齐 + 右侧控件列，整块在窗口内水平居中
    static let labelWidth: CGFloat = 65
    static let labelGap: CGFloat = 16
    static let controlWidth: CGFloat = 212
    static var contentBlockWidth: CGFloat { labelWidth + labelGap + controlWidth }
    static var labelLeading: CGFloat { (windowWidth - contentBlockWidth) / 2 }
    static var controlLeading: CGFloat { labelLeading + labelWidth + labelGap }
    /// 应用列表页左右留白
    static let appsHorizontalInset: CGFloat = 36
    static let controlHeight: CGFloat = 30
    static let controlRadius: CGFloat = 8
    static let chipRadius: CGFloat = 7
    static let compactColumnWidth: CGFloat = 124
    static let compactHeight: CGFloat = 28

    // MARK: 手势语义色

    struct ModePalette {
        let border: Color
        let fill: Color
        let text: Color
    }

    /// 选中 chip：语义色描边 + 同色深底 + 浅色文字
    static func palette(_ mode: AppGestureConfig.Mode) -> ModePalette {
        switch mode {
        case .ignore:
            return ModePalette(border: Color(hex: 0xA6A6A6),
                               fill: Color(hex: 0x3A3A3A),
                               text: Color(hex: 0xF5F5F5))
        case .minimize:
            return ModePalette(border: amber,
                               fill: Color(hex: 0x433A2D),
                               text: Color(hex: 0xF8E9CE))
        case .close:
            return ModePalette(border: pink,
                               fill: Color(hex: 0x433938),
                               text: Color(hex: 0xF8E6E6))
        }
    }

    /// 设置页使用描边图标，与设计稿一致（实心图标仅保留给屏幕角落徽标）
    static func symbol(_ mode: AppGestureConfig.Mode) -> String {
        switch mode {
        case .ignore: return "hand.raised"
        case .minimize: return "minus"
        case .close: return "xmark"
        }
    }

    static func shortLabel(_ mode: AppGestureConfig.Mode) -> String {
        switch mode {
        case .ignore: return "无操作"
        case .minimize: return "最小化"
        case .close: return "关闭"
        }
    }
}

private extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255.0,
                  green: Double((hex >> 8) & 0xFF) / 255.0,
                  blue: Double(hex & 0xFF) / 255.0,
                  opacity: opacity)
    }
}

// MARK: - 标签页

/// 设置窗口顶部的标签页
private enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case apps

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "基础"
        case .apps:    return "应用程序"
        }
    }

    var symbolName: String {
        switch self {
        case .general: return "gearshape"
        case .apps:    return "square.grid.2x2"
        }
    }
}

/// 顶部标签按钮：选中态为中性浮起卡片 + 强调色图标文字；未选中为纯图标文字，带悬停反馈
private struct SettingsTabButton: View {
    let tab: SettingsTab
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: tab.symbolName)
                    .font(.system(size: isSelected ? 17 : 14, weight: isSelected ? .regular : .medium))
                    .frame(height: 18)
                Text(tab.title)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
            }
            .foregroundStyle(foreground)
            .frame(width: SettingsTheme.tabVisualWidth, height: SettingsTheme.tabHeight)
            .background(
                RoundedRectangle(cornerRadius: SettingsTheme.tabCornerRadius, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: SettingsTheme.tabCornerRadius, style: .continuous)
                    .strokeBorder(isSelected ? SettingsTheme.surfaceBorder : Color.clear, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: SettingsTheme.tabCornerRadius, style: .continuous))
            .frame(width: SettingsTheme.tabSlotWidth, height: SettingsTheme.tabHeight)
        }
        .buttonStyle(PressFeedbackButtonStyle())
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.14), value: isSelected)
        .animation(.easeOut(duration: 0.12), value: isHovering)
        .help(tab.title)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var foreground: Color {
        if isSelected { return SettingsTheme.accent }
        return isHovering ? Color(hex: 0xD8D8D8) : SettingsTheme.textSecondary
    }

    private var backgroundColor: Color {
        if isSelected { return SettingsTheme.surface }
        return isHovering ? Color.white.opacity(0.04) : .clear
    }
}

// MARK: - 手势选择器

private enum ModeChipsStyle {
    /// 全局默认：图标 + 文字，三项宽度按设计稿分配
    case labeled
    /// 应用列表：仅图标，三等分
    case compact

    var chipWidths: [CGFloat] {
        switch self {
        case .labeled: return [76, 72, 64]
        case .compact: return [40, 40, 40]
        }
    }

    /// 全局默认：选中态铺满整格（仅上下留 2pt）；应用列表：四周留 2pt
    var horizontalPadding: CGFloat {
        switch self {
        case .labeled: return 0
        case .compact: return 2
        }
    }

    var containerHeight: CGFloat {
        switch self {
        case .labeled: return SettingsTheme.controlHeight
        case .compact: return SettingsTheme.compactHeight
        }
    }

    var chipHeight: CGFloat {
        switch self {
        case .labeled: return SettingsTheme.controlHeight - 4
        case .compact: return SettingsTheme.compactHeight - 4
        }
    }

    var iconSize: CGFloat {
        switch self {
        case .labeled: return 10
        case .compact: return 11.5
        }
    }

    var iconTextSpacing: CGFloat {
        switch self {
        case .labeled: return 5
        case .compact: return 0
        }
    }
}

/// 三选一行为选择器：无操作 / 最小化 / 关闭
/// 选中项使用与右上角徽标一致的语义色（中性灰 / 琥珀 / 粉），未选中项统一中性灰
private struct ModeChips: View {
    @Binding var selection: AppGestureConfig.Mode
    var style: ModeChipsStyle = .labeled
    var accessibilityTitle: String = ""

    @FocusState private var focusedMode: AppGestureConfig.Mode?
    @State private var hoveredMode: AppGestureConfig.Mode?

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(AppGestureConfig.Mode.allCases.enumerated()), id: \.element) { index, mode in
                chip(mode, width: style.chipWidths[index])
            }
        }
        .padding(.horizontal, style.horizontalPadding)
        .padding(.vertical, 2)
        .frame(height: style.containerHeight)
        .background(
            RoundedRectangle(cornerRadius: SettingsTheme.controlRadius, style: .continuous)
                .fill(SettingsTheme.surface)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityTitle)
    }

    private func chip(_ mode: AppGestureConfig.Mode, width: CGFloat) -> some View {
        let isSelected = selection == mode
        let palette = SettingsTheme.palette(mode)
        let isHovered = hoveredMode == mode

        return Button {
            withAnimation(.easeOut(duration: 0.14)) { selection = mode }
        } label: {
            HStack(spacing: style.iconTextSpacing) {
                Image(systemName: SettingsTheme.symbol(mode))
                    .font(.system(size: style.iconSize, weight: isSelected ? .semibold : .medium))
                if style == .labeled {
                    Text(SettingsTheme.shortLabel(mode))
                        .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(chipForeground(isSelected: isSelected, isHovered: isHovered, palette: palette))
            .frame(width: width, height: style.chipHeight)
            .background(
                RoundedRectangle(cornerRadius: SettingsTheme.chipRadius, style: .continuous)
                    .fill(chipBackground(isSelected: isSelected, isHovered: isHovered, palette: palette))
            )
            .overlay(
                RoundedRectangle(cornerRadius: SettingsTheme.chipRadius, style: .continuous)
                    .strokeBorder(isSelected ? palette.border : Color.clear, lineWidth: 1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: SettingsTheme.chipRadius, style: .continuous)
                    .strokeBorder(SettingsTheme.accent, lineWidth: 2)
                    .opacity(focusedMode == mode ? 1 : 0)
            )
            .contentShape(RoundedRectangle(cornerRadius: SettingsTheme.chipRadius, style: .continuous))
        }
        .buttonStyle(PressFeedbackButtonStyle())
        .onHover { hovering in
            if hovering {
                hoveredMode = mode
            } else if hoveredMode == mode {
                hoveredMode = nil
            }
        }
        .focused($focusedMode, equals: mode)
        .help(SettingsTheme.shortLabel(mode))
        .accessibilityLabel(SettingsTheme.shortLabel(mode))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func chipForeground(isSelected: Bool, isHovered: Bool, palette: SettingsTheme.ModePalette) -> Color {
        if isSelected { return palette.text }
        return isHovered ? Color(hex: 0xDCDCDC) : SettingsTheme.textTertiary
    }

    private func chipBackground(isSelected: Bool, isHovered: Bool, palette: SettingsTheme.ModePalette) -> Color {
        if isSelected { return palette.fill }
        return isHovered ? Color.white.opacity(0.06) : .clear
    }
}

// MARK: - 按钮样式

/// 按下时轻微压暗，配合自绘控件提供点击反馈
private struct PressFeedbackButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

/// 描边按钮：透明底 + #3E3E3E 细描边 + 白色文字（「应用并清除单独设定...」）
private struct OutlineButton: View {
    let title: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(SettingsTheme.textPrimary)
                .padding(.horizontal, 13)
                .frame(height: 27)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isHovering ? Color(hex: 0x272727) : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(isHovering ? Color(hex: 0x5A5A5A) : SettingsTheme.border, lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(PressFeedbackButtonStyle())
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovering)
    }
}

/// 强调色按钮：仅用于未授权时的「重新引导授权」
private struct AccentButton: View {
    let title: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(hex: 0x1A1A1A))
                .padding(.horizontal, 10)
                .frame(height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isHovering ? Color(hex: 0xA9C8F0) : SettingsTheme.accent)
                )
                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(PressFeedbackButtonStyle())
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovering)
    }
}

// MARK: - 应用列表

private struct AppModeColumnHeader: View {
    var body: some View {
        HStack(spacing: 12) {
            Text("应用")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("单击右键")
                .frame(width: SettingsTheme.compactColumnWidth)
            Text("双击右键")
                .frame(width: SettingsTheme.compactColumnWidth)
        }
        .font(.system(size: 11))
        .foregroundStyle(SettingsTheme.textMuted)
        .padding(.horizontal, SettingsTheme.appsHorizontalInset)
        .padding(.top, 14)
        .padding(.bottom, 7)
    }
}

private struct RunningAppRow: View {
    let app: NSRunningApplication
    @ObservedObject var gestureConfig: AppGestureConfig
    @State private var isHovering = false

    private var bundleID: String { app.bundleIdentifier ?? "" }
    private var appName: String { app.localizedName ?? "未知 App" }

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                if let icon = app.icon {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 22, height: 22)
                } else {
                    Image(systemName: "app")
                        .font(.system(size: 15))
                        .foregroundStyle(.tertiary)
                        .frame(width: 22, height: 22)
                }

                Text(appName)
                    .font(.system(size: 13))
                    .foregroundStyle(Color(hex: 0xE6E6E6))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ModeChips(
                selection: Binding(
                    get: { gestureConfig.singleClickMode(for: bundleID) },
                    set: { gestureConfig.setSingleClickMode($0, for: bundleID) }
                ),
                style: .compact,
                accessibilityTitle: "\(appName) 单击右键"
            )
            .frame(width: SettingsTheme.compactColumnWidth)

            ModeChips(
                selection: Binding(
                    get: { gestureConfig.doubleClickMode(for: bundleID) },
                    set: { gestureConfig.setDoubleClickMode($0, for: bundleID) }
                ),
                style: .compact,
                accessibilityTitle: "\(appName) 双击右键"
            )
            .frame(width: SettingsTheme.compactColumnWidth)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isHovering ? SettingsTheme.rowHover : Color.clear)
        )
        .padding(.horizontal, SettingsTheme.appsHorizontalInset - 10)
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovering)
    }
}

/// 授权说明浮层：点击「?」弹出
private struct PermissionHelpPopover: View {
    let onOpenSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("辅助功能权限")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(SettingsTheme.textPrimary)
            Text("Minimize 需要辅助功能权限，才能在点击窗口右上角时最小化或关闭窗口。若手势没有反应，请到系统设置中确认已勾选 Minimize。")
                .font(.system(size: 12))
                .foregroundStyle(SettingsTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            AccentButton(title: "打开系统设置…", action: onOpenSettings)
                .padding(.top, 2)
        }
        .padding(14)
        .frame(width: 260, alignment: .leading)
        .background(SettingsTheme.windowBackground)
    }
}

// MARK: - 窗口尺寸与外观

/// 把设置窗口锁定为设计稿尺寸（480×297，横版金色比例），并配置无标题栏的深色外观：
/// - 隐藏标题栏文字与分隔线，内容铺满整个窗口（原生红绿灯按钮保留在左上角）
/// - 强制深色外观 + #1F1F1F 底色，与设计稿一致
/// - 首次挂载时收紧窗口尺寸并居中；切换标签页时保持顶部边缘不动平滑改高
private struct SettingsWindowSizer: NSViewRepresentable {
    let contentSize: NSSize

    func makeNSView(context: Context) -> NSView {
        let view = SizingView()
        view.contentSize = contentSize
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        guard let view = nsView as? SizingView else { return }
        view.contentSize = contentSize
    }

    final class SizingView: NSView {
        var contentSize: NSSize = .zero {
            didSet {
                guard oldValue != contentSize else { return }
                applySizeIfNeeded()
            }
        }
        private weak var configuredWindow: NSWindow?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            applySizeIfNeeded()
        }

        func applySizeIfNeeded() {
            guard let window, contentSize != .zero else { return }
            let target = NSSize(width: ceil(contentSize.width), height: ceil(contentSize.height))

            if window !== configuredWindow {
                // 首次挂载：配置无标题栏外观，收紧窗口尺寸并居中
                configuredWindow = window
                configure(window)
                window.minSize = target
                window.maxSize = target
                window.setFrame(NSRect(origin: window.frame.origin, size: target), display: true)
                window.center()

                // 等 SwiftUI 完成首次布局后再校正一次
                DispatchQueue.main.async { [weak self, weak window] in
                    guard let self, let window, self.configuredWindow === window else { return }
                    guard window.frame.size != target else { return }
                    window.setFrame(NSRect(origin: window.frame.origin, size: target), display: true)
                    window.center()
                }
                return
            }

            // 切换标签页时高度变化：保持顶部边缘不动，平滑调整窗口尺寸
            guard window.frame.size != target else { return }
            window.minSize = target
            window.maxSize = target
            var frame = window.frame
            frame.origin.y += frame.height - target.height
            frame.size = target
            window.setFrame(frame, display: true, animate: true)
        }

        private func configure(_ window: NSWindow) {
            window.title = "偏好设置"
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.titlebarSeparatorStyle = .none
            window.styleMask.insert(.fullSizeContentView)
            window.isMovableByWindowBackground = true
            window.appearance = NSAppearance(named: .darkAqua)
            window.backgroundColor = SettingsTheme.windowBackgroundNSColor
            window.isOpaque = true
            window.hasShadow = true
        }
    }
}

// MARK: - 设置页

/// 统一设置页：全局默认手势 + 每个 App 的单独设定
struct SettingsView: View {
    @ObservedObject var gestureConfig: AppGestureConfig
    @State private var runningApps: [NSRunningApplication] = []
    @State private var batchSingleMode: AppGestureConfig.Mode = .minimize
    @State private var batchDoubleMode: AppGestureConfig.Mode = .close
    @State private var selectedTab: SettingsTab = .general
    @State private var isAccessibilityGranted = AccessibilityPermission.isGranted
    @State private var showClearConfirmation = false
    @State private var showPermissionHelp = false
    @State private var isHelpHovering = false
    @StateObject private var launchAtLogin = LaunchAtLoginController()
    @State private var showDisableLaunchAtLoginConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            switch selectedTab {
            case .general:
                generalTab
            case .apps:
                appsTab
            }
        }
        .frame(width: SettingsTheme.windowWidth, height: contentHeight, alignment: .top)
        .background(SettingsTheme.windowBackground)
        .ignoresSafeArea()
        .background(SettingsWindowSizer(contentSize: NSSize(width: SettingsTheme.windowWidth,
                                                            height: contentHeight)))
        .onAppear(perform: refresh)
        .onAppear {
            batchSingleMode = gestureConfig.singleClickDefaultMode
            batchDoubleMode = gestureConfig.doubleClickDefaultMode
            isAccessibilityGranted = AccessibilityPermission.isGranted
            launchAtLogin.refresh()
        }
        .onReceive(NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didLaunchApplicationNotification)) { _ in refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didTerminateApplicationNotification)) { _ in refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didActivateApplicationNotification)) { _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            isAccessibilityGranted = AccessibilityPermission.isGranted
            launchAtLogin.refresh()
        }
    }

    private var contentHeight: CGFloat {
        switch selectedTab {
        case .general: return SettingsTheme.generalContentHeight
        case .apps:    return SettingsTheme.appsContentHeight
        }
    }

    // MARK: - 头部（标题 + 标签页）

    private var header: some View {
        VStack(spacing: 0) {
            Text("偏好设置")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(SettingsTheme.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: SettingsTheme.titleHeight)
                .padding(.top, SettingsTheme.titleTopInset)

            HStack(spacing: 0) {
                ForEach(SettingsTab.allCases) { tab in
                    SettingsTabButton(tab: tab, isSelected: selectedTab == tab) {
                        guard selectedTab != tab else { return }
                        selectedTab = tab
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, SettingsTheme.tabTopGap)
        }
    }

    // MARK: - 基础

    private var generalTab: some View {
        VStack(alignment: .leading, spacing: 0) {
            launchAtLoginRow
                .padding(.top, 12)

            VStack(spacing: 10) {
                globalRow("单击右键", selection: $batchSingleMode,
                          accessibilityTitle: "单击右键的默认行为")

                globalRow("双击右键", selection: $batchDoubleMode,
                          accessibilityTitle: "双击右键的默认行为")
            }
            .padding(.top, 10)

            accessibilityStatusRow
                .padding(.leading, SettingsTheme.controlLeading)
                .padding(.top, 12)

            OutlineButton(title: "应用并清除单独设定...") {
                showClearConfirmation = true
            }
            .alert("应用全局默认？", isPresented: $showClearConfirmation) {
                Button("应用并清除", role: .destructive) { applyDefaults() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("所有 App 的单独手势设定将被清除，统一使用当前全局默认。")
            }
            .padding(.leading, SettingsTheme.controlLeading)
            .padding(.top, 12)

            Text("以上为全局默认；单独配置请在「应用程序」中调整。")
                .font(.system(size: 11))
                .foregroundStyle(SettingsTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, SettingsTheme.controlLeading)
                .padding(.top, 6)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - 开机自启动

    private var launchAtLoginRow: some View {
        HStack(spacing: SettingsTheme.labelGap) {
            Text("开机自启动")
                .font(.system(size: 13))
                .foregroundStyle(SettingsTheme.textSecondary)
                .frame(width: SettingsTheme.labelWidth, alignment: .trailing)

            HStack(spacing: 8) {
                SettingsCheckbox(isOn: launchAtLoginBinding, accessibilityLabel: "开机自启动")
                    .alert("关闭开机自启动？", isPresented: $showDisableLaunchAtLoginConfirmation) {
                        Button("关闭", role: .destructive) { launchAtLogin.disable() }
                        Button("取消", role: .cancel) {}
                    } message: {
                        Text("关闭后，Minimize 将不会在登录 Mac 时自动启动。")
                    }

                if launchAtLogin.state == .requiresApproval {
                    Text("需在系统设置中允许")
                        .font(.system(size: 11))
                        .foregroundStyle(SettingsTheme.amber)
                        .help("已在「系统设置 → 通用 → 登录项」中被关闭，点击勾选框前往允许")
                }
            }
            .alert("操作失败", isPresented: errorAlertBinding) {
                Button("好", role: .cancel) { launchAtLogin.errorMessage = nil }
            } message: {
                Text(launchAtLogin.errorMessage ?? "")
            }

            Spacer(minLength: 0)
        }
        .frame(height: 18)
        .padding(.leading, SettingsTheme.labelLeading)
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin.isEnabled },
            set: { newValue in
                if newValue {
                    launchAtLogin.enable()
                } else if launchAtLogin.isEnabled {
                    // 取消勾选不直接生效，先弹确认框避免误操作
                    showDisableLaunchAtLoginConfirmation = true
                }
            }
        )
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin.errorMessage != nil },
            set: { if !$0 { launchAtLogin.errorMessage = nil } }
        )
    }

    private func globalRow(_ title: String,
                           selection: Binding<AppGestureConfig.Mode>,
                           accessibilityTitle: String) -> some View {
        HStack(spacing: SettingsTheme.labelGap) {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(SettingsTheme.textSecondary)
                .frame(width: SettingsTheme.labelWidth, alignment: .trailing)
            ModeChips(selection: selection,
                      style: .labeled,
                      accessibilityTitle: accessibilityTitle)
                .frame(width: SettingsTheme.controlWidth, alignment: .leading)
            Spacer(minLength: 0)
        }
        .frame(height: SettingsTheme.controlHeight)
        .padding(.leading, SettingsTheme.labelLeading)
    }

    // MARK: - 辅助功能权限

    @ViewBuilder
    private var accessibilityStatusRow: some View {
        if isAccessibilityGranted {
            HStack(spacing: 8) {
                StatusBadge(symbol: "checkmark", color: SettingsTheme.green)

                Text("已获得辅助功能权限")
                    .font(.system(size: 13))
                    .foregroundStyle(SettingsTheme.textSecondary)
                    .lineLimit(1)

                helpButton
            }
            .frame(height: 16)
        } else {
            HStack(spacing: 8) {
                StatusBadge(symbol: "exclamationmark", color: SettingsTheme.amber)

                Text("未获得辅助功能权限")
                    .font(.system(size: 13))
                    .foregroundStyle(SettingsTheme.textSecondary)
                    .lineLimit(1)
                    .help("手势无法操作窗口：Minimize 需要辅助功能权限才能最小化或关闭窗口")

                AccentButton(title: "重新引导授权") {
                    AccessibilityPermission.guideToAuthorize()
                }
                .help("打开系统设置，重新引导授予辅助功能权限")
            }
            .frame(height: 16)
        }
    }

    private var helpButton: some View {
        Button {
            showPermissionHelp.toggle()
        } label: {
            Text("?")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isHelpHovering ? SettingsTheme.textPrimary : SettingsTheme.textTertiary)
                .frame(width: 16, height: 16)
                .background(
                    Circle()
                        .fill(isHelpHovering ? Color(hex: 0x383838) : SettingsTheme.surface)
                )
                .contentShape(Circle())
        }
        .buttonStyle(PressFeedbackButtonStyle())
        .onHover { isHelpHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isHelpHovering)
        .help("辅助功能权限说明")
        .accessibilityLabel("辅助功能权限说明")
        .popover(isPresented: $showPermissionHelp, arrowEdge: .bottom) {
            PermissionHelpPopover(onOpenSettings: {
                showPermissionHelp = false
                AccessibilityPermission.guideToAuthorize()
            })
            .preferredColorScheme(.dark)
        }
    }

    // MARK: - 应用程序

    private var appsTab: some View {
        Group {
            if runningApps.isEmpty {
                emptyAppsView
            } else {
                VStack(spacing: 0) {
                    AppModeColumnHeader()

                    Rectangle()
                        .fill(SettingsTheme.separator)
                        .frame(height: 1)

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(runningApps.enumerated()), id: \.element.processIdentifier) { index, app in
                                if index > 0 {
                                    Rectangle()
                                        .fill(SettingsTheme.separator.opacity(0.7))
                                        .frame(height: 1)
                                        .padding(.leading, SettingsTheme.appsHorizontalInset + 30)
                                        .padding(.trailing, SettingsTheme.appsHorizontalInset)
                                }
                                RunningAppRow(app: app, gestureConfig: gestureConfig)
                            }
                        }
                        .padding(.top, 6)
                        .padding(.bottom, 8)
                    }
                    .scrollIndicators(.automatic)
                    .frame(maxHeight: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyAppsView: some View {
        VStack(spacing: 8) {
            Image(systemName: "app.dashed")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(Color(hex: 0x5C5C5C))
            Text("没有正在运行的应用")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(SettingsTheme.textSecondary)
            Text("启动应用后，可在这里为它单独设置手势。")
                .font(.system(size: 11))
                .foregroundStyle(Color(hex: 0x7E7E7E))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func refresh() {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        runningApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.bundleIdentifier != nil && $0.processIdentifier != ownPID }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
    }

    private func applyDefaults() {
        gestureConfig.singleClickDefaultMode = batchSingleMode
        gestureConfig.doubleClickDefaultMode = batchDoubleMode
        gestureConfig.setAllApps()
        refresh()
    }
}

/// 自绘复选框：与设置页配色一致（开启为强调色底 + 深色对勾，关闭为描边空框）
private struct SettingsCheckbox: View {
    @Binding var isOn: Bool
    let accessibilityLabel: String

    @State private var isHovering = false

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .fill(fillColor)
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1)
                if isOn {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(Color(hex: 0x1A1A1A))
                }
            }
            .frame(width: 16, height: 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressFeedbackButtonStyle())
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isOn)
        .animation(.easeOut(duration: 0.12), value: isHovering)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(isOn ? "已开启" : "已关闭")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var fillColor: Color {
        if isOn { return SettingsTheme.accent }
        return isHovering ? Color(hex: 0x2F2F2F) : Color(hex: 0x252525)
    }

    private var borderColor: Color {
        if isOn { return SettingsTheme.accent }
        return isHovering ? Color(hex: 0x8C8C8C) : Color(hex: 0x5C5C5C)
    }
}

/// 权限状态圆标：绿色对勾 / 琥珀感叹号，深色符号叠在实心圆上
private struct StatusBadge: View {
    let symbol: String
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(color)
            Image(systemName: symbol)
                .font(.system(size: 8, weight: .heavy))
                .foregroundStyle(SettingsTheme.windowBackground)
        }
        .frame(width: 14, height: 14)
        .accessibilityHidden(true)
    }
}
