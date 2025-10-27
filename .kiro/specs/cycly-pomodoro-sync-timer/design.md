# Design Document

## Overview

Cyclyは、SwiftUIとSwiftDataを使用したクロスプラットフォーム（macOS/iOS/iPadOS）のポモドーロタイマーアプリケーションです。NSUbiquitousKeyValueStoreとCloudKitを活用し、複数デバイス間でタイマー状態とタスクデータをリアルタイムに同期します。

### 設計の主要原則

1. **シンプルさ優先**: MVPとして最小限の機能に絞り、複雑な機能は将来の拡張として残す
2. **リアルタイム同期**: デバイス間でタイマー状態を即座に反映し、シームレスな体験を提供
3. **プラットフォーム最適化**: Macはメニューバー、iOS/iPadOSはメイン画面という各プラットフォームに適したUI
4. **データ整合性**: タイムスタンプベースの競合解決で、シンプルかつ確実な同期を実現

## Architecture

### アーキテクチャパターン

MVVM（Model-View-ViewModel）パターンを採用し、SwiftUIの宣言的UIと組み合わせます。

```mermaid
graph TB
    subgraph "View Layer"
        MacMenu[Mac MenuBarExtra]
        iOSView[iOS/iPadOS Main View]
    end
    
    subgraph "ViewModel Layer"
        TimerVM[TimerViewModel]
        TaskVM[TaskViewModel]
    end
    
    subgraph "Model Layer"
        TimerModel[Timer Model]
        TaskModel[Task Model]
    end
    
    subgraph "Service Layer"
        TimerService[TimerService]
        SyncService[SyncService]
    end
    
    subgraph "Data Layer"
        SwiftData[(SwiftData)]
        KVStore[(NSUbiquitousKeyValueStore)]
        CloudKit[(CloudKit)]
    end
    
    MacMenu --> TimerVM
    MacMenu --> TaskVM
    iOSView --> TimerVM
    iOSView --> TaskVM
    
    TimerVM --> TimerService
    TaskVM --> TaskModel
    
    TimerService --> TimerModel
    TimerService --> SyncService
    
    TaskModel --> SwiftData
    TaskModel --> CloudKit
    
    SyncService --> KVStore
    SyncService --> CloudKit
```

### レイヤー構成

1. **View Layer**: SwiftUIビュー（プラットフォーム固有UI）
2. **ViewModel Layer**: ビジネスロジックと状態管理
3. **Model Layer**: データモデル定義
4. **Service Layer**: タイマー制御と同期ロジック
5. **Data Layer**: 永続化とクラウド同期

## Components and Interfaces

### 1. Timer Model

タイマーの状態を表現するモデル。操作ログベースで同期します。

```swift
enum TimerState: String, Codable {
    case idle       // 未開始
    case focus      // Focus中
    case rest       // Rest中
    case paused     // 一時停止中
}

enum TimerAction: String, Codable {
    case start      // タイマー開始（Focus開始）
    case pause      // 一時停止
    case resume     // 再開
    case skip       // スキップ
    case reset      // リセット
    case autoTransitionToRest   // Focus終了→Rest自動遷移
    case autoTransitionToIdle   // Rest終了→Idle自動遷移
}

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

struct TimerSession {
    var state: TimerState
    var remainingSeconds: Int
    var selectedTaskId: UUID?
    
    static let focusDuration = 25 * 60  // 25分
    static let restDuration = 5 * 60    // 5分
    
    // イベントログから現在の状態を計算
    static func calculateState(from events: [TimerEvent], at currentTime: Date = Date()) -> TimerSession
}
```

### 2. Task Model

SwiftDataを使用したタスクモデル。

```swift
import SwiftData

@Model
final class Task {
    @Attribute(.unique) var id: UUID
    var name: String
    var remainingMinutes: Int
    var isCompleted: Bool
    var createdAt: Date
    var updatedAt: Date
    
    init(name: String, remainingMinutes: Int) {
        self.id = UUID()
        self.name = name
        self.remainingMinutes = remainingMinutes
        self.isCompleted = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
```

### 3. TimerService

タイマーのコアロジックを管理するサービス。操作ログベースで状態を管理します。

