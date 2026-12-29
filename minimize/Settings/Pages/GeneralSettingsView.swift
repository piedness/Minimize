//
//  GeneralSettingsView.swift
//  minimize
//

import SwiftUI
import AppKit

/// 基础设置页：全局默认手势 + 开机自启动 + 辅助功能权限
///
/// 采用 Mos 式平面两列表单：左侧标签右对齐、右侧控件左对齐，不使用分组卡片与分割线。
/// 垂直节奏按设计稿取值：轨道间距 10、权限行上距 22、按钮上距 19、脚注上距 11。
struct GeneralSettingsView: View {
    @ObservedObject var gestureConfig: AppGestureConfig
    @StateObject private var launchAtLogin = LaunchAtLogin()

    @State private var singleMode: AppGestureConfig.Mode
    @State private var doubleMode: AppGestureConfig.Mode
    @State private var isAccessibilityGranted = AccessibilityPermission.isGranted
    @State private var showClearConfirmation = false
    @State private var showDisableLaunchAtLoginConfirmation = false

    private enum Layout {
        static let labelWidth: CGFloat = 84
        static let labelSpacing: CGFloat = 16
        /// 控件列起始位置（标签宽 + 间距），权限行、按钮与脚注都与控件列左对齐
        static let controlLeading: CGFloat = labelWidth + labelSpacing
        static let horizontalPadding: CGFloat = 32
        /// 页面顶部到第一行的距离
        static let topPadding: CGFloat = 22
        /// 两行胶囊轨道之间的间距
        static let rowSpacing: CGFloat = 10
        static let statusTopSpacing: CGFloat = 22
        static let buttonTopSpacing: CGFloat = 19
        static let footnoteTopSpacing: CGFloat = 11
    }

    init(gestureConfig: AppGestureConfig) {
        self.gestureConfig = gestureConfig
        _singleMode = State(initialValue: gestureConfig.singleClickDefaultMode)
        _doubleMode = State(initialValue: gestureConfig.doubleClickDefaultMode)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: Layout.rowSpacing) {
                preferenceRow("单击右键") {
                    ModeChips(selection: $singleMode,
                              showsLabels: true,
                              accessibilityTitle: "单击右键的默认行为")
                }

                preferenceRow("双击右键") {
                    ModeChips(selection: $doubleMode,
                              showsLabels: true,
                              accessibilityTitle: "双击右键的默认行为")
                }

                preferenceRow("开机自启动") {
                    Toggle("开机自启动", isOn: launchAtLoginBinding)
                        .toggleStyle(.checkbox)
                        .labelsHidden()
                        .help("登录系统时自动启动 Minimize")
                }
                .alert("确定要关闭开机自启动吗？", isPresented: $showDisableLaunchAtLoginConfirmation) {
                    Button("关闭自启动", role: .destructive) {
                        launchAtLogin.setEnabled(false)
                    }
                    Button("取消", role: .cancel) {}
                } message: {
                    Text("关闭后，登录系统时将不会自动启动 Minimize。")
                }
            }

            accessibilityStatusRow
                .padding(.top, Layout.statusTopSpacing)
                .padding(.leading, Layout.controlLeading)

            HStack(spacing: 0) {
                SettingsActionButton(title: "应用并清除单独设定…") {
                    showClearConfirmation = true
                }
                .help("将当前全局默认应用到所有 App，并清除单独配置")
                .alert("应用全局默认？", isPresented: $showClearConfirmation) {
                    Button("应用并清除", role: .destructive) { applyDefaults() }
                    Button("取消", role: .cancel) {}
                } message: {
                    Text("所有 App 的单独手势设定将被清除，统一使用当前全局默认。")
                }

                Spacer(minLength: 0)
            }
            .padding(.top, Layout.buttonTopSpacing)
            .padding(.leading, Layout.controlLeading)

