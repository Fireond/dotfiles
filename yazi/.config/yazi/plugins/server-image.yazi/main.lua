local M = {}
local esc = "\27"
local apc = esc .. "_G"
local terminator = esc .. "\\"
local placeholder = utf8.char(0x10EEEE)
-- Kitty's row diacritics, from UnicodeData 6.0 as specified by the graphics protocol.
local diacritics = {
  0x0305, 0x030d, 0x030e, 0x0310, 0x0312, 0x033d, 0x033e, 0x033f, 0x0346, 0x034a,
  0x034b, 0x034c, 0x0350, 0x0351, 0x0352, 0x0357, 0x035b, 0x0363, 0x0364, 0x0365,
  0x0366, 0x0367, 0x0368, 0x0369, 0x036a, 0x036b, 0x036c, 0x036d, 0x036e, 0x036f,
  0x0483, 0x0484, 0x0485, 0x0486, 0x0487, 0x0592, 0x0593, 0x0594, 0x0595, 0x0597,
  0x0598, 0x0599, 0x059c, 0x059d, 0x059e, 0x059f, 0x05a0, 0x05a1, 0x05a8, 0x05a9,
  0x05ab, 0x05ac, 0x05af, 0x05c4, 0x0610, 0x0611, 0x0612, 0x0613, 0x0614, 0x0615,
  0x0616, 0x0617, 0x0657, 0x0658, 0x0659, 0x065a, 0x065b, 0x065d, 0x065e, 0x06d6,
  0x06d7, 0x06d8, 0x06d9, 0x06da, 0x06db, 0x06dc, 0x06df, 0x06e0, 0x06e1, 0x06e2,
  0x06e4, 0x06e7, 0x06e8, 0x06eb, 0x06ec, 0x0730, 0x0732, 0x0733, 0x0735, 0x0736,
}

local image_id = ya.sync(function(state)
  state.kitty_image_id = state.kitty_image_id or math.random(0x010000, 0xFFFFFF)
  return state.kitty_image_id
end)

local function send(control, payload)
  local packet = apc .. control .. (payload and (";" .. payload) or "") .. terminator
  rt.tty:queue("Print", { esc .. "Ptmux;" .. packet:gsub(esc, esc .. esc) .. terminator })
  rt.tty:flush()
end

local function kitty_preview(job, path)
  local result = Command(os.getenv("DOTFILES_YAZI_PYTHON") or "python3")
    :arg({
      tostring(rt.path.config_dir:join("plugins/server-image.yazi/kitty-preview.py")),
      path,
      tostring(job.area.w),
      tostring(math.min(job.area.h, #diacritics)),
    })
    :output()
  if not result or not result.status.success then
    return false
  end

  local w, h, data = result.stdout:match("^(%d+) (%d+)\n([A-Za-z0-9+/=]+)\n$")
  if not data then
    return false
  end

  local id = image_id()
  send("a=d,d=I,q=2,i=" .. id)
  local control = ("a=T,U=1,q=2,f=100,i=%d,c=%s,r=%s,"):format(id, w, h)
  -- Pace the upload so tmux's output buffer doesn't discard graphics under SSH.
  for from = 1, #data, 4096 do
    local last = from + 4095 >= #data
    send(control .. (last and "m=0" or "m=1"), data:sub(from, from + 4095))
    control = ""
    if not last then
      ya.sleep(0.01)
    end
  end

  local lines = {}
  local color = ("#%06x"):format(id)
  w, h = tonumber(w), tonumber(h)
  for row = 1, h do
    local text = placeholder .. utf8.char(diacritics[row]) .. placeholder:rep(w - 1)
    lines[row] = ui.Line(ui.Span(text):fg(color))
  end
  ya.preview_widget(job, ui.Text(lines):area(job.area))
  return true
end

function M:peek(job)
  if not os.getenv("TMUX") then
    return require("image"):peek(job)
  end

  local path = tostring(job.file.path)
  if not os.getenv("NVIM") then
    local client = Command("tmux"):arg({ "display-message", "-p", "#{client_termname}" }):output()
    if client and client.status.success and client.stdout == "xterm-kitty\n" and kitty_preview(job, path) then
      return
    end
  end

  local result = Command("chafa")
    :arg({
      "--format=symbols",
      "--colors=full",
      "--probe=off",
      "--animate=off",
      ("--view-size=%dx%d"):format(job.area.w, job.area.h),
      "--",
      path,
    })
    :output()

  if not result or not result.status.success or result.stdout == "" then
    return require("image"):peek(job)
  end

  ya.preview_widget(job, ui.Text.parse(result.stdout):area(job.area))
end

function M:seek() end

return M
