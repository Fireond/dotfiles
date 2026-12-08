return {
  {
    "pysan3/fcitx5.nvim",
    cond = vim.loop.os_uname().sysname == "Linux",
    opts = {
      imname = {
        norm = "keyboard-us",
        cmd = "keyboard-us",
      },
    },
  },
}
