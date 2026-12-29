//
//  CornerBadgeMetrics.swift
//  minimize
//
//  Created by piednes on 2026-12-21.
//

import CoreGraphics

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
