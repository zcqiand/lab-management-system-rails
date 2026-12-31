# frozen_string_literal: true

module Auth
  # 认证域服务（lab-springboot AuthService 1:1 镜像，ADR-0008）：
  # - JWT：LabAuth::TokenService 出真签名（HS256）
  # - SSO：SaasAuthClient 真调 saas /oauth/token；SaasMeClient 拿 /me 快照
  # - CSRF：state 由前端生成，后端透传（RFC 6749 §10.12），后端不校验
  # - refresh：lab refresh token 内嵌 saas refresh token（rotate-once）
  # 菜单/租户快照：进程内 30min TTL（SnapshotCache），SSO/refresh/密码登录时点填充。
  class AuthService
    # msw 权限集（admin 全量 11 项，handlers-extra.ts:160-175 镜像）
    DEMO_PERMISSIONS = %w[
      contract:read contract:write sample:read sample:write report:read report:write
      report:issue inspection:read inspection:write audit:read *
    ].freeze

    # lab 家族在 saas 注册的 appCode（seeds apps.json）
    LAB_APP_CODE = 'lab-management'

    # B 案 en 孪生键（saas 语言租户 per-locale client）
    LAB_APP_CODE_EN = 'lab-management-en'

    # B 案五语补全（2026-12-31，alice-ja 空菜单实付）：saas per-locale 孪生键全集。
    # 新语言进家族须三处同批：saas client 注册、本清单、app_code_for_locale。
    PER_LOCALE_APP_CODES = %w[
      lab-management-tw lab-management-en lab-management-ja lab-management-de lab-management-es
    ].freeze

    # B 案选键（2026-12-29 镜像波，正典=lab-nextjs menu-snapshot.ts）：locale → 菜单
    # appCode 键映射。五语补全（2026-12-31，alice-ja 空菜单实付）：saas per-locale client
    # 六语齐全（oauth_client seeds-i18n），原映射只接了 en 腿 → ja/tw/de/es 用户全空菜单。
    # en/ja/de/es 族（含子标签，大小写不敏感）→ 对应 per-locale 孪生键；zh 族拆分
    # zh-TW → -tw，zh/zh-CN（默认）→ LAB_APP_CODE；其余（含 nil/空串/乱值）→ base。
    # 入参吃全标签（"zh-TW"/"ja-JP"），调用方勿再截首主子标签。分工：语言租户孪生行管
    # 「有没有」（saas 侧数据），Accept-Language 头管「取哪份」（本侧选键）——两通道互补，
    # 任一侧缺失都是如实空。
    def self.app_code_for_locale(locale)
      norm = locale.to_s.strip.downcase
      return LAB_APP_CODE if norm.empty?

      # zh 族拆分在前：zh-TW → -tw；zh/zh-CN/zh-HK 等其余 → base
      return 'lab-management-tw' if norm == 'zh-tw' || norm.start_with?('zh-tw-')

      %w[en ja de es].each do |key|
        return "lab-management-#{key}" if norm == key || norm.start_with?("#{key}-")
      end

      LAB_APP_CODE
    end

    # DI 端口清单：实例变量名 → 缺省实现（initialize kwargs 全可注入）
    DEFAULT_DEPS = {
      directory: UserDirectory, saas_auth: SaasAuthClient, saas_me: SaasMeClient,
      token_service: LabAuth::TokenService, menu_cache: SnapshotCache,
      membership_cache: SnapshotCache, menu_mapper: SaasMenuMapper
    }.freeze

    # 进程内单例（目录与快照缓存跨请求存活；test 用 .reset! 隔离）
    def self.instance
      @instance ||= new
    end

    def self.reset!
      @instance = nil
    end

    # kwargs 全缺省 = DI 缝（测试注入 stub 用）；显式端口清单在 DEFAULT_DEPS
    def initialize(**deps)
      DEFAULT_DEPS.each do |name, klass|
        instance_variable_set("@#{name}", deps.fetch(name) { klass.new })
      end
    end

    attr_reader :directory, :saas_auth, :saas_me

    # === 密码登录（M01.F05.I01；native-login 同口径） ===

    def login(body)
      username = body[:username].to_s.strip
      password = body[:password].to_s
      raise ArgumentError, 'username and password are required' if username.empty? || password.empty?

      # REQ-2026-023（2026-10-11 人裁方案 A）：账密校验代理 saas IdP——请求体账密调
      # saas /api/v1/auth/login（clientId=LAB_SAAS_CLIENT_ID），本地 LAB_AUTH_DEV_PASSWORD /
      # check_password? 路径退役（凭据真源=saas 库）。错误映射五仓统一：saas 4xx → 401
      # INVALID_CREDENTIALS（不透传）；5xx/不可达 → 502 SAAS_UNAVAILABLE。
      saas_login = proxy_saas_login(username, password)
      saas_user = saas_login.user || {}
      # 平台租户名富化 hoist：tenants 映射与会话 tenant_key 解析同源（2026-10-20 人裁）
      tenants, name_by_id = login_tenants_with_names(saas_login, saas_user)
      user = login_user(saas_login, saas_user, tenants)
      # 密码登录用户无 per-user saas refresh token → 仍用服务账号拉菜单快照
      # （REQ-2026-023 非目标，行为不动：失败不阻塞登录，miss 时 menus 503）
      cache_menus_with_service_account(user.id)
      @membership_cache.put(user.id, tenants)
      upsert_login_directory(saas_user, user)
      # lab 自家 JWT 重签（tenant_id=saas currentTenantId ?? 首租户 → tenant_key，
      # 2026-10-20 人裁「对外交互用 key」）；refresh 维持 dev-placeholder（session
      # 第 4 参 nil，不透传 saas refreshToken）
      session(user, resolve_tenant_key(login_current_tenant(saas_login, tenants), name_by_id),
              tenants)
    end

    # 登录租户列表 + 名字映射成对产出（AbcSize 拆分：login 主体只消费结果）
    def login_tenants_with_names(saas_login, saas_user)
      name_by_id = fetch_tenant_names(saas_login.user_id.presence || saas_user['id'],
                                      saas_login.access_token)
      [tenants_from_login(saas_login.available_tenants || [], name_by_id), name_by_id]
    end

    # 会话 current 租户：saas currentTenantId 优先，缺省落首租户
    def login_current_tenant(saas_login, tenants)
      saas_login.current_tenant_id.presence || tenants.dig(0, :tenant_id)
    end

    # === 刷新 token（M01.F05.I04） ===

    def refresh(body, authz_header = nil)
      token = body[:refreshToken].to_s
      raise ApplicationController::InvalidCredentials, 'missing refresh_token' if token.empty?

      claims = @token_service.verify!(token, typ: LabAuth::TokenService::TYP_REFRESH)
      saas_refresh = claims['saas_refresh_token'].to_s
      if saas_refresh.empty?
        raise ApplicationController::InvalidCredentials,
              'invalid refresh_token: missing saas_refresh_token claim'
      end

      # 1.B⑯ 三缺陷批②租户保留链（nextjs 6517279 镜像）：头链 → RT claim → 快照兜底
      t = @saas_auth.token('refresh_token', refresh_token: saas_refresh)
      hydrate_and_session(retained_tenant(authz_header, claims), t)
    rescue JWT::DecodeError => e # 基类含 ExpiredSignature 与 typ 校验错
      raise ApplicationController::InvalidCredentials, "invalid refresh_token: #{e.message}"
    rescue SaasAuthClient::InvalidGrant, SaasAuthClient::UnauthorizedClient => e
      raise ApplicationController::InvalidCredentials, "saas refresh failed: #{e.message}"
    end

    # 保留链链 1+2（AbcSize 拆分）：
    #   1. Authorization 头 access token 的 tenant_id claim（ignoreExpiration
    #      验签——401 触发的刷新时 access 通常已过期；陈旧/异签/伪造静默跳过）
    #   2. RT 的 tenant_id claim（login/callback/上次 refresh 发 RT 即嵌）
    # （链 3 快照首租户兜底在 hydrate_and_session，claim ∉ membership 弃用）
    def retained_tenant(authz_header, rt_claims)
      if authz_header.to_s.start_with?('Bearer ')
        begin
          c = @token_service.verify!(
            authz_header[('Bearer '.length)..], typ: LabAuth::TokenService::TYP_ACCESS,
                                                ignore_expiration: true
          )
          return c['tenant_id'] if c['tenant_id'].present?
        rescue JWT::DecodeError
          nil # 陈旧/异签/伪造：落 RT claim / 快照兜底
        end
      end
      rt_claims['tenant_id'].presence
    end

    # === 登出（无状态 JWT，服务端无 session store） ===

    def logout(_body); end

    # === 当前会话（M00.F01.I01） ===

    def me(claims)
      user = resolve_user(claims)
      # REQ-2026-023 live 回归：快照 hit 优先（SSO 与密码登录用户同链——密码登录
      # 也在 login 时点填快照）；miss 且持 saas refresh（SSO 用户）→ refresh required；
      # miss 且无 refresh（密码登录用户）→ demo 目录降级。
      cached = @membership_cache.get(user.id)
      # 空快照（[]，非 nil）也是 hit：家族裁定（I2 双栈 4893341/2437aa7，tracker 5.111）
      # 空即空 → tenants=[] currentTenantId=""；不得误判 miss 走 refresh-required/demo 降级
      unless cached.nil?
        current = claims['tenant_id'].presence || cached.first&.[](:tenant_id) || ''
        return { user: user_struct(user), tenants: cached, currentTenantId: current }
      end

      if @directory.get_saas_refresh_token(user.id).present?
        raise ApplicationController::InvalidCredentials,
              "membership snapshot unavailable for user #{user.id} (cache miss); refresh required"
      end

      current = claims['tenant_id'].presence || @directory.default_tenant.tenant_id
      { user: user_struct(user), tenants: directory_tenants(user), currentTenantId: current }
    end

    # === 选租户换发（M00.F02.I01） ===

    def switch_tenant(claims, body)
      user = resolve_user(claims)
      tenant_id = body[:tenantId].to_s
      # REQ-2026-023 live 回归：归属=用户当前会话的租户集（membership 快照，
      # login/sso/refresh 写入），demo 目录只作快照 miss 兜底——写死 demo 字面量
      # 会把 saas UUID 租户 404。命中换发（tenant_id=目标租户），响应租户同源。
      known_tenants = @membership_cache.get(user.id).presence || directory_tenants(user)
      target = known_tenants.find { |t| t[:tenant_id] == tenant_id }
      raise ActiveRecord::RecordNotFound, 'Tenant not found' unless target

      session(user, target[:tenant_id], known_tenants)
    end

    # === 动态菜单 / 权限集（M01.F04.I01/I02） ===

    # miss（快照过期/密码登录未填充/重启/键缺失）抛 MenusUnavailable → 503；
    # demo 兜底已删（2026-08-27），前端 useBackendMenus 失败回退静态菜单。
    # B 案镜像波（2026-12-29）：快照双树（appCode → 树），app_code 选键读；
    # 键缺失如实 503，不跨键 fallback。
    def menus(claims, app_code)
      sub = claims && claims['sub']
      snapshot = @menu_cache.get(sub)
      tree = snapshot && snapshot[app_code]
      raise MenusUnavailable, "menu snapshot unavailable for user #{sub}; re-login to refresh" if tree.nil?

      tree
    end

    def permissions
      { permissions: DEMO_PERMISSIONS }
    end

    # === SSO 跳转（M01.F05.I02） ===

    # 302 跳板语义（2026-08-29 收敛）：直接回 saas 登录页 URL（带 redirect_uri+state+client_id），
    # 调用方 redirect_uri 缺失 fail-fast（ADR-0019，2026-09-23 跨前端事故同款）。
    def sso_authorize(business_redirect, frontend_state)
      raise ArgumentError, 'missing redirect_uri' if business_redirect.blank?

      state = frontend_state.to_s
      authorize_url = "#{ENV.fetch('LAB_SSO_LOGIN_URL')}/login" \
                      "?redirect_uri=#{CGI.escape(business_redirect)}" \
                      "&state=#{CGI.escape(state)}" \
                      "&client_id=#{CGI.escape(ENV.fetch('LAB_SAAS_CLIENT_ID'))}"
      { 'authorizeUrl' => authorize_url, 'state' => state }
    end

    # === SSO 回调（M01.F05.I03） ===

    def sso_callback(body)
      raise ArgumentError, 'missing body' if body.blank?

      t = @saas_auth.token('authorization_code', code: body[:code].to_s,
                                                 redirect_uri: body[:redirectUri].presence)
      hydrate_and_session(nil, t, callback: true)
    rescue SaasAuthClient::InvalidGrant => e
      raise e # 400 INVALID_GRANT（code 重放/过期，对齐 lab-msw 契约）
    rescue SaasAuthClient::UnauthorizedClient => e
      raise ApplicationController::InvalidCredentials, e.message
    end

    private

    # 账密代理出站（REQ-2026-023）。错误归类：saas 4xx → 401（不透传 saas 内部码）；
    # 5xx/连接失败 → SaasIdpUnavailable（ApplicationController 映射 502 SAAS_UNAVAILABLE）
    def proxy_saas_login(username, password)
      @saas_auth.user_login(username, password)
    rescue SaasAuthClient::InvalidGrant, SaasAuthClient::UnauthorizedClient
      raise ApplicationController::InvalidCredentials, 'Invalid username or password'
    rescue SaasAuthClient::UpstreamUnavailable => e
      raise SaasIdpUnavailable, "saas IdP unavailable: #{e.message}"
    end

    # REQ-2026-023 live 回归（2026-10-11 五目标 401 指纹）：密码登录用户落
    # directory（镜像 upsert_lab_user 链）——me/switch_tenant 的 resolve_user
    # 按 sub=saas user id 解析，不落目录必 unknown user 401。5.120 家族裁定：
    # upsert 首选 username（login/me 自洽，回 9 月基线），email 缺失才降级——
    # 目录 upsert 第二参兼作键与 username，email-first 曾让 me 报 email 而
    # login 报 username（CT 627/628）。
    def upsert_login_directory(saas_user, user)
      @directory.upsert(user.id, first_presence(user.username, saas_user['email']),
                        user.display_name, user.role_code)
    end

    # saas user → lab CurrentUser 直构（目录落库在 login 主体做，upsert 键同链）；
    # id/username/displayName 三段 presence 回退链（first_presence 空串 falsy 语义——
    # saas 无 displayName 时为空串，家族记忆 saas-no-displayname-empty-string-fallback-trap）
    def login_user(saas_login, saas_user, tenants)
      UserDirectory::CurrentUser.new(
        id: first_presence(saas_user['id'], saas_login.user_id, 'unknown'),
        username: first_presence(saas_user['username'], saas_user['email'], 'unknown'),
        display_name: first_presence(saas_user['displayName'], saas_user['username'],
                                     saas_user['email'], '未知用户'),
        role_code: first_presence(tenants.dig(0, :role_ids, 0), 'member')
      )
    end

    # 首个 presence 值（空串 falsy；压 login 回退链的 rubocop Metrics 分支数）
    def first_presence(*values)
      values.find(&:presence)
    end

    # availableTenants → MyTenant hash（REQ-2026-023）：过滤 removed/无 tenantId 后
    # 复用 memberships 同款映射（富化 miss 降级 code=name=tenantId，与 tenants_from 同语义）
    def tenants_from_login(available, name_by_id)
      tenants_from(active_available_tenants(available), name_by_id)
    end

    def active_available_tenants(available)
      (available || []).reject { |t| t['tenantId'].blank? || t['status'] == 'removed' }
    end

    # saas token 到手后的公共水合：whoami → upsert 目录 → 菜单快照 → refresh token
    # 存回（rotate-once）→ 平台租户名富化 → memberships 快照 → 签发会话。
    def hydrate_and_session(tenant_id, t, callback: false)
      saas_user = @saas_me.whoami(t.access_token)
      lab_user = upsert_lab_user(saas_user)
      cache_menus(lab_user.id, t.access_token)
      @directory.set_saas_refresh_token(lab_user.id, t.refresh_token)
      name_by_id = fetch_tenant_names(lab_user.id, t.access_token)
      tenants = snapshot_memberships(lab_user.id, t.access_token, name_by_id)
      # callback（SSO）路径 current 租户经 tenant_key 解析（2026-10-20 人裁）；
      # refresh 路径走保留链租户收敛（AbcSize 拆分）
      current = if callback
                  resolve_tenant_key(saas_user['currentTenantId'], name_by_id)
                else
                  refresh_current(tenant_id, tenants)
                end
      session(lab_user, current, tenants, t.refresh_token)
    rescue SaasMeClient::UpstreamUnavailable => e
      raise SaasAuthClient::UpstreamUnavailable, e.message
    end

    # saas email 桥接目录 upsert（ADR-0008）：命中即复用，未命中以 viewer 落地
    def upsert_lab_user(saas_user)
      @directory.find_by_email(saas_user['email'].to_s) || @directory.upsert(
        saas_user['id'].to_s, saas_user['email'].to_s, saas_user['displayName'].to_s, 'viewer'
      )
    end

    # memberships 快照 + 平台租户名富化，进缓存（me() 的 SSO 租户体系数据源）
    def snapshot_memberships(user_id, saas_access_token, name_by_id = nil)
      name_by_id ||= fetch_tenant_names(user_id, saas_access_token)
      tenants = tenants_from(@saas_me.list_my_tenants(saas_access_token), name_by_id)
      @membership_cache.put(user_id, tenants)
      tenants
    end

    # 保留链链 3 + membership 校验（1.B⑯ 三缺陷批②，nextjs 6517279 镜像）：
    # 保留租户 ∈ 快照 membership 才生效；claim ∉ membership 弃用落快照首租户；
    # 快照空数组时 claim 仍生效——空数组不再静默丢租户。
    def refresh_current(tenant_id, tenants)
      tid = tenant_id.presence
      tid = nil if tenants.any? && tenants.none? { |t| t[:tenant_id] == tid }
      tid || tenants.dig(0, :tenant_id)
    end

    def resolve_user(claims)
      sub = claims && claims['sub'].to_s
      raise ApplicationController::InvalidCredentials, 'missing sub claim' if sub.empty?

      @directory.find_by_id(sub) || @directory.find_by_email(sub) ||
        @directory.find_by_username(sub) or
        raise ApplicationController::InvalidCredentials, "unknown user: #{sub}"
    end

    def session(user, tenant_id, tenants, saas_refresh_token = nil)
      access_token = @token_service.issue_access(user.id, tenant_id)
      # RT 嵌已选租户（1.B⑯ 三缺陷批②）：refresh 保留链链 2 的 claim 来源
      refresh_token = @token_service.issue_refresh(
        user.id, saas_refresh_token || 'dev-placeholder', tenant_id
      )
      use_tenants = tenants || directory_tenants(user)
      { token: access_token, refreshToken: refresh_token, user: user_struct(user),
        tenants: use_tenants }
    end

    def directory_tenants(user)
      @directory.tenants_of(user.username).map { |t| tenant_struct(t) }
    end

    # memberships → MyTenant hash；命中富化 tenant_id=code=tenantKey（2026-10-20 tenant_key
    # 人裁）/name=真名；miss 降级原 tenantId（切租户器不空）
    def tenants_from(memberships, name_by_id)
      (memberships || []).map do |m|
        t = name_by_id[m['tenantId']] || {}
        tid = t['tenantKey'].presence || m['tenantId']
        { tenant_id: tid,
          code: tid,
          name: t['name'].presence || m['tenantId'],
          role_ids: m['roleIds'] || [] }
      end
    end

    # 2026-10-20 tenant_key 人裁：对外交互用 key，不用 UUID。平台租户列表命中且 tenantKey
    # 非空 → tenantKey；miss/lookup 失败降级原标识（与 tenants_from 同款 best-effort 语义）。
    def resolve_tenant_key(saas_tenant_id, name_by_id)
      t = name_by_id[saas_tenant_id.to_s] || {}
      t['tenantKey'].presence || saas_tenant_id
    end

    # 失败只 warn 返空（best-effort，不阻塞登录；名字降级 tenantId）
    def fetch_tenant_names(user_id, saas_access_token)
      return {} if user_id.nil? || saas_access_token.nil?

      @saas_me.list_platform_tenants(saas_access_token)
              .select { |t| t['id'].present? }
              .index_by { |t| t['id'] }
    rescue StandardError => e
      Rails.logger.warn("tenant name lookup failed for user #{user_id}: #{e.message}")
      {}
    end

    # SSO/refresh 时点唯一持有 saas accessToken 的窗口，顺手拉菜单快照；失败不阻塞。
    # B 案镜像波（2026-12-29，正典=lab-nextjs cacheMenuSnapshot）：一次无参全量拉
    # saas /me/menus 落缓存；saas map 缺键如实存空树，不跨键 fallback。
    # 五语补全（2026-12-31）：双键扩六键（base + 五 per-locale 孪生）。
    def cache_menus(user_id, saas_access_token)
      return if user_id.nil? || saas_access_token.nil?

      map = @saas_me.list_my_menus_map(saas_access_token)
      by_app = {}
      ([LAB_APP_CODE] + PER_LOCALE_APP_CODES).each do |key|
        by_app[key] = @menu_mapper.map(map[key] || [])
      end
      @menu_cache.put(user_id, by_app)
    rescue StandardError => e
      Rails.logger.warn("menu snapshot fetch failed for user #{user_id}: #{e.message}")
    end

    # 密码登录路径：用服务账号登 saas 换 token 再拉菜单；失败只 warn
    def cache_menus_with_service_account(user_id)
      return if user_id.nil?

      t = @saas_auth.service_login(ENV.fetch('LAB_SAAS_SERVICE_USER'),
                                   ENV.fetch('LAB_SAAS_SERVICE_PASSWORD'))
      cache_menus(user_id, t.access_token)
    rescue StandardError => e
      Rails.logger.warn("service-account menu snapshot failed for user #{user_id}: #{e.message}")
    end

    def user_struct(user)
      { id: user.id, username: user.username, displayName: user.display_name,
        roleCode: user.role_code }
    end

    def tenant_struct(t)
      { tenant_id: t.tenant_id, code: t.code, name: t.name, role_ids: t.role_ids }
    end
  end
end
