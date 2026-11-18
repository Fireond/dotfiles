-- Avoid blocking every save on synchronous, whole-file latexindent.
-- Manual formatting (LazyFormat / <leader>cf) is still available.
vim.b.autoformat = false

vim.opt.conceallevel = 2

vim.keymap.set({ "n", "i" }, "<a-f>", "<cmd>VimtexView<cr>", { desc = "Vimtex: View" })
vim.keymap.set({ "n", "i" }, "<a-b>", "<cmd>VimtexCompile<cr>", { desc = "Vimtex: Compile" })
