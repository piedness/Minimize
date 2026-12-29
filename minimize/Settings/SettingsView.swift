//
//  SettingsView.swift
//  minimize
//

import SwiftUI
import AppKit

/// 设置窗口：一体化头部（居中标题 + 标签栏）+ 按标签切换页面与窗口尺寸。
///
/// 窗口由 `Window` 场景 + `.windowStyle(.hiddenTitleBar)` 承载（见 `MinimizeApp`）：
/// 标题栏透明、无系统标题文字，内容延伸到红绿灯所在区域，标题与标签栏共用窗口底色，
/// 没有标题栏色带与分割线。`SettingsWindowConfigurator` 只负责「可拖动背景」与「关闭后切回 `.accessory`」。
/// `.windowResizability(.contentSize)` 会把标题栏高度（顶部安全区）计入窗口总高度：
/// 根视图只声明安全区内的高度（窗口目标高度 − `titleBarHeight`），窗口底色通过背景忽略顶部安全区铺满，
/// 标题行则用 overlay 向上偏移画进顶部安全区，与红绿灯垂直居中对齐。
/// 内容布局由 SwiftUI 负责；窗口尺寸通过 `.windowResizability(.contentSize)` 跟随内容，
/// 并用 `.windowResizeAnchor(.top)` 固定顶部位置。
/// 切换标签为瞬时切换，不使用任何动画（无 `withAnimation`、`.animation` 或 `.transition`）。
struct SettingsView: View {
    @ObservedObject var gestureConfig: AppGestureConfig
    @State private var selectedTab: SettingsTab = .general

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            contentArea
        }
        // 窗口总高度 = 内容高度 + 系统标题栏安全区；这里只声明安全区内的高度，
        // 标题行通过 overlay 画进顶部安全区，与红绿灯对齐
        .frame(width: selectedTab.size.width,
               height: selectedTab.size.height - SettingsTab.titleBarHeight)
        .background(
            Color(nsColor: .windowBackgroundColor)
                .ignoresSafeArea(.container, edges: .top)
        )
        .overlay(alignment: .top) {
            // 根视图从顶部安全区（32pt）下方开始排版，标题行需上移一个标题栏高度，
            // 才能画进安全区、与红绿灯同一行垂直居中（偏移为 0 时会压在标签卡片上）
            titleBar
                .offset(y: -SettingsTab.titleBarHeight)
        }
        .background(
            SettingsWindowConfigurator()
                .frame(width: 0, height: 0)
        )
        .windowResizeAnchor(.top)
        .onAppear {
            DispatchQueue.main.async {
                if NSApp.activationPolicy() != .regular {
                    NSApp.setActivationPolicy(.regular)
                }
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }

    // MARK: - 标题栏

    /// 自绘居中标题，与红绿灯同一行；不拦截鼠标事件，保证顶部区域仍可拖拽窗口
    private var titleBar: some View {
        Text("偏好设置")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: SettingsTab.titleBarHeight)
            .allowsHitTesting(false)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: - 页面内容

    /// 瞬时切换页面，窗口尺寸同步跳到目标高度；不叠加淡入淡出或尺寸插值动画
    private var contentArea: some View {
        Group {
            switch selectedTab {
            case .general:
                GeneralSettingsView(gestureConfig: gestureConfig)
            case .apps:
                ApplicationsSettingsView(gestureConfig: gestureConfig)
            }
        }
        .frame(width: selectedTab.size.width, height: selectedTab.contentHeight, alignment: .top)
        .clipped()
    }

    // MARK: - 标签栏

    private var tabBar: some View {
        HStack(spacing: SettingsTab.tabBarItemSpacing) {
            ForEach(SettingsTab.allCases) { tab in
                SettingsTabButton(tab: tab, isSelected: selectedTab == tab) {
                    selectedTab = tab
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, SettingsTab.tabBarTopPadding)
        .padding(.bottom, SettingsTab.tabBarBottomPadding)
    }
}
