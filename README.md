# Construction Engineering Laboratory Management System — Rails Backend

English | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-TW.md) | [日本語](README.ja.md)

Construction engineering laboratory management system Rails backend (`lab-management-system-rails`) — one-line system positioning (TBD).

This repository is the runnable companion project for the "(book info TBD)" case study (TBD), serving as the **source of truth** for the book's code blocks.

## Quick Start

```bash
# 前置：ruby + bundler
bundle install                       # 安装依赖（Gemfile.lock 钉版）
bundle exec rubocop --only Layout    # L1 格式
bundle exec rubocop                  # L2 静态（另有 brakeman 安全门）
bundle exec rake test                # L4 测试
bundle exec rails server             # 本地起服务（.env SERVER_PORT=5206）
```

## Features

Describe the core features point by point (see `docs/functions/function-tree.md`).

## Tech Stack

| Technology | Version |
| :--- | :--- |
| Ruby / Rails | full version set in version-lock.json (pg / puma / jwt-gem…) |

> Dependency versions match the `version_lock` in `version-lock.json`; do not introduce libraries outside the lock.

## Companion Books and Chapter Mapping

| Chapter | Topic | Source Files |
| :--- | :--- | :--- |
| (TBD) | | |

### Book 1: *Ruby: From Basics to Real-World Projects* (Part Two)

- Book positioning: xr-know-012; code blocks in Chapters 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, and 32 are anchored to this repo with `source=` anchors
- Companion version: `v0.1.5-20261004` (registry frozen tag; code follows this tag)

| Chapter | Chapter Title | Source Files |
| :--- | :--- | :--- |
| 21 | Project 1 kicks off: a tour of the construction engineering laboratory management system and the Rails on-ramp | `app/controllers/catalog_controller.rb` |
| 22 | The first CRUD: resource routing and the model dictionary | `app/controllers/catalog_controller.rb` |
| 23 | Model validation and unified error responses: the spec dictionary | `app/controllers/catalog_controller.rb` |
| 24 | Association design and the link/unlink pattern: specialties, projects, and standards | `app/controllers/inspection_dictionary_controller.rb` + `app/services/inspection_dictionary/inspection_junction_service.rb` |
| 25 | Many-to-many and interface configuration: parameters, standard associations, and parameter interfaces | `app/controllers/inspection_dictionary_controller.rb` + `app/controllers/param_interfaces_controller.rb` + `app/services/inspection_dictionary/inspection_junction_service.rb` + `app/services/inspection_dictionary/param_interface_junctions.rb` |
| 26 | From dictionaries to business documents: contract management | `app/controllers/contracts_controller.rb` |
| 27 | Sample intake forms: document CRUD, workflow history, and detail aggregation | `app/controllers/receipts_controller.rb` + `app/controllers/samples_controller.rb` |
| 28 | Samples and test records: nested business data | `app/controllers/samples_controller.rb` + `app/controllers/test_records_controller.rb` |
| 29 | Workflow and the state machine: submission, assignment, and data entry | `app/controllers/receipts_controller.rb` + `app/services/receipts/report_flow_service.rb` |
| 30 | The four report stages: review, approval, issue, and archive | `app/controllers/receipts_controller.rb` + `app/services/receipts/report_flow_service.rb` |
| 31 | Reports and aggregate queries: the statistics dashboard | `app/controllers/summary_controller.rb` |
| 32 | Login, sessions, and a first look at tenants: Project 1 wraps up | `app/controllers/auth_controller.rb` |
## Quick Links

- [CLAUDE.md](CLAUDE.md) — Development conventions and coding standards
- [系统架构.md](docs/ARCHITECTURE.md) — Structure / boundaries / data flow / decisions
- [功能规格.md](docs/functions/function-tree.md) — Feature names, descriptions, and acceptance criteria
- [Future Development Plan](PLAN.md) — Todos and iteration direction
- [Changelog](CHANGELOG.md) — Version change history
