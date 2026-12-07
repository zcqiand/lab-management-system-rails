# frozen_string_literal: true

module InspectionDictionary
  # M06.F02 检测对象 —— InspectionObject。必填 code/specialty/sourceProjectNo/
  # sourceProjectName/name；isOptionalForQualification 缺省 false。
  # 对象表无专项列（0007 起专项关系走 inspection_specialty_objects 链，
  # 镜像 springboot fromCreateObject 只校验不落列 / specialtyOf 读链首行）。
  class Objects
    include Common
    include UpdateFields

    UPDATE_FIELDS = {
      'sourceProjectNo' => %i[source_project_no truthy],
      'sourceProjectName' => %i[source_project_name truthy],
      'name' => %i[name truthy],
      'isOptionalForQualification' => %i[is_optional_for_qualification strict],
      'isOfficial' => %i[is_official strict],
      'enabled' => %i[enabled strict],
      'sortOrder' => %i[sort_order strict]
    }.freeze

    def list(keyword, specialty_code)
      scope = where_keyword(InspectionObject.all, keyword)
      if present?(specialty_code)
        codes = InspectionSpecialtyObject.where(inspection_specialty_code: specialty_code)
                                         .pluck(:inspection_object_code)
        scope = scope.where(code: codes)
      end
      scope.order(:sort_order, :code).map { |e| dto(e) }
    end

    def create(body)
      require!(body, 'code', 'inspectionSpecialtyCode', 'sourceProjectNo',
               'sourceProjectName', 'name')
      e = InspectionObject.create!(attrs(body).merge(timestamps))
      dto(e)
    end

    def update(code, body)
      e = found!(code)
      apply_fields(e, body, UPDATE_FIELDS)
      e.updated_at = now
      e.save!
      dto(e)
    end

    def delete(code)
      found!(code).destroy!
    end

    private

    def found!(code)
      rec = InspectionObject.find_by(code: code)
      raise ActiveRecord::RecordNotFound, "InspectionObject not found: #{code}" if rec.nil?

      rec
    end

    def attrs(body)
      # inspectionSpecialtyCode 只校验必填、不落列（链表承接，镜像 springboot）
      { code: body['code'],
        source_project_no: body['sourceProjectNo'],
        source_project_name: body['sourceProjectName'], name: body['name'],
        is_optional_for_qualification: body.fetch('isOptionalForQualification', false),
        is_official: body.fetch('isOfficial', true), enabled: body.fetch('enabled', true),
        sort_order: body['sortOrder'] || 0 }
    end

    # 镜像 springboot specialtyOf：链首行（ specialty 未挂 = null）
    def dto(e)
      { code: e.code,
        inspection_specialty_code: specialty_of(e.code),
        source_project_no: e.source_project_no, source_project_name: e.source_project_name,
        name: e.name, is_optional_for_qualification: e.is_optional_for_qualification,
        is_official: e.is_official, enabled: e.enabled, sort_order: e.sort_order,
        created_at: e.created_at, updated_at: e.updated_at }
    end

    def specialty_of(object_code)
      # 链表无 id 列（复合 PK），按 specialty_code 取字典序首行（确定性）
      InspectionSpecialtyObject.where(inspection_object_code: object_code)
                               .order(:inspection_specialty_code)
                               .first&.inspection_specialty_code
    end
  end
end
