local autocmd = vim.api.nvim_create_autocmd

-- Don't auto commenting new lines
autocmd("BufEnter", {
  group = vim.api.nvim_create_augroup("no_comment_continuation", { clear = true }),
  callback = function()
    vim.opt_local.formatoptions:remove({ "c", "r", "o" })
  end,
})
-- close some filetypes with <q>
autocmd("FileType", {
  group = vim.api.nvim_create_augroup("close_with_q", { clear = true }),
  pattern = {
    "terminal",
  },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = event.buf, silent = true })
  end,
})

-- reload colorscheme for matugen
autocmd("Signal", {
  pattern = "SIGUSR1",
  callback = function()
    vim.cmd("Lazy reload catppuccin")
    vim.cmd("Lazy reload lualine.nvim")
    vim.cmd("Lazy reload bufferline.nvim")
  end,
})

-- Save the buffer that triggered the event without running format-on-save.
autocmd({ "InsertLeave", "BufLeave", "FocusLost" }, {
  group = vim.api.nvim_create_augroup("markdown_autosave", { clear = true }),
  pattern = "*.md",
  callback = function(args)
    local buf = args.buf
    local opts = vim.bo[buf]
    if opts.buftype == "" and opts.modified and not opts.readonly then
      vim.api.nvim_buf_call(buf, function()
        vim.cmd("silent noautocmd write")
      end)
    end
  end,
})
