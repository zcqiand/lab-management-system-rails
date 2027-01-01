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

- **shared 5.147 分页 @doc 校准镜像（2027-01-01，shared 0888649）**：gen-shared regen
  生成物（op/model 描述注释面漂移，纯描述零线格式）；shared 侧通用 `Page<T>` 中性化 +
  切片域 8 op 语义落定见 shared CHANGELOG 正典条。


- fix(menus): **菜单五语映射补全——ja/tw/de/es 空菜单修复（2026-12-31，alice-ja 空菜单实付）**——saas 侧 2026-12-28 起 per-locale oauth client 六语齐全（`lab-management-tw/en/ja/de/es`），但本仓 B 案镜像只接了 en 腿：`app_code_for_locale` 只映射 en→`lab-management-en` 其余回 base，ja/tw/de/es 用户菜单全空（zh 幸存=base 键、en 幸存=en 腿，与「目前就中文和en可以」吻合）。修复三处（正典=lab-springboot 7fc4f72，lab-nextjs menu-snapshot.ts 逐字镜像）：①`app_code_for_locale` 吃全标签——zh-tw/zh-tw- 前缀→`lab-management-tw`，en/ja/de/es 精确或 `-` 前缀→对应孪生键（大小写不敏感），其余→base，新增 `PER_LOCALE_APP_CODES` 五键清单（新语言进家族三处同批：saas client 注册、本清单、app_code_for_locale）；②`cache_menus` 双键扩六键（base+`PER_LOCALE_APP_CODES`，saas 缺键如实存空数组，键缺失才是 miss）；③controller `menus_app_code` 删 `split('-').first` 截断——AL 头首段全标签透传（zh-TW 被截成 zh 则 tw 键永远选不中，第二处伤）。TDD：首红 gate L4 FAIL 2026-12-31T21:29:50（映射 fnTest 红+AL 头透传红+六键落存红）；六键测试自身 sub 写错（saas-u-alice 应为 USER-A——密码登录替身 stub_user_login_demo 用户 id=USER-A）按「旧实现×修正测试」重取真红 21:31:02 出红。新测 3 例（五语族映射单测、zh-TW/ja-JP 头透传集成、六键落存+缺键如实空）+ 既有映射测试摘 ja→base 旧断言补 zh→base。L0-L5 全绿。兄弟仓同步清单：springboot 7fc4f72 / aspnetcore 45936b5 / nextjs 81a5c06 / kotlin 50327c3 / go 21171f6 / laravel 05a98f8 / django fc21aa9 已收官；余 fastapi。
- feat(menus): **菜单 i18n B 案镜像波——快照双树 + app_code_for_locale + Accept-Language 选键（2026-12-29，正典=lab-nextjs menu-snapshot.ts / menus route，springboot bf5cd6d / aspnetcore e2c12f2 同批镜像）**——`AuthService` 快照改双树（base `lab-management` + en 孪生 `lab-management-en` 双键落缓存，`SnapshotCache` 泛型存储不动），新增 `LAB_APP_CODE_EN` 常量与 `AuthService.app_code_for_locale` 类方法（en/en- 前缀大小写不敏感 → en 孪生键；nil/空串/乱值 → base）；`SaasMeClient` 新增 `list_my_menus_map`（一次无参全量拉 saas /me/menus 整张 Map，list_my_menus 改本地查表委托）；`cache_menus` 双键落缓存（saas map 缺键如实存空树=as-hit）；`menus(claims, app_code)` 选键读（快照键缺失如实 503 不跨键 fallback——直塞缓存镜像正典测试钉死）；`AuthController#get_menus` 读 Accept-Language 头（首主子标签→`menus_app_code` private helper）。响应形状不变、契约零改动（CT 同步面=0），默认无头=zh 全兼容。门 L0-L5 exit 0（106 测试 723 断言）。过程指纹：integration test 文件 CRLF 由 Edit 引入 L1 红（rubocop -a 不修 EndOfLine，ruby 单行 binwrite 归一 LF 愈）。兄弟仓同步清单：fastapi / laravel / django / kotlin / go 五后端同形状同批；lab-react / vue / angular 三前端 Accept-Language 透传随前端批。
- chore(env): **LAB_CORS_ALLOWED_ORIGINS dev 白名单补 `http://localhost:5212`（lab-angular dev origin）**——截图审核批① CORS 家族同步波：lab-nextjs 3fb29d2 前置件先行，本笔按 L0.5 家族 synced key 同值契约回放六后端仓（example+local）；production 侧 `https://lab-angular.xiangru.uk` 早已在列，本笔仅 dev 面。兄弟仓同步清单：fastapi/go/kotlin/rails/springboot 同批（nextjs 已先行）。
- ci(contract-baseline): 新增 contract-baseline job——本仓 vs lab-nextjs 基准一致性比对前置（REQ-2026-046 双闸之二，2026-12-15 人裁）——形状照 lab-laravel 正典（64e6822）机械换参：七服基座（saas IdP :5101 / lab-nextjs :5201 oracle / lab-rules :5214 真服 / 本仓 :5206），CT 全量 CONTRACT_TARGETS=nextjs,rails；deploy.needs 扩双闸 [test, contract-baseline]；本仓起服 DB 走 PG_* 五件套（database.yml ENV.fetch 口径）+ RAILS_ENV=production + SECRET_KEY_BASE（Dockerfile 同款形状）puma 直起。

