# frozen_string_literal: true

# M04 检测对象字典：grade（平台级全局共享，2026-11-09 shared 六裁定摘 tenant_id 列，
# code 是全局 PK，镜像 lab-springboot CatalogService）。
class InspectionGrade < ApplicationRecord
  self.table_name = 'inspection_grades'
  self.primary_key = :code
end
