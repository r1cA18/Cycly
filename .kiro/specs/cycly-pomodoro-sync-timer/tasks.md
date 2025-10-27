# Implementation Plan

- [ ] 1. プロジェクトセットアップとコアモデル実装
  - Xcodeプロジェクトを作成（iOS/macOSマルチプラットフォーム）
  - SwiftDataとCloudKitのCapabilityを設定
  - `TimerState`、`TimerAction`、`TimerEvent`、`TimerSession`の各enumとstructを実装
  - `Task`モデルをSwiftDataの`@Model`として実装
  - _Requirements: 1.1, 1.2, 3.1, 3.2, 7.1_

- [ ] 2. TimerSessionの状態計算ロジック実装
  - `TimerSession.calculateState(from:at:)`メソッドを実装
  - イベントログを時系列順に処理し、各アクションに応じた状態遷移を実装
  - 現在時刻までの経過時間を計算し、残り時間を算出するロジックを実装
  - _Requirements: 1.1, 1.2, 1.4, 1.5, 2.1, 2.2, 2.3, 2.4_

- [ ] 3. TimerService実装
  - `TimerService`クラスを`@Observable`として作成
  - イベント記録メソッド（`start()`, `pause()`, `resume()`, `skip()`, `reset()`）を実装
  - `Timer`を使用した1秒ごとの`tick()`処理を実装
  - `addEvent()`でイベントをローカルログに追加し、`recalculateState()`で状態を更新
  - Focus終了時の自動Rest遷移、Rest終了時の自動Idle遷移を実装
  - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 2.1, 2.2, 2.3, 2.4, 2.5_

- [ ] 4. SyncService実装
  - `SyncService`クラスを作成
  - `NSUbiquitousKeyValueStore`を使用したイベントログの保存/読み込みを実装
  - イベントログのJSON シリアライズ/デシリアライズを実装
  - `mergeEvents()`でローカルとリモートのイベントをマージ（UUID重複排除、タイムスタンプソート）
  - `observeEventChanges()`でKVStoreの変更を監視し、コールバックを実行
  - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5_

- [ ] 5. TimerServiceとSyncServiceの統合
  - `TimerService`に`SyncService`を注入
  - イベント追加時に`SyncService.syncEvents()`を呼び出し
  - `SyncService`からのイベント変更通知を受け取り、`recalculateState()`を実行
  - アプリ起動時にローカルとリモートのイベントをマージして状態を復元
  - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5, 7.3_

- [ ] 6. タスク管理機能実装
  - `TaskViewModel`を`@Observable`として作成
  - SwiftDataの`ModelContext`を使用したCRUD操作を実装
  - `createTask()`, `updateTask()`, `deleteTask()`, `selectTask()`を実装
  - タスクの残り時間が0以下になったら`isCompleted`をtrueにする処理を実装
  - _Requirements: 3.1, 3.2, 3.4, 3.5, 3.6, 7.1, 7.4_

- [ ] 7. タスクとタイマーの連携実装
  - `TimerService`に`updateTaskProgress()`メソッドを実装
  - Focus中に選択中タスクの残り時間を経過時間分減算
  - `tick()`内で定期的に`updateTaskProgress()`を呼び出し
  - タスクの残り時間が0以下になったら完了状態に更新
  - _Requirements: 3.3, 3.6_

- [ ] 8. TimerViewModel実装
  - `TimerViewModel`を`@Observable`として作成
  - `TimerService`を注入し、状態を公開
  - `startTimer()`, `pauseTimer()`, `resumeTimer()`, `skipSession()`, `resetTimer()`を実装
  - `formatTime()`で秒数を「MM:SS」形式に変換
  - 計算プロパティ（`isRunning`, `isPaused`等）を実装
  - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5_

- [ ] 9. SwiftDataとCloudKitのセットアップ
  - `ModelContainer`を作成し、`Task`スキーマを登録
  - `ModelConfiguration`でCloudKit自動同期を有効化（`.automatic`）
  - `CyclyApp`で`ModelContainer`を作成し、環境に注入
  - _Requirements: 4.2, 7.1, 7.4_

- [ ] 10. Mac UI実装（MenuBarExtra）
  - `CyclyApp`で`MenuBarExtra`を使用したメニューバーアプリを作成
  - `MenuBarIconView`でタイマー状態に応じたアイコンを表示
  - `MenuBarContentView`でタイマー表示、操作ボタン、タスクリストを実装
  - タイマー操作ボタン（開始/一時停止、スキップ、リセット）を配置
  - タスクリスト表示とタスクCRUD UIを実装
  - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_

- [ ] 11. iOS/iPadOS UI実装
  - `ContentView`をメイン画面として作成
  - `TimerDisplayView`で円形タイマー表示を実装
  - `TimerControlsView`で操作ボタン群を実装
  - `TaskListView`でタスク一覧とCRUD操作UIを実装
  - ダークモード対応（SwiftUIのデフォルト動作を確認）
  - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5_

- [ ] 12. バックグラウンド復帰処理実装
  - iOS/iPadOSで`ScenePhase`を監視
  - フォアグラウンド復帰時に`recalculateState()`を呼び出し
  - macOSでアプリ起動時に状態を復元
  - _Requirements: 7.3_

- [ ] 13. データ永続化とバリデーション
  - アプリ起動時にローカルイベントログを読み込み
  - タスクデータの整合性チェック（残り時間が負の値でないか等）
  - イベントログのサイズ管理（古いイベントの削除、最大件数制限）
  - _Requirements: 7.2, 7.3, 7.4, 7.5_

- [ ] 14. 統合テストとバグ修正
  - Mac/iPhone両方でアプリを起動し、デバイス間同期を確認
  - タイマーの状態遷移（Idle → Focus → Rest → Idle）を確認
  - 一時停止/再開、スキップ、リセットの動作を確認
  - タスク作成/編集/削除/選択の動作を確認
  - タスクの残り時間減算と完了状態の確認
  - バックグラウンド復帰時の状態復元を確認
  - _Requirements: All_
