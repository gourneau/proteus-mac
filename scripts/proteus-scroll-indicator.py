#!/usr/bin/python3 -I
"""Show Proteus scroll mode in Aurora Glass, through the `aurora` CLI.

Usage: proteus-scroll-indicator.py on|off

Run by the Karabiner rule "Proteus: press X to TOGGLE stick between mouse and
scroll wheel". Everything goes through `aurora` (~/.local/bin/aurora):

  aurora set proteus_scroll 1|0     a value the look's `bind` lines read
  aurora palette <colors>           cyan/blue while scrolling
  aurora say <text> --visor --for N  "↕ SCROLL" / "MOUSE"
  aurora get                        to save and restore your own palette

The one thing the CLI cannot do is drop the palette override (back to the
look's own colors), so clear_palette() edits the state file for that, under
the same flock the CLI uses.
"""
import fcntl, json, os, subprocess, sys, tempfile

AURORA = os.path.expanduser("~/.local/bin/aurora")
SCROLL_PALETTE = ["#00e5ff", "#2962ff", "#00e5ff"]  # cyan/blue while scrolling
SAY = {
    "on":  ["↕ SCROLL", "--visor", "--for", "3600"],  # drops down and stays while scroll mode is on
    "off": ["MOUSE", "--visor", "--for", "2.5"],      # replaces it, then retracts
}
CHANNEL = "proteus_scroll"   # read by the look: bind ... proteus_scroll ...
MARK = "_proteus_scroll"     # 1 while the palette is ours, so `off` never clobbers yours
SAVED = os.path.expanduser("~/.config/karabiner/.proteus-prev-palette.json")


def aurora(*args):
    return subprocess.run([AURORA, *args], capture_output=True, text=True, timeout=5)


def state():
    try:
        return json.loads(aurora("get").stdout)
    except ValueError:
        return {}


def clear_palette():
    """`aurora palette` has no 'clear'; remove the key as the app does when a look is chosen."""
    path = aurora("where").stdout.strip()
    with open(path + ".lock", "a+") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        with open(path) as f:
            obj = json.load(f)
        if obj.pop("palette", None) is None:
            return
        fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".state.", suffix=".json")
        with os.fdopen(fd, "w") as f:
            json.dump(obj, f, indent=2, sort_keys=True)
        os.replace(tmp, path)


def on():
    st = state()
    if not st.get(MARK):                       # first `on`: remember the palette you had
        with open(SAVED, "w") as f:
            json.dump(st.get("palette"), f)
    aurora("palette", *SCROLL_PALETTE)
    aurora("set", MARK, "1")
    aurora("set", CHANNEL, "1")
    aurora("say", *SAY["on"])


def off():
    aurora("set", CHANNEL, "0")
    if state().get(MARK):                      # the palette is ours: put yours back
        try:
            with open(SAVED) as f:
                prev = json.load(f)
        except (OSError, ValueError):
            prev = None
        if isinstance(prev, list) and len(prev) >= 2:
            aurora("palette", *prev)
        else:
            clear_palette()
        aurora("set", MARK, "0")
    aurora("say", *SAY["off"])


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("on", "off"):
        sys.exit("usage: proteus-scroll-indicator.py on|off")
    on() if sys.argv[1] == "on" else off()
