//
//  Task.swift
//  Cycly
//
//  Created by Claude Code on 2025/10/27.
//

import Foundation
import SwiftData

/// ユーザーが管理するタスクのモデル
/// SwiftDataを使用してローカルに永続化し、CloudKitで同期します
@Model
final class Task {
    /// タスクの一意識別子
    @Attribute(.unique) var id: UUID

    /// タスク名
    var name: String

    /// 残り時間（分単位）
    /// Focus Sessionが実行されると、経過時間分減算されます
    var remainingMinutes: Int

    /// タスクが完了しているかどうか
    /// 残り時間が0以下になると自動的にtrueになります
    var isCompleted: Bool

    /// タスク作成日時
    var createdAt: Date

    /// タスク最終更新日時
    var updatedAt: Date

    /// イニシャライザ
    /// - Parameters:
    ///   - name: タスク名
    ///   - remainingMinutes: 残り時間（分単位）
    init(name: String, remainingMinutes: Int) {
        self.id = UUID()
        self.name = name
        self.remainingMinutes = remainingMinutes
        self.isCompleted = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
