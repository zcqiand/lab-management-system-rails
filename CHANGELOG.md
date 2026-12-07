# 更新日志

格式照 `v<MAJOR>.<MINOR>.<PATCH>-<YYYYMMDD>`（tag 即放行：全量回归绿后打 tag）。

历史版本（tag 底账，明细见 git log）：

- `v0.1.9-20261011`（2026-10-11）— chore(retire): LAB_AUTH_DEV_PASSWORD 退役——原生登录代理 saas IdP (REQ-2026-023)
- `v0.1.8-20261007`（2026-10-07）— feat(m05): REQ-2026-022 仪表盘统计扩展——I03/I04 集成测试 fn 锚 + 树推进开发中(mirror --apply)
- `v0.1.7-20261006`（2026-10-06）— chore(env): dev CORS 白名单追加 flutter 5208（REQ-2026-002 联调）
- `v0.1.6-20261004`（2026-10-04）— docs(handoff): 收录 code-suite-handoff v1 写书事实底
- `v0.1.5-20261004`（2026-10-04）— chore(license): 补 MIT LICENSE —— xr-know-012 case-import 前置（LICENSE-only 一笔）
- `v0.1.4-20261003`（2026-10-03）— docs(anchor): xr-know-012 案例注锚——74 fn-ID 落位 12 文件 +81 行纯注释（gate 全绿）
- `v0.1.3-20261002`（2026-10-02）— docs(req): lab-rails REQ-2026-001 T-3 证据增补——改动后实测 gate + curl 四验
- `v0.1.2-20261002`（2026-10-02）— docs(req): REQ-2026-001 根路径跳转 Swagger 对齐文档——功能影响 0（基础设施端点不进树，待评审）
- `v0.1.1-20260929`（2026-09-29）— fix(config): prod 关 force_ssl（TLS 由 nginx 终结）
- `v0.1.0-20260929`（2026-09-29）— fix(ci): bin/* shebang 去 Windows 化（ruby.exe → ruby）+ eager-load 走 bundle exec

## [Unreleased]

- chore(cors): **.env.production LAB_CORS_ALLOWED_ORIGINS 补 lab-angular prod origin
  （2026-12-07，angular X15 槽位进 deploy 链前置件收尾，nextjs 30cdb3d 同款）**——
  家族 L0.5 synced key 值漂移收口：nextjs .env.production 已带
  `https://lab-angular.xiangru.uk`，本仓跟进同值；deploy 脚本 bootstrap printf
  初值/append_if_missing 缺省值已含本域，origin 级 reconcile 随下次本仓 tag
  deploy 对存量 env-file 生效。兄弟仓同步清单：lab-aspnetcore / lab-kotlin /
  lab-springboot 同批同值（本条），lab-nextjs 30cdb3d 在册。


- fix(tech-req): tech_req 摘除租户面——平台级编目无租户列（账 11 追补，2026-11-18 CT live
  实锤驱动：go POST 500 SQLSTATE 42703 `column tenant_id does not exist`）——2026-11-09
  人裁 tech_req 归全局共享（shared schema.ts:44 R6-3），DB 无 tenant_id 列。本仓镜像：
  controller 摘 tenant 实参（JwtGuard before_action 保认证）；service list/get/create/
  update/delete/found! 全链摘 tenant_id；fields create_attrs/dto_identity 摘 tenant_id。
  失败集对照：before 87 errors → after 86 errors（摘租户解锁一条 tech_req 面错误，
  零新增红）。
- fix(tech-req): tech_req PK 扩维收链（账 11，V020 shared 0010_red_surge 镜像）——四处镜像：
  ① model primary_key 3→8 列（+brand/model/spec/grade/sieve，变体列 NOT NULL DEFAULT '',
  '' 哨兵=不限维度；四字典 FK 撤除随 V020 DB 面已成立）；② create merge 键随 body 变体归一
  ''（同 3 键不同 brand=不同行，fastapi session.get 8 元组同裁定；写 NULL 即 23502 → 500）；
  ③ found! 三键 API=精确命中变体族 '' 行（spring IdClass 同裁定）；④ list order 追加变体族
  稳定序 + apply_update 五变体出列（PK 列不可经 update 改，django UPDATE_FIELDS 同裁定）。
  **验证推迟**：tech_req 测试被预存漂移族阻断（`inspection_specialty_code`
  UnknownAttributeError——DB 已撤该列，seed_dictionary! 500 在上游），本批前后失败集逐行
  全等 87 errors（stash 对照证零新增红）；写面行为验证随漂移族修复批收口（挂账）。
- chore(rename): 系统显示名统一（suite 全家族批）——「实验室管理系统」→「建筑工程实验室管理系统」；「身份平台」名称位（标题/品牌/包描述/UI 标签）→「SaaS 多租户多应用身份平台」，行文短称保留。同批兄弟仓同节奏提交。
