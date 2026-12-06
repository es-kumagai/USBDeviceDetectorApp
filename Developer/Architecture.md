# アーキテクチャ

## 起点と依存関係

| 構成要素 | 責務 |
| --- | --- |
| [AppDelegate](../USBDeviceDetectorApp/AppDelegate.swift) | メニューバー項目を登録し、検出器と音声制御を接続する。受け取ったイベントに応じて処理を選ぶ |
| SwiftPM の `USBDeviceDetector` | IOKit の公開・終了通知を監視し、追加・取り外しのデバイス群をデリゲートへ渡す。固定リビジョンでは、初期化したスレッドのランループに通知源を登録する |
| [MutableAudioDeviceController](../USBDeviceDetectorApp/MutableAudioDeviceController.swift) | 操作候補の CoreAudio オブジェクト ID と、最後に要求したミュート状態を保持する |
| [AudioObjectController](../USBDeviceDetectorApp/AudioObjectController.swift) と [AudioDevice](../USBDeviceDetectorApp/AudioDevice.swift) | CoreAudio のデバイス列挙、プロパティ照会、入力スコープのミュート読み書きを行う |
| [ApplicationStateDetector](../ApplicationStateDetector/ApplicationStateDetector.swift) | `NSWorkspace` の電源・スリープ・復帰通知を、弱参照のデリゲートに転送する |
| [Main.storyboard](../USBDeviceDetectorApp/Base.lproj/Main.storyboard) と [ViewController](../USBDeviceDetectorApp/ViewController.swift) | アプリのメニューと画面を接続し、アクティビティ通知をログ欄に表示する |
| [SettingsWindowController](../USBDeviceDetectorApp/Settings/SettingsWindowController.swift) | ログイン項目を macOS に登録・解除し、設定ファイルの場所とバージョンを表示する |

## 起動と USB イベント

1. `AppDelegate` を生成する際に `Configuration` が `UserDefaults.standard` を読み、音声制御がその時点のミュート可能なデバイス ID を取得します。起動完了時に照合パターンを音声制御へ渡し、USB とシステム状態のデリゲートを設定します。
2. 起動時は、操作対象に絞り込んだ **CoreAudio デバイス名**をトリガー名と完全一致で比較します。一致する名前があれば対象をミュート解除し、一致がなければミュートします。トリガー名が未設定の場合もミュートを要求します。
3. 実行中の USB イベントでは、イベントに含まれる **USB デバイス名**を同じ設定値と比較します。各処理を `Task` で開始し、毎回ミュート可能な CoreAudio デバイスの ID を取り直してから、次の状態を適用します。

| USB の変化 | イベントにトリガー名が含まれる | 適用する状態 |
| --- | --- | --- |
| 追加 | はい | ミュート解除 |
| 取り外し | はい | ミュート |
| 追加または取り外し | いいえ | 最後に要求した状態を再適用 |

操作対象は、現在列挙できるデバイスのうち、入力スコープのミュートが設定可能で、すべての照合パターンに一致し、保持している候補 ID に含まれるものです。`currentMuteState` は処理を始める時点で更新するメモリ上の要求値です。対象が空でも更新されます。書き込みの途中で停止した場合、先に処理したデバイスへの書き込みは適用済みです。アプリ終了時はデリゲートを解除します。入力ミュートの復元処理はありません。

設定の変換とデコード、初期のデバイス列挙、`AudioDevice` の簡易アクセサーには強制実行があり、失敗時にアプリが停止することがあります。起動完了時のミュート処理から送出されたエラーも `fatalError` に渡します。実行中に投げられたエラーは、追加イベントでは標準出力に、取り外しイベントでは画面ログの通知に出します。

## スリープとアクティビティログ

フレームワークは電源オフ、Mac のスリープ・復帰、画面のスリープ・復帰を転送します。アプリは通知ごとにメッセージを投稿し、Mac のスリープ直前にだけ設定順で終了要求を送ります。各 Bundle Identifier に該当する実行中のアプリを検索し、先頭のアプリから表示名を取得できれば、その Bundle Identifier に一致する全インスタンスへ通常終了または強制終了を要求します。該当アプリが見つからない、または先頭インスタンスの表示名が取れない場合、その時点でスリープ処理を抜けるため後続項目には進みません。

終了要求の戻り値は捨てられ、アプリが実際に終了するまでの待機はありません。[終了待機ヘルパー](../USBDeviceDetectorApp/NSRunningApplications.swift) は定義されていますが、この経路では呼ばれません。ヘルパーの現在の判定は、セマフォ待機がタイムアウトすると正常に戻り、待機が成功すると `CancellationError` を送出します。

アクティビティログは `NSWorkspace.shared.notificationCenter` に投稿されます。起動処理は最初のログを投稿する前にログのビューを読み込みます。コントローラーはビュー読み込み時に購読し、メインアクター上でテキストビューに追記します。ログはウインドウ内のテキストとして保持されます。購読前に投稿されたイベントの再生や、ファイルへの永続化は実装されていません。
