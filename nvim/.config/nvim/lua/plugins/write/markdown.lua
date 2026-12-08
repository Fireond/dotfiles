return {
  { "MeanderingProgrammer/render-markdown.nvim", enabled = false },
  {
    "fireond/markdown-preview.nvim",
    cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
    build = "cd app && yarn install",
    init = function()
      vim.g.mkdp_filetypes = { "markdown" }
      vim.g.mkdp_auto_start = 0
      vim.g.mkdp_auto_close = 0
      vim.g.mkdp_combine_preview = 1
      vim.g.mkdp_browser = "firefox"
      vim.g.mkdp_theme = "light"
    end,
    ft = { "markdown" },
    keys = {
      { "<leader>np", "<cmd>MarkdownPreviewToggle<cr>", desc = "MarkdownPreviewToggle" },
    },
  },
}
