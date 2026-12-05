# linters

Dart のアナライザープラグインです。`restricted_import` は、指定したファイルやディレクトリ間の import を検出します。

## 設定

利用側のパッケージ直下にある `analysis_options.yaml` に追加します。`plugins.linters.path` には、このプラグインへのパスを指定してください。

```yaml
plugins:
  linters:
    path: /path/to/dart-tools/linters
    diagnostics:
      restricted_import: true

linters:
  restricted_import:
    - from: lib/features/
      to: lib/design_system/tokens/
    - from: lib/main.dart
      to: lib/config/internal.dart
```

- `from` は import 元、`to` は import 先です。両方にパッケージルートからの相対パスを指定します。ディレクトリは配下の全階層、ファイルはそのパスに完全一致するものが対象です。`.` はパッケージ全体を表します。
- `except` で、そのルールの対象外にする import 元を一つ指定できます。複数のルールがある場合は、いずれか一つに該当すると lint が出ます。
- 相対 URI と `package:` URI の両方に対応します。条件付き import は各分岐を検査します。
- `linters.restricted_import` は同じパッケージルートの設定ファイルに直接書きます。設定が空か省略されている場合、禁止ルールはありません。

たとえば、デザイントークンへの import をデザインシステム内に限定する場合は、次のルールを使います。

```yaml
linters:
  restricted_import:
    - from: .
      to: lib/design_system/tokens/
      except: lib/design_system/
```

`dart analyze` で確認できます。IDE でプラグインを追加した場合は Dart Analysis Server を再起動してください。[Dart のアナライザープラグイン公式ガイド](https://dart.dev/tools/analyzer-plugins)
