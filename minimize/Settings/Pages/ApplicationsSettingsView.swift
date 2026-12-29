//
//  ApplicationsSettingsView.swift
//  minimize
//

import SwiftUI
import AppKit

/// 应用程序设置页：为每个正在运行的 App 单独配置手势
struct ApplicationsSettingsView: View {
    @ObservedObject var gestureConfig: AppGestureConfig
    @State private var runningApps: [NSRunningApplication] = []

    var body: some View {
        Group {
            if runningApps.isEmpty {
                ContentUnavailableView {
                    Label("没有正在运行的应用", systemImage: "app.dashed")
                } description: {
                    Text("启动应用后，可在这里为它单独设置手势。")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    AppModeColumnHeader()

                    Rectangle()
                        .fill(Color.primary.opacity(0.08))
                        .frame(height: 1)
                        .padding(.horizontal, 20)

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(runningApps.enumerated()), id: \.element.processIdentifier) { index, app in
                                if index > 0 {
                                    Rectangle()
                                        .fill(Color.primary.opacity(0.07))
                                        .frame(height: 1)
                                        .padding(.horizontal, 20)
                                }
                                RunningAppRow(app: app, gestureConfig: gestureConfig)
                            }
                        }
                        .padding(.bottom, 8)
                    }
                    .frame(maxHeight: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear(perform: refresh)
        .onReceive(NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didLaunchApplicationNotification)) { _ in refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didTerminateApplicationNotification)) { _ in refresh() }
        .onReceive(NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didActivateApplicationNotification)) { _ in refresh() }
    }

    private func refresh() {
        runningApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.bundleIdentifier != nil }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
    }
}
