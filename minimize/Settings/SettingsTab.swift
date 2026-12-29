//
//  SettingsTab.swift
//  minimize
//

import SwiftUI

/// 设置窗口顶部的标签页
enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case apps

    var id: Self { self }

    // MARK: - 头部与标签栏几何

    /// 顶部标题行高度：与红绿灯同高，标题在其中垂直居中。
    /// 隐藏标题栏后系统仍保留同高的顶部安全区，窗口总高度 = 根视图高度 + 该值
    static let titleBarHeight: CGFloat = 32
    /// 标签按钮宽度
    static let tabButtonWidth: CGFloat = 92
    /// 标签按钮高度
    static let tabButtonHeight: CGFloat = 54
    /// 标签之间的水平间距
    static let tabBarItemSpacing: CGFloat = 28
    /// 标签栏上内边距
    static let tabBarTopPadding: CGFloat = 2
    /// 标签栏下内边距
    static let tabBarBottomPadding: CGFloat = 12
    /// 头部总高度（标题行 + 标签栏），页面内容区高度由它推导
    static let headerHeight: CGFloat = titleBarHeight + tabBarTopPadding + tabButtonHeight + tabBarBottomPadding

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

    /// 每个标签页对应的窗口内容尺寸（配合 windowResizability(.contentSize) 自动调整窗口）
    var size: CGSize {
        switch self {
        case .general: return CGSize(width: 440, height: 376)
        case .apps:    return CGSize(width: 440, height: 424)
        }
    }

    /// 页面内容区高度：窗口高度扣除头部（标题行 + 标签栏）。
    /// 切换标签时页面按此高度固定布局，窗口高度变化期间只做裁剪、不重排页面内容
    var contentHeight: CGFloat { size.height - Self.headerHeight }
}
