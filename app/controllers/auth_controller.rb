# frozen_string_literal: true

# M00.F01/F02 + M01.F04/F05 认证域（薄层）：claims 从 JwtGuard 取，业务在 Auth::AuthService。
# 匿名放行面（lab-springboot SecurityConfig 镜像）：login / native-login / refresh / sso/**；
# logout 与 me/menus/permissions/switch-tenant 均需 Bearer。
class AuthController < ApplicationController
  include JwtGuard

  skip_before_action :authenticate_jwt!, only: %i[login native_login refresh sso_authorize sso_callback]

  # @impl M00.F01.I01 (book anchor xr-know-012)
  def get_current_user
    render_camel(service.me(current_claims))
  end

  def get_menus
    # B 案镜像波（2026-12-29，正典=lab-nextjs menus route）：Accept-Language 首主
    # 子标签 → app_code_for_locale 挑键；无头/乱值回退 base 键。响应形状不变。
    render json: ApiSupport::JsonCamelizeKey.call(service.menus(current_claims, menus_app_code))
  end

  def get_permissions
    render_camel(service.permissions)
  end

  # @impl M01.F05.I01 (book anchor xr-know-012)
  def login
    render_camel(service.login(body))
  end

  # M01.F05.I06 原生登录：非浏览器密码通道，校验与签发口径与 login 同源
  def native_login
    render_camel(service.login(body))
  end

  # @impl M01.F05.I05 (book anchor xr-know-012)
  def logout
    service.logout(body)
    head :no_content
  end

  def refresh
    # 保留链头链：Authorization 头 access claim（ignoreExpiration）——axios
    # 拦截器对 refresh 请求也注入当前 Bearer（1.B⑯ 三缺陷批②）
    render_camel(service.refresh(body, request.headers['Authorization']))
  end

  # M01.F05.I02 — 返回 {authorizeUrl, state} 跳板（2026-08-29 收敛，服务端不预拿 code）。
  # query 参数名 snake_case redirect_uri（OAuth RFC 惯例，springboot AuthApi
  # @RequestParam("redirect_uri") 镜像；驼峰 redirectUri 不认）。
  def sso_authorize
    render_camel(service.sso_authorize(params[:redirect_uri], params[:state]))
  end

  # M01.F05.I03 — code 换 token；state 校验已在前端回跳时完成
  def sso_callback
    render_camel(service.sso_callback(body))
  end

  # @impl M00.F02.I01 (book anchor xr-know-012)
  def switch_tenant
    render_camel(service.switch_tenant(current_claims, body))
  end

  private

  # B 案 menus 选键：Accept-Language 首段（逗号切首段 → 分号截 → trim）**全标签**
  # 透传 Auth::AuthService.app_code_for_locale——zh-TW 不能被截成 zh（tw 键永远
  # 选不中的实付指纹）；无头/乱值回退 base 键。
  def menus_app_code
    header = request.headers['Accept-Language']
    return Auth::AuthService.app_code_for_locale(nil) if header.blank?

    head = header.to_s.split(',').first.to_s.split(';').first.to_s.strip
    Auth::AuthService.app_code_for_locale(head)
  end

  def service
    @service ||= Auth::AuthService.instance
  end

  def body
    @body ||= begin
      request.body.rewind
      JSON.parse(request.body.read).deep_symbolize_keys
    rescue JSON::ParserError
      {}
    end
  end
end
