# frozen_string_literal: true

# M04 检测对象字典：model（平台级全局共享，2026-11-09 shared 六裁定摘 tenant_id 列，
# code 是全局 PK，镜像 lab-springboot CatalogService）。
class InspectionModel < ApplicationRecord
  self.table_name = 'inspection_models'
  self.primary_key = :code
end
