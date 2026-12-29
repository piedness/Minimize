//
//  CornerBadgeModel.swift
//  minimize
//
//  Created by piednes on 2026-12-21.
//

import Combine

/// 徽标所处的交互阶段
enum CornerBadgePresentation: Equatable {
    /// 不在屏幕上
    case hidden
    /// 悬停预览：显示单击右键将执行的动作
    case preview
    /// 右键按下：轻微下压，给出即时反馈
    case pressed
    /// 手势已执行：图标切换为结果，并回弹、扩散光环
    case result
}

/// 驱动徽标视图的状态容器（由 CornerBadgeController 更新）
final class CornerBadgeModel: ObservableObject {
    @Published var kind: CornerBadgeKind = .close
    @Published var presentation: CornerBadgePresentation = .hidden
    /// 光环脉冲计数：入场与执行结果时各 +1
    @Published var pulseToken: Int = 0
    /// 结果回弹计数
    @Published var popToken: Int = 0
    /// 按压回弹计数
    @Published var pressToken: Int = 0
}