            Text("以上为全局默认；单独配置请在「应用程序」中调整。")
                .font(.system(size: 11))
                .foregroundStyle(ModeAppearance.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Layout.footnoteTopSpacing)
                .padding(.leading, Layout.controlLeading)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, Layout.horizontalPadding)
        .padding(.top, Layout.topPadding)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear(perform: syncFromConfig)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            isAccessibilityGranted = AccessibilityPermission.isGranted
            launchAtLogin.refresh()
        }
    }

    // MARK: - 设置行

    /// 经典 macOS 偏好设置行：左侧固定宽度标签右对齐（70% 主色），右侧控件左对齐
    private func preferenceRow<Control: View>(_ title: String,
                                              @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: Layout.labelSpacing) {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(ModeAppearance.secondaryText)
                .frame(width: Layout.labelWidth, alignment: .trailing)
            control()
            Spacer(minLength: 0)
        }
    }

    // MARK: - 辅助功能权限

    /// 已授权：绿色对勾 + 70% 主色文字 + 圆形「?」帮助徽标（点击重新引导授权）
    /// 未授权：橙色警告 + 主文字色 + 强调按钮「打开系统设置…」
    private var accessibilityStatusRow: some View {
        HStack(spacing: 9) {
            Image(systemName: isAccessibilityGranted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 14))
                .foregroundStyle(isAccessibilityGranted ? ModeAppearance.successGreen : Color.orange)
            Text(isAccessibilityGranted ? "已获得辅助功能权限" : "未获得辅助功能权限")
                .font(.system(size: 13))
                .foregroundStyle(isAccessibilityGranted ? ModeAppearance.secondaryText : Color.primary)
                .lineLimit(1)

            if isAccessibilityGranted {
                Button {
                    AccessibilityPermission.guideToAuthorize()
                } label: {
                    Image(systemName: "questionmark")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(ModeAppearance.secondaryText)
                        .frame(width: 16, height: 16)
                        .background(Circle().fill(ModeAppearance.trackFill))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help("重新引导授予辅助功能权限")
                .accessibilityLabel("重新引导授予辅助功能权限")
            } else {
                Spacer(minLength: 8)
                Button("打开系统设置…") {
                    AccessibilityPermission.guideToAuthorize()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .help("打开系统设置，授予辅助功能权限")
            }
        }
        .frame(minHeight: 16)
    }

    // MARK: - 行为

    /// 开关状态直接读写系统登录项（`LaunchAtLogin`），不经过 UserDefaults。
    /// 取消勾选时先弹窗二次确认，确认前不改动系统登录项，避免误触。
    private var launchAtLoginBinding: Binding<Bool> {
        Binding(get: { launchAtLogin.isEnabled },
                set: { newValue in
                    if !newValue && launchAtLogin.isEnabled {
                        showDisableLaunchAtLoginConfirmation = true
                    } else {
                        launchAtLogin.setEnabled(newValue)
                    }
                })
    }

    private func syncFromConfig() {
        singleMode = gestureConfig.singleClickDefaultMode
        doubleMode = gestureConfig.doubleClickDefaultMode
        isAccessibilityGranted = AccessibilityPermission.isGranted
        launchAtLogin.refresh()
    }

    private func applyDefaults() {
        gestureConfig.singleClickDefaultMode = singleMode
        gestureConfig.doubleClickDefaultMode = doubleMode
        gestureConfig.setAllApps()
    }
}

// MARK: - 辅助按钮

/// 设置页的次要操作按钮：透明底 + 0.5pt 细描边 + 主色文字（设计稿实测高 27pt、圆角 6pt）。
/// 悬停与按下只叠加极淡的主色底，不改变描边，避免抢过页面上方的语义色胶囊。
private struct SettingsActionButton: View {
    let title: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(Color.primary)
                .padding(.horizontal, 11)
                .frame(height: 27)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(isHovering ? 0.06 : 0))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(ModeAppearance.actionStroke, lineWidth: ModeAppearance.hairlineWidth)
                )
                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(SettingsActionButtonStyle())
        .onHover { isHovering = $0 }
    }
}

/// 只负责按下态的加深，悬停态由 `SettingsActionButton` 自己持有
private struct SettingsActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.10 : 0))
            )
    }
}
