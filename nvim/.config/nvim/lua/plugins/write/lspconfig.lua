local latex_dir = vim.uv.os_uname().sysname == "Linux" and "~/Documents/sync-server/Latex" or "~/Documents/Latex"

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        texlab = {
          handlers = {
            ["textDocument/publishDiagnostics"] = require("util.texlab_diagnostics").handler,
          },
          settings = {
            texlab = {
              diagnostics = { ignoredPatterns = { "^Overfull", "^Underfull" } },
              latexFormatter = "latexindent",
              latexindent = {
                ["local"] = vim.fn.expand(latex_dir .. "/latexindent.yaml"),
              },
            },
          },
        },
      },
    },
  },
}
