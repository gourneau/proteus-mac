# Byowave Proteus on macOS

**New here? Read [HOW-IT-WORKS.md](HOW-IT-WORKS.md) first:** a one-page technical walkthrough.

Use a Byowave Proteus controller on a Mac as a mouse with a **scroll toggle**:
the stick moves the pointer, and one button switches it into a scroll wheel and
back. Aurora Glass shows which mode you are in.

| Press X | Stick | Menu bar (Aurora Glass) |
|---|---|---|
| (off) | moves the pointer | your normal look; a 1-second "MOUSE" visor flash |
| on | scrolls | a 1-second "↕ SCROLL" visor flash, then cyan/blue palette, the light rises and sinks |

```mermaid
flowchart LR
    P["Proteus<br/>(HID mode)"] --> D["Dongle<br/>366c:0006"] --> K{"Karabiner:<br/>scroll mode?"}
    K -- off --> PT["pointer moves"]
    K -- on --> SC["scroll wheel"]
    K -- "X toggles" --> H["helper script"] --> AU["Aurora Glass:<br/>text, color, motion"]
```

## Why it is built this way

- **Game (GIP / Xbox) mode does not work on a Mac.** The dongle reports
  `366c:0005` and uses the Xbox One protocol, but macOS's `XboxGamepad.dext`
  only matches Microsoft's own controllers, so nothing on the Mac reads it
  (SDL 3.4.14 from Homebrew saw 0 joysticks). The `"Steam Controller 2 Proteus
  Dongle"` entry in `AppleGameControllerPersonality.kext` is Valve's dongle,
  not Byowave's.
- **So the controller runs in HID (keyboard/mouse) mode**, `366c:0006`. In the
  Proteus app a stick can only be *mouse* or *WASD*; there is no scroll option.
- **Karabiner-Elements adds the scroll** with `mouse_motion_to_scroll`, switched
  on and off by a variable that X toggles. Every manipulator is limited to the
  Proteus (`device_if` vendor 13932 / product 6), so a real keyboard's X is
  untouched.

## Install

