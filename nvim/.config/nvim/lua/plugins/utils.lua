return {
  {
    "abecodes/tabout.nvim",
    enabled = false,
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "L3MON4D3/LuaSnip",
      "hrsh7th/nvim-cmp",
    },
    lazy = true,
    opts = {
      tabkey = "<Tab>", -- key to trigger tabout, set to an empty string to disable
      backwards_tabkey = "<S-Tab>", -- key to trigger backwards tabout, set to an empty string to disable
      act_as_tab = true, -- shift content if tab out is not possible
      act_as_shift_tab = false, -- reverse shift content if tab out is not possible (if your keyboard/terminal supports <S-Tab>)
      default_tab = "<C-t>", -- shift default action (only at the beginning of a line, otherwise <TAB> is used)
      default_shift_tab = "<C-w>", -- reverse shift default action,
      enable_backwards = true, -- well ...
      completion = true,
      tabouts = {
        { open = "'", close = "'" },
        { open = '"', close = '"' },
        { open = "`", close = "`" },
        { open = "(", close = ")" },
        { open = "[", close = "]" },
        { open = "{", close = "}" },
        { open = "$", close = "$" },
      },
      ignore_beginning = true, --[[ if the cursor is at the beginning of a filled element it will rather tab out than shift the content ]]
      exclude = {}, -- tabout will ignore these filetypes
    },
  },
  {
    "kevinhwang91/nvim-ufo",
    dependencies = "kevinhwang91/promise-async",
    opts = {
      provider_selector = function(bufnr, filetype, buftype)
        return { "treesitter", "indent" }
      end,
    },
  },
  {
    "brianhuster/autosave.nvim",
    enabled = false,
    event = "InsertEnter",
    opts = {}, -- Configuration here
    keys = {
      { "<leader>ut", "<cmd>Autosave toggle<cr>", desc = "Toggle autosave" },
    },
  },
  {
    "hat0uma/csvview.nvim",
    ---@module "csvview"
    ---@type CsvView.Options
    opts = {
      parser = { comments = { "#", "//" } },
      keymaps = {
        -- Text objects for selecting fields
        textobject_field_inner = { "if", mode = { "o", "x" } },
        textobject_field_outer = { "af", mode = { "o", "x" } },
        -- Excel-like navigation:
        -- Use <Tab> and <S-Tab> to move horizontally between fields.
        -- Use <Enter> and <S-Enter> to move vertically between rows and place the cursor at the end of the field.
        -- Note: In terminals, you may need to enable CSI-u mode to use <S-Tab> and <S-Enter>.
        jump_next_field_end = { "<Tab>", mode = { "n", "v" } },
        jump_prev_field_end = { "<S-Tab>", mode = { "n", "v" } },
        jump_next_row = { "<Enter>", mode = { "n", "v" } },
        jump_prev_row = { "<S-Enter>", mode = { "n", "v" } },
      },
      view = {
        display_mode = "border",
      },
    },
    cmd = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle" },
    keys = {
      { "<leader>uv", "<cmd>CsvViewToggle<cr>", desc = "Toggle CsvView" },
    },
  },
  {
    "esmuellert/codediff.nvim",
    cmd = "CodeDiff",
    config = function(_, opts)
      require("codediff").setup(opts)

      local api = vim.api
      local view = require("codediff.ui.view")
      local lifecycle = require("codediff.ui.lifecycle")
      local corresponding_line = require("codediff.ui.view.compact").compute_corresponding_lnum
      local toggle_layout, update_view = view.toggle_layout, view.update
      local update_diff_result = lifecycle.update_diff_result
      local toggle_key = require("codediff.config").options.keymaps.view.toggle_layout
      local pending = setmetatable({}, { __mode = "k" })

      local function diff_window(session)
        local modified = session.modified_win
        if modified and api.nvim_win_is_valid(modified) then
          return modified
        end
        local original = session.original_win
        return original and api.nvim_win_is_valid(original) and original or nil
      end

      local function selection_key(session)
        local item = session.explorer and session.explorer.current_selection
        return item and { item.path, item.old_path, item.group, item.status, item.commit_hash }
      end

      local function current_request(tabpage)
        local session = lifecycle.get_session(tabpage)
        local request = session and pending[session]
        if request and not vim.deep_equal(request.selection, selection_key(session)) then
          pending[session] = nil
          return nil
        end
        return request
      end

      local function finish(request)
        local tabpage, session = request.tabpage, request.session
        if current_request(tabpage) ~= request or session.stored_diff_result ~= request.diff then
          return
        end
        local win = diff_window(session)
        if not win then
          pending[session] = nil
          return
        end
        local buf = api.nvim_win_get_buf(win)
        -- An added or deleted file can publish its diff state before its Git buffer is loaded.
        if vim.startswith(api.nvim_buf_get_name(buf), "codediff://") and not vim.bo[buf].readonly then
          request.waiting_buf = buf
          return
        end

        pending[session] = nil
        api.nvim_win_call(win, function()
          vim.fn.winrestview(request.saved)
        end)
        if request.queued and api.nvim_get_current_tabpage() == tabpage then
          view.toggle_layout(tabpage)
        end
      end

      lifecycle.update_diff_result = function(tabpage, diff)
        local success = update_diff_result(tabpage, diff)
        local request = success and diff and current_request(tabpage)
        if request then
          request.diff = diff
          vim.schedule(function()
            finish(request)
          end)
        end
        return success
      end

      vim.api.nvim_create_autocmd("User", {
        group = api.nvim_create_augroup("CodeDiffPreserveCursor", { clear = true }),
        pattern = "CodeDiffVirtualFileLoaded",
        callback = function(event)
          for _, request in pairs(pending) do
            if request.waiting_buf and event.data and event.data.buf == request.waiting_buf then
              vim.schedule(function()
                finish(request)
              end)
            end
          end
        end,
      })

      view.update = function(tabpage, session_config, jump)
        local request = current_request(tabpage)
        if not request then
          return update_view(tabpage, session_config, jump)
        end
        -- Opening a different file still uses CodeDiff's configured jump behavior.
        local success = update_view(tabpage, session_config, false)
        local session = request.session
        if not success then
          pending[session] = nil
        elseif toggle_key then
          -- New buffers need the mapping before CodeDiff finishes rendering them.
          session.keymap_buffers = session.keymap_buffers or {}
          for _, win in pairs({ session.original_win, session.modified_win }) do
            local buf = api.nvim_win_is_valid(win) and api.nvim_win_get_buf(win)
            if buf and not session.keymap_buffers[buf] then
              vim.keymap.set("n", toggle_key, function()
                view.toggle_layout(tabpage)
              end, { buffer = buf, silent = true, nowait = true, desc = "Toggle diff layout" })
              session.keymap_buffers[buf] = true
            end
          end
        end
        return success
      end

      view.toggle_layout = function(tabpage)
        tabpage = tabpage or api.nvim_get_current_tabpage()
        local session = lifecycle.get_session(tabpage)
        local win = session and diff_window(session)
        if not win or (session.mode == "history" and not selection_key(session)) then
          return toggle_layout(tabpage)
        end

        local request = current_request(tabpage)
        -- Queue repeated presses. A later press can retry if the renderer never finishes.
        if request and vim.uv.now() - request.started < 10000 then
          request.queued = not request.queued
          return true
        end

        local original = session.original_win
        local from_original = original and original ~= win and api.nvim_win_is_valid(original)
          and api.nvim_tabpage_get_win(tabpage) == original
        local saved = request and request.saved or api.nvim_win_call(from_original and original or win, vim.fn.winsaveview)
        local diff = session.stored_diff_result
        if not request and from_original and diff then
          saved.lnum = corresponding_line(diff.changes, "original", "modified", saved.lnum)
          saved.topline = corresponding_line(diff.changes, "original", "modified", saved.topline)
        end
        saved.topfill = 0

        pending[session] = {
          tabpage = tabpage,
          session = session,
          saved = saved,
          selection = selection_key(session),
          started = vim.uv.now(),
        }
        local ok, result = pcall(toggle_layout, tabpage)
        if not ok or not result then
          pending[session] = nil
        end
        if not ok then
          error(result)
        end
        return result
      end
    end,
  },
}
