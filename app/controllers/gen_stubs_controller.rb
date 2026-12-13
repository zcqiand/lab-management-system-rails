# frozen_string_literal: true

# 契约镜像同步批占位壳（2026-12-13 随批）：shared 契约新增 13 op（calc evaluate/
# record ×2、print ×3、report-name-interfaces ×8），本仓生成区自 e1e92fa（2026-11-01）
# 未回放，regen 后 route parity 要求路由+action 在位——go 仓同波先例
# （gen_stubs_impl.go，501 NOT_IMPLEMENTED 占位）laravel 移植（GenStubsController）
# 随波落 rails。
#
# 全部 action 一律 501 NOT_IMPLEMENTED（仓内「路由壳先行、业务实装后续逐个替换」
# 惯例，routes.rb 头注同源）；后续切片落地时须逐一替换本壳——501 期间
# contract-test live 若对这些 op 有断言会红（本仓门不含 live CT，不受影响）。
class GenStubsController < ApplicationController
  include JwtGuard

  # —— calc 计算求值（2 条）——

  def evaluate_calc
    not_implemented
  end

  def get_calc_record
    not_implemented
  end

  # —— print 打印模板渲染（3 条）——

  def list_print_templates
    not_implemented
  end

  def get_print_template_schema
    not_implemented
  end

  def render_print
    not_implemented
  end

  # —— report-name-interfaces 报告名称接口链（8 条）——

  def create_report_name_interface
    not_implemented
  end

  def delete_report_name_interface
    not_implemented
  end

  def get_report_name_interface
    not_implemented
  end

  def link_report_name_interface
    not_implemented
  end

  def list_report_name_interface_links
    not_implemented
  end

  def list_report_name_interfaces
    not_implemented
  end

  def unlink_report_name_interface
    not_implemented
  end

  def update_report_name_interface
    not_implemented
  end

  private

  # 501 + {code,message} 错误信封（go notImplemented / laravel notImplemented 双先例同形）
  def not_implemented
    render_error(:not_implemented, 'NOT_IMPLEMENTED',
                 'endpoint not yet implemented (contract mirror sync stub)')
  end
end
