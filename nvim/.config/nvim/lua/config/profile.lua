local profile = vim.env.DOTFILES_PROFILE
if not profile or profile == "" then
  local marker = vim.fn.stdpath("config") .. "/.dotfiles-profile"
  profile = vim.fn.filereadable(marker) == 1 and vim.fn.readfile(marker, "", 1)[1] or "desktop"
end

assert(profile == "desktop" or profile == "server", "DOTFILES_PROFILE must be desktop or server")
return profile
