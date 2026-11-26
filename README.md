# Byowave Proteus on macOS

**New here? Read [HOW-IT-WORKS.md](HOW-IT-WORKS.md) first:** a one-page technical walkthrough.

Use a Byowave Proteus controller on a Mac as a mouse with a **scroll toggle**:
the stick moves the pointer, and one button switches it into a scroll wheel and
back. Aurora Glass flashes which mode you switched to.

| Press X | Stick | Menu bar (Aurora Glass) |
|---|---|---|
| (off) | moves the pointer | a 1-second "MOUSE" visor flash |
| on | scrolls | a 1-second "↕ SCROLL" visor flash |

```mermaid
flowchart LR
    P["Proteus<br/>(HID mode)"] --> D["Dongle<br/>366c:0006"] --> K{"Karabiner:<br/>scroll mode?"}
    K -- off --> PT["pointer moves"]
    K -- on --> SC["scroll wheel"]
    K -- "X toggles" --> H["helper script"] --> AU["aurora say --visor"]
```

## Why it is built this way

- **Game (GIP / Xbox) mode does not work on a Mac out of the box.** The dongle
  reports `366c:0005` and uses the Xbox One protocol, but macOS's
  `XboxGamepad.dext` only matches Microsoft's own controllers, so nothing on the
  Mac reads it (SDL 3.4.14 from Homebrew saw 0 joysticks). The `"Steam
  Controller 2 Proteus Dongle"` entry in `AppleGameControllerPersonality.kext`
  is Valve's dongle, not Byowave's. See [GIP mode on a Mac](#gip-mode-on-a-mac)
  for the ways around that.
- **So the controller runs in HID (keyboard/mouse) mode**, `366c:0006`. In the
  Proteus app a stick can only be *mouse* or *WASD*; there is no scroll option.
- **Karabiner-Elements adds the scroll** with `mouse_motion_to_scroll`, switched
  on and off by a variable that X toggles. Every manipulator is limited to the
  Proteus (`device_if` vendor 13932 / product 6), so a real keyboard's X is
  untouched.

## Install

Needs [Karabiner-Elements](https://karabiner-elements.pqrs.org/). Aurora Glass
is optional (without it the helper does nothing).

```bash
./install.sh            # helper + Karabiner rule + device settings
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
| `scripts/proteus-scroll-indicator.py` | `on` / `off`: `aurora say "↕ SCROLL"` or `"MOUSE"` `--visor --for 1`. Debounced, so fast toggling shows only the final mode (see below). |

To change the text or its duration, edit `SAY` at the top of the helper and run
`./install.sh` again.

### Fast toggling

Karabiner starts a new copy of the helper for every press and does not wait for
it, so pressing X quickly runs several copies at once, and they can finish out
of order: the bar could end on the wrong word. Each copy therefore records when
it started (`~/.config/karabiner/.proteus-latest-press.json`), waits 0.15 s,
and speaks only if no newer press arrived. Seven presses 60 ms apart produce one
message, for the last one.

## Scroll speed

The stick's own curve carries over (a light push scrolls slowly, a full push
fast), because Karabiner converts the raw movement the dongle sends. macOS
*pointer* acceleration does not; scroll events get macOS's *scroll*
acceleration instead (System Settings → Mouse → Scrolling speed). To scale
scrolling for the Proteus only, change `speed_multiplier` (default `1.0`) in the
rule; `momentum_scroll_enabled: true` makes it glide after you let go.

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

## GIP mode on a Mac

Research notes (not used by this setup) on making the dongle work in Xbox mode:

| Route | Who sees the controller | Notes |
|---|---|---|
| **SDL3 ≥ 3.4.12 built with libusb** | apps built on that SDL | SDL reads GIP pads over USB on macOS, and `0x366c /* ByoWave */` is in its Xbox One vendor list (`src/hidapi/libusb/hid.c`). Homebrew's `sdl3` is not built with libusb. Build recipe: [patodois/gip-pad](https://github.com/patodois/gip-pad). |
| **Your own app over IOUSBHost** | that app | Nothing claims the GIP interface, so a Swift app can open it, send the GIP power-on packet, and read input reports: real analog sticks and triggers. |
| **DriverKit driver** | every app and game | [leetrout/macgip](https://github.com/leetrout/macgip) publishes a GIP pad as a HID gamepad (tested with a PowerA pad); add `366c:0005`. Needs a paid Apple developer account; development entitlements run it on your own Mac. |
| **Hardware adapter** | everything | [HID Remapper](https://www.remapper.org/) works with the Proteus in GIP mode; Brook Wingman XE 2 converts to a PS4/Switch pad (untested with the Proteus on a Mac). |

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
- **`aurora say --for` is capped at 600 s** by the CLI.
- **Do not run the Aurora app binary with other arguments** (for example
  `--version`). It starts a second copy.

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
- The helper only calls `aurora say`; it leaves nothing behind in Aurora.
