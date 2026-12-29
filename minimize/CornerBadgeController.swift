//
//  CornerBadgeController.swift
//  macOSextension
//
//  Created by piednes on 2026-12-21.
//

import AppKit
import SwiftUI

/// 右上角徽标的浮层窗口控制器。
///
/// 统一管理一块透明浮层窗口，驱动完整的状态流转：
/// 悬停预览（preview）→ 右键按压（pressed）→ 结果反馈（result）→ 回到预览 / 退场（hidden）。
final class CornerBadgeController {
    private enum Timing {
        /// 结果反馈停留时长：回弹与光环播完后，再切回预览或退场
        static let resultHold: TimeInterval = 0.66
        /// 退场动画时长（与 SwiftUI 的 easeIn 时长匹配）
        static let dismiss: TimeInterval = 0.18
    }

    private let model = CornerBadgeModel()
    private var window: NSWindow?

    private var currentScreen: NSScreen?
    private var isPointerInside = false
    private var previewKind: CornerBadgeKind = .close
    private var currentPresentation: CornerBadgePresentation = .hidden

    private var resultWorkItem: DispatchWorkItem?
    private var dismissWorkItem: DispatchWorkItem?
    private var transitionGeneration = 0

    // MARK: - 对外接口

    /// 指针进入触发区：显示（或更新）悬停预览徽标
    func showPreview(on screen: NSScreen, kind: CornerBadgeKind) {
        isPointerInside = true
        previewKind = kind

        switch currentPresentation {
        case .result:
            // 结果反馈播放中：只记录新的预览内容与屏幕，播完后自动切回预览
            currentScreen = screen
            break
        case .preview, .pressed:
            repositionWindow(on: screen)
            if model.kind != kind { model.kind = kind }
        case .hidden:
            present(on: screen, presentation: .preview, kind: kind, pulse: true)
        }
    }

    /// 仅更新预览图标（例如动作执行后，前台 App 已切换）
    func updatePreviewKind(_ kind: CornerBadgeKind) {
        previewKind = kind
        guard currentPresentation == .preview || currentPresentation == .pressed else { return }
        if model.kind != kind { model.kind = kind }
    }

    /// 右键按下：立即进入按压态；若预览尚未显示（悬停意图延迟内点击）则直接以按压态出现。
    /// - Parameter kind: 传入新的预览图标（单击）；传 nil 时沿用当前预览
    ///   （双击的第二下只做按压回弹，图标切换留给结果反馈，避免图标在半途闪烁）
    func press(on screen: NSScreen, kind: CornerBadgeKind? = nil) {
        isPointerInside = true
        if let kind { previewKind = kind }
        resultWorkItem?.cancel()
        resultWorkItem = nil
        present(on: screen, presentation: .pressed, kind: previewKind, press: true)
    }

    /// 手势执行完毕：切换到结果图标并播放回弹与光环；
    /// 结束后若指针仍在触发区内则回到预览（为下一次操作做准备），否则退场。
    func showResult(_ kind: CornerBadgeKind, on screen: NSScreen) {
        resultWorkItem?.cancel()
        present(on: screen, presentation: .result, kind: kind, pulse: true, pop: true)

        let work = DispatchWorkItem { [weak self] in
            guard let self, self.currentPresentation == .result else { return }
            self.resultWorkItem = nil
            if self.isPointerInside, let screen = self.currentScreen {
                self.present(on: screen, presentation: .preview, kind: self.previewKind)
            } else {
                self.dismiss()
            }
        }
        resultWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Timing.resultHold, execute: work)
    }

    /// 指针离开触发区
    func hide() {
        isPointerInside = false
        // 结果反馈播放中不打断，播完后由 showResult 的收尾逻辑负责退场
        guard currentPresentation != .result else { return }
        dismiss()
    }

    /// 立即收起（暂停功能时使用）
    func hideImmediately() {
        isPointerInside = false
        resultWorkItem?.cancel()
        resultWorkItem = nil
        dismissWorkItem?.cancel()
        dismissWorkItem = nil
        transitionGeneration += 1
        currentPresentation = .hidden
        model.presentation = .hidden
        window?.orderOut(nil)
    }

    // MARK: - 状态流转

    private func present(on screen: NSScreen,
                         presentation: CornerBadgePresentation,
                         kind: CornerBadgeKind,
                         pulse: Bool = false,
                         pop: Bool = false,
                         press: Bool = false) {
        transitionGeneration += 1
        let generation = transitionGeneration
        dismissWorkItem?.cancel()
        dismissWorkItem = nil

        let isNewWindow = prepareWindow(on: screen)
        currentPresentation = presentation

        let apply = { [weak self] in
            guard let self, self.transitionGeneration == generation else { return }
            self.model.kind = kind
            self.model.presentation = presentation
            if pulse { self.model.pulseToken &+= 1 }
            if pop { self.model.popToken &+= 1 }
            if press { self.model.pressToken &+= 1 }
        }

        if isNewWindow {
            // 窗口刚创建：先让 SwiftUI 以隐藏态完成首帧布局，下一帧再触发入场动画
            DispatchQueue.main.async(execute: apply)
        } else {
            apply()
        }
    }

    private func dismiss() {
        resultWorkItem?.cancel()
        resultWorkItem = nil
        guard currentPresentation != .hidden else { return }

        transitionGeneration += 1
        let generation = transitionGeneration
        currentPresentation = .hidden
        model.presentation = .hidden

        dismissWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self,
                  self.transitionGeneration == generation,
                  self.currentPresentation == .hidden else { return }
            self.window?.orderOut(nil)
        }
        dismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Timing.dismiss, execute: work)
    }

    // MARK: - 窗口管理

    /// 准备浮层窗口并确保其可见；返回 true 表示窗口是本次新建的
    private func prepareWindow(on screen: NSScreen) -> Bool {
        let rect = windowRect(on: screen)
        if let window {
            if window.frame != rect { window.setFrame(rect, display: false) }
            currentScreen = screen
            if !window.isVisible { window.orderFrontRegardless() }
            return false
        }

        let window = NSWindow(contentRect: rect, styleMask: .borderless, backing: .buffered, defer: false)
        window.level = .screenSaver
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.isReleasedWhenClosed = false
        window.animationBehavior = .none
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]

        let host = NSHostingView(rootView: CornerBadgeView(model: model))
        host.frame = NSRect(origin: .zero, size: rect.size)
        host.autoresizingMask = [.width, .height]
        host.sizingOptions = []
        window.contentView = host

        self.window = window
        currentScreen = screen
        window.orderFrontRegardless()
        return true
    }

    private func repositionWindow(on screen: NSScreen) {
        currentScreen = screen
        guard let window else { return }
        let rect = windowRect(on: screen)
        if window.frame != rect { window.setFrame(rect, display: true) }
        if !window.isVisible { window.orderFrontRegardless() }
    }

    /// 浮层窗口位置：画布中心对准右上角徽标圆心
    private func windowRect(on screen: NSScreen) -> NSRect {
        let size = CornerBadgeMetrics.canvasSize
        let center = NSPoint(x: screen.frame.maxX - CornerBadgeMetrics.centerInset,
                             y: screen.frame.maxY - CornerBadgeMetrics.centerInset)
        return NSRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
    }
}