```swift
@Observable
final class TimerService {
    private(set) var session: TimerSession
    private(set) var events: [TimerEvent] = []
    private var timer: Timer?
    private let syncService: SyncService
    
    // タイマー操作（すべてイベントとして記録）
    func start(taskId: UUID?)
    func pause()
    func resume()
    func skip()
    func reset()
    
    // 内部処理
    private func tick()
    private func addEvent(_ action: TimerAction, taskId: UUID? = nil)
    private func recalculateState()
    private func updateTaskProgress()
}
```

**主要メソッドの責務:**

- `start(taskId:)`: 開始イベントを記録し、Focus Sessionを開始
- `pause()`: 一時停止イベントを記録
- `resume()`: 再開イベントを記録
- `skip()`: スキップイベントを記録し、次のセッションへ遷移
- `reset()`: リセットイベントを記録し、すべての状態を初期化
- `tick()`: 1秒ごとに呼ばれ、イベントログから現在の状態を再計算
- `addEvent()`: イベントを追加し、SyncServiceに同期を依頼
- `recalculateState()`: イベントログから現在のTimerSessionを計算
- `updateTaskProgress()`: Focus中に選択中タスクの残り時間を減算

**イベントログからの状態計算ロジック:**

```swift
static func calculateState(from events: [TimerEvent], at currentTime: Date) -> TimerSession {
    var state: TimerState = .idle
    var lastActionTime: Date?
    var accumulatedSeconds = 0
    var selectedTaskId: UUID?
    
    // イベントを時系列順に処理
    for event in events.sorted(by: { $0.timestamp < $1.timestamp }) {
        switch event.action {
        case .start:
            state = .focus
            lastActionTime = event.timestamp
            accumulatedSeconds = 0
            selectedTaskId = event.selectedTaskId
            
        case .pause:
            if let lastTime = lastActionTime {
                accumulatedSeconds += Int(event.timestamp.timeIntervalSince(lastTime))
            }
            state = .paused
            lastActionTime = nil
            
        case .resume:
            state = .focus  // または前の状態に戻る
            lastActionTime = event.timestamp
            
        case .skip:
            // 次のセッションへ
            if state == .focus {
                state = .rest
            } else {
                state = .idle
            }
            lastActionTime = event.timestamp
            accumulatedSeconds = 0
            
        case .reset:
            state = .idle
            lastActionTime = nil
            accumulatedSeconds = 0
            selectedTaskId = nil
            
        case .autoTransitionToRest:
            state = .rest
            lastActionTime = event.timestamp
            accumulatedSeconds = 0
            
        case .autoTransitionToIdle:
            state = .idle
            lastActionTime = nil
            accumulatedSeconds = 0
        }
    }
    
    // 現在時刻までの経過時間を加算
    if let lastTime = lastActionTime, state != .paused {
        accumulatedSeconds += Int(currentTime.timeIntervalSince(lastTime))
    }
    
    // 残り時間を計算
    let totalDuration = state == .focus ? TimerSession.focusDuration : TimerSession.restDuration
    let remainingSeconds = max(0, totalDuration - accumulatedSeconds)
    
    return TimerSession(
        state: state,
        remainingSeconds: remainingSeconds,
        selectedTaskId: selectedTaskId
    )
}
```

### 4. SyncService

デバイス間同期を管理するサービス。イベントログを同期します。

```swift
final class SyncService {
    private let kvStore = NSUbiquitousKeyValueStore.default
    private var modelContext: ModelContext
    
    // イベントログの同期
    func syncEvents(_ events: [TimerEvent])
    func observeEventChanges(handler: @escaping ([TimerEvent]) -> Void)
    
    // タスクデータの同期（CloudKit経由）
    func syncTasks()
    
    // イベントログのマージ
    private func mergeEvents(local: [TimerEvent], remote: [TimerEvent]) -> [TimerEvent]
}
```

**同期戦略:**

- **イベントログ**: NSUbiquitousKeyValueStoreで即座に同期（数秒以内）
  - イベントの配列をJSON形式でシリアライズして保存
  - 各デバイスで受信したイベントをローカルログとマージ
  - タイムスタンプとUUIDで重複を排除
- **タスクデータ**: SwiftData + CloudKitで自動同期
- **競合解決**: イベントログは追記のみなので競合が発生しにくい
  - 同じUUIDのイベントは1つだけ保持（重複排除）
  - タイムスタンプ順にソートして状態を再計算

