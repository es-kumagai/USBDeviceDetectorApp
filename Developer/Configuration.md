# 設定

アプリは起動時に `UserDefaults.standard` から下記の辞書を読み込みます。設定を変更するときはアプリを終了し、編集後に起動し直します。メニューバーの **Settings… → Show Preferences in Finder** は、実行中のアプリの設定ファイルを Finder で選択します。ファイルの作成前は保存先フォルダを開きます。

設定ドメインは Debug が `jp.ez-net.USBDeviceDetectorApp-Debug`、Release が `jp.ez-net.USBDeviceDetectorApp` です。署名付きサンドボックス構成で設定を変更する前に Finder で対象のファイルを特定し、変更前の値を控えておきます。[実機確認の準備と復元](Verification.md#実機確認の準備と復元)

## USB Detection

トップレベルの `USB Detection` に以下のキーを置きます。辞書全体が未設定の場合は、トリガー名なし・空の照合リストとして動作します。起動時はこの組み合わせでミュート可能な全候補にミュートを要求します。

| キー | 型 | 意味 |
| --- | --- | --- |
| `Trigger Device Name` | 文字列 | トリガー名との完全一致に使う値。辞書内ではキー必須。plist の文字列 `$null` は現行デコーダーで `nil` になる |
| `Device Matching Patterns` | 辞書の配列 | 操作する CoreAudio デバイスの照合条件。キー必須。すべての条件を満たすと一致し、空配列は全候補に一致する |

### デバイス照合

パターンの `Method` は `Match`、`Unmatch`、`Match All`、`Not Match Any` の文字列です。`Match` は指定した項目との一致を要求し、`Unmatch` は一致したデバイスを除外します。両方とも `Item` 辞書に文字列の `Key` と `Value` が必要です。

| `Item.Key` | `Item.Value` |
| --- | --- |
| `Name` | CoreAudio が返す名前と完全一致する文字列 |
| `Name Prefix` | CoreAudio が返す名前の先頭に一致する文字列 |
| `Object ID` | 現在の CoreAudio オブジェクト ID を表す十進文字列。永続的なデバイス識別には名前を使う |

`Match All` は常に一致し、`Not Match Any` は常に不一致です。現行のデコーダーはどちらも `Item` キーを必須とし、nil 相当の値を要求します。plist では文字列 `$null` が該当します。一方、エンコーダーは両方式で `Item` キーを出力しないため、その出力をそのまま読み戻すとデコードに失敗します。

### 設定例

`USB Detection` キーの値に置く plist 辞書です。`Example USB Trigger` は検出したい USB デバイス名に、`Example Audio Input` は操作する CoreAudio 入力名に置き換えます。USB 機器と CoreAudio 入力の名前は別々に確認します。名前に含まれる `&` は `&amp;`、`<` は `&lt;` と記述します。

```xml
<dict>
    <key>Trigger Device Name</key>
    <string>Example USB Trigger</string>
    <key>Device Matching Patterns</key>
    <array>
        <dict>
            <key>Method</key>
            <string>Match</string>
            <key>Item</key>
            <dict>
                <key>Key</key>
                <string>Name</string>
                <key>Value</key>
                <string>Example Audio Input</string>
            </dict>
        </dict>
    </array>
</dict>
```

アプリを終了し、既存の設定 plist の絶対パスを `prefs_path` に設定します。上の辞書を `usb-detection.xml` に保存し、そのディレクトリで次を実行します。設定を一時ファイルに書き出し、`USB Detection` を XML として置き換えます。値が辞書であることを確認してから、ほかのキーとともに取り込みます。

```sh
(
    set -e
    snapshot_dir="$(mktemp -d)"
    defaults export "$prefs_path" "$snapshot_dir/before.plist"
    printf 'Backup file path = %s\n' "$snapshot_dir/before.plist"
    cp "$snapshot_dir/before.plist" "$snapshot_dir/updated.plist"
    plutil -replace 'USB Detection' -xml "$(cat usb-detection.xml)" "$snapshot_dir/updated.plist"
    plutil -extract 'USB Detection' xml1 -expect dictionary -o /dev/null "$snapshot_dir/updated.plist"
    defaults import "$prefs_path" "$snapshot_dir/updated.plist"
    defaults read-type "$prefs_path" 'USB Detection'
)
```

最後の出力が `Type is dictionary` であることを確認してからアプリを起動します。

### USB 設定の復元

アプリを終了してから操作します。`USB Detection` が元々存在した場合は、保存した `before.plist` の絶対パスを `backup_path` に設定します。現在の設定を書き出し、バックアップにある `USB Detection` の値だけを戻します。

```sh
(
    set -e
    restore_plist="$(mktemp)"
    trap 'rm -f "$restore_plist"' EXIT
    saved_usb="$(plutil -extract 'USB Detection' xml1 -o - "$backup_path")"
    defaults export "$prefs_path" "$restore_plist"
    plutil -replace 'USB Detection' -xml "$saved_usb" "$restore_plist"
    defaults import "$prefs_path" "$restore_plist"
)
```

元々キーがなかった場合は、`defaults delete "$prefs_path" 'USB Detection'` で追加したキーを削除します。

## Application State Detection

トップレベルの `Application State Detection` が未設定の場合、終了対象は空です。辞書を置く場合は `Terminations` 配列が必須です。各要素には文字列の `Bundle Identifier` が必要で、`Fource` は省略可能な真偽値です。綴りは現在の保存形式の一部です。省略または `false` は通常終了、`true` は強制終了の要求になります。

次は終了対象を1件指定する辞書の例です。Bundle Identifier には検証専用アプリを指定します。リストの順序と実際の終了要求については [スリープ処理の説明](Architecture.md#スリープとアクティビティログ) を参照してください。

```xml
<dict>
    <key>Terminations</key>
    <array>
        <dict>
            <key>Bundle Identifier</key>
            <string>com.example.DisposableTestApp</string>
            <key>Fource</key>
            <false/>
        </dict>
    </array>
</dict>
```

設定値が不正な場合は、起動時に強制デコードで停止することがあります。起動できなくなった場合は、直前に変更した辞書を保存しておいた正常な値に戻します。そのキーが元々存在しなかった場合は、追加したキーだけを削除します。USB 設定を未設定に戻した後の初回起動では、空リストの動作が適用されます。[設定の読み書き](../USBDeviceDetectorApp/Configuration.swift)
