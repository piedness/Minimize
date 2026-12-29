//
//  ModeAppearance.swift
//  minimize
//

import SwiftUI
import AppKit

/// 设置页共用的配色与尺寸常量。
///
/// 配色取自设计稿（深色实测值）：
/// - 语义色只出现在**选中态描边**上（最小化 #EAB155 / 关闭 #EAABA7），底色是同色 17% 的暗调，
///   文字与图标用同色的极浅色调（#FAEDD7 / #FAEBEB），在暗调底上仍有 ≥7:1 对比度；
/// - 未选中项、行标签、脚注、帮助徽标统一用 **70% 主色**，不再用系统 `.secondary`（55%，深色下偏暗）；
/// - 轨道 / 卡片 / 徽标底色统一 6% 主色，细描边统一 0.5pt（Retina 下正好 1px）。
enum ModeAppearance {
    static let chipColumnWidth: CGFloat = 96
    static let chipMinHeight: CGFloat = 26

    /// 细描边线宽：0.5pt 在 Retina 下渲染为 1px
    static let hairlineWidth: CGFloat = 0.5

    /// 轨道底色：标签卡片、胶囊组轨道、帮助徽标共用
    static let trackFill = Color.primary.opacity(0.06)

    /// 次要文字与未选中图标：70% 主色（深色实测 #BFBFBF / #C1C1C1）
    static let secondaryText = Color.primary.opacity(0.7)

    /// 选中标签卡片描边：叠在 6% 卡片底上取 17.5% 主色，成品像素与设计稿 #595959 一致
    static let cardStroke = adaptive(light: NSColor(white: 0, alpha: 0.14),
                                     dark: NSColor(white: 1, alpha: 0.175))

    /// 辅助按钮描边：18% 主色
    static let actionStroke = adaptive(light: NSColor(white: 0, alpha: 0.18),
                                       dark: NSColor(white: 1, alpha: 0.18))

    /// 「已获得权限」对勾的绿色（深色实测 #AFCB7A）
    static let successGreen = adaptive(light: NSColor(srgbRed: 0.24, green: 0.56, blue: 0.14, alpha: 1),
                                       dark: NSColor(srgbRed: 0.686, green: 0.796, blue: 0.478, alpha: 1))

    /// 选中项描边色：语义色（无操作没有语义色，用 35% 主色的中性描边）
    static func accent(_ mode: AppGestureConfig.Mode) -> Color {
        switch mode {
        case .close:
            return adaptive(light: NSColor(srgbRed: 0.816, green: 0.271, blue: 0.231, alpha: 1),  // #D0453B
                           dark: NSColor(srgbRed: 0.918, green: 0.671, blue: 0.655, alpha: 1))   // #EAABA7
        case .minimize:
            return adaptive(light: NSColor(srgbRed: 0.761, green: 0.443, blue: 0.047, alpha: 1),  // #C2710C
                           dark: NSColor(srgbRed: 0.918, green: 0.694, blue: 0.333, alpha: 1))   // #EAB155
        case .ignore:
            return Color.primary.opacity(0.35)
        }
    }

    /// 选中项前景（图标 + 文字）：语义色的极浅色调，深色下接近白色、浅色下取暗调保证 ≥4.5:1
    static func onTint(_ mode: AppGestureConfig.Mode) -> Color {
        switch mode {
        case .close:
            return adaptive(light: NSColor(srgbRed: 0.639, green: 0.102, blue: 0.071, alpha: 1),  // #A31A12
                           dark: NSColor(srgbRed: 0.980, green: 0.922, blue: 0.922, alpha: 1))   // #FAEBEB
        case .minimize:
            return adaptive(light: NSColor(srgbRed: 0.541, green: 0.259, blue: 0.0, alpha: 1),    // #8A4200
                           dark: NSColor(srgbRed: 0.980, green: 0.929, blue: 0.843, alpha: 1))   // #FAEDD7
        case .ignore:
            return Color.primary
        }
    }

    /// 选中项底色：描边色 17% 叠在轨道上（深色实测 #554A3B / #554A48）
    static func tintFill(_ mode: AppGestureConfig.Mode) -> Color {
        switch mode {
        case .close, .minimize: return accent(mode).opacity(0.17)
        case .ignore:           return Color.primary.opacity(0.12)
        }
    }

    private static func adaptive(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
    }
}
