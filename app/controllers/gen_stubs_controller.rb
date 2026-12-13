# frozen_string_literal: true

# 占位壳（501 NOT_IMPLEMENTED）：契约内「路由壳先行、业务实装后续逐个替换」惯例。
# REQ-2026-044 批②（ADR-0061）：calc ×2 与 report-name-interfaces ×8 随 M06/M04
# 摘面从契约消失，占位壳收缩为 print ×3（B4 打印模板渲染占位面）。
#
# 501 期间 contract-test live 若对这些 op 有断言会红（本仓门不含 live CT，不受影响）。
class GenStubsController < ApplicationController
  include JwtGuard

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

  private

  # 501 + {code,message} 错误信封（go notImplemented / laravel notImplemented 双先例同形）
  def not_implemented
    render_error(:not_implemented, 'NOT_IMPLEMENTED',
                 'endpoint not yet implemented (contract mirror sync stub)')
  end
end
