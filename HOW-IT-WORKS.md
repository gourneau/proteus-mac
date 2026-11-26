# How it works

## The pieces

```
Proteus controller ──radio──▶ USB dongle ──USB──▶ macOS ──▶ Karabiner-Elements ──▶ your apps
                                                                   │
                                                                   └─▶ helper script ──▶ Aurora Glass (menu bar)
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

5. **The helper script tells Aurora.** Aurora Glass reads a small JSON state
   file (`~/Library/Application Support/AuroraGlass/state.json`) and redraws
   when it changes. The script, holding the same file lock the `aurora` command
   uses, writes:
   - `proteus_scroll: 1` (or `0`), a value Aurora looks can read.
   - a cyan/blue `palette` (removed again on off; any palette you had is kept).

   Then it runs `aurora say "↕ SCROLL"` (stays up) or `aurora say "MOUSE"`
   (2.5 s).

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

```
press X
 → dongle sends key "x"
 → Karabiner: it's the Proteus → swallow it, proteus_scroll_mode = on
 → Karabiner runs: proteus-scroll-indicator.py on
     → state.json: proteus_scroll=1, palette=cyan/blue
     → aurora say "↕ SCROLL"
 → Aurora: text appears, colors change, light starts bobbing
move stick
 → dongle sends mouse movement
 → Karabiner: scroll mode on → turn it into scroll wheel events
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
