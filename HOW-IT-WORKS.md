# How it works

## The pieces

```mermaid
flowchart LR
    C["Proteus controller"] -- "2.4 GHz radio" --> D["USB dongle<br/>HID mode 366c:0006<br/>(keyboard + mouse)"]
    D -- USB --> M["macOS"]
    M --> K["Karabiner-Elements<br/>(Proteus only)"]
    K -- "keys, mouse, scroll" --> A["Your apps"]
    K -- "on X: run" --> H["proteus-scroll-indicator.py"]
    H -- "aurora say --visor" --> G["Aurora Glass<br/>(menu bar)"]
    CH["Charger cable 366c:0002"] -. "configure only" .-> W["Proteus web app<br/>(Chrome)"]
    W -. "mapping saved on controller" .-> C
```

1. **Controller to dongle.** The controller talks wirelessly to the dongle only.
   The USB cable on the controller is for charging and configuration, not play.

2. **The dongle pretends to be a keyboard and mouse.** In HID mode it plugs into
   the Mac as an ordinary USB keyboard + mouse (`366c:0006`). The stick sends
   mouse movement and the buttons send key presses: whatever you mapped in the
   Proteus web app. The mapping is stored on the controller, not on the Mac.
   (Its other mode, Xbox/GIP, has no driver on macOS, so the Mac ignores it.)

3. **Karabiner sits in between.** Karabiner-Elements takes over chosen input
   devices at a low level, rewrites their events, and replays them through its
   own virtual keyboard and mouse. It is set to take over **only the Proteus**,
   and to leave your Mac keyboards alone so their System Settings remaps still
   apply.

4. **The rule.** For the Proteus only:
   - **X pressed:** flip a variable, `proteus_scroll_mode`, between on and off.
     The X key itself is swallowed, so nothing types "x".
   - **While it is on:** mouse movement is converted to scroll-wheel events
     (`mouse_motion_to_scroll`). Off: movement passes through as normal.
   - **Each flip** also runs `proteus-scroll-indicator.py on|off`.

5. **The helper flashes the mode.** It runs the Aurora Glass CLI,
   `aurora say "↕ SCROLL" --visor --for 1` (or `"MOUSE"`), which drops a
   1-second visor below the menu bar. That is all it does to Aurora.

   Karabiner starts a new copy of the helper for every press without waiting
   for the last one, so quick presses overlap and could finish out of order.
   Each copy notes when it started, waits 0.15 s, and only speaks if no newer
   press came in. Rapid toggling shows just the final mode.

## One press, start to finish

```mermaid
sequenceDiagram
    actor You
    participant D as Dongle
    participant K as Karabiner
    participant H as Helper script
    participant A as Aurora Glass
    participant App as Your app

    You->>D: press X
    D->>K: key "x"
    Note over K: from the Proteus?<br/>swallow it,<br/>proteus_scroll_mode = on
    K-)H: proteus-scroll-indicator.py on (not waited for)
    Note over H: wait 0.15 s,<br/>still the newest press?
    H->>A: aurora say "↕ SCROLL" --visor --for 1

    You->>D: move stick
    D->>K: mouse movement
    K->>App: scroll wheel events (scroll mode on)

    You->>D: press X again
    D->>K: key "x"
    Note over K: proteus_scroll_mode = off
    K-)H: proteus-scroll-indicator.py off
    H->>A: aurora say "MOUSE" --visor --for 1
    You->>D: move stick
    D->>K: mouse movement
    K->>App: pointer movement (passed through)
```

Quick presses, where only the last one speaks:

```mermaid
sequenceDiagram
    participant K as Karabiner
    participant H1 as helper (on)
    participant H2 as helper (off)
    participant H3 as helper (on)
    participant A as Aurora Glass
    K-)H1: press 1
    K-)H2: press 2, 60 ms later
    K-)H3: press 3, 60 ms later
    Note over H1,H2: a newer press exists: stay quiet
    H3->>A: aurora say "↕ SCROLL"
```

The X toggle itself is a two-state switch:

```mermaid
stateDiagram-v2
    direction LR
    state "Mouse mode<br/>stick moves the pointer" as Mouse
    state "Scroll mode<br/>stick scrolls" as Scroll
    [*] --> Mouse
    Mouse --> Scroll: press X (flash ↕ SCROLL)
    Scroll --> Mouse: press X (flash MOUSE)
```

## Where things live

| What | Where |
|---|---|
| Button and stick mapping | on the controller (set in the Proteus web app) |
| Karabiner rule and device settings | `~/.config/karabiner/karabiner.json` |
| Helper script | `~/.config/karabiner/proteus-scroll-indicator.py` |
| Latest-press marker (for fast toggling) | `~/.config/karabiner/.proteus-latest-press.json` |
| This repo | the source for all of the above; `install.sh` copies it into place |
