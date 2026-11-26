#!/usr/bin/python3 -I
"""Flash the Proteus mode in the menu bar with Aurora Glass.

Usage: proteus-scroll-indicator.py on|off

Run by the Karabiner rule "Proteus: press X to TOGGLE stick between mouse and
scroll wheel": `on` flashes "↕ SCROLL", `off` flashes "MOUSE", as a 1-second
`aurora say --visor`.

Karabiner starts a new copy of this script for every press and does not wait
for it, so quick back-and-forth presses run several copies at once and they
can finish out of order. To keep the last press the one that shows, each copy
records when it started, waits DEBOUNCE seconds, and speaks only if no newer
press arrived in the meantime.
"""
import time
STARTED = time.time_ns()  # first thing, so the order matches the order of presses

import fcntl, json, os, subprocess, sys

AURORA = os.path.expanduser("~/.local/bin/aurora")
SAY = {
    "on":  ["↕ SCROLL", "--visor", "--for", "1"],
    "off": ["MOUSE", "--visor", "--for", "1"],
}
DEBOUNCE = 0.15  # seconds
LATEST = os.path.expanduser("~/.config/karabiner/.proteus-latest-press.json")


def record_if_newest():
    """Store this press as the latest one, unless a newer press already has."""
    with open(LATEST, "a+") as f:
        fcntl.flock(f, fcntl.LOCK_EX)
        f.seek(0)
        try:
            latest = json.load(f).get("t", 0)
        except ValueError:
            latest = 0
        if STARTED >= latest:
            f.seek(0)
            f.truncate()
            json.dump({"t": STARTED}, f)


def still_newest():
    with open(LATEST) as f:
        fcntl.flock(f, fcntl.LOCK_SH)
        try:
            return json.load(f).get("t") == STARTED
        except ValueError:
            return False


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in SAY:
        sys.exit("usage: proteus-scroll-indicator.py on|off")
    record_if_newest()
    time.sleep(DEBOUNCE)
    if still_newest():
        subprocess.run([AURORA, "say", *SAY[sys.argv[1]]], timeout=5,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
