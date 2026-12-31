# frozen_string_literal: true

require 'test_helper'

# M00.F01/F02 + M01.F04/F05 认证域集成测试（镜像 lab-ct auth*.test.ts 断言口径 +
# lab-springboot AuthService 语义）。saas 上游用注入 stub（不真打 :5101）；
# 真链路对拍归 lab-ct live。
class AuthFlowTest < ActionDispatch::IntegrationTest
  MANAGED_TENANTS = [
    { 'tenantId' => 'ten-saas-1', 'roleIds' => ['r1'] },
    { 'tenantId' => 'ten-saas-2', 'roleIds' => [] }
  ].freeze
  PLATFORM_TENANTS = [
    { 'id' => 'ten-saas-1', 'name' => '市检测中心', 'tenantKey' => 'city' },
    { 'id' => 'ten-saas-2', 'name' => '区检测站', 'tenantKey' => 'district' }
  ].freeze
  SAAS_MENU_TREE = [
    { 'id' => 'm1', 'code' => 'dash', 'title' => '工作台', 'type' => 'group',
      'sortOrder' => 2, 'children' => [
        { 'id' => 'm11', 'code' => 'summary', 'title' => nil, 'type' => 'page',
          'sortOrder' => 1, 'children' => [] }
      ] },
    { 'id' => 'm0', 'code' => 'contract', 'title' => '合同', 'type' => 'page',
      'sortOrder' => 1, 'children' => [] }
  ].freeze
  SAAS_MENU_TREE_EN = [
    { 'id' => 'e0', 'code' => 'dash-en', 'title' => 'Dashboard', 'type' => 'page',
      'sortOrder' => 1, 'children' => [] }
  ].freeze
  SAAS_MENU_MAP = {
    Auth::AuthService::LAB_APP_CODE => SAAS_MENU_TREE,
    Auth::AuthService::LAB_APP_CODE_EN => SAAS_MENU_TREE_EN
  }.freeze
  SAAS_MENU_MAP_BASE_ONLY = { Auth::AuthService::LAB_APP_CODE => SAAS_MENU_TREE }.freeze

  def setup
    super
    Auth::AuthService.reset!
    @svc = Auth::AuthService.instance
    stub_service_login
    stub_user_login_demo
    stub_token
    stub_saas_me
  end

  def teardown
    Auth::AuthService.reset!
  end

  test 'M00.F01.I02 login success returns token pair, demo user and 3 tenants' do
    post '/api/auth/login', params: { username: 'alice', password: 'dev123456' }, as: :json
    assert_response :success
    body = JSON.parse(response.body)
    assert body['token'].present?
    assert body['refreshToken'].present?
    assert_equal 'USER-A', body.dig('user', 'id')
    assert_equal 'alice', body.dig('user', 'username')
    assert_equal 3, body['tenants'].size
    assert_equal 'TENANT-001', body.dig('tenants', 0, 'tenantId')
  end

  test 'login wrong password is 401 INVALID_CREDENTIALS' do
    # REQ-2026-023：校验代理 saas IdP —— saas 4xx（口令错）→ 401（不透传）
    @svc.saas_auth.define_singleton_method(:user_login) do |_u, _p|
      raise Auth::SaasAuthClient::InvalidGrant, 'saas 400 wrong password'
    end
    post '/api/auth/login', params: { username: 'alice', password: 'nope' }, as: :json
    assert_response :unauthorized
    assert_equal 'INVALID_CREDENTIALS', JSON.parse(response.body)['code']
  end

  test 'login missing username is 400' do
    post '/api/auth/login', params: { username: '', password: 'x' }, as: :json
    assert_response :bad_request
  end

  test 'native login shares the same credential path' do
    post '/api/auth/native-login', params: { username: 'alice', password: 'dev123456' }, as: :json
    assert_response :success
    assert_equal 'USER-A', JSON.parse(response.body).dig('user', 'id')
  end

  # === REQ-2026-023：登录账密校验代理 saas IdP（五仓统一语义锁） ===

  test 'M01.F05.I01 login proxies saas IdP and maps saas identity with lab jwt resign' do
    recorded = stub_proxy_login
    # 平台租户只富化 ten-saas-1（ten-saas-2 不在列表 → 降级 tenantId）
    @svc.saas_me.define_singleton_method(:list_platform_tenants) do |_t|
      [{ 'id' => 'ten-saas-1', 'name' => '市检测中心', 'tenantKey' => 'city' }]
    end

    post '/api/auth/login', params: { username: 'alice', password: 'pw-123' }, as: :json
    assert_response :success
    body = JSON.parse(response.body)
    # 出站透传：账密原值进 user_login
    assert_equal 'alice', recorded[:username]
    assert_equal 'pw-123', recorded[:password]
    assert_proxy_user_mapped(body)
    assert_proxy_tenants_enriched(body)
    assert_proxy_lab_jwt(body)
  end

  test 'M01.F05.I01 login saas unavailable is 502 SAAS_UNAVAILABLE' do
    @svc.saas_auth.define_singleton_method(:user_login) do |_u, _p|
      raise Auth::SaasAuthClient::UpstreamUnavailable, 'saas connect failed'
    end
    post '/api/auth/login', params: { username: 'alice', password: 'pw' }, as: :json
    assert_response :bad_gateway
    assert_equal 'SAAS_UNAVAILABLE', JSON.parse(response.body)['code']
  end

  # === REQ-2026-023 live 回归（2026-10-11 五目标同时失败指纹） ===
  # 现场：登录 sub=saas user id / tenant_id claim=saas 租户，但登录链不落
  # directory upsert + membership 快照 → me/switch_tenant 的 resolve_user
  # 报 unknown user 401；switch_tenant 归属校验写死 demo 字面量 → saas 租户 404。
  # 契约：登录后 me/switch 必须与登录响应同一租户体系（2026-09-03 对齐约束：
  # tenants.find(activeTenantId) 必命中）。

  test 'M00.F01.I01 M00.F02.I01 login session coherence me and switch stay in saas tenant system' do
    stub_uuid_login
    post '/api/auth/login', params: { username: 'alice', password: 'pw-123' }, as: :json
    assert_response :success
    body = JSON.parse(response.body)
    tid = body.dig('tenants', 0, 'tenantId')
    assert_equal '00000000-0000-0000-0000-000000000001', tid

    # me：resolve_user 必须能解析密码登录签发的 sub；租户与登录响应同体系
    get '/api/auth/me', headers: auth_header(body['token'])
    assert_response :success
    me = JSON.parse(response.body)
    assert_equal tid, me.dig('tenants', 0, 'tenantId')
    assert_equal body['tenants'].size, me['tenants'].size
    # 5.120 家族裁定：login/me username 自洽（修前 email-first upsert 让 me 报
    # alice@saas.local、login 报 alice——CT 627/628 分叉根源）
    assert_equal body.dig('user', 'username'), me.dig('user', 'username')

    # switch-tenant：登录响应里的租户可切 → 200 + 3 段真 JWT（tenant_id=目标租户）
    post '/api/auth/switch-tenant', params: { tenantId: tid },
                                    headers: auth_header(body['token']), as: :json
    assert_response :success
    switched = JSON.parse(response.body)
    assert_equal 3, switched['token'].split('.').length
    claims = LabAuth::TokenService.new.verify!(switched['token'])
    assert_equal tid, claims['tenant_id']
  end

  test 'me without token is 401' do
    get '/api/auth/me'
    assert_response :unauthorized
  end

  test 'me with demo token returns directory tenants and default tenant' do
    get '/api/auth/me', headers: auth_header(access_token('USER-A'))
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal 'TENANT-001', body['currentTenantId']
    assert_equal 3, body['tenants'].size
    assert_equal 'city-lab', body.dig('tenants', 0, 'code')
  end

  test 'me with unknown sub is 401' do
    get '/api/auth/me', headers: auth_header(access_token('ghost'))
    assert_response :unauthorized
  end

  test 'permissions returns the 11-item demo set' do
    get '/api/auth/permissions', headers: auth_header(access_token('USER-A'))
    assert_response :success
    assert_equal 11, JSON.parse(response.body)['permissions'].size
  end

  test 'menus without snapshot is 503 MENUS_UNAVAILABLE (demo fallback removed)' do
    get '/api/auth/menus', headers: auth_header(access_token('USER-A'))
    assert_response :service_unavailable
    assert_equal 'MENUS_UNAVAILABLE', JSON.parse(response.body)['code']
  end

  test 'menus after login returns mapped snapshot sorted by sortOrder' do
    login_alice
    get '/api/auth/menus', headers: auth_header(access_token('USER-A'))
    assert_response :success
    tree = JSON.parse(response.body)
    assert_equal(%w[m0 m1], tree.map { |n| n['id'] })
    assert_equal '工作台', tree[1]['label']
    # title nil → code 回退；group 无 icon → resource 兜底
    child = tree[1]['children'].first
    assert_equal 'summary', child['label']
    assert_equal 'resource', tree[1]['icon']
  end

  # === B 案镜像波（2026-12-29，正典=lab-nextjs menu-snapshot.ts / menus route） ===

  test 'app_code_for_locale maps en family to en twin key, everything else to base' do
    assert_equal Auth::AuthService::LAB_APP_CODE_EN, Auth::AuthService.app_code_for_locale('en')
    assert_equal Auth::AuthService::LAB_APP_CODE_EN, Auth::AuthService.app_code_for_locale('en-US')
    assert_equal Auth::AuthService::LAB_APP_CODE_EN, Auth::AuthService.app_code_for_locale('EN-GB')
    assert_equal Auth::AuthService::LAB_APP_CODE, Auth::AuthService.app_code_for_locale('zh-CN')
    assert_equal Auth::AuthService::LAB_APP_CODE, Auth::AuthService.app_code_for_locale('zh')
    assert_equal Auth::AuthService::LAB_APP_CODE, Auth::AuthService.app_code_for_locale('garbage')
    assert_equal Auth::AuthService::LAB_APP_CODE, Auth::AuthService.app_code_for_locale(nil)
    assert_equal Auth::AuthService::LAB_APP_CODE, Auth::AuthService.app_code_for_locale('')
  end

  test 'menus with Accept-Language en-US returns en twin tree' do
    login_alice
    get '/api/auth/menus', headers: auth_header(access_token('USER-A'))
                                    .merge('Accept-Language' => 'en-US,en;q=0.9')
    assert_response :success
    tree = JSON.parse(response.body)
    assert_equal(['e0'], tree.map { |n| n['id'] })
    assert_equal 'Dashboard', tree[0]['label']
  end

  test 'menus without Accept-Language falls back to base tree' do
    login_alice
    get '/api/auth/menus', headers: auth_header(access_token('USER-A'))
    assert_response :success
    tree = JSON.parse(response.body)
    assert_equal(%w[m0 m1], tree.map { |n| n['id'] })
  end

  test 'menus with en header but stored snapshot missing en key is 503 not cross-key fallback' do
    # 镜像 springboot 正典：直塞缓存只灌 base 键（绕 cache_menus 双键补空）——
    # 快照键缺失=miss，503；绝不回退 base 树
    cache = Auth::SnapshotCache.new
    cache.put('USER-A', { Auth::AuthService::LAB_APP_CODE => [{ 'id' => 'm0', 'label' => '合同' }] })
    svc = Auth::AuthService.new(menu_cache: cache)

    assert_raises(Auth::MenusUnavailable) do
      svc.menus({ 'sub' => 'USER-A' }, Auth::AuthService::LAB_APP_CODE_EN)
    end
  end

  test 'menus after login with saas en key missing returns empty en tree as-hit' do
    # cache_menus 对 saas 缺键如实存空树：en 请求命中空树返 200 []，
    # 不跨键回退 base 树（正典=lab-nextjs 双键补空语义）
    @svc.saas_me.define_singleton_method(:list_my_menus_map) { |_t| SAAS_MENU_MAP_BASE_ONLY }
    login_alice
    get '/api/auth/menus', headers: auth_header(access_token('USER-A'))
                                    .merge('Accept-Language' => 'en-US')
    assert_response :success
    assert_equal [], JSON.parse(response.body)
  end

  # === 五语补全（2026-12-31，alice-ja 空菜单实付；正典=lab-springboot 7fc4f72） ===

  SAAS_MENU_TREE_TW = [
    { 'id' => 't0', 'code' => 'dash-tw', 'title' => '繁體工作台', 'type' => 'page',
      'sortOrder' => 1, 'children' => [] }
  ].freeze
  SAAS_MENU_TREE_JA = [
    { 'id' => 'j0', 'code' => 'dash-ja', 'title' => 'ダッシュボード', 'type' => 'page',
      'sortOrder' => 1, 'children' => [] }
  ].freeze
  SAAS_MENU_MAP_TW_JA = {
    Auth::AuthService::LAB_APP_CODE => SAAS_MENU_TREE,
    'lab-management-tw' => SAAS_MENU_TREE_TW,
    'lab-management-ja' => SAAS_MENU_TREE_JA
  }.freeze

  test 'app_code_for_locale maps five-language families to twin keys, zh/garbage to base' do
    # 五语补全：ja/de/es 族（含子标签，大小写不敏感）→ 对应 per-locale 孪生键
    assert_equal 'lab-management-ja', Auth::AuthService.app_code_for_locale('ja')
    assert_equal 'lab-management-ja', Auth::AuthService.app_code_for_locale('ja-JP')
    assert_equal 'lab-management-ja', Auth::AuthService.app_code_for_locale('JA')
    assert_equal 'lab-management-de', Auth::AuthService.app_code_for_locale('de')
    assert_equal 'lab-management-de', Auth::AuthService.app_code_for_locale('de-DE')
    assert_equal 'lab-management-es', Auth::AuthService.app_code_for_locale('es')
    assert_equal 'lab-management-es', Auth::AuthService.app_code_for_locale('es-ES')
    # zh 族拆分：zh-TW（全标签，大小写不敏感）→ tw 孪生键；zh/zh-CN 默认 → base
    assert_equal 'lab-management-tw', Auth::AuthService.app_code_for_locale('zh-TW')
    assert_equal 'lab-management-tw', Auth::AuthService.app_code_for_locale('zh-tw')
    assert_equal 'lab-management-tw', Auth::AuthService.app_code_for_locale('zh-tw-Hant')
    assert_equal Auth::AuthService::LAB_APP_CODE, Auth::AuthService.app_code_for_locale('zh')
    assert_equal Auth::AuthService::LAB_APP_CODE, Auth::AuthService.app_code_for_locale('zh-CN')
    assert_equal Auth::AuthService::LAB_APP_CODE, Auth::AuthService.app_code_for_locale('garbage')
  end

  test 'menus with zh-TW and ja-JP Accept-Language headers pick per-locale twin trees' do
    # AL 头首段全标签透传（截首主子标签则 zh-TW→zh 吃掉 -TW 选 base——第二处实付伤）
    @svc.saas_me.define_singleton_method(:list_my_menus_map) { |_t| SAAS_MENU_MAP_TW_JA }
    login_alice
    get '/api/auth/menus', headers: auth_header(access_token('USER-A'))
                                    .merge('Accept-Language' => 'zh-TW,zh;q=0.9')
    assert_response :success
    tree = JSON.parse(response.body)
    assert_equal(['t0'], tree.map { |n| n['id'] })
    assert_equal '繁體工作台', tree[0]['label']

    get '/api/auth/menus', headers: auth_header(access_token('USER-A'))
                                    .merge('Accept-Language' => 'ja-JP,ja;q=0.9')
    assert_response :success
    tree = JSON.parse(response.body)
    assert_equal(['j0'], tree.map { |n| n['id'] })
    assert_equal 'ダッシュボード', tree[0]['label']
  end

  test 'cache_menus fills six app-code keys, ja readable, other twins stay empty as-is' do
    # 六键落存（base + 五孪生）：saas 只回 -ja → -ja 可读，其余孪生键如实存空树
    # （键缺失才是 miss，不跨键 fallback——正典=lab-nextjs 六键补空语义）
    ja_only_map = { 'lab-management-ja' => SAAS_MENU_TREE_JA }.freeze
    @svc.saas_me.define_singleton_method(:list_my_menus_map) { |_t| ja_only_map }
    login_alice
    svc = Auth::AuthService.instance
    # 密码登录替身用户 id=USER-A（stub_user_login_demo），快照挂该 sub
    tree = svc.menus({ 'sub' => 'USER-A' }, 'lab-management-ja')
    assert_equal(['j0'], tree.map { |n| n['id'] })
    assert_equal 'ダッシュボード', tree[0]['label']
    # 六键齐全：saas 缺的键如实存空数组（hit 非 miss，不抛 MenusUnavailable）
    assert_equal [], svc.menus({ 'sub' => 'USER-A' }, Auth::AuthService::LAB_APP_CODE)
    assert_equal [], svc.menus({ 'sub' => 'USER-A' }, 'lab-management-tw')
    assert_equal [], svc.menus({ 'sub' => 'USER-A' }, 'lab-management-en')
    assert_equal [], svc.menus({ 'sub' => 'USER-A' }, 'lab-management-de')
    assert_equal [], svc.menus({ 'sub' => 'USER-A' }, 'lab-management-es')
  end

  test 'refresh rotates via saas and repopulates membership snapshot' do
    svc = @svc
    stub_token = LabAuth::TokenService.new.issue_refresh('saas-u1', 'old-saas-rt')
    post '/api/auth/refresh', params: { refreshToken: stub_token }, as: :json
    assert_response :success
    body = JSON.parse(response.body)
    # tenants 来自 saas memberships + 平台租户名富化（code=tenantKey, name=真名）
    assert_equal 'city', body.dig('tenants', 0, 'code')
    assert_equal '市检测中心', body.dig('tenants', 0, 'name')
    assert_equal 'saas-u1', body.dig('user', 'id')
    # me() 走 SSO 租户体系（快照命中），currentTenantId 取快照首项
    get '/api/auth/me', headers: auth_header(body['token'])
    assert_response :success
    me = JSON.parse(response.body)
    assert_equal 'city', me['currentTenantId'] # claim=tenant_key（2026-10-20 人裁）
    assert_equal 2, me['tenants'].size
    refute_equal stub_token, body['refreshToken']
    assert svc
  end

  test 'refresh with garbage token is 401' do
    post '/api/auth/refresh', params: { refreshToken: 'not-a-jwt' }, as: :json
    assert_response :unauthorized
  end

  test 'refresh with access-type token is 401' do
    post '/api/auth/refresh', params: { refreshToken: access_token('USER-A') }, as: :json
    assert_response :unauthorized
  end

  test 'refresh without saas_refresh_token claim is 401' do
    token = LabAuth::TokenService.new.issue_refresh('USER-A', '')
    post '/api/auth/refresh', params: { refreshToken: token }, as: :json
    assert_response :unauthorized
  end

  # === 2026-12-10 1.B⑯ 三缺陷批② refresh 租户保留链（nextjs 6517279 镜像） ===
  # 修前：RT 不嵌 tenant_id（issue_refresh 两参）+ refresh 只读恒空的 RT claim
  # → 每次刷新静默重置回快照首租户（switch-tenant 已选租户被冲掉）。

  test 'refresh keeps tenant via RT claim: token carries claim tenant when member' do
    ts = LabAuth::TokenService.new
    stub = ts.issue_refresh('saas-u1', 'old-saas-rt', 'district')
    post '/api/auth/refresh', params: { refreshToken: stub }, as: :json
    assert_response :success
    claims = ts.verify!(JSON.parse(response.body)['token'])
    assert_equal 'district', claims['tenant_id']
  end

  test 'refresh keeps tenant via Authorization header claim (ignoreExpiration) over RT claim' do
    ts = LabAuth::TokenService.new
    stub = ts.issue_refresh('saas-u1', 'old-saas-rt', 'city')
    # 401 触发的刷新通常发生在 access 已过期之后——头链 ignoreExpiration 验签
    post '/api/auth/refresh', params: { refreshToken: stub },
                              headers: auth_header(expired_access_token('saas-u1', 'district')), as: :json
    assert_response :success
    claims = ts.verify!(JSON.parse(response.body)['token'])
    assert_equal 'district', claims['tenant_id']
  end

  test 'refresh claim tenant outside membership falls back to snapshot first tenant' do
    ts = LabAuth::TokenService.new
    stub = ts.issue_refresh('saas-u1', 'old-saas-rt', 'ghost-tenant')
    post '/api/auth/refresh', params: { refreshToken: stub }, as: :json
    assert_response :success
    claims = ts.verify!(JSON.parse(response.body)['token'])
    assert_equal 'city', claims['tenant_id']
  end

  test 'login RT embeds current tenant claim' do
    body = login_alice
    claims = LabAuth::TokenService.new.verify!(
      body['refreshToken'], typ: LabAuth::TokenService::TYP_REFRESH
    )
    assert_equal 'TENANT-001', claims['tenant_id']
  end

  test 'sso authorize echoes caller redirect_uri and state (ADR-0019 no fallback)' do
    # query 参数名是 snake_case redirect_uri（OAuth RFC 6749 §4.1.1 惯例，
    # springboot AuthApi @RequestParam("redirect_uri") + contract-test 同款）。
    # 2026-09-29 live 实锤：读驼峰 redirectUri → ct 全参请求 400。
    get '/api/auth/sso/authorize',
        params: { response_type: 'code', client_id: 'lab-management',
                  redirect_uri: 'http://localhost:5203/login', state: 'csrf-123' }
    assert_response :success
    body = JSON.parse(response.body)
    assert_includes body['authorizeUrl'], 'redirect_uri=http%3A%2F%2Flocalhost%3A5203%2Flogin'
    assert_includes body['authorizeUrl'], 'state=csrf-123'
    assert_includes body['authorizeUrl'], 'client_id=lab-management'
    assert_equal 'csrf-123', body['state']
  end

  test 'sso authorize without redirect_uri is 400' do
    get '/api/auth/sso/authorize', params: { state: 'x' }
    assert_response :bad_request
  end

  test 'sso callback exchanges code, upserts user by email and enriches tenant names' do
    post '/api/auth/sso/callback',
         params: { code: 'one-time-code', redirectUri: 'http://localhost:5203/login' }, as: :json
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal 'saas-u1', body.dig('user', 'id')
    assert_equal 'bob@lab.dev', body.dig('user', 'username')
    assert_equal '市检测中心', body.dig('tenants', 0, 'name')
    # me() 走 SSO 体系：membership 快照命中（回调整时已填充）
    get '/api/auth/me', headers: auth_header(body['token'])
    assert_response :success
    assert_equal 'city', JSON.parse(response.body)['currentTenantId'] # tenant_key 人裁
  end

  test 'me with empty membership snapshot returns 200 empty not refresh-required (I2 family)' do
    # tracker 5.111：saas 侧用户无任何 membership → 回调缓存 []（非 nil）；
    # 家族裁定（I2 双栈 4893341/2437aa7）空快照=200 tenants=[] currentTenantId=""（空即空），
    # 不得误判 miss 走 refresh-required 401 / demo 目录降级
    @svc.saas_me.define_singleton_method(:list_my_tenants) { |_t| [] }
    post '/api/auth/sso/callback',
         params: { code: 'one-time-code', redirectUri: 'http://localhost:5203/login' }, as: :json
    assert_response :success
    uid = JSON.parse(response.body).dig('user', 'id')
    get '/api/auth/me', headers: auth_header(access_token(uid))
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal [], body['tenants']
    assert_equal '', body['currentTenantId']
  end

  test 'switch tenant reissues token with target claim' do
    post '/api/auth/switch-tenant', params: { tenantId: 'TENANT-002' },
                                    headers: auth_header(access_token('USER-A')), as: :json
    assert_response :success
    body = JSON.parse(response.body)
    claims = LabAuth::TokenService.new.verify!(body['token'])
    assert_equal 'TENANT-002', claims['tenant_id']
    assert body['token'].present?
    assert body['refreshToken'].present?
  end

  test 'switch tenant unknown id is 404' do
    post '/api/auth/switch-tenant', params: { tenantId: 'TENANT-404' },
                                    headers: auth_header(access_token('USER-A')), as: :json
    assert_response :not_found
  end

  test 'logout is 204 with token and 401 without' do
    post '/api/auth/logout', headers: auth_header(access_token('USER-A')), as: :json
    assert_response :no_content
    post '/api/auth/logout', as: :json
    assert_response :unauthorized
  end

  private

  def stub_service_login
    @svc.saas_auth.define_singleton_method(:service_login) do |_u, _p|
      Auth::SaasAuthClient::TokenResponse.new(access_token: 'saas-at', refresh_token: 'saas-rt',
                                              token_type: 'Bearer', expires_in: 3600)
    end
  end

  # REQ-2026-023：user_login 替身——与旧 demo 目录同形（USER-A/alice/三 demo 租户），
  # 存量 login 消费测试（success/refresh round-trip/菜单快照）零改动
  def stub_user_login_demo
    @svc.saas_auth.define_singleton_method(:user_login) do |_u, _p|
      Auth::SaasAuthClient::LoginResponse.new(
        user: { 'id' => 'USER-A', 'username' => 'alice', 'email' => 'alice@saas.local' },
        available_tenants: [
          { 'tenantId' => 'TENANT-001', 'roleIds' => ['admin'], 'status' => 'active' },
          { 'tenantId' => 'TENANT-002', 'roleIds' => ['technician'], 'status' => 'active' },
          { 'tenantId' => 'TENANT-003', 'roleIds' => ['viewer'], 'status' => 'active' }
        ],
        access_token: 'dev-access-token', refresh_token: 'dev-refresh-token',
        user_id: 'USER-A', current_tenant_id: nil
      )
    end
  end

  def stub_token
    @svc.saas_auth.define_singleton_method(:token) do |grant, code: nil, refresh_token: nil, redirect_uri: nil|
      @calls ||= []
      (@calls ||= []) << { grant: grant, code: code, refresh: refresh_token, redirect: redirect_uri }
      Auth::SaasAuthClient::TokenResponse.new(access_token: 'saas-at2', refresh_token: 'saas-rt2',
                                              token_type: 'Bearer', expires_in: 3600)
    end
  end

  def stub_saas_me
    @svc.saas_me.define_singleton_method(:whoami) do |_t|
      { 'id' => 'saas-u1', 'email' => 'bob@lab.dev', 'displayName' => '鲍勃',
        'currentTenantId' => 'ten-saas-1' }
    end
    @svc.saas_me.define_singleton_method(:list_my_tenants) { |_t| MANAGED_TENANTS }
    @svc.saas_me.define_singleton_method(:list_my_menus) { |_t, _app| SAAS_MENU_TREE }
    @svc.saas_me.define_singleton_method(:list_my_menus_map) { |_t| SAAS_MENU_MAP }
    @svc.saas_me.define_singleton_method(:list_platform_tenants) { |_t| PLATFORM_TENANTS }
  end

  # REQ-2026-023 代理登录替身：记录出站账密；saas user 无 displayName、双租户
  # （ten-saas-2 供降级路径断言）
  def stub_proxy_login
    recorded = {}
    @svc.saas_auth.define_singleton_method(:user_login) do |u, p|
      recorded[:username] = u
      recorded[:password] = p
      Auth::SaasAuthClient::LoginResponse.new(
        user: { 'id' => 'saas-u-alice', 'username' => 'alice', 'email' => 'alice@saas.local' },
        available_tenants: [
          { 'tenantId' => 'ten-saas-1', 'roleIds' => ['admin'], 'status' => 'active' },
          { 'tenantId' => 'ten-saas-2', 'roleIds' => ['technician'], 'status' => 'active' }
        ],
        access_token: 'u-at', refresh_token: 'u-rt', user_id: 'saas-u-alice',
        current_tenant_id: nil
      )
    end
    recorded
  end

  # live 回归替身：saas 真实租户是 UUID 形（live 实测），刻意不用 TENANT-00x
  # 字面量——会与 demo 目录撞键掩盖失配（本测试的存在理由）。
  def stub_uuid_login
    @svc.saas_auth.define_singleton_method(:user_login) do |_u, _p|
      Auth::SaasAuthClient::LoginResponse.new(
        user: { 'id' => '00000000-0000-0000-0000-b00000000001', 'username' => 'alice',
                'email' => 'alice@saas.local' },
        available_tenants: [
          { 'tenantId' => '00000000-0000-0000-0000-000000000001', 'roleIds' => ['admin'],
            'status' => 'active' },
          { 'tenantId' => '00000000-0000-0000-0000-000000000002', 'roleIds' => ['technician'],
            'status' => 'active' }
        ],
        access_token: 'u-at', refresh_token: 'u-rt',
        user_id: '00000000-0000-0000-0000-b00000000001', current_tenant_id: nil
      )
    end
  end

  def assert_proxy_user_mapped(body)
    # user 映射自 saas；roleCode=首租户 roleIds[0]
    assert_equal 'saas-u-alice', body.dig('user', 'id')
    assert_equal 'alice', body.dig('user', 'username')
    assert_equal 'admin', body.dig('user', 'roleCode')
  end

  def assert_proxy_tenants_enriched(body)
    # tenants 四字段 + 富化真名/tenantKey；miss 降级 tenantId
    assert_equal 2, body['tenants'].size
    # 2026-10-20 租户标识=tenant_key（人裁「对外交互用 key」）：命中租户 tenantId=tenantKey
    assert_equal 'city', body.dig('tenants', 0, 'tenantId')
    assert_equal 'city', body.dig('tenants', 0, 'code')
    assert_equal '市检测中心', body.dig('tenants', 0, 'name')
    assert_equal 'ten-saas-2', body.dig('tenants', 1, 'code')
    assert_equal 'ten-saas-2', body.dig('tenants', 1, 'name')
  end

  def assert_proxy_lab_jwt(body)
    # lab 自家 JWT 重签：可验签，sub=saas id，tenant_id=首租户；
    # refresh 维持 dev-placeholder（不透传 saas refreshToken）
    claims, = JWT.decode(body['token'], ENV.fetch('JWT_SIGNING_KEY'), true, algorithm: 'HS256')
    assert_equal 'saas-u-alice', claims['sub']
    assert_equal 'city', claims['tenant_id']
    payload = JSON.parse(Base64.urlsafe_decode64(body['refreshToken'].split('.')[1]))
    assert_equal 'dev-placeholder', payload['saas_refresh_token']
  end

  def login_alice
    post '/api/auth/login', params: { username: 'alice', password: 'dev123456' }, as: :json
    assert_response :success
    JSON.parse(response.body)
  end

  def access_token(sub, tenant_id = nil)
    LabAuth::TokenService.new.issue_access(sub, tenant_id)
  end

  # 已过期的 access token（保留链头链 ignoreExpiration 验签用）
  def expired_access_token(sub, tenant_id)
    now = Time.now.to_i - 7200
    JWT.encode(
      { sub: sub, tenant_id: tenant_id, iat: now, exp: now + 3600,
        typ: 'access', iss: ENV.fetch('JWT_ISSUER') },
      ENV.fetch('JWT_SIGNING_KEY'), 'HS256'
    )
  end

  def auth_header(token)
    { 'Authorization' => "Bearer #{token}" }
  end
end
