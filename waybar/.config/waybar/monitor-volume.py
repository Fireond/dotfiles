from contextlib import contextmanager
import fcntl
import json
import os
from pathlib import Path
import subprocess
import sys
import time


RUNTIME = Path(os.environ["XDG_RUNTIME_DIR"]) / "waybar-monitor-volume"
STATE = RUNTIME / "volume.json"
REFRESH_SECONDS = 15
DDC = ("ddcutil", "--syslog=ERROR", "--skip-ddc-checks", "--model", "P275MV PLUS")


@contextmanager
def locked_state():
    with (RUNTIME / "state.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def load_state():
    if STATE.exists():
        return json.loads(STATE.read_text())


def save_state(state):
    temporary = STATE.with_suffix(".tmp")
    temporary.write_text(json.dumps(state))
    temporary.replace(STATE)


def lock_device(device):
    try:
        fcntl.flock(device, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        return False
    return True


def ddc(*args):
    try:
        result = subprocess.run(
            (*DDC, *args), capture_output=True, text=True, timeout=3, check=True
        )
    except (OSError, subprocess.TimeoutExpired, subprocess.CalledProcessError):
        return None
    return result.stdout


def read_volume():
    output = ddc("--terse", "getvcp", "62")
    for line in (output or "").splitlines():
        fields = line.split()
        if len(fields) == 5 and fields[:3] == ["VCP", "62", "C"] and fields[3].isdigit():
            return int(fields[3])


def read_for_bar():
    with locked_state(), (RUNTIME / "device.lock").open("a") as device:
        state = load_state()
        if (state is None or time.monotonic() >= state["refresh_at"]) and lock_device(device):
            volume = read_volume()
            if volume is None:
                STATE.unlink(missing_ok=True)
                return
            state = {
                "target": volume,
                "applied": volume,
                "refresh_at": time.monotonic() + REFRESH_SECONDS,
            }
            save_state(state)
        if state is not None:
            print(f'{state["target"]}%')


def refresh_bar():
    subprocess.run(
        ("pkill", "-RTMIN+21", "-u", str(os.getuid()), "-x", "waybar"), check=False
    )


def apply_pending():
    with (RUNTIME / "device.lock").open("a") as device:
        if not lock_device(device):
            return
        while True:
            time.sleep(0.06)  # Collect nearby scroll events into one write.
            with locked_state():
                state = load_state()
                if state["target"] == state["applied"]:
                    # Release while holding the state lock so a new change finds a writer.
                    fcntl.flock(device, fcntl.LOCK_UN)
                    return
                target = state["target"]

            success = ddc("--noverify", "setvcp", "62", str(target)) is not None
            with locked_state():
                if not success:
                    STATE.unlink(missing_ok=True)
                    fcntl.flock(device, fcntl.LOCK_UN)
                    break
                state = load_state()
                state["applied"] = target
                state["refresh_at"] = time.monotonic() + REFRESH_SECONDS
                save_state(state)
    refresh_bar()


def scroll(step):
    with locked_state():
        state = load_state()
        if state is None:
            return
        target = min(100, max(0, state["target"] + step))
        if target == state["target"]:
            return
        state["target"] = target
        state["refresh_at"] = time.monotonic() + REFRESH_SECONDS
        save_state(state)
    refresh_bar()
    apply_pending()


if __name__ == "__main__":
    RUNTIME.mkdir(mode=0o700, exist_ok=True)
    if len(sys.argv) == 1:
        read_for_bar()
    else:
        scroll({"+": 2, "-": -2}[sys.argv[1]])
