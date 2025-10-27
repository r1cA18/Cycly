//
//  ContentView.swift
//  Cycly
//
//  Created by Yamaguchi Ryo on 2025/10/27.
//

import SwiftUI
import SwiftData

/// メインのコンテンツビュー（iOS/iPadOS用）
/// 後のステップで本格的なUIを実装します
struct ContentView: View {
    var body: some View {
        VStack {
            Text("Cycly")
                .font(.largeTitle)
                .padding()

            Text("Pomodoro Timer App")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Text("🍅")
                .font(.system(size: 100))

            Spacer()

            Text("Coming Soon...")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding()
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Task.self, inMemory: true)
}
