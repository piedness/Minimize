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

private enum ModeAppearance {
    /// 设置窗口内容区尺寸：宽度固定，高度随标签页切换
    static let windowWidth: CGFloat = 440
    static let generalContentHeight: CGFloat = 308
    static let appsContentHeight: CGFloat = 420
    static let chipColumnWidth: CGFloat = 100
    static let chipMinHeight: CGFloat = 28

    /// 未选中图标用的语义色（浅 / 深各一套，实测 ≥4.29:1）
    static func text(_ mode: AppGestureConfig.Mode) -> Color {
        switch mode {
        case .close:
            return adaptive(light: NSColor(srgbRed: 0.76, green: 0.15, blue: 0.11, alpha: 1),
                           dark: NSColor(srgbRed: 1.00, green: 0.45, blue: 0.40, alpha: 1))
        case .minimize:
            return adaptive(light: NSColor(srgbRed: 0.63, green: 0.31, blue: 0.00, alpha: 1),
                           dark: NSColor(srgbRed: 1.00, green: 0.72, blue: 0.25, alpha: 1))
        case .ignore:
            return adaptive(light: NSColor(srgbRed: 0.39, green: 0.39, blue: 0.42, alpha: 1),
                           dark: NSColor(srgbRed: 0.64, green: 0.64, blue: 0.68, alpha: 1))
        }
    }

    /// 选中项填充：与右上角徽标同一语义色但加深，白色图标实测 ≥4.53:1
    static func fill(_ mode: AppGestureConfig.Mode) -> LinearGradient {
        let colors: (NSColor, NSColor)
        switch mode {
        case .close:
            colors = (NSColor(srgbRed: 0.84, green: 0.17, blue: 0.13, alpha: 1),
                      NSColor(srgbRed: 0.66, green: 0.08, blue: 0.05, alpha: 1))
        case .minimize:
            colors = (NSColor(srgbRed: 0.72, green: 0.37, blue: 0.00, alpha: 1),
                      NSColor(srgbRed: 0.56, green: 0.26, blue: 0.00, alpha: 1))
        case .ignore:
            colors = (NSColor(srgbRed: 0.43, green: 0.43, blue: 0.45, alpha: 1),
                      NSColor(srgbRed: 0.29, green: 0.29, blue: 0.31, alpha: 1))
        }
        return LinearGradient(colors: [Color(nsColor: colors.0), Color(nsColor: colors.1)],
                              startPoint: .top, endPoint: .bottom)
    }

    private static func adaptive(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
    }
}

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

/// 设置窗口顶部的标签按钮：仿 macOS 偏好设置工具栏标签，带悬停反馈
private struct SettingsTabButton: View {
    let tab: SettingsTab
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: tab.symbolName)
                    .font(.system(size: 16, weight: .medium))
                    .frame(height: 18)
                Text(tab.title)
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
            }
            .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
            .frame(width: 76, height: 44)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(backgroundColor)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .help(tab.title)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var backgroundColor: Color {
        if isSelected { return Color.accentColor.opacity(0.14) }
        if isHovering { return Color.primary.opacity(0.06) }
        return .clear
    }
}

/// 三选一行为选择器：图标与颜色对应右上角徽标（举手 / − / ×）
private struct ModeChips: View {
    @Binding var selection: AppGestureConfig.Mode
    var showsLabels: Bool = false
    var accessibilityTitle: String = ""

