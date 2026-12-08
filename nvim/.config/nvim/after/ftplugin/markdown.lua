vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.wo.foldmethod = "expr"
vim.opt.expandtab = false
vim.opt.softtabstop = 0

if require("config.profile") == "desktop" then
  vim.treesitter.language.register("latex", "tikz")
end