- fix(deploy): **JWT_SIGNING_KEY 双源 reconcile——家族密钥单值收口波（2026-12-17，rules prod 401 事故扩散面收口）**——家族契约：JWT 签名密钥全家族单值，真源 = nextjs lab.env（openssl rand 生成仅存 VPS）。2026-12-17 rules 401 事故实证「各签发方独立随机密钥」是真故障模式（react 签发方 lab-springboot v0.1.60-20261217 / vue 签发方 lab-aspnetcore v0.2.43-20261217 已修，双链 live 验证 200）。本仓 deploy 脚本 rails.env PG 校验后、vhost 渲染前新增 reconcile 块（rules v0.1.6 / springboot 同款形状）：每次 deploy 读 nextjs lab.env 真值与 rails.env JWT_SIGNING_KEY 比对，不一致原位改写（容器随后重建即生效；改值后历史 token 全失效用户重登一次），行缺失则补行，同值 no-op 回显；nextjs lab.env 缺失 fail-fast 禁兜底（ADR-0019）。同步清单：rails/fastapi/kotlin/laravel/go/django 六签发方同形状同批；print 验签方 LAB_JWT_SECRET 变体（4cc0eaf 已在库，随 v0.1.6-20261217 tag 首次随 deploy 生效）；rules/springboot/aspnetcore 已在前批在案。
- chore(gen-shared): M06/M04 drop 过滤接入（REQ-2026-044 批④ ADR-0062 SSOT 回归 shared，2026-12-14）——shared 6b5b6a4 全量 spec 复活 M06/M04 面，本仓 gen 源改经家族单一 filter（shared scripts/codegen/filter-openapi.py --drop-tags 8 tag）裁回批②摘面形状，gen 面零 diff 维持。gate L0-L5 全绿。兄弟仓同步：8 后端栈同形状同批，swift/android/harmonyos 不进过滤波。
- docs(tree): **树镜像 descope——M06 F01-F10 + M04 F06-F09 72 镜像行翻已废弃（REQ-2026-044 批② sibling 同步批，ADR-0061 人裁凭证，2026-12-14）**——确定性变换脚本产 candidate+patch 文摘（suite _work/descope-transform.py），模型只做转录式小步 Edit（每段提案→--approve→单次 Edit，禁整文件单发 Write），byte-equal 终验；本仓措辞：route 面摘除，前端直连 rules。
- feat(contract)!: **REQ-2026-044 批②（ADR-0061 人裁 2026-12-13）M06/M04 接口面摘除——
  8 域 66 op 自本仓退役，能力收敛 rules 仓（前端直连 5214）**。shared openapi 摘面（本仓 regen
  追平 47 op 时代）后：8 域 route 删除（calc/calculation-methods/catalog/inspection-dictionary/
  param-interfaces/report-names/report-name-interfaces/technical-requirements）、6 controller、
  1 concern、12 service、21 model（**InspectionReportName 保留**=receipts_category_fk 父行 +
  summary 材料映射窄读）、6 集成测试；gen_stubs 收缩 print-only ×3（print B4 占位面保留；批①
  曾落的 calc ×2 / report-name-interfaces ×8 占位随摘面退役）；routes.rb 批② 注记。测试基建收口：
  business_helpers.create_parameter raw INSERT 翻案（模型已删但 **testrec_param_fk DB FK 仍在**
  —— schema.ts drizzle `foreignKey({name:...})` 语法 grep `.references(` 漏检）；schema_parity
  CODE_PK_MODELS 收缩 [InspectionReportName]。phase lock 正门在案：L4 6× ForeignKeyViolation
  红灯证据落盘 → --to green → 修 → 全绿。**废弃 72 行提案已 staged**（.state/tree-change.json
  approved:false，待人工 --approve；与 springboot 72 同集）。**兄弟仓同步清单**：fastapi /
  kotlin / laravel / go / django 五仓同摘面回放（本批后续任务）；nextjs/aspnetcore/springboot
  已先行。

