# Requirements Document

## Introduction

Cyclyは、Mac・iPhone・iPadの複数デバイス間でリアルタイムに同期するポモドーロタイマーアプリケーションです。シンプルなタイマー機能と、時間の減るタスク管理を提供し、デバイスを切り替えても継続して作業できる環境を実現します。

## Glossary

- **Cycly**: 本アプリケーションシステムの名称
- **Focus Session**: ユーザーが集中作業を行う時間セッション（デフォルト25分）
- **Rest Session**: Focus Session後の休憩時間セッション（デフォルト5分）
- **Task**: ユーザーが管理する作業単位。残り時間を持つ
- **Timer State**: タイマーの現在状態（Focus/Rest/Paused/Idle）
- **Device Sync**: 複数デバイス間でのデータおよび状態の同期機能

## Requirements

### Requirement 1: 基本タイマー機能

**User Story:** ユーザーとして、Focus（集中）とRest（休憩）を交互に繰り返すシンプルなタイマーを使いたい。これにより、ポモドーロ・テクニックに基づいた時間管理ができる。

#### Acceptance Criteria

1. WHEN ユーザーがタイマーを開始する、THE Cycly SHALL Focus Sessionを25分間で開始する
2. WHEN Focus Sessionが終了する、THE Cycly SHALL Rest Sessionを5分間で自動的に開始する
3. WHEN Rest Sessionが終了する、THE Cycly SHALL 次のFocus Sessionを開始可能な状態にする
4. WHEN ユーザーが一時停止を要求する、THE Cycly SHALL タイマーを一時停止し、残り時間を保持する
5. WHEN ユーザーが再開を要求する、THE Cycly SHALL 残り時間から計測を再開する

### Requirement 2: タイマー操作

**User Story:** ユーザーとして、タイマーを基本的に操作したい。これにより、状況に応じてタイマーを制御できる。

#### Acceptance Criteria

1. THE Cycly SHALL 開始ボタンでタイマーを開始できる機能を提供する
2. THE Cycly SHALL 一時停止ボタンでタイマーを一時停止できる機能を提供する
3. THE Cycly SHALL スキップボタンで現在のセッションを終了し、次のセッションに移行できる機能を提供する
4. THE Cycly SHALL リセットボタンですべてのセッション状態を初期状態に戻せる機能を提供する
5. THE Cycly SHALL すべてのタイマー操作を即座にUIに反映する

### Requirement 3: タスク管理

**User Story:** ユーザーとして、複数のタスクを作成し、Focus時間に応じてタスクの残り時間を減らしたい。これにより、タスクごとの進捗を把握できる。

#### Acceptance Criteria

1. THE Cycly SHALL ユーザーが複数のタスクを作成できる機能を提供する
2. WHEN ユーザーがタスクを作成する、THE Cycly SHALL タスク名と残り時間（分単位）を設定できる機能を提供する
3. WHEN Focus Sessionが実行される、THE Cycly SHALL 現在選択されているタスクの残り時間を経過時間分減算する
4. THE Cycly SHALL ユーザーがタスク名と残り時間をいつでも編集できる機能を提供する
5. THE Cycly SHALL ユーザーがタスクを削除できる機能を提供する
6. WHEN タスクの残り時間が0分以下になる、THE Cycly SHALL そのタスクを完了状態として表示する

### Requirement 4: デバイス間リアルタイム同期

**User Story:** ユーザーとして、Mac・iPhone・iPadの複数デバイスでタイマー状態とタスクデータをリアルタイムに同期したい。これにより、デバイスを切り替えても継続して作業できる。

#### Acceptance Criteria

1. WHEN ユーザーが任意のデバイスでタイマーを操作する、THE Cycly SHALL 他のすべてのデバイスに状態変更を伝播する
2. WHEN ユーザーがタスクを作成、編集、削除する、THE Cycly SHALL すべてのデバイスにタスクデータを同期する
3. THE Cycly SHALL Timer State（Focus/Rest/Paused/Idle、残り時間、開始時刻）を同期する
4. THE Cycly SHALL タスクリスト（タスク名、残り時間、選択状態）を同期する
5. WHEN 複数のデバイスで同時に操作が発生する、THE Cycly SHALL 最新のタイムスタンプを持つ操作を適用する

### Requirement 5: Mac UI（メニューバー）

**User Story:** Macユーザーとして、メニューバーから常にタイマー状態を確認し、操作したい。これにより、作業を中断せずにタイマーを管理できる。

#### Acceptance Criteria

1. THE Cycly SHALL Macのメニューバーに常駐アイコンを表示する
2. WHEN ユーザーがメニューバーアイコンをクリックする、THE Cycly SHALL 現在のTimer State、残り時間、タスクリスト、操作ボタンを表示する
3. THE Cycly SHALL メニューバーアイコンの表示を現在のTimer Stateに応じて変更する
4. THE Cycly SHALL メニューから開始・一時停止・スキップ・リセット操作を実行できる機能を提供する
5. THE Cycly SHALL メニューからタスクの作成・編集・削除・選択ができる機能を提供する

### Requirement 6: iOS/iPadOS UI

**User Story:** iPhone/iPadユーザーとして、メイン画面からタイマーとタスクを操作したい。これにより、モバイルデバイスでも快適にタイマーを管理できる。

#### Acceptance Criteria

1. THE Cycly SHALL メイン画面に現在のTimer State、残り時間、選択中のタスク情報を表示する
2. THE Cycly SHALL メイン画面から開始・一時停止・スキップ・リセット操作を実行できる機能を提供する
3. THE Cycly SHALL メイン画面にタスクリストを表示する
4. THE Cycly SHALL メイン画面からタスクの作成・編集・削除・選択ができる機能を提供する
5. THE Cycly SHALL ダークモードに対応する

### Requirement 7: データ永続化

**User Story:** ユーザーとして、タスクデータとタイマー状態を永続的に保存したい。これにより、アプリを再起動しても作業を継続できる。

#### Acceptance Criteria

1. THE Cycly SHALL タスクデータをローカルに永続化する
2. THE Cycly SHALL タイマー状態（Timer State、残り時間、開始時刻）をローカルに永続化する
3. WHEN アプリが起動する、THE Cycly SHALL 最後のタイマー状態を復元する
4. WHEN アプリが起動する、THE Cycly SHALL すべてのタスクデータを復元する
5. THE Cycly SHALL データの整合性を保証するためのバリデーションを実行する

---

## Future Enhancements (Post-MVP)

以下の機能はMVP完成後に追加予定です：

### 通知機能
- Focus/Rest終了時のローカル通知
- 通知音のカスタマイズ
- バックグラウンドでの通知送信

### 長休憩（Long Rest）
- 4回目のFocus Session後に長休憩（15分）を自動開始
- 長休憩までのカウント表示
- 長休憩回数のカスタマイズ

### ウィジェット
- ホーム画面ウィジェット（iOS/iPadOS）
- ウィジェットからの基本操作（開始・一時停止）
- Live Activities対応（Dynamic Island表示）

### セッション履歴
- 過去のFocus/Restセッションの記録
- 日別・週別の集中時間統計
- タスクごとの累積時間表示

### 詳細な設定画面
- Focus/Rest/長休憩時間のカスタマイズ
- 自動開始のオン/オフ
- 外部連携設定（Notion等）

### 高度なエラーハンドリング
- 同期エラー時の詳細な通知
- 手動同期の再実行機能
- データ不整合時の復旧UI
