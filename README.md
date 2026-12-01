# Byowave Proteus on macOS

Use a Byowave Proteus controller as a mouse with a **scroll toggle**: the stick
moves the pointer, and Backspace (the mode button) switches it to a scroll wheel
and back. [Aurora Glass](https://auroraglass.app)
flashes the new mode for a second. How it works: [HOW-IT-WORKS.md](HOW-IT-WORKS.md). The story: [POST.md](POST.md).

I use the [Proteus Builder](https://link.amazon/B0fV9rfmP) (affiliate link).

```mermaid
flowchart LR
    P["Proteus<br/>(HID mode)"] --> D["Dongle<br/>366c:0006"] --> K{"Karabiner:<br/>scroll mode?"}
    K -- off --> PT["pointer moves"]
    K -- on --> SC["scroll wheel"]
    K -- "Backspace toggles" --> AU["aurora say --visor"]
```

## Install

Needs [Karabiner-Elements](https://karabiner-elements.pqrs.org/); [Aurora Glass](https://auroraglass.app)
is optional.

```bash
./install.sh   # merges the rule and device settings into karabiner.json (backed up first)
```

In the Proteus app (<https://proteusapp.byowave.com/proteus>), with the
controller connected by its **charger cable**: switch to **HID** mode, set the
stick to **mouse**, and map the buttons
below.

| Proteus sends | Becomes |
|---|---|
| Backspace | toggle pointer / scroll |
| X | left click (hold to drag) |
| Y | right click |
| Space | mouse button 5 (starts my speech-to-text app) |
| Down arrow | Enter |

## No Karabiner? Use the Proteus Scroll app

On a Mac where you can't install Karabiner (a work Mac that blocks system
extensions, say), the small menu bar app in [`app/`](app/) does just the scroll
toggle: Backspace on the Proteus flips the stick between pointer and scroll
wheel. It needs no driver or extension, only two standard permissions.

1. Download **ProteusScroll.zip** from
   [Releases](https://github.com/gourneau/proteus-mac/releases/latest), unzip
   it and move **Proteus Scroll** to Applications. It's signed and notarized.
2. Open it and allow **Input Monitoring** (to tell the Proteus apart from your
   keyboard and trackpad) and **Accessibility** (to turn its movement into
   scrolling) in System Settings → Privacy & Security.
3. Put the Proteus in HID mode with the stick as mouse and the mode button on
   Backspace.

The menu bar icon shows the mode (a mouse, or up and down arrows). If
[Aurora Glass](https://auroraglass.app) is installed, it also flashes the mode.
The menu has scroll speed, reverse direction and open at login. Map clicks
(X, Y and so on) in the Proteus app itself; this app only does the toggle.

Use the app *or* the Karabiner rule, not both: Karabiner takes over the Proteus,
so the app won't see it. Build it yourself with `app/build.sh`
(`--release` signs and notarizes).

## Files

| File | What it is |
|---|---|
| `karabiner/proteus-scroll-toggle.json` | Two rules. Backspace flips `proteus_scroll_mode`; while it is on, `mouse_motion_to_scroll` turns movement into scrolling. Each press also runs `aurora say ... --visor --for 1` right away. The second rule turns X, Y, Space and Down into clicks and Enter. Only the Proteus (vendor 13932, product 6) is affected. |
| `karabiner/devices.json` | Karabiner modifies the Proteus and **ignores** the built-in keyboard, three external keyboards and the Touch Bar's virtual keyboard, so macOS keeps applying their Modifier Keys settings (Karabiner overrides those for any keyboard it grabs). Edit the IDs for your keyboards: `defaults -currentHost read -g \| grep modifiermapping`. |
| `install.sh` | Merges both into the selected Karabiner profile. |

**Tuning:** `"speed_multiplier": 2.0` (or `0.5`) in the scroll manipulator's
`options` scales scrolling for the Proteus only; `momentum_scroll_enabled: true`
makes it glide. The stick's own curve carries over, but macOS *pointer*
acceleration does not; scrolling gets macOS's scroll acceleration instead.

## Notes

- **Configure through the charger cable** (`366c:0002`). With the dongle in HID
  mode, Chrome shows "No compatible devices found": it hides keyboard/mouse
  devices from WebHID. The cable doesn't carry game input; play is through the
  dongle, which follows the controller's mode (replug it after switching).
- **GIP (Xbox) mode, `366c:0005`, has no macOS driver.** Apple's
  `XboxGamepad.dext` only matches Microsoft controllers. Ways around it:
  - SDL3 ≥ 3.4.12 built with libusb lists `0x366c /* ByoWave */` and reads it
    directly (Homebrew's `sdl3` is not built that way; see
    [patodois/gip-pad](https://github.com/patodois/gip-pad)).
  - Your own app can read it with IOUSBHost.
  - A DriverKit driver, [leetrout/macgip](https://github.com/leetrout/macgip),
    needs a developer account and `366c:0005` added.
  - [HID Remapper](https://www.remapper.org/) hardware works with it.

## Undo

Restore `~/.config/karabiner/karabiner.json.original-before-proteus` (the config
before any of this) or a `karabiner.json.bak-*`, or delete the "Proteus: ..."
rule and the device entries in Karabiner's settings.
