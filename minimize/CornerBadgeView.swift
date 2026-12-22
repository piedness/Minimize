//
//  CornerBadgeView.swift
//  macOSextension
//
//  Created by piednes on 2026-12-21.
//

import SwiftUI
import AppKit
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

/// 右上角玻璃徽标：负责全部视觉与动效
struct CornerBadgeView: View {
    @ObservedObject var model: CornerBadgeModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 与缩放弹簧分开控制透明度，让徽标在入场时更快「实体化」
    @State private var contentOpacity: Double = 0

    private var isVisible: Bool { model.presentation != .hidden }
    private var isPressed: Bool { model.presentation == .pressed }

    var body: some View {
        ZStack {
            // 开启「减弱动态效果」时不播放光环，仅保留淡入淡出
            if !reduceMotion {
                ring
            }
            badge
        }
        .frame(width: CornerBadgeMetrics.canvasSize, height: CornerBadgeMetrics.canvasSize)
        .onAppear { contentOpacity = isVisible ? 1 : 0 }
        .onChange(of: isVisible) { _, visible in
            withAnimation(visible ? .easeOut(duration: 0.12) : .easeIn(duration: 0.14)) {
                contentOpacity = visible ? 1 : 0
            }
        }
    }

    // MARK: - 徽标本体

    private var badge: some View {
        let reduce = reduceMotion
        return CornerBadgeFace(kind: model.kind, glyphVisible: isVisible, reduceMotion: reduceMotion)
            .scaleEffect(reduceMotion ? 1 : badgeScale)
            .offset(reduceMotion ? .zero : badgeOffset)
            .opacity(contentOpacity)
            .brightness(isPressed && !reduceMotion ? 0.05 : 0)
            // 入场：带轻微回弹的弹簧；退场：向屏幕角落收拢并淡出
            .animation(isVisible ? .spring(response: 0.36, dampingFraction: 0.64) : .easeIn(duration: 0.16),
                       value: isVisible)
            .animation(.spring(response: 0.20, dampingFraction: 0.72), value: isPressed)
            // 结果反馈：0.94 → 1.06 → 1.0 的回弹
            .keyframeAnimator(initialValue: PopKeyframes(), trigger: model.popToken) { content, value in
                content.scaleEffect(reduce ? 1 : value.scale)
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    CubicKeyframe(0.94, duration: 0.001)
                    // 瞬间下压后从静止开始回弹，避免把瞬时速度带进弹簧
                    SpringKeyframe(1.06, spring: .snappy(duration: 0.20, extraBounce: 0.12), startVelocity: 0)
                    SpringKeyframe(1.0, spring: .smooth(duration: 0.22), startVelocity: 0)
                }
            }
            // 每次右键按下都给出一次快速下压回弹（双击的第二下同样有反馈）
            .keyframeAnimator(initialValue: PressKeyframes(), trigger: model.pressToken) { content, value in
                content.scaleEffect(reduce ? 1 : value.scale)
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    LinearKeyframe(0.90, duration: 0.001)
                    SpringKeyframe(1.0, spring: Spring(response: 0.24, dampingRatio: 0.60), startVelocity: 0)
                }
            }
    }

    private var badgeScale: CGFloat {
        guard isVisible else { return 0.56 }
        return isPressed ? 0.86 : 1.0
    }

    /// 退场时朝屏幕右上角收拢
    private var badgeOffset: CGSize {
        guard isVisible else { return CGSize(width: 5, height: -5) }
        return .zero
    }

    // MARK: - 光环脉冲

    private var ring: some View {
        Circle()
            .stroke(model.kind.ringColor, lineWidth: 1.6)
            .frame(width: CornerBadgeMetrics.diameter, height: CornerBadgeMetrics.diameter)
            .keyframeAnimator(initialValue: RingKeyframes(), trigger: model.pulseToken) { content, value in
                content.scaleEffect(value.scale).opacity(value.opacity)
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    CubicKeyframe(0.92, duration: 0.001)
                    CubicKeyframe(1.0, duration: 0.14)
                    CubicKeyframe(1.44, duration: 0.40)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(0.0, duration: 0.001)
                    // 让徽标先「实体化」，光环稍后扩散
                    LinearKeyframe(0.0, duration: 0.035)
                    LinearKeyframe(0.58, duration: 0.045)
                    LinearKeyframe(0.0, duration: 0.46)
                }
            }
            .allowsHitTesting(false)
    }
}

// MARK: - 徽标外观

/// 徽标正面：HUD 毛玻璃 + 语义色渐变 + 顶部高光 + 玻璃描边 + 图标
struct CornerBadgeFace: View {
    let kind: CornerBadgeKind
    var glyphVisible: Bool = true
    var reduceMotion: Bool = false

    var body: some View {
        ZStack {
            BadgeBackdrop()
            tintLayer
            glyph
        }
        .frame(width: CornerBadgeMetrics.diameter, height: CornerBadgeMetrics.diameter)
        .clipShape(Circle())
        .shadow(color: kind.glowColor.opacity(kind.glowOpacity), radius: 9, y: 3)
        .shadow(color: .black.opacity(0.34), radius: 5, y: 2)
        .animation(.easeInOut(duration: 0.18), value: kind)
    }

    /// 语义色渐变 + 顶部高光 + 玻璃描边
    private var tintLayer: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [kind.topTint.opacity(kind.topTintOpacity),
                                 kind.bottomTint.opacity(kind.bottomTintOpacity)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.42), .white.opacity(0)],
                        center: UnitPoint(x: 0.5, y: 0.08),
                        startRadius: 0,
                        endRadius: 28
                    )
                )
            Circle()
                .strokeBorder(rimGradient, lineWidth: 1)
        }
    }

    /// 左上受光、右下收暗的玻璃描边，让徽标在浅色背景上也有清晰轮廓
    private var rimGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: .white.opacity(0.85), location: 0.0),
                .init(color: .white.opacity(0.16), location: 0.38),
                .init(color: .white.opacity(0.04), location: 0.62),
                .init(color: .black.opacity(0.30), location: 1.0),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var glyph: some View {
        Image(systemName: kind.symbolName)
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.30), radius: 1, y: 0.5)
            .contentTransition(.symbolEffect(.replace))
            // 图标略微滞后于底座，边旋转边放大「落位」
            .scaleEffect(reduceMotion || glyphVisible ? 1 : 0.25)
            .rotationEffect(.degrees(reduceMotion || glyphVisible ? 0 : -70))
            .opacity(glyphVisible ? 1 : 0)
            .animation(glyphVisible
                       ? .spring(response: 0.42, dampingFraction: 0.56).delay(0.045)
                       : .easeIn(duration: 0.10),
                       value: glyphVisible)
    }
}

/// 透明窗口下采样窗口背后的真实桌面内容，让徽标像悬浮在屏幕之上的玻璃按键
private struct BadgeBackdrop: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

// MARK: - 关键帧状态

private struct RingKeyframes {
    var scale: CGFloat = 0.92
    var opacity: Double = 0
}

private struct PopKeyframes {
    var scale: CGFloat = 1.0
}

private struct PressKeyframes {
    var scale: CGFloat = 1.0
}
