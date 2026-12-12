# 建築工程實驗室管理系統 Rails 後端

[English](README.md) | [简体中文](README.zh-CN.md) | 繁體中文 | [日本語](README.ja.md)

建築工程實驗室管理系統 Rails 後端（`lab-management-system-rails`）——一句話系統定位（待補）。

本倉為《（書稿資訊待補）》案例（待補）的可執行配套工程，是書稿程式碼塊的 **source of truth**。

## 快速開始

```bash
# 前置：ruby + bundler
bundle install                       # 安装依赖（Gemfile.lock 钉版）
bundle exec rubocop --only Layout    # L1 格式
bundle exec rubocop                  # L2 静态（另有 brakeman 安全门）
bundle exec rake test                # L4 测试
bundle exec rails server             # 本地起服务（.env SERVER_PORT=5206）
```

## 功能特性

按特性分點描述核心功能（見 `docs/functions/function-tree.md`）。

## 技術棧

| 技術 | 版本 |
| :--- | :--- |
| Ruby / Rails | 版本全集見 version-lock.json（pg / puma / jwt-gem…） |

> 依賴版本與 `version-lock.json` 的 `version_lock` 一致，不引入 lock 外的庫。

## 配套書籍及章節對映

| 章 | 主題 | 對應原始檔 |
| :--- | :--- | :--- |
| （待補） | | |

### 書一《Ruby從入門到專案實踐》（第二部分）

- 書稿定位：xr-know-012，第 21、22、23、24、25、26、27、28、29、30、31、32 章正文程式碼塊掛本倉 `source=` 錨點
- 配套版本：`v0.1.5-20261004`（registry 凍結 tag，程式碼以此為準）

| 章 | 章題 | 對應原始檔 |
| :--- | :--- | :--- |
| 21 | 專案一啟動：建築工程實驗室管理系統導覽與 Rails 入門坡道 | `app/controllers/catalog_controller.rb` |
| 22 | 第一個 CRUD：資源路由與型號字典 | `app/controllers/catalog_controller.rb` |
| 23 | 模型校驗與統一錯誤響應：規格字典 | `app/controllers/catalog_controller.rb` |
| 24 | 關聯設計與 link/unlink 模式：專項、專案與標準 | `app/controllers/inspection_dictionary_controller.rb` + `app/services/inspection_dictionary/inspection_junction_service.rb` |
| 25 | 多對多與介面設定：引數、標準關聯與引數介面 | `app/controllers/inspection_dictionary_controller.rb` + `app/controllers/param_interfaces_controller.rb` + `app/services/inspection_dictionary/inspection_junction_service.rb` + `app/services/inspection_dictionary/param_interface_junctions.rb` |
| 26 | 從字典到業務單據：合同管理 | `app/controllers/contracts_controller.rb` |
| 27 | 接樣單：單據 CRUD、流程歷史與詳情聚合 | `app/controllers/receipts_controller.rb` + `app/controllers/samples_controller.rb` |
| 28 | 樣品與檢測記錄：巢狀業務資料 | `app/controllers/samples_controller.rb` + `app/controllers/test_records_controller.rb` |
| 29 | 流轉與狀態機：提交、分配與資料錄入 | `app/controllers/receipts_controller.rb` + `app/services/receipts/report_flow_service.rb` |
| 30 | 報告四階段：稽核、批准、發放、歸檔 | `app/controllers/receipts_controller.rb` + `app/services/receipts/report_flow_service.rb` |
| 31 | 報表與聚合查詢：統計儀表盤 | `app/controllers/summary_controller.rb` |
| 32 | 登入、會話與租戶初識：專案一收官 | `app/controllers/auth_controller.rb` |
## 快速連結

- [CLAUDE.md](CLAUDE.md) — 開發約定與編碼規範
- [系統架構.md](docs/ARCHITECTURE.md) — 結構 / 邊界 / 資料流 / 決策
- [功能規格.md](docs/functions/function-tree.md) — 功能名稱、描述與驗收標準
- [未來開發計劃](PLAN.md) — 待辦與迭代方向
- [更新日誌](CHANGELOG.md) — 版本變更記錄
