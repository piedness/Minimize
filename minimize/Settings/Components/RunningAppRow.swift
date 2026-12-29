//
//  RunningAppRow.swift
//  minimize
//

import SwiftUI
import AppKit

/// 正在运行的 App 行：图标、名称与两列手势选择器。
/// 悬停在有单独配置的行上时，名称列右侧显示「重置」按钮，一键恢复为全局默认。
struct RunningAppRow: View {
    let app: NSRunningApplication
    @ObservedObject var gestureConfig: AppGestureConfig
    @State private var isHovering = false

    private var bundleID: String { app.bundleIdentifier ?? "" }
    private var appName: String { app.localizedName ?? "未知 App" }
    private var isCustomized: Bool { gestureConfig.isCustomized(for: bundleID) }

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                if let icon = app.icon {
                    Image(nsImage: icon)
                        .resizable()
                        .frame(width: 22, height: 22)
                } else {
                    Image(systemName: "app")
                        .font(.system(size: 16))
                        .foregroundStyle(.tertiary)
                        .frame(width: 22, height: 22)
                }

                Text(appName)
                    .font(.system(size: 13))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 8)

                if isHovering && isCustomized {
                    Button("重置") {
                        gestureConfig.reset(for: bundleID)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Color.primary.opacity(0.06)))
                    .help("恢复为全局默认")
                    .accessibilityLabel("将 \(appName) 重置为全局默认")
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ModeChips(
                selection: Binding(
                    get: { gestureConfig.singleClickMode(for: bundleID) },
                    set: { gestureConfig.setSingleClickMode($0, for: bundleID) }
                ),
                accessibilityTitle: "\(appName) 单击右键"
            )
            .frame(width: ModeAppearance.chipColumnWidth)

            ModeChips(
                selection: Binding(
                    get: { gestureConfig.doubleClickMode(for: bundleID) },
                    set: { gestureConfig.setDoubleClickMode($0, for: bundleID) }
                ),
                accessibilityTitle: "\(appName) 双击右键"
            )
            .frame(width: ModeAppearance.chipColumnWidth)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Color.primary.opacity(isHovering ? 0.05 : 0))
            .padding(.horizontal, 12))
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) { isHovering = hovering }
        }
    }
}
