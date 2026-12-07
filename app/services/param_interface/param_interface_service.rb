# frozen_string_literal: true

module ParamInterface
  # M10 参数接口 —— lab-springboot ParamInterfaceService + ParamInterfaceMapper
  # 1:1 镜像。平台级字典（无 tenant_id）。config 是 Map 走 jsonb；DTO 端 null/blank
  # 回退 {}。componentPath/sortOrder/isOfficial 已随 shared migration 0002/0004
  # 摘列；version 服务端管理（常量 1）；create 必填仅 code
  # （ct 实证：宽松 mock 曾掩盖）。
  class ParamInterfaceService
    def list(keyword)
      scope = InspectionParamInterface.all
      scope = scope.where(keyword_clause, kw: "%#{keyword.downcase}%") if keyword.present?
      scope.order(:code).map { |e| dto(e) }
    end

    def get(code)
      dto(found!(code))
    end

    def create(body)
      raise ArgumentError, 'code is required' if body['code'].nil?

      now = ApplicationRecord.now_iso
      entry = InspectionParamInterface.create!(
        code: body['code'],
        name: body['name'],
        description: body['description'],
        version: 1,
        config: body['config'],
        created_at: now,
        updated_at: now
      )
      dto(entry)
    end

    def update(code, body)
      entity = found!(code)
      apply_update(entity, body)
      entity.save!
      dto(entity)
    end

    def delete(code)
      found!(code).destroy!
    end

    private

    def found!(code)
      rec = InspectionParamInterface.find_by(code: code)
      raise ActiveRecord::RecordNotFound, "ParamInterface not found: #{code}" if rec.nil?

      rec
    end

    # 镜像 ParamInterfaceMapper.applyUpdate：nil 字段跳过，updated_at 恒刷新
    # （version 服务端管理不可改）
    def apply_update(entity, body)
      entity.name = body['name'] if body['name']
      entity.description = body['description'] if body['description']
      entity.config = body['config'] if body['config']
      entity.updated_at = ApplicationRecord.now_iso
    end

    def keyword_clause
      'LOWER(code) LIKE :kw OR LOWER(name) LIKE :kw'
    end

    # 镜像 deserialize：config null/blank -> {}（响应恒对象）
    def dto(e)
      {
        code: e.code,
        name: e.name,
        description: e.description,
        version: e.version,
        config: e.config.is_a?(Hash) ? e.config : {},
        created_at: e.created_at,
        updated_at: e.updated_at
      }
    end
  end
end
