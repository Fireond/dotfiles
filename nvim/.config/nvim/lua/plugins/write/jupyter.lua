return {
  {
    "ajbucci/ipynb.nvim",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "neovim/nvim-lspconfig",
      "folke/snacks.nvim", -- optional, for inline images
    },
    opts = {},
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      local ok, kernel = pcall(require, "ipynb.kernel")
      if not ok then
        return opts
      end

      opts.sections = opts.sections or {}
      opts.sections.lualine_x = opts.sections.lualine_x or {}

      table.insert(opts.sections.lualine_x, 1, {
        kernel.statusline,
        cond = kernel.statusline_visible,
        color = kernel.statusline_color,
      })

      return opts
    end,
  },
}
