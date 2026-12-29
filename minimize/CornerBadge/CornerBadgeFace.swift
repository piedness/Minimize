//
//  CornerBadgeFace.swift
//  minimize
//
//  Created by piednes on 2026-12-21.
//

import SwiftUI
import AppKit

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
