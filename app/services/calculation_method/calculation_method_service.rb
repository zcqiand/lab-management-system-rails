# frozen_string_literal: true

module CalculationMethod
  # M06.F05 计算方法 —— V018 三键 PK（objectCode × parameterCode ×
  # testingStandardCode），语义镜像 nextjs 形状真源：契约路径只 2 段，get/update
  # 按 testing_standard_code ASC 取族首行；delete 删整族（族空才 404）；
  # create 必填 testingStandardCode（库列 NN 且 PK 成员，R6-2 禁兜底），
  # 撞三键 400 禁 merge（R6-2）。平台级字典（无 tenant_id）。
  # reportNameCode/specimenCount 已随契约摘除。
  class CalculationMethodService
    include UpdateFields

    # 镜像 CalculationMethodMapper.applyUpdate：PK 列（testingStandardCode）
    # 不可经 update 改；reportNameCode/specimenCount 已退役
    UPDATE_FIELDS = {
      'algorithmType' => %i[algorithm_type truthy],
      'formula' => %i[formula truthy],
      'conditions' => %i[conditions truthy],
      'roundingRule' => %i[rounding_rule truthy],
      'remark' => %i[remark truthy],
      'sortOrder' => %i[sort_order strict]
    }.freeze

    def list(object_code, parameter_code, standard_code = nil)
      scope = InspectionCalculationMethod.all
      scope = scope.where(inspection_object_code: object_code) if object_code.present?
      scope = scope.where(inspection_parameter_code: parameter_code) if parameter_code.present?
      scope = scope.where(testing_standard_code: standard_code) if standard_code.present?
      scope.order(:testing_standard_code, :sort_order, :inspection_object_code,
                  :inspection_parameter_code)
           .map { |e| dto(e) }
    end

    # 契约 2 段路径：族内按 testing_standard_code ASC 取首行（nextjs get 同形状）
    def get(object_code, parameter_code)
      dto(first_row!(object_code, parameter_code))
    end

    def create(body)
      object_code = body['inspectionObjectCode']
      parameter_code = body['inspectionParameterCode']
      standard_code = body['testingStandardCode']
      if object_code.nil? || parameter_code.nil?
        raise ArgumentError, 'inspectionObjectCode and inspectionParameterCode are required'
      end
      raise ArgumentError, 'testingStandardCode 必填（库列非空且为主键成员）' if standard_code.blank?

      key = { inspection_object_code: object_code, inspection_parameter_code: parameter_code,
              testing_standard_code: standard_code }
      # V018/R6-2：撞三键 400 禁 merge（旧 merge 语义已退役）
      raise ArgumentError, '计算方法已存在（object+parameter+standard）' if InspectionCalculationMethod.exists?(key)

      entry = InspectionCalculationMethod.create!(key.merge(create_attrs(body, ApplicationRecord.now_iso)))
      dto(entry)
    end

    def update(object_code, parameter_code, body)
      entity = first_row!(object_code, parameter_code)
      apply_update(entity, body)
      entity.save!
      dto(entity)
    end

    # 契约 2 段路径：删整族（nextjs deleteCalcMethodDb 同语义），族空才 404
    def delete(object_code, parameter_code)
      family = InspectionCalculationMethod.where(inspection_object_code: object_code,
                                                 inspection_parameter_code: parameter_code)
      if family.empty?
        raise ActiveRecord::RecordNotFound,
              "CalculationMethod not found: #{object_code}/#{parameter_code}"
      end

      family.delete_all
    end

    private

    def first_row!(object_code, parameter_code)
      rec = InspectionCalculationMethod.where(inspection_object_code: object_code,
                                              inspection_parameter_code: parameter_code)
                                       .order(:testing_standard_code).first
      if rec.nil?
        raise ActiveRecord::RecordNotFound,
              "CalculationMethod not found: #{object_code}/#{parameter_code}"
      end

      rec
    end

    # 镜像 CalculationMethodMapper.fromCreate 的枚举缺省
    # algorithmType=manual / sortOrder=0
    def create_attrs(body, now)
      {
        algorithm_type: body['algorithmType'] || 'manual',
        formula: body['formula'],
        conditions: body['conditions'],
        rounding_rule: body['roundingRule'],
        remark: body['remark'],
        sort_order: body['sortOrder'] || 0,
        created_at: now,
        updated_at: now
      }
    end

    # 镜像 CalculationMethodMapper.applyUpdate：字段级判定跳过，updated_at 恒刷新
    def apply_update(entity, body)
      apply_fields(entity, body, UPDATE_FIELDS)
      entity.updated_at = ApplicationRecord.now_iso
    end

    def dto(e)
      {
        inspection_object_code: e.inspection_object_code,
        inspection_parameter_code: e.inspection_parameter_code,
        testing_standard_code: e.testing_standard_code,
        algorithm_type: e.algorithm_type,
        formula: e.formula,
        conditions: e.conditions,
        rounding_rule: e.rounding_rule,
        remark: e.remark,
        sort_order: e.sort_order,
        created_at: e.created_at,
        updated_at: e.updated_at
      }
    end
  end
end
