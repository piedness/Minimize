//
//  AppModeColumnHeader.swift
//  minimize
//

import SwiftUI

/// 应用程序列表的列头：单击右键 / 双击右键
struct AppModeColumnHeader: View {
    var body: some View {
        HStack(spacing: 12) {
            Spacer(minLength: 0)
            Text("单击右键")
                .frame(width: ModeAppearance.chipColumnWidth)
            Text("双击右键")
                .frame(width: ModeAppearance.chipColumnWidth)
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 20)
        .frame(height: 32)
    }
}
