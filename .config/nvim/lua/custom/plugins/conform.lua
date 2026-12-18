require('conform').setup {
  formatters_by_ft = {
    css = { 'prettier' },
    go = { 'goimports' },
    html = { 'prettier' },
    javascript = { 'prettier' },
    json = { 'jq' },
    lua = { 'stylua' },
    proto = { 'buf' },
    sql = { 'sql_formatter' },
    typescript = { 'prettier' },
  },
  format_on_save = { timeout_ms = 500 },
}