**イベントログのマージロジック:**

```swift
private func mergeEvents(local: [TimerEvent], remote: [TimerEvent]) -> [TimerEvent] {
    // ローカルとリモートのイベントを結合
    let allEvents = local + remote
    
    // UUIDで重複を排除（Dictionaryを使用）
    var uniqueEvents: [UUID: TimerEvent] = [:]
    for event in allEvents {
        uniqueEvents[event.id] = event
    }
    
    // タイムスタンプ順にソート
    return uniqueEvents.values.sorted { $0.timestamp < $1.timestamp }
}
```

### 5. TimerViewModel

タイマーUIの状態管理。

```swift
@Observable
final class TimerViewModel {
    private let timerService: TimerService
    
    var state: TimerState { timerService.session.state }
    var remainingTime: String { formatTime(timerService.session.remainingSeconds) }
    var isRunning: Bool { state == .focus || state == .rest }
    var isPaused: Bool { state == .paused }
    
    func startTimer()
    func pauseTimer()
    func resumeTimer()
    func skipSession()
    func resetTimer()
    
    private func formatTime(_ seconds: Int) -> String
}
```

### 6. TaskViewModel

タスク管理UIの状態管理。

```swift
@Observable
final class TaskViewModel {
    private var modelContext: ModelContext
    @Query private var tasks: [Task]
    
    var selectedTask: Task?
    
    func createTask(name: String, remainingMinutes: Int)
    func updateTask(_ task: Task, name: String?, remainingMinutes: Int?)
    func deleteTask(_ task: Task)
    func selectTask(_ task: Task)
    func markTaskAsCompleted(_ task: Task)
}
```

## Data Models

### SwiftData Schema

```swift
// ModelContainer設定
let schema = Schema([
    Task.self
])

let modelConfiguration = ModelConfiguration(
    schema: schema,
    isStoredInMemoryOnly: false,
    cloudKitDatabase: .automatic  // CloudKit自動同期
)

let container = try ModelContainer(
    for: schema,
    configurations: [modelConfiguration]
)
```

### NSUbiquitousKeyValueStore Keys

```swift
enum SyncKeys {
    static let timerEvents = "timer_events"  // [TimerEvent]のJSON配列
}
```

## User Interface Design

### Mac UI（MenuBarExtra）

```swift
@main
struct CyclyApp: App {
    @State private var timerViewModel: TimerViewModel
    @State private var taskViewModel: TaskViewModel
    
    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView(
                timerViewModel: timerViewModel,
                taskViewModel: taskViewModel
            )
        } label: {
            MenuBarIconView(state: timerViewModel.state)
        }
    }
}
```

**MenuBarContentView構成:**
- タイマー表示エリア（状態、残り時間）
- 操作ボタン（開始/一時停止、スキップ、リセット）
- タスクリスト
- タスク追加/編集UI

### iOS/iPadOS UI

```swift
struct ContentView: View {
    @State private var timerViewModel: TimerViewModel
    @State private var taskViewModel: TaskViewModel
    
    var body: some View {
        NavigationStack {
            VStack {
                TimerDisplayView(viewModel: timerViewModel)
                TimerControlsView(viewModel: timerViewModel)
                Divider()
                TaskListView(viewModel: taskViewModel)
            }
            .navigationTitle("Cycly")
        }
    }
}
```

**画面構成:**
- `TimerDisplayView`: 大きな円形タイマー表示
- `TimerControlsView`: 操作ボタン群
- `TaskListView`: タスク一覧とCRUD操作

## Synchronization Flow

### タイマー操作時の同期フロー（イベントログベース）

```mermaid
sequenceDiagram
    participant User
    participant UI
    participant TimerVM
    participant TimerService
    participant SyncService
    participant KVStore
    participant OtherDevice
    
    User->>UI: タイマー開始
    UI->>TimerVM: startTimer()
    TimerVM->>TimerService: start()
    TimerService->>TimerService: イベント作成（action: .start）
    TimerService->>TimerService: events.append(newEvent)
    TimerService->>SyncService: syncEvents(events)
    SyncService->>KVStore: イベントログを保存
    KVStore-->>OtherDevice: 変更通知（数秒以内）
    OtherDevice->>SyncService: 変更を検知
    SyncService->>SyncService: mergeEvents()
    SyncService->>TimerService: マージ済みイベントを渡す
    TimerService->>TimerService: recalculateState()
    TimerService->>UI: UI更新
```

