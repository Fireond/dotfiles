local M = {}
local method = "textDocument/publishDiagnostics"
local pending = {}

-- Neovim 0.12 queues a new BufRead callback for every diagnostic update
-- to an unloaded buffer. Keep only the latest texlab report until it opens.
-- VimTeX's quickfix list still contains the whole project's compile results.
function M.handler(err, result, ctx, config)
  local handler = vim.lsp.handlers[method]
  if err or not result or not result.uri then
    return handler(err, result, ctx, config)
  end

  local bufnr = vim.fn.bufnr(vim.uri_to_fname(result.uri))
  local client_id = ctx.client_id
  pending[client_id] = pending[client_id] or {}
  if bufnr ~= -1 and vim.api.nvim_buf_is_loaded(bufnr) then
    pending[client_id][result.uri] = nil
    return handler(err, result, ctx, config)
  end
  pending[client_id][result.uri] = {
    result = result,
    ctx = ctx,
    config = config,
  }
end

local group = vim.api.nvim_create_augroup("TexlabDeferredDiagnostics", { clear = true })
vim.api.nvim_create_autocmd("BufReadPost", {
  group = group,
  desc = "Display the latest texlab diagnostics when a file is loaded",
  callback = function(event)
    local bufnr = event.buf
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(bufnr) or not vim.api.nvim_buf_is_loaded(bufnr) then
        return
      end
      local uri = vim.uri_from_bufnr(bufnr)
      for client_id, reports in pairs(pending) do
        local report = reports[uri]
        if report then
          reports[uri] = nil
          local client = vim.lsp.get_client_by_id(client_id)
          if client and not client:is_stopped() then
            vim.lsp.handlers[method](nil, report.result, report.ctx, report.config)
          end
        end
      end
    end)
  end,
})

vim.api.nvim_create_autocmd("LspDetach", {
  group = group,
  desc = "Release deferred diagnostics after texlab stops",
  callback = function(event)
    local client_id = event.data.client_id
    vim.schedule(function()
      local client = vim.lsp.get_client_by_id(client_id)
      if not client or client:is_stopped() then
        pending[client_id] = nil
      end
    end)
  end,
})

return M