Needs [Karabiner-Elements](https://karabiner-elements.pqrs.org/). Aurora Glass
is optional.

```bash
./install.sh            # helper + Karabiner rule + device settings
./install.sh --aurora   # also adds the rise-and-sink lines to the current Aurora look
```

Then, in the Proteus app (<https://proteusapp.byowave.com/proteus>), with the
controller plugged in by its **charger cable**:

1. Switch to **HID** mode.
2. In **HID Normal**, set the stick to **mouse** and map the button you want as
   the toggle to the **X** key.

`install.sh` backs up `karabiner.json` before editing it and can be run again.

## What is in here

| Path | What it is |
|---|---|
| `karabiner/proteus-scroll-toggle.json` | The rule, as a Karabiner complex-modifications asset. X toggles `proteus_scroll_mode`, which turns on `mouse_motion_to_scroll`, and runs the helper. |
| `karabiner/devices.json` | Profile `devices` entries: **modify** the Proteus (Karabiner leaves pointing devices alone by default) and **ignore** the keyboards listed. |
| `scripts/proteus-scroll-indicator.py` | `on` / `off`. Drives Aurora through its `aurora` CLI: `set proteus_scroll 1/0`, `palette` (cyan/blue, then yours back), `say`. Only clearing the palette override edits `state.json` directly, under the CLI's lock, because the CLI has no command for it. |
| `aurora/proteus-scroll.aurora` | The `bind` lines that make the light rise and sink while `proteus_scroll` is 1. |
| `aurora/apply.sh` | Adds those lines to the current look. Aurora keeps looks in its preferences and overwrites edits made while it runs, so this quits it, edits, and reopens it (with a backup). |

To change the text, its duration or the colors, edit `SAY` and `SCROLL_PALETTE`
at the top of the helper and run `./install.sh` again.

## Keyboards and Karabiner

A keyboard Karabiner grabs no longer gets **System Settings → Keyboard →
Modifier Keys**. `devices.json` therefore tells Karabiner to **ignore** the
built-in keyboard (`{"is_keyboard": true}`) and the external keyboards that have
their own modifier settings, so macOS keeps applying them. To list yours:

```bash
defaults -currentHost read -g | grep modifiermapping     # vendor-product of each remapped keyboard
'/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli' --list-connected-devices
```

```mermaid
flowchart LR
    subgraph inputs["Input devices"]
        PR["Proteus dongle 13932/6"]
        KB["Built-in keyboard"]
        EX["External keyboards<br/>12625/12320 · 13652/64512 · 1118/1957"]
        TB["TouchBarUserDevice 1452/34304"]
    end
    PR -- modify --> KE["Karabiner rule<br/>(X toggle, scroll)"] --> V["Karabiner virtual<br/>keyboard + mouse"] --> OS["macOS / apps"]
    KB -- ignore --> MK["macOS Modifier Keys<br/>(System Settings)"] --> OS
    EX -- ignore --> MK
    TB -- ignore --> OS
```

The device entries, and why each one is there:

| Device | vendor / product | Karabiner | Why |
|---|---|---|---|
| Proteus dongle, HID mode | 13932 / 6 | **modify** | The only device this setup changes. Karabiner skips devices that are also a mouse unless told otherwise. |
| Built-in MacBook keyboard | (none: `{"is_keyboard": true}`) | ignore | Keeps Caps Lock → Control, Control → Command from System Settings. |
| External keyboards with their own remaps | 12625 / 12320, 13652 / 64512, 1118 / 1957 | ignore | Same, for each keyboard's own Option/Command swaps. |
| `TouchBarUserDevice` | 1452 / 34304 | ignore | A virtual keyboard macOS creates for the Touch Bar. It is listed even on Macs without one (an M4 MacBook Pro has none), so ignoring it changes nothing. |

Anything not listed uses Karabiner's defaults: keyboards are modified, mice and
game pads are left alone. (An 8BitDo SN30 Pro entry, `11720 / 24833`, that
predated this setup was removed: nothing used it.)

## Gotchas found along the way

- **"No compatible devices found" in Chrome** with the dongle in HID mode is
  expected. Chrome hides keyboard/mouse devices from WebHID. Connect the
  **controller by its charger cable** (`366c:0002`, "Proteus Controller
  Charger"); that is what the app configures. The cable does not carry game
  input: play is only through the dongle.
- **The dongle follows the controller's mode.** Switch HID ↔ GIP in the app
  with the cable connected, then replug the dongle.

  ```mermaid
  stateDiagram-v2
      direction LR
      state "HID mode (366c 0006)<br/>keyboard + mouse<br/>works on macOS, hidden from Chrome" as HID
      state "GIP mode (366c 0005)<br/>Xbox One protocol<br/>no macOS driver, app can see the dongle" as GIP
      HID --> GIP: set GIP in app via charger cable, replug dongle
      GIP --> HID: set HID in app via charger cable, replug dongle
  ```
- **Aurora `bind` accepts only `ScriptParam` names** (`AuroraScript.swift`):
  `buoyancy`, `fade`, `emit`, `rays`, `exposure`, ... but **not** `emitcenter`
  or `emitheight`, although look files and the docs list them. **One bad line
  silently drops the whole look script.** Check lines headlessly first:

  ```bash
  AURORA_DEBUG=1 AURORA_RENDER=/tmp/f.png AURORA_RENDER_SECONDS=1 \
  AURORA_PRESET="Northern Lights" AURORA_LOOK=aurora/proteus-scroll.aurora \
  /Applications/AuroraGlass.app/Contents/MacOS/AuroraGlass 2>&1 | grep -i "look file"
  ```

- **Do not run the Aurora app binary with other arguments** (for example
  `--version`). It starts a second copy.
- **The Aurora binds belong to one look.** Choosing another look drops them; run
  `aurora/apply.sh` again, after changing the base numbers in
  `proteus-scroll.aurora` to that look's own buoyancy / fade / emit.

## USB IDs

| Device | vendor:product |
|---|---|
| Dongle, HID (keyboard/mouse) mode | `366c:0006` |
| Dongle, GIP (Xbox) mode | `366c:0005` (also in Linux `xpad.c` and SDL) |
| Controller charger cable (configuration) | `366c:0002` |

## Undo

- Karabiner: restore `~/.config/karabiner/karabiner.json.original-before-proteus`
  (the config before any of this) or a `karabiner.json.bak-*` from `install.sh`, or delete the
  "Proteus: ..." rule and the device entries in Karabiner's settings.
- Aurora: `defaults import com.gourneau.AuroraGlass <backup.plist>` with Aurora
  quit, or remove the `bind ... proteus_scroll` lines in Look Editor → Text.
