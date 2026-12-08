local server = require("config.profile") == "server"

vim.lsp.log.set_level(vim.log.levels.OFF)
vim.opt.timeoutlen = 150
vim.opt.spell = not server
vim.opt.spelllang = { "en", "cjk" }
vim.opt.spelloptions = "camel"
vim.opt.backup = false
vim.o.mouse = ""
vim.g.maplocalleader = " "

if server then
  vim.g.clipboard = "osc52"
  -- Keep p and delete operations on Vim registers. Send normal yanks to the terminal.
  vim.opt.clipboard = ""
  local copy = require("vim.ui.clipboard.osc52").copy("+")
  vim.api.nvim_create_autocmd("TextYankPost", {
    group = vim.api.nvim_create_augroup("server_clipboard", { clear = true }),
    callback = function()
      if vim.v.event.operator == "y" and vim.v.event.regname == "" then
        copy(vim.v.event.regcontents)
      end
    end,
  })
end

local indent = 2
vim.opt.softtabstop = indent -- Number of spaces that a <Tab> counts for while performing editing operations
vim.opt.tabstop = indent -- Number of spaces tabs count for
vim.opt.shiftwidth = indent -- Size of an indent

if vim.g.neovide then
  require("config.neovide")
end