### 状態再計算の流れ

```mermaid
graph LR
    A[イベントログ] --> B[時系列順にソート]
    B --> C[各イベントを順次処理]
    C --> D[現在時刻までの経過時間を計算]
    D --> E[残り時間を算出]
    E --> F[TimerSession生成]
```

### タスク作成時の同期フロー

```mermaid
sequenceDiagram
    participant User
    participant UI
    participant TaskVM
    participant SwiftData
    participant CloudKit
    participant OtherDevice
    
    User->>UI: タスク作成
    UI->>TaskVM: createTask()
    TaskVM->>SwiftData: insert(task)
    SwiftData->>CloudKit: 自動同期
    CloudKit-->>OtherDevice: プッシュ通知
    OtherDevice->>SwiftData: fetch更新
    OtherDevice->>UI: UI更新
```

## Error Handling

### 同期エラー処理

MVPでは最小限のエラーハンドリングを実装します。

```swift
enum SyncError: Error {
    case kvStoreUnavailable
    case cloudKitUnavailable
    case conflictResolutionFailed
}

// エラー時の動作
// 1. ローカルデータを保持し続ける
// 2. バックグラウンドで自動リトライ
// 3. ユーザーには通知しない（MVPでは）
```

### データ整合性

```swift
// タイマー状態の復元時（イベントログベース）
func restoreTimerState() {
    // ローカルとリモートのイベントログをマージ
    let localEvents = loadLocalEvents()
    let remoteEvents = loadRemoteEvents()
    let mergedEvents = mergeEvents(local: localEvents, remote: remoteEvents)
    
    // マージ済みイベントから現在の状態を計算
    let currentSession = TimerSession.calculateState(from: mergedEvents, at: Date())
    
    // 状態を適用
    self.events = mergedEvents
    self.session = currentSession
}
```

**イベントログベースのメリット:**

1. **正確な時間計算**: 各デバイスのローカル時刻で相対時間を計算するため、時刻のズレに強い
2. **競合解決が不要**: イベントは追記のみで、UUIDで重複排除するだけ
3. **デバッグが容易**: 操作履歴が残るため、問題の追跡が簡単
4. **バックグラウンド復帰に強い**: 常にイベントログから再計算するため、整合性が保たれる

## Testing Strategy

MVPでは手動テストを中心に、コア機能のユニットテストを最小限実装します。

### テスト対象

1. **TimerService**: タイマーロジックの単体テスト
   - 状態遷移（Idle → Focus → Rest → Idle）
   - 一時停止/再開
   - スキップ/リセット

2. **SyncService**: 競合解決ロジックのテスト
   - タイムスタンプベースの競合解決
   - データのシリアライズ/デシリアライズ

3. **Task Model**: SwiftDataの基本操作
   - CRUD操作
   - 残り時間の減算

### 手動テストシナリオ

1. **デバイス間同期**:
   - Mac/iPhone両方でアプリを起動
   - 一方でタイマー開始 → 他方で状態が反映されることを確認
   - タスク作成 → 他方で表示されることを確認

2. **タイマー動作**:
   - Focus 25分 → Rest 5分の自動遷移
   - 一時停止 → 再開で残り時間が保持される
   - スキップで次のセッションへ移行

3. **タスク連携**:
   - タスク選択してFocus実行 → 残り時間が減る
   - タスクが0分になったら完了状態になる

## Performance Considerations

### タイマー精度

```swift
// Timer.scheduledTimerを使用（1秒間隔）
timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
    self?.tick()
}

// バックグラウンド時の対応
// - startTimeを記録し、フォアグラウンド復帰時に経過時間を計算
// - 残り時間を再計算して整合性を保つ
```

### 同期頻度

- **イベントログ**: 操作発生時のみ同期（開始/一時停止/スキップ/リセット/自動遷移）
- **タスクデータ**: SwiftDataの自動同期に任せる
- **Tick更新**: 毎秒のtickでは同期しない（ローカルで再計算するだけ）

