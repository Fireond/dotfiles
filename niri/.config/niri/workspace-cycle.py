"""Focus a named Niri workspace or cycle its windows in layout order."""
import json
import os
import socket
import sys


def request(stream, message):
    stream.write(json.dumps(message).encode() + b"\n")
    stream.flush()
    reply = json.loads(stream.readline())
    if "Err" in reply:
        raise RuntimeError(reply["Err"])
    return reply["Ok"]


def next_window(workspace, windows):
    local = [w for w in windows if w["workspace_id"] == workspace["id"]]
    if len(local) < 2:
        return None

    # Tiled windows by column and row, then floating windows by stable ID.
    def order(w):
        pos = w["layout"]["pos_in_scrolling_layout"]
        return (pos is None, pos, w["id"])

    ids = [w["id"] for w in sorted(local, key=order)]
    current = workspace["active_window_id"]
    return ids[(ids.index(current) + 1) % len(ids)] if current in ids else ids[0]


def focus(stream, name):
    spaces = request(stream, "Workspaces")["Workspaces"]
    current = next((w for w in spaces if w["is_focused"]), None)
    if not current or current["name"] != name:
        action = {"FocusWorkspace": {"reference": {"Name": name}}}
    else:
        target = next_window(current, request(stream, "Windows")["Windows"])
        if target is None:
            return
        action = {"FocusWindow": {"id": target}}
    request(stream, {"Action": action})


if __name__ == "__main__":
    with socket.socket(socket.AF_UNIX) as sock:
        sock.connect(os.environ["NIRI_SOCKET"])
        with sock.makefile("rwb") as stream:
            focus(stream, sys.argv[1])
