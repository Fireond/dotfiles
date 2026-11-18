return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      local latexindent_path = ""
      if vim.loop.os_uname().sysname == "Darwin" then
        latexindent_path = "/Users/hanyu_yan/Documents/Latex/latexindent.yaml"
      elseif vim.loop.os_uname().sysname == "Linux" then
        latexindent_path = "/home/fireond/Documents/sync-server/Latex/latexindent.yaml"
      end
      opts.inlay_hints = {
        enabled = true,
        exclude = { "vue", "tex", "lua" }, -- filetypes for which you don't want to enable inlay hints
      }
      opts.servers = {
        texlab = {
          handlers = {
            ["textDocument/publishDiagnostics"] = require("util.texlab_diagnostics").handler,
          },
          settings = {
            texlab = {
              diagnostics = { ignoredPatterns = { "^Overfull", "^Underfull" } },
              latexFormatter = "latexindent",
              latexindent = {
                ["local"] = latexindent_path,
              },
            },
          },
        },
      }
      return opts
    end,
  },
}
