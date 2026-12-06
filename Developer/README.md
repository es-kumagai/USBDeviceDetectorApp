# 開発者ガイド

USBDeviceDetectorApp は、指定した USB 機器の着脱を契機に、選択した CoreAudio 入力のミュートを制御する macOS アプリです。スリープ時のアプリ終了要求と、イベントの画面ログ表示も扱います。利用者向けの概要は [ルートの README](../README.md) にあります。

## 開発環境

- [USBDeviceDetector.xcodeproj](../USBDeviceDetector.xcodeproj) を macOS 用の Xcode で開き、共有スキーム `USBDeviceDetectorApp` を選びます。アプリターゲットは `ApplicationStateDetector` フレームワークをリンクし、アプリに組み込みます。
- プロジェクトのデプロイメントターゲットは macOS 26.0、Swift の言語モードは 5、厳格な並行性チェックの設定は `targeted` です。
- SwiftPM の直接依存は `USBDeviceDetector` と `Ocean` です。`Ocean` が `Swim` に依存します。固定リビジョンの正本は [Package.resolved](../USBDeviceDetector.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved) です。

| パッケージ | ブランチ | 固定リビジョン |
| --- | --- | --- |
| `USBDeviceDetector` | `main` | `7bd8547a028615dfeb692e148cddfaa5c4789814` |
| `Ocean` | `master` | `89e7a9ad26f54de238c78263c67d23297966f967` |
| `Swim` | `master` | `c5c91c9b998bd2c99e946f8e02cabe77916c213e` |

アプリの署名は自動設定です。Xcode から起動する場合は、プロジェクトの署名設定で利用できる開発チームと証明書を確認します。アプリの Bundle Identifier は Debug が `jp.ez-net.USBDeviceDetectorApp-Debug`、Release が `jp.ez-net.USBDeviceDetectorApp` です。署名付きアプリでは App Sandbox、オーディオ入力、USB、ユーザーが選択したファイルの読み取り専用アクセスに対応する entitlement が設定されています。[Entitlements](../USBDeviceDetectorApp/USBDeviceDetectorApp.entitlements)

バージョンとビルド番号は、プロジェクトレベルの `MARKETING_VERSION` と `CURRENT_PROJECT_VERSION` で管理します。**Set Finder Display Name** ビルドフェーズは、各構成の `APP_DISPLAY_NAME` を英語の表示名として署名前にアプリへ書き込みます。

## ビルド

固定リビジョンを使い、署名証明書を使わずにコンパイルとリンクを確認するコマンドです。初回のパッケージ取得には GitHub への接続が必要です。

```sh
xcodebuild -project USBDeviceDetector.xcodeproj \
  -scheme USBDeviceDetectorApp -configuration Debug \
  -destination 'generic/platform=macOS' \
  -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
  CODE_SIGNING_ALLOWED=NO build
```

署名や実機でのサンドボックス動作を確認するときは、署名設定を有効にしたビルドを使います。起動直後に入力のミュート状態が変わるので、先に [検証用の設定と復元手順](Verification.md#実機確認の準備と復元) を確認します。

## 資料の更新

| 変更する内容 | 同じ変更で見直す資料 |
| --- | --- |
| 設定キー、既定値、照合条件、保存形式 | [設定](Configuration.md) と対象の `Codable` 宣言のコメント |
| USB、CoreAudio、スリープ通知、ログの処理 | [アーキテクチャ](Architecture.md) と対象宣言のコメント |
| ビルド、署名、依存関係 | このページと [検証手順](Verification.md) |
| 観測項目や期待結果 | [検証手順](Verification.md) |
| 利用者向けの機能や使用手順 | [ルートの README](../README.md) |

Codex が作業開始時に参照するリポジトリ固有の指示は [AGENTS.md](../AGENTS.md) にあります。
