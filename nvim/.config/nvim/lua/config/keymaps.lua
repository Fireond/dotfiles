local desktop = require("config.profile") == "desktop"

local function map(mode, lhs, rhs, opts)
  local keys = require("lazy.core.handler").handlers.keys
  ---@cast keys LazyKeysHandler
  opts = opts or {}
  opts.silent = opts.silent ~= false
  for _, m in ipairs(type(mode) == "table" and mode or { mode }) do
    if not keys.active[keys.parse(lhs, m).id] then
      vim.keymap.set(m, lhs, rhs, opts)
    end
  end
end

-- movement
map({ "n", "v", "o" }, "H", "^", { desc = "Use 'H' as '^'" })
map({ "n", "v", "o" }, "L", "$", { desc = "Use 'L' as '$'" })

-- indent for normal mode
map("n", "<", "v<g")
map("n", ">", "v>g")

-- buffers
map({ "n", "i" }, "<M-h>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Prev buffer" })
map("n", "<leader>k", "<cmd>BufferLineCyclePrev<cr>", { desc = "Prev buffer" })
map({ "n", "i" }, "<M-l>", "<cmd>BufferLineCycleNext<cr>", { desc = "Next buffer" })
map("n", "<leader>j", "<cmd>BufferLineCycleNext<cr>", { desc = "Next buffer" })
map("n", "<leader>D", "<C-W>c", { desc = "Delete window" })
map("n", "<leader>d", function()
  Snacks.bufdelete()
end, { desc = "Delete buffer" })

-- windows resize
map("n", "<Up>", "<cmd>resize +2<cr>", { desc = "Increase window height" })
map("n", "<Down>", "<cmd>resize -2<cr>", { desc = "Decrease window height" })
map("n", "<Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease window width" })
map("n", "<Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase window width" })

-- go to files
map("n", "<leader>go", function()
  vim.cmd.edit(vim.fn.fnameescape(vim.fn.stdpath("config") .. "/lua/config/options.lua"))
end, { desc = "Go to options config" })
map("n", "<leader>gk", function()
  vim.cmd.edit(vim.fn.fnameescape(vim.fn.stdpath("config") .. "/lua/config/keymaps.lua"))
end, { desc = "Go to keymaps config" })
map("n", "<leader>ga", function()
  vim.cmd.edit(vim.fn.fnameescape(vim.fn.stdpath("config") .. "/lua/config/autocmds.lua"))
end, { desc = "Go to autocmds config" })
if desktop then
  map("n", "<leader>gl", "<cmd>e ~/Documents/Latex/preamble.tex<cr>", { desc = "Go to latex.nvim config" })
  map("n", "<leader>gt", "<cmd>e ~/Documents/Latex/note_template.tex<cr>", { desc = "Go to latex template" })
  map("n", "<leader>gi", "<cmd>e ~/Documents/Latex/latexindent.yaml<cr>", { desc = "Go to latexindent" })
end

map("n", "<leader>gs", function()
  require("luasnip.loaders").edit_snippet_files({})
end, { desc = "Go to luasnip config" })

map({ "n", "t" }, "<leader>fd", function()
  local cwd = desktop and vim.fn.expand("~/.dotfiles") or vim.fn.stdpath("config")
  Snacks.picker.files({ cwd = cwd, hidden = true })
end, { desc = "Find Dotfiles" })
map({ "n", "t" }, "<leader>fh", function()
  Snacks.picker.files({ cwd = vim.fn.expand("~"), hidden = true })
end, { desc = "Find home file" })
map({ "n" }, "<leader>fp", function()
  Snacks.picker.files({ cwd = vim.fn.stdpath("config") .. "/lua/plugins", hidden = true })
end, { desc = "Find plugins config" })
map({ "n" }, "<leader>fu", function()
  Snacks.picker.files({ cwd = vim.fn.stdpath("config") .. "/lua/util", hidden = true })
end, { desc = "Find util config" })
map("n", "<leader>gL", function()
  require("mini.files").open(require("lazy.core.config").plugins.LazyVim.dir .. "/lua/lazyvim", true)
end, { desc = "Go to lazyvim config" })
if desktop then
  map("n", "<leader>gn", function()
    require("mini.files").open(require("config.paths").obsidian_vault, true)
  end, { desc = "Go to Obsidian Vault" })
end

-- Spell check
map("i", "<C-d>", "<C-g>u<Esc>[s1z=`]a<C-g>u", { desc = "Check spell" })
map("n", "<leader>h", "a<C-g>u<Esc>[s1z=`]a<C-g>u<Esc>", { desc = "Check spell" })
map("n", "<leader>H", "a<C-g>u<Esc>[szg`]a<C-g>u<Esc>", { desc = "Add word to dictionary" })

map("n", "<leader>L", "<cmd>:Lazy<cr>", { desc = "Lazy" })
if vim.g.vscode then
  map("n", "<space>w", "<cmd>w<cr>", { desc = "Save" })
else
  map("n", "<leader>w", "<cmd>w<cr>", { desc = "Save" })
end

map({ "n", "v" }, "<leader>a", "ggVG", { desc = "Select all" })
map("n", "<leader>+", "<C-a>", { desc = "Increase number" })
map("n", "<leader>-", "<C-x>", { desc = "Decrease number" })

if desktop then
  -- note
  map("n", "<leader>n", "", { desc = "+note/obsidian" })
  map("n", "<leader>nO", function()
    local ft = vim.bo.filetype
    if ft == "markdown" then
      require("util.obsidian").open_sources_from_frontmatter()
    else
      vim.notify("Not a md file!", vim.log.levels.ERROR)
    end
  end, { desc = "Open Sources" })
  map("x", "<leader>nz", function()
    require("util.zotero").open_zotero_pdf_from_visual()
  end, { desc = "Open Zotero PDF from selected citekey" })
  map("n", "<leader>nZ", function()
    local ft = vim.bo.filetype
    if ft == "markdown" then
      require("util.zhihu").convert()
    else
      vim.notify("Not a md file!", vim.log.levels.ERROR)
      return nil
    end
  end, { desc = "Convert To Zhihu" })
end

map("n", "<leader>N", function()
  Snacks.notifier.show_history()
end, { desc = "Notification History" })

map("x", "<leader>e", function()
  local anchor, cursor = vim.fn.line("v"), vim.fn.line(".")
  local first, last = math.min(anchor, cursor) - 1, math.max(anchor, cursor)
  local lines = vim.api.nvim_buf_get_lines(0, first, last, false)
  for index, line in ipairs(lines) do
    lines[index] = vim.startswith(line, ">") and line:sub(2) or ">" .. line
  end
  vim.api.nvim_buf_set_lines(0, first, last, false, lines)
  vim.cmd.normal({ args = { "\27" }, bang = true })
end, { desc = "Toggle Callout" })

if desktop then
  vim.keymap.set("x", "<leader>ng", function()
    require("util.tikzcd2svg").convert_visual()
  end, { silent = true, desc = "tikzcd -> svg" })
  vim.keymap.set("n", "<leader>ng", function()
    require("util.tikzcd2svg").convert_clipboard()
  end, { silent = true, desc = "tikzcd clipboard -> svg" })
end

-- Disable default keymaps
for _, lhs in ipairs({ "<leader>bb", "<leader>wd", "<leader>l", "<leader>ft", "<leader>fT" }) do
  if vim.fn.maparg(lhs, "n") ~= "" then
    vim.keymap.del("n", lhs)
  end
end
