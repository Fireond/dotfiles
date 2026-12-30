local mount_root = vim.fn.expand("~/Documents/servers")

local function exclude_mounts(opts)
  if opts.rtp or opts.buffers or (opts.dirs and #opts.dirs > 0) then
    return
  end

  local path = vim.fs.relpath(opts.cwd or vim.fn.getcwd(), mount_root)
  if path and path ~= "." then
    opts.exclude = opts.exclude or {}
    table.insert(opts.exclude, "/" .. path)
  end
end

return {
  {
    "folke/snacks.nvim",
    init = function()
      -- Filter the current list after ShaDa is read and before the dashboard opens.
      vim.api.nvim_create_autocmd("VimEnter", {
        once = true,
        callback = function()
          vim.v.oldfiles = vim.tbl_filter(function(file)
            return file ~= mount_root and not vim.startswith(file, mount_root .. "/")
          end, vim.v.oldfiles)
        end,
      })
    end,
    opts = {
      picker = {
        sources = {
          files = { config = exclude_mounts },
          grep = { config = exclude_mounts },
        },
      },
    },
  },
}
