# frozen_string_literal: true

# 路由面 = lib/generated/api_manifest.json 的 1:1 镜像（SSOT 是 lab-shared openapi.yaml）。
# action 名 = operationId 去掉 tag 前缀后 underscore；test/contracts/route_parity_test.rb 逐条对账。
# lab 契约路径无 /v1 前缀（/api/... 直挂，镜像 lab-springboot）。
Rails.application.routes.draw do
  # REQ-2026-001：根路径与 /api-docs 默认跳转 Swagger UI。基础设施端点（与 /health 同类），
  # 不进契约面/功能树；/api-docs/* 由 public/ 静态中间件直接服务，本 redirect 是
  # public_file_server 关闭时的兜底。redirect 路由无 controller#action defaults，
  # route_parity_test 的 defaults.blank? 过滤不对其对账。
  root to: redirect('/api-docs/index.html', status: 302)
  get '/api-docs', to: redirect('/api-docs/index.html', status: 302)

  get '/health', to: 'health#show'

  scope '/api', defaults: { format: :json } do
    # tag: frontend-bind-meta
    get '/_frontend-bind/snapshot', to: 'frontend_bind_meta#get_frontend_bind_snapshot'

    # tag: auth
    post '/auth/login',         to: 'auth#login'
    post '/auth/logout',        to: 'auth#logout'
    get  '/auth/me',            to: 'auth#get_current_user'
    get  '/auth/menus',         to: 'auth#get_menus'
    post '/auth/native-login',  to: 'auth#native_login'
    get  '/auth/permissions',   to: 'auth#get_permissions'
    post '/auth/refresh',       to: 'auth#refresh'
    get  '/auth/sso/authorize', to: 'auth#sso_authorize'
    post '/auth/sso/callback',  to: 'auth#sso_callback'
    post '/auth/switch-tenant', to: 'auth#switch_tenant'

    # REQ-2026-044 批②（ADR-0061）：calc / calculation-methods / catalog /
    # inspection-dictionary / param-interfaces / report-names /
    # report-name-interfaces / technical-requirements 八域路由随 M06/M04 摘面
    # 删除（能力收敛 rules 仓，前端直连 5214）；print 占位面保留（B4）。

    # tag: contracts
    get    '/contracts',      to: 'contracts#list_contracts'
    post   '/contracts',      to: 'contracts#create_contract'
    get    '/contracts/:id',  to: 'contracts#get_contract'
    put    '/contracts/:id',  to: 'contracts#update_contract'
    delete '/contracts/:id',  to: 'contracts#delete_contract'

    # tag: print 打印模板渲染（占位壳 GenStubsController，业务实装后续切片替换）（3 条）
    get  '/print/templates',              to: 'gen_stubs#list_print_templates'
    get  '/print/templates/:code/schema', to: 'gen_stubs#get_print_template_schema'
    post '/print/render',                 to: 'gen_stubs#render_print'

    # tag: receipts（接样单 + 7 态流程 act 端点）
    get    '/receipts', to: 'receipts#list_receipts'
    post   '/receipts', to: 'receipts#create_receipt'
    get    '/receipts/:id', to: 'receipts#get_receipt'
    put    '/receipts/:id', to: 'receipts#update_receipt'
    delete '/receipts/:id', to: 'receipts#delete_receipt'
    get    '/receipts/:id/history', to: 'receipts#get_receipt_history'
    put    '/receipts/:id/task', to: 'receipts#assign_task'
    post   '/receipts/receiving/act', to: 'receipts#act_flow_receiving'
    post   '/receipts/assigning/act', to: 'receipts#act_flow_assigning'
    post   '/receipts/data-entry/act', to: 'receipts#act_flow_data_entry'
    post   '/receipts/review/act', to: 'receipts#act_flow_review'
    post   '/receipts/approve/act', to: 'receipts#act_flow_approve'
    post   '/receipts/issuance/act', to: 'receipts#act_flow_issuance'
    post   '/receipts/archived/act', to: 'receipts#act_flow_archived'

    # tag: samples
    get    '/samples',     to: 'samples#list_samples'
    post   '/samples',     to: 'samples#create_sample'
    get    '/samples/:id', to: 'samples#get_sample'
    put    '/samples/:id', to: 'samples#update_sample'
    delete '/samples/:id', to: 'samples#delete_sample'
    put    '/samples/:id/ext', to: 'samples#update_sample_ext'

    # tag: summary
    get '/summary',       to: 'summary#get_report_summary'
    get '/summary/stats', to: 'summary#get_dashboard_stats'

    # tag: test-records
    get    '/test-records',     to: 'test_records#list_test_records'
    post   '/test-records',     to: 'test_records#create_test_record'
    get    '/test-records/:id', to: 'test_records#get_test_record'
    put    '/test-records/:id', to: 'test_records#update_test_record'
    delete '/test-records/:id', to: 'test_records#delete_test_record'
    patch  '/test-records/:id/verdict', to: 'test_records#set_verdict'
  end
end
