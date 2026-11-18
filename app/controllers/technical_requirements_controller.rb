# frozen_string_literal: true

# M06.F06 技术要求 controller（lab-springboot TechnicalRequirementController 镜像）。
# 5 端点；认证走 JwtGuard before_action（tech_req 平台级编目无租户列——2026-11-09
# 人裁归全局共享，认证但不过滤，nextjs R6-3 同语义）；list 返回裸数组。
class TechnicalRequirementsController < ApplicationController
  include JwtGuard

  def list_technical_requirements
    render_camel(
      service.list(
        params[:inspectionObjectCode],
        params[:inspectionParameterCode],
        params[:judgmentStandardCode],
        params[:verificationStatus]
      )
    )
  end

  def get_technical_requirement
    render_camel(service.get(object_code, parameter_code, standard_code))
  end

  def create_technical_requirement
    render_camel(service.create(request.request_parameters))
  end

  def update_technical_requirement
    render_camel(service.update(object_code, parameter_code, standard_code, body))
  end

  def delete_technical_requirement
    service.delete(object_code, parameter_code, standard_code)
    head :no_content
  end

  private

  def service
    @service ||= TechnicalRequirement::TechnicalRequirementService.new
  end

  def object_code
    params[:inspection_object_code]
  end

  def parameter_code
    params[:inspection_parameter_code]
  end

  def standard_code
    params[:judgment_standard_code]
  end

  def body
    request.request_parameters
  end
end
