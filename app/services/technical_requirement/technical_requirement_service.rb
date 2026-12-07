# frozen_string_literal: true

module TechnicalRequirement
  # M06.F06 技术要求 —— lab-springboot TechnicalRequirementService +
  # TechnicalRequirementMapper 1:1 镜像。V020 8 列 + 0016 conditions 第 4 键
  # = 9 列复合 PK（三键 × 六变体，变体列 NOT NULL DEFAULT ''，'' 哨兵=不限维度）；
  # 三键 API=精确命中变体族 '' 行（spring IdClass 同裁定）；平台级编目无租户列
  # （2026-11-09 人裁归全局共享，认证但不过滤，nextjs R6-3 同语义）。list 4 过滤
  # （object/parameter/standard/status），排序 sort_order, 三键,
  # 变体族。字段装配见 TechnicalRequirementFields。
  class TechnicalRequirementService
    include TechnicalRequirementFields

    def list(object_code, parameter_code, standard_code, status)
      scope = InspectionTechnicalRequirement.all
      scope = scope.where(inspection_object_code: object_code) if object_code.present?
      scope = scope.where(inspection_parameter_code: parameter_code) if parameter_code.present?
      scope = scope.where(judgment_standard_code: standard_code) if standard_code.present?
      scope = scope.where(verification_status: status) if status.present?
      scope.order(:sort_order, :inspection_object_code, :inspection_parameter_code,
                  :judgment_standard_code, :brand, :model, :spec, :grade, :sieve)
           .map { |e| dto(e) }
    end

    def get(object_code, parameter_code, standard_code)
      dto(found!(object_code, parameter_code, standard_code))
    end

    def create(body)
      require_keys!(body)
      now = ApplicationRecord.now_iso
      # springboot repo.save = JPA merge（同 PK 覆盖整行）——共库四方对拍下
      # 裸 insert 会 UniqueViolation 500（2026-09-29 live run2/3 实锤）。
      # V020：merge 键随 body 变体归一 ''（同 3 键不同 brand=不同行，
      # fastapi session.get 8 元组同裁定）；写 NULL 即 23502 → 500。
      key = { inspection_object_code: body['inspectionObjectCode'],
              inspection_parameter_code: body['inspectionParameterCode'],
              judgment_standard_code: body['judgmentStandardCode'] }
      VARIANTS.each { |k| key[k.to_sym] = body[k] || '' }
      entry = InspectionTechnicalRequirement.find_by(key) ||
              InspectionTechnicalRequirement.new(key)
      entry.assign_attributes(create_attrs(body, now))
      entry.save!
      dto(entry)
    end

    def update(object_code, parameter_code, standard_code, body)
      entity = found!(object_code, parameter_code, standard_code)
      apply_update(entity, body)
      entity.save!
      dto(entity)
    end

    def delete(object_code, parameter_code, standard_code)
      found!(object_code, parameter_code, standard_code).destroy!
    end

    private

    # 三业务键任一缺失 -> IAE（镜像 service 的 requireNonNull 组）
    def require_keys!(body)
      missing = %w[inspectionObjectCode inspectionParameterCode judgmentStandardCode]
                .any? { |k| body[k].nil? }
      return unless missing

      raise ArgumentError,
            'inspectionObjectCode/inspectionParameterCode/judgmentStandardCode are required'
    end

    def found!(object_code, parameter_code, standard_code)
      # V020：三键 API=精确命中变体族 '' 行（'' 哨兵=不限维度）
      scope = { inspection_object_code: object_code,
                inspection_parameter_code: parameter_code,
                judgment_standard_code: standard_code }
      VARIANTS.each { |k| scope[k.to_sym] = '' }
      rec = InspectionTechnicalRequirement.find_by(scope)
      if rec.nil?
        raise ActiveRecord::RecordNotFound,
              "TechnicalRequirement not found: #{object_code}/#{parameter_code}/#{standard_code}"
      end

      rec
    end

    # 镜像 TechnicalRequirementMapper.applyUpdate：nil 字段跳过，updated_at 恒刷新
    # （V020：五变体 + 0016 conditions 出列——PK 列不可经 update 改，django UPDATE_FIELDS 同裁定）
    def apply_update(entity, body)
      %w[valueType minValue maxValue targetValue expression unit comparison
         judgmentMode verificationStatus clause sourcePage sourceHash remark
         sortOrder].each do |json_key|
        entity.public_send("#{json_key.underscore}=", body[json_key]) unless body[json_key].nil?
      end
      entity.updated_at = ApplicationRecord.now_iso
    end
  end
end
