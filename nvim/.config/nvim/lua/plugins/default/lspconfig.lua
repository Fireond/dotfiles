return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      inlay_hints = { exclude = { "vue", "tex", "lua" } },
      servers = {
        ["*"] = {
          keys = {
            { "gd", vim.lsp.buf.definition, desc = "Goto Definition", has = "definition" },
          },
        },
      },
    },
  },
}
