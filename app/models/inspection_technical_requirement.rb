# frozen_string_literal: true

# M04.F05 技术要求（V020 8 列复合 PK：object × parameter × judgment_standard ×
# brand × model × spec × grade × sieve；变体列 NOT NULL DEFAULT ''，'' 哨兵=
# 不限维度；tenant 隔离走 WHERE 不进 PK——V012 同款）。
class InspectionTechnicalRequirement < ApplicationRecord
  self.table_name = 'inspection_technical_requirements'
  self.primary_key = %i[inspection_object_code inspection_parameter_code
                        judgment_standard_code brand model spec grade sieve]
end
