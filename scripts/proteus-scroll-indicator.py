#!/usr/bin/python3 -I
"""Tint the Aurora Glass menu-bar glow while Proteus scroll mode is on.

Usage: proteus-scroll-indicator.py on|off

Called by the Karabiner rule "Proteus: press X to TOGGLE stick between mouse
and scroll wheel". Writes Aurora's state file under the same flock the
`aurora` CLI uses. `on` saves any palette you had set and applies
SCROLL_PALETTE; `off` restores the saved palette, or removes the override so
the current look's own colors come back.
"""
import fcntl, json, os, sys, tempfile

SCROLL_PALETTE = ["#00e5ff", "#2962ff", "#00e5ff"]  # cyan/blue while scrolling

STATE = os.path.expanduser("~/Library/Application Support/AuroraGlass/state.json")
SAVED = os.path.expanduser("~/.config/karabiner/.proteus-prev-palette.json")
MARK = "_proteus_scroll"  # tags the palette as ours, so a stray `off` can't clobber yours


def main(mode):
    with open(STATE + ".lock", "a+") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            with open(STATE) as f:
                obj = json.load(f)
        except (OSError, ValueError):
            obj = {}

        # Channel a look can read in a bind line, e.g.
        #   bind emitcenter = 0.45 + proteus_scroll * 0.4 * sin(t * 4)
        # (same as `aurora set proteus_scroll 1|0`)
        obj["proteus_scroll"] = 1.0 if mode == "on" else 0.0

        if mode == "on":
            if not obj.get(MARK):
                prev = obj.get("palette")
                with open(SAVED, "w") as f:
                    json.dump(prev, f)
            obj["palette"] = SCROLL_PALETTE
            obj[MARK] = True
        else:
            if not obj.get(MARK):
                return write(obj)  # palette not ours (or a look change cleared it): leave it, but save the channel
            try:
                with open(SAVED) as f:
                    prev = json.load(f)
            except (OSError, ValueError):
                prev = None
            if prev:
                obj["palette"] = prev
            else:
                obj.pop("palette", None)
            obj.pop(MARK, None)

        write(obj)


def write(obj):
    d = os.path.dirname(STATE)
    fd, tmp = tempfile.mkstemp(dir=d, prefix=".state.", suffix=".json")
    with os.fdopen(fd, "w") as f:
        json.dump(obj, f, indent=2, sort_keys=True)
    os.replace(tmp, STATE)


AURORA = os.path.expanduser("~/.local/bin/aurora")
SAY = {  # text shown in the bar via `aurora say` (after the state lock is released)
    "on":  ["↕ SCROLL", "--fade", "--for", "3600"],  # stays up while scroll mode is on
    "off": ["MOUSE", "--fade", "--for", "2.5"],      # replaces it, then fades
}

if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("on", "off"):
        sys.exit("usage: proteus-scroll-indicator.py on|off")
    main(sys.argv[1])
    import subprocess
    subprocess.run([AURORA, "say", *SAY[sys.argv[1]]], timeout=5,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