- chore(shared): **契约镜像同步——四码表 tenantId 摘键+models 中文 @doc 补齐（shared 8546aa6..4d42191 随批，2026-12-13，go 0eaee84 / laravel c4e2f86 同波）**——gen-shared regen 追平本仓落后多批的生成区漂移（上次 regen 停留在 e1e92fa 2026-11-01）：manifest 120→133 op，13 op 新增（calc evaluate/record ×2、print ×3、report-name-interfaces ×8）按仓内「路由壳先行、业务实装后续切片替换」惯例 GenStubsController 501 NOT_IMPLEMENTED 占位钉路由面（go gen_stubs_impl / laravel GenStubsController 双先例 rails 移植；/links 静态段声明序在 /:code 之前防动态段抢匹配）；manifest 另随窗追认两处旧摘键 required（InspectionParameter rawName/canonicalName=0013、CreateParamInterfaceRequest componentPath=0002——列已摘、生成面追平）。手写面机械修：catalog_service entry_dto 摘死键 `tenant_id: nil` + stale「契约 required tenantId」注（4d42191 四码表摘键后 DTO 恒不携该键——render 层 nil 剔除语义不变，catalog_test 断言翻 `key? == false` 缺键式镜像 0002/0013 先例）；route_parity 头注 120→133。phase lock 正门在案：regen 后 parity 缺 13 op 的真红窗（routes/stub 回退复现取证）→ L4 红灯证据落盘 → --to green → 恢复实现，ADR-0044 全流程。

- fix(auth): **1.B⑯ 三缺陷批② refresh 租户保留链（2026-12-10，六仓回放首仓，nextjs 6517279 镜像）**——修前 RT 不嵌 tenant_id（`issue_refresh` 两参，claim 恒空）+ refresh 只读 RT claim：每次刷新静默重置回快照首租户（switch-tenant 已选租户被冲掉）。修复四面：①`lib/lab_auth/token_service.rb` `issue_refresh` 第三可选参 tenant_id（嵌 RT claim）+ `verify!` 加 `ignore_expiration` 开关；②`app/services/auth/auth_service.rb` `session()` 发 RT 即嵌已选租户（login/callback/switch/refresh 全路径）+ `retained_tenant`（链 1 Authorization 头 access claim ignoreExpiration 验签，陈旧/异签/伪造静默跳过 → 链 2 RT claim）+ `refresh_current`（链 3 保留租户 ∈ 快照 membership 才生效，∉ 弃用落快照首租户；空数组 claim 仍生效）；③controller 透传 Authorization 头。TDD：auth_flow_test 四新例红目击（3F+3E ArgumentError，gate --only L4 取证 phase lock 正门出红）→ 全绿 192/192 → 门 L0-L5 exit 0。**兄弟仓同步清单**：springboot/aspnetcore/fastapi/laravel/go 五仓同缺陷回放（本批后续）；prod tag 部署随批尾。

- fix(summary): **todayTestCount 时区窗翻案——「今天」改 Time.zone.today（2026-12-10 实锤）**：`summary_service.today_test_count` 取 UTC 日（2026-10-21 旧修）而 `r.created_at.to_s` 经 `config.time_zone='Beijing'`（5.113 人裁）渲染 +0800——00:00-08:00 窗内两钟错位，新单恒判非当日（SummaryApiTest 窗内 2F 实锤，白天跑门恒绿掩盖）。比较基准改 `Time.zone.today` 与渲染同钟（Beijing 语义=用户面「今日」裁定一致）。**同面跨栈核查挂账**：springboot/aspnetcore/fastapi/laravel/go/nextjs 的 summary「今日」判定是否同病（窗内复跑才显形），随各仓本批回放顺带核查。