    @FocusState private var focusedMode: AppGestureConfig.Mode?
    @State private var hoveredMode: AppGestureConfig.Mode?

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppGestureConfig.Mode.allCases, id: \.self) { mode in
                chip(mode)
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(Color.primary.opacity(0.06)))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityTitle)
    }

    private func chip(_ mode: AppGestureConfig.Mode) -> some View {
        let isSelected = selection == mode
        return Button {
            withAnimation(.easeOut(duration: 0.12)) { selection = mode }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: CornerBadgeKind(mode: mode).symbolName)
                    .font(.system(size: showsLabels ? 11 : 13, weight: .bold))
                    .foregroundStyle(isSelected ? AnyShapeStyle(Color.white)
                                                : AnyShapeStyle(ModeAppearance.text(mode)))
                if showsLabels {
                    Text(shortLabel(mode))
                        .font(.callout)
                        .foregroundStyle(isSelected ? AnyShapeStyle(Color.white)
                                                    : AnyShapeStyle(Color.primary.opacity(0.78)))
                }
            }
            .frame(minWidth: showsLabels ? 0 : 28, minHeight: ModeAppearance.chipMinHeight)
            .padding(.horizontal, showsLabels ? 8 : 0)
            .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isSelected
                      ? AnyShapeStyle(ModeAppearance.fill(mode))
                      : AnyShapeStyle(hoveredMode == mode ? Color.primary.opacity(0.07) : Color.clear)))
            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(focusedMode == mode ? Color.accentColor : Color.clear, lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            if hovering {
                hoveredMode = mode
            } else if hoveredMode == mode {
                hoveredMode = nil
            }
        }
        .focused($focusedMode, equals: mode)
        .help(mode.label)
        .accessibilityLabel(mode.label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func shortLabel(_ mode: AppGestureConfig.Mode) -> String {
        switch mode {
        case .ignore:   return "无操作"
        case .minimize: return "最小化"
        case .close:    return "关闭"
        }
    }
}

private struct AppModeColumnHeader: View {
    var body: some View {
        HStack(spacing: 12) {
            Spacer(minLength: 0)
            Text("单击右键")
                .frame(width: ModeAppearance.chipColumnWidth)
            Text("双击右键")
                .frame(width: ModeAppearance.chipColumnWidth)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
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
                        .frame(width: 20, height: 20)
                } else {
                    Image(systemName: "app")
                        .font(.system(size: 15))
                        .foregroundStyle(.tertiary)
                        .frame(width: 20, height: 20)
                }

                Text(appName)
                    .font(.body)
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
                accessibilityTitle: "\(appName) 单击右键"
            )
            .frame(width: ModeAppearance.chipColumnWidth)

            ModeChips(
                selection: Binding(
                    get: { gestureConfig.doubleClickMode(for: bundleID) },
                    set: { gestureConfig.setDoubleClickMode($0, for: bundleID) }
                ),
                accessibilityTitle: "\(appName) 双击右键"
            )
            .frame(width: ModeAppearance.chipColumnWidth)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Color.primary.opacity(isHovering ? 0.06 : 0))
            .padding(.horizontal, 10))
        .onHover { isHovering = $0 }
    }
}

// MARK: - 卡片外观

/// 仿 macOS 设置页的分组卡片：浅色/深色下均以低对比度底色与描边区分层次
private struct SettingsCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(0.035))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            )
    }
}

private extension View {
    func settingsCard() -> some View {
        modifier(SettingsCardModifier())
    }
}

// MARK: - 窗口尺寸