**イベントログのサイズ管理:**

- 古いイベント（例: 24時間以上前）は定期的に削除
- リセット操作時に過去のイベントをクリア
- 最大イベント数を制限（例: 100件）

### メモリ管理

- ViewModelは`@Observable`マクロで自動的にメモリ管理
- Timerは`weak self`で循環参照を防止
- SwiftDataのクエリは遅延評価で効率的

## Platform-Specific Considerations

### macOS

- **MenuBarExtra**: macOS 13+で利用可能
- **バックグラウンド実行**: メニューバーアプリは常駐可能
- **ウィンドウなし**: Dockアイコンを非表示に設定

```swift
// Info.plist設定
LSUIElement = true  // Dockアイコンを非表示
```

### iOS/iPadOS

- **バックグラウンド制限**: タイマーはstartTimeベースで計算
- **Scene管理**: ScenePhaseでフォアグラウンド復帰を検知
- **ダークモード**: 自動対応（SwiftUIのデフォルト動作）

```swift
@Environment(\.scenePhase) private var scenePhase

.onChange(of: scenePhase) { oldPhase, newPhase in
    if newPhase == .active {
        timerService.recalculateRemainingTime()
    }
}
```

## Technology Stack Summary

| 技術 | 用途 | 理由 |
|------|------|------|
| SwiftUI | UI構築 | 宣言的UI、クロスプラットフォーム対応 |
| SwiftData | データ永続化 | モダンなAPI、CloudKit統合が容易 |
| CloudKit | タスクデータ同期 | Apple純正、追加コストなし |
| NSUbiquitousKeyValueStore | タイマー状態同期 | 軽量データの即座な同期に最適 |
| Observation Framework | 状態管理 | iOS 17+の新しいリアクティブフレームワーク |
| MenuBarExtra | Mac UI | メニューバー常駐アプリに最適 |

## Future Considerations

MVP完成後に追加予定の機能に関する設計上の考慮事項：

### 通知機能
- `UserNotifications`フレームワークを使用
- バックグラウンドでのローカル通知スケジューリング

### ウィジェット
- `WidgetKit`でホーム画面ウィジェット
- `App Intents`でウィジェットからの操作
- `ActivityKit`でLive Activities（iOS 16.1+）

### セッション履歴
- 新しい`SessionHistory`モデルをSwiftDataに追加
- 日別/週別の集計ビュー

### 設定画面
- `@AppStorage`で設定値を保存
- NSUbiquitousKeyValueStoreで設定も同期

## Implementation Notes

### 開発環境要件

- Xcode 15.0+
- macOS 14.0+ / iOS 17.0+ / iPadOS 17.0+
- Swift 5.9+
- Apple Developer Program（CloudKit使用のため）

### プロジェクト構成

```
Cycly/
├── App/
│   ├── CyclyApp.swift
│   └── AppDelegate.swift (macOS用)
├── Models/
│   ├── Task.swift
│   └── TimerSession.swift
├── Services/
│   ├── TimerService.swift
│   └── SyncService.swift
├── ViewModels/
│   ├── TimerViewModel.swift
│   └── TaskViewModel.swift
├── Views/
│   ├── Mac/
│   │   ├── MenuBarContentView.swift
│   │   └── MenuBarIconView.swift
│   └── iOS/
│       ├── ContentView.swift
│       ├── TimerDisplayView.swift
│       ├── TimerControlsView.swift
│       └── TaskListView.swift
└── Utilities/
    ├── TimeFormatter.swift
    └── Constants.swift
```

### CloudKit設定

1. Xcodeで「Signing & Capabilities」を開く
2. 「+ Capability」から「iCloud」を追加
3. 「CloudKit」にチェック
4. コンテナを作成または選択
5. 「Background Modes」を追加し、「Remote notifications」にチェック

### 開発の優先順位

1. **Phase 1**: タイマーコアロジック（TimerService、TimerSession）
2. **Phase 2**: タスク管理（Task Model、TaskViewModel）
3. **Phase 3**: ローカルUI（Mac/iOS両方）
4. **Phase 4**: 同期機能（SyncService、NSUbiquitousKeyValueStore）
5. **Phase 5**: 統合テストとバグ修正
