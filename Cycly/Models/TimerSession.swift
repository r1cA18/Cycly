//
//  TimerSession.swift
//  Cycly
//
//  Created by Claude Code on 2025/10/27.
//

import Foundation

// MARK: - Timer State

/// タイマーの現在状態を表すenum
enum TimerState: String, Codable {
    case idle       // 未開始・アイドル状態
    case focus      // Focus Session中（集中作業）
    case rest       // Rest Session中（休憩）
    case paused     // 一時停止中
}

// MARK: - Timer Action

/// タイマーに対する操作を表すenum
/// すべての操作はTimerEventとして記録され、イベントログから状態を再計算します
enum TimerAction: String, Codable {
    case start                      // タイマー開始（Focus開始）
    case pause                      // 一時停止
    case resume                     // 再開
    case skip                       // 現在のセッションをスキップ
    case reset                      // リセット（すべての状態を初期化）
    case autoTransitionToRest       // Focus終了→Rest自動遷移
    case autoTransitionToIdle       // Rest終了→Idle自動遷移
}

// MARK: - Timer Event

/// タイマー操作のイベントを記録するstruct
/// イベントログベースの状態管理を実現します
struct TimerEvent: Codable, Identifiable {
    let id: UUID
    let action: TimerAction
    let timestamp: Date
    let selectedTaskId: UUID?

    init(action: TimerAction, selectedTaskId: UUID? = nil) {
        self.id = UUID()
        self.action = action
        self.timestamp = Date()
        self.selectedTaskId = selectedTaskId
    }
}

// MARK: - Timer Session

/// タイマーの現在のセッション状態を表すstruct
struct TimerSession {
    var state: TimerState
    var remainingSeconds: Int
    var selectedTaskId: UUID?

    // セッション時間の定数
    static let focusDuration = 25 * 60  // 25分 = 1500秒
    static let restDuration = 5 * 60    // 5分 = 300秒

    /// イベントログから現在の状態を計算する
    /// - Parameters:
    ///   - events: タイマー操作のイベントログ
    ///   - currentTime: 現在時刻（デフォルトはDate()）
    /// - Returns: 計算されたTimerSession
    static func calculateState(from events: [TimerEvent], at currentTime: Date = Date()) -> TimerSession {
        var state: TimerState = .idle
        var lastActionTime: Date?
        var accumulatedSeconds = 0
        var selectedTaskId: UUID?
        var currentSessionState: TimerState = .idle  // pauseから復帰する際の状態を保持

        // イベントを時系列順に処理
        for event in events.sorted(by: { $0.timestamp < $1.timestamp }) {
            switch event.action {
            case .start:
                state = .focus
                currentSessionState = .focus
                lastActionTime = event.timestamp
                accumulatedSeconds = 0
                selectedTaskId = event.selectedTaskId

            case .pause:
                // 現在時刻までの経過時間を累積
                if let lastTime = lastActionTime {
                    accumulatedSeconds += Int(event.timestamp.timeIntervalSince(lastTime))
                }
                state = .paused
                lastActionTime = nil

            case .resume:
                // 一時停止前の状態に戻る
                state = currentSessionState
                lastActionTime = event.timestamp

            case .skip:
                // 次のセッションへ遷移
                if state == .focus || state == .paused && currentSessionState == .focus {
                    state = .rest
                    currentSessionState = .rest
                } else {
                    state = .idle
                    currentSessionState = .idle
                }
                lastActionTime = event.timestamp
                accumulatedSeconds = 0

            case .reset:
                state = .idle
                currentSessionState = .idle
                lastActionTime = nil
                accumulatedSeconds = 0
                selectedTaskId = nil

            case .autoTransitionToRest:
                state = .rest
                currentSessionState = .rest
                lastActionTime = event.timestamp
                accumulatedSeconds = 0

            case .autoTransitionToIdle:
                state = .idle
                currentSessionState = .idle
                lastActionTime = nil
                accumulatedSeconds = 0
            }
        }

        // 現在時刻までの経過時間を加算（実行中の場合のみ）
        if let lastTime = lastActionTime, state != .paused {
            accumulatedSeconds += Int(currentTime.timeIntervalSince(lastTime))
        }

        // 残り時間を計算
        let totalDuration = (state == .focus || (state == .paused && currentSessionState == .focus))
            ? TimerSession.focusDuration
            : TimerSession.restDuration
        let remainingSeconds = max(0, totalDuration - accumulatedSeconds)

        return TimerSession(
            state: state,
            remainingSeconds: remainingSeconds,
            selectedTaskId: selectedTaskId
        )
    }
}