- fix(deploy): **CORS 收尾批勘误——deploy 脚本两处实改 lab-angular origin（2026-12-07 追加）**
  ——前条 chore(cors)「deploy 脚本 bootstrap printf 初值/append_if_missing 缺省值已含本域」
  与实况不符：实查 master 脚本，bootstrap printf 初值与 origin 级 reconcile loop 清单均无
  `https://lab-angular.xiangru.uk`（当时仅 .env.production 落值；本仓无 CORS append_if_missing
  件）。tag deploy 后 prod OPTIONS 实测 403 实锤——已知 origin（lab-react）对照回显正常，
  定性=白名单缺项非机制坏。本批实改：bootstrap printf 初值 + reconcile loop 清单补本 origin；
  CORS 生效随本仓 tag deploy（reconcile 对存量 env-file 补 origin + 容器重启）。
  **坑指纹：CHANGELOG 声称「脚本已含 origin」必须 grep 实查，勿凭叙述定性。**
  兄弟仓同步清单：lab-springboot / lab-aspnetcore（三处同款勘误）、lab-kotlin（两处，无 loop）、
  lab-go / lab-laravel / lab-fastapi（CORS 同步债①②③，整仓 0 hit，另批）。
- fix(shared-drift): **共享契约漂移追补批——本仓补齐 shared migrations 0002/0004/0006/
  0007/0008/0013/0016 + V018 三键 + 2026-11-09 六裁定的六域镜像（2026-12-07，
  gate L0-L5 全绿 exit 0；修复 c7bb72e 落红在册的 L4 真欠账）**。五域六面：
  ① 码表四实体摘租户（六裁定：brands/grades/models/specs 全局共享无 tenant_id 列，
  CatalogService list/find!/entry_attrs 摘 tenant，DTO tenantId 恒 null——springboot
  InspectionCatalogMapper.toDto 同形状「字段在、不赋值」；catalog_test
  assert_tenant_isolation → assert_global_sharing 异租户可见可改）；
  ② 样本摘 curingCondition/age（0008 退役列，UPDATE_FIELDS+dto 摘除）；
  ③ 报告名称摘 extFields（0007 域重组：接口面走 report-name-interfaces 链，传入不落
  不回显）；④ 技术要求 conditions 升 PK 第 4 键（0016：VARIANTS 六变体、NULLABLE 出列，
  apply_update 摘 conditions——PK 列不可经 update 改）；
  ⑤ 计算方法 V018 三键重构（model primary_key 2→3 列；create 必填 testingStandardCode
  R6-2 禁兜底 + 撞三键 400 禁 merge；get/update 契约 2 段路径=族内 testing_standard ASC
  首行（nextjs 形状真源）；delete 删整族族空才 404；reportNameCode/specimenCount 摘除；
  update 面摘 testingStandardCode PK 列）；
  ⑥ 检测字典+参数接口+检测记录（objects 对象表无专项列——create 只校验必填，specialty
  走 inspection_specialty_objects 链 list 过滤链表 pluck、DTO specialtyOf 链首行镜像
  springboot；parameters 摘 raw_name/canonical_name/method_text/aliases（0013）；
  param_interfaces create 必填仅 code、摘 componentPath/sortOrder/isOfficial
  （0002/0004），version 服务端管理常量 1，list order :code；link 契约摘 config
  （ParamInterfaceLink 4 键 + inspectionStandardCode）；test_records 摘 requirementCode
  （0002），ext 缺省 {}（ADR-0056 nextjs 同裁定）。测试面同批镜像 7 文件
  （lab_support seed 链表挂专项 + 链接测试摘 config）。失败集对照：45 errors + 1 failure
  （含陈旧实现 UnknownAttributeError 族）→ 0，全绿。
  兄弟仓同步清单：无（本仓单边欠账追补；**发现 springboot TechnicalRequirementKey
  仍 8 列未含 conditions、rules 「tr 8 键」同批前快照——0016 追补挂账待另批**）。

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
