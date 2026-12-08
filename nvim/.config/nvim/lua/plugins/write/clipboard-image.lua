return {
  {
    "HakonHarnes/img-clip.nvim",
    event = "VeryLazy",
    opts = {
      default = {
        dir_path = function()
          local ft = vim.bo.filetype
          if ft == "tex" then
            return vim.fn.expand("%:p:h") .. "/figures"
          elseif ft == "markdown" then
            local cur_file = vim.fn.expand("%:p")
            local vault = require("config.paths").obsidian_vault
            if vim.startswith(cur_file, vault .. "/") then
              return vim.fn.expand("%:p:h") .. "/attachments"
            else
              return vim.fn.expand("%:p:h")
            end
          end
        end,
      },
    },
    keys = {
      { "<leader>ip", "<cmd>PasteImage<cr>", desc = "Paste image from system clipboard" },
    },
  },
}
