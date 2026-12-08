return {
  {
    "L3MON4D3/LuaSnip",
    config = function()
      local ls = require("luasnip")
      ls.config.set_config({
        enable_autosnippets = true,
        store_selection_keys = "`",
        update_events = { "TextChanged", "TextChangedI" },
      })
      local opts = { paths = vim.fn.stdpath("config") .. "/LuaSnip" }
      if require("config.profile") == "desktop" then
        ls.filetype_extend("tex", { "tex_shared" })
        ls.filetype_extend("markdown", { "tex_shared" })
      else
        opts.exclude = { "tex", "tex_shared", "typst", "markdown" }
      end
      require("luasnip.loaders.from_lua").load(opts)
      local auto_expand = ls.expand_auto
      ls.expand_auto = function(...)
        vim.o.undolevels = vim.o.undolevels
        auto_expand(...)
      end
    end,
    keys = function()
      return {
        {
          "fj",
          function()
            return require("luasnip").expand_or_locally_jumpable() and "<Plug>luasnip-jump-next"
          end,
          expr = true,
          silent = true,
          mode = "i",
        },
        {
          "fj",
          function()
            return require("luasnip").jump(1)
          end,
          mode = "s",
        },
        {
          "fk",
          function()
            require("luasnip").jump(-1)
          end,
          mode = { "i", "s" },
        },
        {
          "<c-h>",
          "<Plug>luasnip-next-choice",
          mode = { "i", "s" },
        },
        {
          "<c-p>",
          "<Plug>luasnip-prev-choice",
          mode = { "i", "s" },
        },
      }
    end,
  },
}
