local function progress(message)
  io.stderr:write(os.date("[%H:%M:%S]"), " dot/nvim: ", message, "\n")
  io.stderr:flush()
end

local function verify()
  assert(require("config.profile") == "server", "Expected the server profile")
  local config = require("lazy.core.config")
  local expected = vim.json.decode(table.concat(vim.fn.readfile("expected-lock.json"), "\n"))
  local Git = require("lazy.manage.git")
  local function verify_plugins()
    for name, pin in pairs(expected) do
      local plugin = config.plugins[name]
      assert(plugin and plugin._.installed, "Missing plugin: " .. name)
      local checkout = Git.info(plugin.dir)
      assert(checkout and checkout.commit == pin.commit, "Wrong checkout: " .. name)
    end
    for name in pairs(config.plugins) do
      assert(expected[name], "Plugin missing from server lockfile: " .. name)
    end
  end

  progress("Checking plugin versions against the server lockfile.")
  verify_plugins()
  progress("Checking the Yazi integration.")
  assert(vim.fn.executable("yazi") == 1 and vim.fn.executable("ya") == 1, "Yazi executables are missing")
  assert(vim.fn["provider#clipboard#Executable"]() == "OSC 52", "The server clipboard provider is missing")
  require("lazy").load({ plugins = { "yazi.nvim" } })
  assert(vim.fn.exists(":Yazi") == 2, "The Yazi command was not registered")
  require("lazy").load({ plugins = { "mason.nvim" } })
  local installed = require("mason-registry").get_installed_package_names()
  local missing = vim.tbl_filter(function(tool)
    return not vim.tbl_contains(installed, tool)
  end, { "pyright", "ruff" })
  if #missing > 0 then
    progress("Installing language tools with Mason: " .. table.concat(missing, ", "))
    vim.cmd.MasonInstall({ args = missing })
  end

  vim.fn.writefile({ "[project]", 'name = "dotfiles-check"', 'version = "0.0.0"' }, "pyproject.toml")
  vim.fn.writefile({ "value: int = 42" }, "dotfiles_check.py")
  progress("Testing Pyright and Ruff in a Python buffer.")
  vim.cmd.edit("dotfiles_check.py")
  local buf = vim.api.nvim_get_current_buf()
  assert(vim.bo[buf].filetype == "python", "Python filetype did not load")
  assert(
    vim.wait(20000, function()
      return #vim.lsp.get_clients({ bufnr = buf, name = "pyright" }) > 0
        and #vim.lsp.get_clients({ bufnr = buf, name = "ruff" }) > 0
    end, 100),
    "Pyright and Ruff did not attach to the test buffer"
  )
  io.stdout:write("Neovim server profile verified (Pyright and Ruff attached)\n")
end

local function checked(fn)
  local ok, err = xpcall(fn, debug.traceback)
  if not ok then
    vim.api.nvim_err_writeln(err)
    vim.cmd.cquit()
  end
end

checked(function()
  progress("Starting Neovim and loading the server plugins.")
  dofile(vim.fn.stdpath("config") .. "/init.lua")
end)
vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = vim.schedule_wrap(function()
    checked(verify)
    vim.cmd("qa!")
  end),
})
