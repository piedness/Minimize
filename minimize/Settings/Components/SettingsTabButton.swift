//
//  SettingsTabButton.swift
//  minimize
//

import SwiftUI

/// 设置窗口顶部的标签按钮：仿 macOS 偏好设置工具栏标签，带悬停反馈。
///
/// 选中态是中性浮起卡片（6% 底色 + 0.5pt 细描边），只有图标与文字使用强调色，
/// 不再用大面积强调色填充，避免标签抢过页面主控件的视觉重量；
/// 未选中态用 70% 主色，与页面其它次要文字保持同一档亮度。
struct SettingsTabButton: View {
    let tab: SettingsTab
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: tab.symbolName)
                    .font(.system(size: 22, weight: .regular))
                    .frame(height: 24)
                Text(tab.title)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
            }
            .foregroundStyle(isSelected ? Color.accentColor : ModeAppearance.secondaryText)
            .frame(width: SettingsTab.tabButtonWidth, height: SettingsTab.tabButtonHeight)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isSelected ? ModeAppearance.cardStroke : .clear,
                                  lineWidth: ModeAppearance.hairlineWidth)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .help(tab.title)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var backgroundColor: Color {
        if isSelected { return ModeAppearance.trackFill }
        if isHovering { return Color.primary.opacity(0.035) }
        return .clear
    }
}
