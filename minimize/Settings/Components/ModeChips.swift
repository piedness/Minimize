//
//  ModeChips.swift
//  minimize
//

import SwiftUI

/// 三选一行为选择器：图标与颜色对应右上角徽标（举手 / − / ×）。
///
/// 未选中项统一为 70% 主色的中性灰；语义色只出现在选中项的**描边**上，
/// 底色是同色 17% 的暗调，图标与文字用同色的极浅色调——每组只保留一个彩色描边块，
/// 同时保留「橙 = 最小化、红 = 关闭」与角落徽标的对应关系。
struct ModeChips: View {
    @Binding var selection: AppGestureConfig.Mode
    var showsLabels: Bool = false
    var accessibilityTitle: String = ""

    @FocusState private var focusedMode: AppGestureConfig.Mode?
    @State private var hoveredMode: AppGestureConfig.Mode?

    var body: some View {
        HStack(spacing: 2) {
            ForEach(AppGestureConfig.Mode.allCases, id: \.self) { mode in
                chip(mode)
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(ModeAppearance.trackFill))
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
                    .foregroundStyle(foreground(for: mode, isSelected: isSelected))
                if showsLabels {
                    Text(shortLabel(mode))
                        .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                        .foregroundStyle(foreground(for: mode, isSelected: isSelected))
                }
            }
            .frame(minWidth: showsLabels ? 0 : 28, minHeight: ModeAppearance.chipMinHeight)
            .padding(.horizontal, showsLabels ? 8 : 0)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(isSelected
                      ? AnyShapeStyle(ModeAppearance.tintFill(mode))
                      : AnyShapeStyle(hoveredMode == mode ? Color.primary.opacity(0.06) : Color.clear)))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(isSelected ? ModeAppearance.accent(mode) : Color.clear,
                              lineWidth: ModeAppearance.hairlineWidth))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous)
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

    /// 未选中：70% 主色中性灰；选中：语义色的极浅色调
    private func foreground(for mode: AppGestureConfig.Mode, isSelected: Bool) -> Color {
        isSelected ? ModeAppearance.onTint(mode) : ModeAppearance.secondaryText
    }

    private func shortLabel(_ mode: AppGestureConfig.Mode) -> String {
        switch mode {
        case .ignore:   return "无操作"
        case .minimize: return "最小化"
        case .close:    return "关闭"
        }
    }
}
