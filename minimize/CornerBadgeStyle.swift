//
//  CornerBadgeStyle.swift
//  macOSextension
//
//  Created by piednes on 2026-12-21.
//

import SwiftUI

/// 右上角徽标的语义类型：既用于悬停时的动作预览，也用于执行后的结果反馈。
enum CornerBadgeKind: Equatable {
    case close
    case minimize
    case ignore
    /// 动作执行失败（例如未授予辅助功能权限）
    case denied

    init(mode: AppGestureConfig.Mode) {
        switch mode {
        case .close: self = .close
        case .minimize: self = .minimize
        case .ignore: self = .ignore
        }
    }

    /// 图标：关闭 × / 最小化 − / 无操作 举手 / 失败 警告
    var symbolName: String {
        switch self {
        case .close: return "xmark"
        case .minimize: return "minus"
        case .ignore: return "hand.raised.fill"
        case .denied: return "exclamationmark.triangle.fill"
        }
    }

    // MARK: - 配色
    // HUD 毛玻璃打底 + 语义色渐变 + 顶部高光 + 玻璃描边，保证在浅色与深色背景上都清晰可辨。

    var topTint: Color {
        switch self {
        case .close: return Color(red: 1.00, green: 0.38, blue: 0.33)
        case .minimize: return Color(red: 1.00, green: 0.78, blue: 0.30)
        case .ignore: return Color(white: 0.66)
        case .denied: return Color(red: 0.72, green: 0.73, blue: 0.76)
        }
    }

    var bottomTint: Color {
        switch self {
        case .close: return Color(red: 0.78, green: 0.07, blue: 0.05)
        case .minimize: return Color(red: 0.93, green: 0.48, blue: 0.03)
        case .ignore: return Color(white: 0.30)
        case .denied: return Color(red: 0.34, green: 0.35, blue: 0.38)
        }
    }

    var topTintOpacity: Double {
        switch self {
        case .close: return 0.82
        case .minimize: return 0.84
        case .ignore: return 0.72
        case .denied: return 0.82
        }
    }

    var bottomTintOpacity: Double {
        switch self {
        case .close: return 0.90
        case .minimize: return 0.90
        case .ignore: return 0.82
        case .denied: return 0.90
        }
    }

    /// 外发光颜色
    var glowColor: Color {
        switch self {
        case .close: return Color(red: 1.00, green: 0.23, blue: 0.19)
        case .minimize: return Color(red: 1.00, green: 0.62, blue: 0.10)
        case .ignore: return .black
        case .denied: return .black
        }
    }

    var glowOpacity: Double {
        switch self {
        case .close: return 0.34
        case .minimize: return 0.30
        case .ignore: return 0
        case .denied: return 0
        }
    }

    /// 光环脉冲颜色
    var ringColor: Color {
        switch self {
        case .close: return Color(red: 1.00, green: 0.36, blue: 0.31)
        case .minimize: return Color(red: 1.00, green: 0.72, blue: 0.24)
        case .ignore: return Color(white: 0.88)
        case .denied: return Color(white: 0.88)
        }
    }
}

/// 徽标几何：所有尺寸集中管理，保证「看得见的徽标范围」始终落在「实际生效的触发区」之内。
enum CornerBadgeMetrics {
    /// 徽标直径
    static let diameter: CGFloat = 36
    /// 徽标距屏幕上边缘 / 右边缘的留白
    static let edgeInset: CGFloat = 8
    /// 右上角触发区边长：完整包住徽标，并向屏幕角落延伸
    static let hitZoneSize: CGFloat = diameter + edgeInset
    /// 指针离开触发区时的额外宽容距离，避免边界抖动导致徽标反复闪烁
    static let exitSlack: CGFloat = 8
    /// 徽标圆心距屏幕上边缘 / 右边缘的距离
    static let centerInset: CGFloat = edgeInset + diameter / 2
    /// 承载光环与阴影的透明画布边长（浮层窗口尺寸）
    static let canvasSize: CGFloat = 88
}