/// 把承载设置页的窗口锁定为紧凑尺寸。
/// SwiftUI 的 Settings 场景会恢复系统记住的旧窗口尺寸（可能被拉得很大），
/// 这里在视图挂到窗口后主动收紧一次，并限制最大尺寸防止再次被撑开。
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
        private weak var sizedWindow: NSWindow?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            applySizeIfNeeded()
        }

        func applySizeIfNeeded() {
            guard let window, contentSize != .zero else { return }
            let target = window.frameRect(forContentRect: NSRect(origin: .zero, size: contentSize)).size

            if window !== sizedWindow {
                // 首次挂载：覆盖系统记住的旧窗口尺寸并居中
                sizedWindow = window
                window.title = "Minimize 设置"
                window.minSize = target
                window.maxSize = target
                window.setContentSize(contentSize)
                window.center()

                // 等 SwiftUI 完成首次布局后再校正一次
                DispatchQueue.main.async { [weak self, weak window] in
                    guard let self, let window, self.sizedWindow === window else { return }
                    guard window.contentView?.bounds.size != self.contentSize else { return }
                    window.setContentSize(self.contentSize)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            tabBar

            Divider()

            switch selectedTab {
            case .general:
                generalTab
            case .apps:
                appsTab
            }
        }
        .frame(width: ModeAppearance.windowWidth, height: contentHeight)
        .background(Color(nsColor: .windowBackgroundColor))
        .background(SettingsWindowSizer(contentSize: NSSize(width: ModeAppearance.windowWidth,
                                                            height: contentHeight)))
        .onAppear(perform: refresh)
        .onAppear {
            batchSingleMode = gestureConfig.singleClickDefaultMode
            batchDoubleMode = gestureConfig.doubleClickDefaultMode
            isAccessibilityGranted = AccessibilityPermission.isGranted
            DispatchQueue.main.async {
                if NSApp.activationPolicy() != .regular {
                    NSApp.setActivationPolicy(.regular)
                }
                NSApp.activate(ignoringOtherApps: true)
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)
                .receive(on: DispatchQueue.main)
        ) { notification in
            guard let window = notification.object as? NSWindow,
                  window.identifier?.rawValue.hasPrefix("com_apple_SwiftUI") == true
            else { return }
            NSApp.setActivationPolicy(.accessory)
        }
        .onReceive(NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didLaunchApplicationNotification)) { _ in refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didTerminateApplicationNotification)) { _ in refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didActivateApplicationNotification)) { _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            isAccessibilityGranted = AccessibilityPermission.isGranted
        }
    }

    private var contentHeight: CGFloat {
        switch selectedTab {
        case .general: return ModeAppearance.generalContentHeight
        case .apps:    return ModeAppearance.appsContentHeight
        }
    }

    // MARK: - 标签栏

    private var tabBar: some View {
        HStack(spacing: 8) {
            ForEach(SettingsTab.allCases) { tab in
                SettingsTabButton(tab: tab, isSelected: selectedTab == tab) {
                    guard selectedTab != tab else { return }
                    selectedTab = tab
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    // MARK: - 基础

    private var generalTab: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 0) {
                globalRow("单击右键", selection: $batchSingleMode,
                          accessibilityTitle: "单击右键的默认行为")

                Divider()
                    .padding(.leading, 16)

                globalRow("双击右键", selection: $batchDoubleMode,
                          accessibilityTitle: "双击右键的默认行为")
            }
            .settingsCard()
            .padding(.horizontal, 16)
            .padding(.top, 14)

            accessibilityStatusRow
                .padding(.horizontal, 16)
                .padding(.top, 12)

            HStack(spacing: 10) {
                Button("应用并清除单独设定") {
                    showClearConfirmation = true
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .alert("应用全局默认？", isPresented: $showClearConfirmation) {
                    Button("应用并清除", role: .destructive) { applyDefaults() }
                    Button("取消", role: .cancel) {}
                } message: {
                    Text("所有 App 的单独手势设定将被清除，统一使用当前全局默认。")
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            Spacer(minLength: 0)

            Text("以上为全局默认；单独配置请在「应用程序」中调整。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - 辅助功能权限

    private var accessibilityStatusRow: some View {
        HStack(spacing: 8) {
            Image(systemName: isAccessibilityGranted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(isAccessibilityGranted ? Color.green : Color.orange)
            Text(isAccessibilityGranted ? "已获得辅助功能权限" : "未获得辅助功能权限，手势无法操作窗口")
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 0)
            if isAccessibilityGranted {
                Button("重新引导授权") {
                    AccessibilityPermission.guideToAuthorize()
                }
                .controlSize(.small)
                .help("打开系统设置，重新引导授予辅助功能权限")
            } else {
                Button("重新引导授权") {
                    AccessibilityPermission.guideToAuthorize()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .help("打开系统设置，重新引导授予辅助功能权限")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .settingsCard()
    }

    // MARK: - 应用程序

    private var appsTab: some View {
        Group {
            if runningApps.isEmpty {
                ContentUnavailableView {
                    Label("没有正在运行的应用", systemImage: "app.dashed")
                } description: {
                    Text("启动应用后，可在这里为它单独设置手势。")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    AppModeColumnHeader()

                    Divider()

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(runningApps.enumerated()), id: \.element.processIdentifier) { index, app in
                                if index > 0 {
                                    Divider()
                                        .padding(.leading, 44)
                                }
                                RunningAppRow(app: app, gestureConfig: gestureConfig)
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func globalRow(_ title: String,
                           selection: Binding<AppGestureConfig.Mode>,
                           accessibilityTitle: String) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.body)
            Spacer(minLength: 12)
            ModeChips(selection: selection,
                      showsLabels: true,
                      accessibilityTitle: accessibilityTitle)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func refresh() {
        runningApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.bundleIdentifier != nil }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
    }

    private func applyDefaults() {
        gestureConfig.singleClickDefaultMode = batchSingleMode
        gestureConfig.doubleClickDefaultMode = batchDoubleMode
        gestureConfig.setAllApps()
        refresh()
    }
}
