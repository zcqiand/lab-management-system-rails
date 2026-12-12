# 建設エンジニアリング実験室管理システム Rails バックエンド

[English](README.md) | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-TW.md) | 日本語

建設エンジニアリング実験室管理システム Rails バックエンド（`lab-management-system-rails`）——システムの位置づけを一言で（未定）。

本リポジトリは『（書籍情報未定）』のケース（未定）の実行可能な付属プロジェクトであり、書籍コードブロックの **source of truth** です。

## クイックスタート

```bash
# 前置：ruby + bundler
bundle install                       # 安装依赖（Gemfile.lock 钉版）
bundle exec rubocop --only Layout    # L1 格式
bundle exec rubocop                  # L2 静态（另有 brakeman 安全门）
bundle exec rake test                # L4 测试
bundle exec rails server             # 本地起服务（.env SERVER_PORT=5206）
```

## 機能特性

コア機能を項目ごとに記述します（`docs/functions/function-tree.md` を参照）。

## 技術スタック

| 技術 | バージョン |
| :--- | :--- |
| Ruby / Rails | バージョン一式は version-lock.json を参照（pg / puma / jwt-gem…） |

> 依存パッケージのバージョンは `version-lock.json` の `version_lock` と一致させており、lock 外のライブラリは導入しません。

## 関連書籍と章マッピング

| 章 | テーマ | 対応ソースファイル |
| :--- | :--- | :--- |
| （未定） | | |

### 書籍 1『Ruby 基礎から実プロジェクトまで』（第二部）

- 書籍での位置づけ：xr-know-012。第 21、22、23、24、25、26、27、28、29、30、31、32 章の本文コードブロックは本リポジトリの `source=` アンカーに紐づく
- 対応バージョン：`v0.1.5-20261004`（registry 凍結 tag、コードはこれを基準とする）

| 章 | 章題 | 対応ソースファイル |
| :--- | :--- | :--- |
| 21 | プロジェクト 1 の始動：建設エンジニアリング実験室管理システムのツアーと Rails 入門のスロープ | `app/controllers/catalog_controller.rb` |
| 22 | 最初の CRUD：リソースルーティングと型式辞書 | `app/controllers/catalog_controller.rb` |
| 23 | モデルバリデーションと統一エラーレスポンス：規格辞書 | `app/controllers/catalog_controller.rb` |
| 24 | アソシエーション設計と link/unlink パターン：専門、項目、規格 | `app/controllers/inspection_dictionary_controller.rb` + `app/services/inspection_dictionary/inspection_junction_service.rb` |
| 25 | 多対多と画面設定：パラメータ、規格関連、パラメータ画面 | `app/controllers/inspection_dictionary_controller.rb` + `app/controllers/param_interfaces_controller.rb` + `app/services/inspection_dictionary/inspection_junction_service.rb` + `app/services/inspection_dictionary/param_interface_junctions.rb` |
| 26 | 辞書から業務伝票へ：契約管理 | `app/controllers/contracts_controller.rb` |
| 27 | 受付伝票：伝票 CRUD、フロー履歴、詳細集約 | `app/controllers/receipts_controller.rb` + `app/controllers/samples_controller.rb` |
| 28 | サンプルと検査記録：ネストした業務データ | `app/controllers/samples_controller.rb` + `app/controllers/test_records_controller.rb` |
| 29 | 流転と状態機構：提出、割り当て、データ入力 | `app/controllers/receipts_controller.rb` + `app/services/receipts/report_flow_service.rb` |
| 30 | レポート四段階：審査、承認、発行、アーカイブ | `app/controllers/receipts_controller.rb` + `app/services/receipts/report_flow_service.rb` |
| 31 | 帳票と集計クエリ：統計ダッシュボード | `app/controllers/summary_controller.rb` |
| 32 | ログイン、セッション、テナント入門：プロジェクト 1 の締めくくり | `app/controllers/auth_controller.rb` |
## クイックリンク

- [CLAUDE.md](CLAUDE.md) — 開発規約とコーディング規範
- [系统架构.md](docs/ARCHITECTURE.md) — 構造 / 境界 / データフロー / 意思決定
- [功能规格.md](docs/functions/function-tree.md) — 機能名・説明・受け入れ基準
- [今後の開発計画](PLAN.md) — TODO と改善の方向性
- [更新履歴](CHANGELOG.md) — バージョン変更履歴
