return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      opts.indent.disable = { "python" }
      local parsers = {
        "bash",
        "c",
        "cpp",
        "html",
        "json",
        "lua",
        "luap",
        "make",
        "markdown",
        "markdown_inline",
        "python",
        "query",
        "regex",
        "scala",
        "toml",
        "vim",
        "yaml",
      }
      if require("config.profile") == "desktop" then
        vim.list_extend(parsers, { "latex", "typst" })
      end
      opts.ensure_installed = parsers
    end,
  },
}
