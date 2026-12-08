local server = require("config.profile") == "server"
local config_dir = vim.fn.stdpath("config")
local data_dir = vim.fn.stdpath("data")
local lockfile = config_dir .. (server and "/lazy-lock.server.json" or "/lazy-lock.json")
local root = data_dir .. "/lazy"
local pins

if server then
  vim.g.lazyvim_json = config_dir .. "/lazyvim.server.json"
  local lock = table.concat(vim.fn.readfile(lockfile), "\n")
  pins = vim.json.decode(lock)
  -- A different lockfile gets a separate checkout, so staged updates leave older releases usable.
  root = data_dir .. "/lazy-server/" .. vim.fn.sha256(lock):sub(1, 20)
end

local function git(args)
  local result = vim.fn.system(vim.list_extend({ "git" }, args))
  assert(vim.v.shell_error == 0, result)
end

local function bootstrap(repo, name, pin)
  local path = root .. "/" .. name
  if vim.uv.fs_stat(path) then
    return path
  end

  vim.fn.mkdir(root, "p")
  local temporary = assert(vim.uv.fs_mkdtemp(root .. "/.bootstrap-XXXXXX"))
  local ok, err = pcall(function()
    git({
      "clone",
      "--filter=blob:none",
      "https://github.com/" .. repo .. ".git",
      "--branch=" .. (pin and pin.branch or "stable"),
      temporary,
    })
    if pin then
      git({ "-C", temporary, "checkout", "--detach", pin.commit })
    end
    local renamed, failure = vim.uv.fs_rename(temporary, path)
    assert(renamed or vim.uv.fs_stat(path), failure)
  end)
  vim.fn.delete(temporary, "rf")
  if not ok then
    error(err)
  end
  return path
end

local lazypath = bootstrap("folke/lazy.nvim", "lazy.nvim", pins and assert(pins["lazy.nvim"]))
if server then
  -- Resolve LazyVim's extras before lazy.nvim first writes the lockfile.
  bootstrap("LazyVim/LazyVim", "LazyVim", assert(pins.LazyVim))
end
vim.opt.rtp:prepend((not server and vim.env.LAZY) or lazypath)

local spec = {
  {
    "LazyVim/LazyVim",
    import = "lazyvim.plugins",
    opts = server and { news = { lazyvim = false, neovim = false } } or nil,
  },
  { import = "plugins.default" },
}
if not server then
  vim.list_extend(spec, { { import = "plugins.write" }, { import = "plugins.desktop" } })
end
spec[#spec + 1] = { import = "plugins" }

require("lazy").setup({
  spec = spec,
  root = root,
  lockfile = lockfile,
  local_spec = not server,
  git = { url_format = server and "https://github.com/%s.git" or "git@github.com:%s.git" },
  defaults = {
    -- By default, only LazyVim plugins will be lazy-loaded. Your custom plugins will load during startup.
    -- If you know what you're doing, you can set this to `true` to have all your custom plugins lazy-loaded by default.
    lazy = false,
    -- It's recommended to leave version=false for now, since a lot the plugin that support versioning,
    -- have outdated releases, which may break your Neovim install.
    version = false, -- always use the latest git commit
    -- version = "*", -- try installing the latest stable version for plugins that support semver
  },
  checker = { enabled = not server, notify = false }, -- automatically check for plugin updates
  ui = {
    border = "rounded",
  },
  performance = {
    cache = { enabled = not server },
    rtp = {
      -- disable some rtp plugins
      disabled_plugins = {
        "gzip",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})
