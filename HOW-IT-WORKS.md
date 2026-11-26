# How it works

## The pieces

```mermaid
flowchart LR
    C["Proteus controller"] -- "2.4 GHz radio" --> D["USB dongle<br/>HID mode 366c:0006<br/>(keyboard + mouse)"]
    D -- USB --> M["macOS"]
    M --> K["Karabiner-Elements<br/>(Proteus only)"]
    K -- "keys, mouse, scroll" --> A["Your apps"]
    K -- "on X: run" --> H["proteus-scroll-indicator.py"]
    H -- "aurora set / palette / say" --> AC["aurora CLI"] -- state.json --> G["Aurora Glass<br/>(menu bar)"]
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

5. **The helper script tells Aurora, through the `aurora` CLI**
   (`~/.local/bin/aurora`). The CLI writes Aurora's state file
   (`~/Library/Application Support/AuroraGlass/state.json`), and the app redraws
   when it changes. On `on`:

   | Command | Effect |
   |---|---|
   | `aurora get` | read the palette you have now, saved so `off` can restore it |
   | `aurora palette #00e5ff #2962ff #00e5ff` | cyan/blue colors |
   | `aurora set proteus_scroll 1` | the value the look's `bind` lines read |
   | `aurora set _proteus_scroll 1` | marks the palette as the helper's |
   | `aurora say "↕ SCROLL" --visor --for 600` | a visor that stays down (600 s is the most `aurora say` allows; colors and motion last until you press X) |

   `off` sets `proteus_scroll` to 0, puts your palette back (`aurora palette
   <yours>`), and drops "MOUSE" down as a visor for 2.5 s. If you had no palette of your own, it
   has to remove the override, and the CLI has no command for that, so the
   script deletes the `palette` key itself, under the same file lock the CLI
   uses. That is the only direct edit.

6. **The look moves.** Your Aurora look has three extra lines:

   ```
   bind buoyancy = 0.16 + proteus_scroll * 3.5 * sin(t * 2.5)
   bind fade     = lerp(0.998, 0.95, proteus_scroll)
   bind emit     = lerp(1.8, 3, proteus_scroll)
   ```

   Aurora runs these every frame. With `proteus_scroll` at 0 they give the
   look's normal values. At 1, buoyancy swings positive and negative on a sine
   wave, so the light rises and sinks, and a shorter fade with stronger emission
   keeps the motion crisp.

## One press, start to finish

```mermaid
sequenceDiagram
    actor You
    participant D as Dongle
    participant K as Karabiner
    participant H as Helper script
    participant C as aurora CLI
    participant A as Aurora Glass
    participant App as Your app

    You->>D: press X
    D->>K: key "x"
    Note over K: from the Proteus?<br/>swallow it,<br/>proteus_scroll_mode = on
    K->>H: proteus-scroll-indicator.py on
    H->>C: aurora get (save your palette)
    H->>C: aurora palette cyan/blue
    H->>C: aurora set proteus_scroll 1
    H->>C: aurora say "↕ SCROLL"
    C-->>A: state.json changed
    Note over A: text, colors,<br/>light rises and sinks

    You->>D: move stick
    D->>K: mouse movement
    K->>App: scroll wheel events (scroll mode on)

    You->>D: press X again
    D->>K: key "x"
    Note over K: proteus_scroll_mode = off
    K->>H: proteus-scroll-indicator.py off
    H->>C: aurora set proteus_scroll 0
    H->>C: aurora palette yours (or clear the override)
    H->>C: aurora say "MOUSE"
    C-->>A: state.json changed
    You->>D: move stick
    D->>K: mouse movement
    K->>App: pointer movement (passed through)
```

The X toggle itself is a two-state switch:

```mermaid
stateDiagram-v2
    direction LR
    state "Mouse mode<br/>stick moves the pointer<br/>Aurora normal look" as Mouse
    state "Scroll mode<br/>stick scrolls<br/>↕ SCROLL text, cyan/blue, bobbing light" as Scroll
    [*] --> Mouse
    Mouse --> Scroll: press X
    Scroll --> Mouse: press X
```

## Where things live

| What | Where |
|---|---|
| Button and stick mapping | on the controller (set in the Proteus web app) |
| Karabiner rule and device settings | `~/.config/karabiner/karabiner.json` |
| Helper script | `~/.config/karabiner/proteus-scroll-indicator.py` |
| Aurora's live state | `~/Library/Application Support/AuroraGlass/state.json` |
| Aurora look lines | Aurora's preferences (`com.gourneau.AuroraGlass`); shown in Look Editor → Text |
| This repo | the source for all of the above; `install.sh` copies it into place |
