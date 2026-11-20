#!/usr/bin/env bash
# niri: Ctrl+Alt+W hides the focused WeChat main window, or brings it here.
# Hiding uses WeChat's close-to-tray behavior; keep that option enabled.
set -euo pipefail

fail() {
  printf 'toggle_wechat: %s\n' "$1" >&2
  if command -v notify-send >/dev/null 2>&1; then
    notify-send "微信快捷键" "$1" || true
  fi
  exit 1
}

for dependency in niri jq flock gtk-launch; do
  command -v "$dependency" >/dev/null 2>&1 || fail "缺少命令：$dependency"
done

# Ignore overlapping presses, including while WeChat is starting up.
runtime_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
[[ -d "$runtime_dir" && -O "$runtime_dir" ]] || fail "找不到当前用户的运行目录"
exec 9>"$runtime_dir/toggle_wechat.lock"
flock -n 9 || exit 0

# Use the stable workspace ID, not a monitor-local index. Snapshot it BEFORE
# launching WeChat, since restoring from the tray may change the focused workspace.
workspace_id="$(
  niri msg --json workspaces |
    jq -er '.[] | select(.is_focused) | .id'
)" || fail "无法读取 niri 当前工作区"

main_window() {
  # Settings, image previews and detached chats share the app-id. Only target
  # the main/login window, including its optional unread-count title suffix.
  jq -c '
    [.[]
     | select((.app_id // "") | test("^(wechat|weixin|com\\.tencent\\.(wechat|weixin))$"; "i"))
     | select((.title // "") | test("^(WeChat|Weixin|微信)([[:space:]]*[(][0-9]+[)])?$"; "i"))]
    | sort_by([.is_focused, (.focus_timestamp.secs // 0), (.focus_timestamp.nanos // 0)])
    | last // empty
  '
}

window="$(niri msg --json windows | main_window)" || fail "无法读取微信窗口"

if [[ -n "$window" ]] &&
  jq -e --argjson workspace "$workspace_id" \
    '.is_focused and .workspace_id == $workspace' <<<"$window" >/dev/null; then
  # The observed native client closes to the tray without exiting its process.
  window_id="$(jq -r '.id' <<<"$window")"
  niri msg action close-window --id "$window_id" >/dev/null || fail "无法隐藏微信窗口"
  exit 0
fi

if [[ -z "$window" ]]; then
  # Use the desktop entry, retaining the user's Wayland/input-method environment.
  # The existing instance restores its main window; otherwise WeChat starts up.
  # niri spawn supplies an activation token. Direct SNI Activate is ineffective
  # with this client's current native Wayland setup.
  niri msg action spawn -- gtk-launch wechat >/dev/null || fail "无法启动微信"
  for ((attempt = 0; attempt < 150; attempt++)); do
    window="$(niri msg --json windows | main_window)" || fail "无法读取微信窗口"
    [[ -n "$window" ]] && break
    sleep 0.1
  done
  [[ -n "$window" ]] || fail "等待微信主窗口超时，请检查微信是否已正常启动"
fi

window_id="$(jq -r '.id' <<<"$window")"
if [[ "$(jq -r '.workspace_id' <<<"$window")" != "$workspace_id" ]]; then
  command -v python3 >/dev/null 2>&1 || fail "缺少命令：python3"

  # The socket accepts workspace IDs on niri 26.04 even without the
  # raw-request CLI subcommand. IDs also work for unnamed and remote workspaces.
  move_error="$(python3 - "$window_id" "$workspace_id" 2>&1 <<'PY'
import json
import os
import socket
import sys

window_id, workspace_id = map(int, sys.argv[1:])
request = {"Action": {"MoveWindowToWorkspace": {
    "window_id": window_id,
    "reference": {"Id": workspace_id},
    "focus": False,
}}}

try:
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        connection.settimeout(3)
        connection.connect(os.environ["NIRI_SOCKET"])
        connection.sendall((json.dumps(request) + "\n").encode())
        with connection.makefile("rb") as response:
            line = response.readline()
    if not line:
        sys.exit("niri 未返回响应")
    reply = json.loads(line)
except (OSError, ValueError, KeyError) as error:
    sys.exit(str(error))

if reply != {"Ok": "Handled"}:
    sys.exit(str(reply.get("Err", reply)))
PY
)" || fail "无法将微信移动到当前工作区：$move_error"

  # Handled means niri processed the request. Check where the window landed
  # before focusing it, since a missing destination can make the move a no-op.
  moved=false
  for ((attempt = 0; attempt < 10; attempt++)); do
    windows="$(niri msg --json windows)" || fail "无法确认微信所在工作区"
    if jq -e --argjson window "$window_id" --argjson workspace "$workspace_id" \
      'any(.[]; .id == $window and .workspace_id == $workspace)' <<<"$windows" >/dev/null; then
      moved=true
      break
    fi
    sleep 0.05
  done
  [[ "$moved" == true ]] || fail "微信未到达目标工作区，请重试"
fi
niri msg action focus-window --id "$window_id" >/dev/null || fail "无法聚焦微信窗口"
