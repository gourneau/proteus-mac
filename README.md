# Byowave Proteus on macOS

Tools for using a Byowave Proteus controller (modular, snap-together blocks) as a one-handed mouse and keyboard on a Mac, with its dongle in HID mode or (Proteus Mac only) controller/Xbox mode. For the architecture behind both approaches, see [HOW-IT-WORKS.md](HOW-IT-WORKS.md). For the story behind the project, see [POST.md](POST.md). Building your own tools for the Proteus? [PROTOCOL.md](PROTOCOL.md) documents its USB devices, gamepad mode and the configurator's protocol.

I use the [Proteus Builder](https://link.amazon/B0fV9rfmP) (affiliate link).

The main thing here is **[Proteus Mac](#quick-start-proteus-mac)** (formerly Proteus Scroll), a free, open-source macOS menu bar app (macOS 26 Tahoe or later, Apple silicon and Intel, signed and notarized). No driver or system extension required.

I built Proteus Mac with [Claude Code](https://claude.com/claude-code), Anthropic's AI coding agent.

This project started as a [Karabiner-Elements rule](#where-it-started-karabiner-elements), which is still here if you already use Karabiner and would rather not run custom software. Use one or the other, not both: Karabiner takes over the Proteus, so the app can't see it.

## Quick start: Proteus Mac

<img src="docs/proteus-scroll-icon.png" width="96" alt="Proteus Mac icon" align="right">

1. **Plug in the dongle.** In **controller (Xbox) mode** there's nothing to set up: Proteus Mac reads the dongle directly (see [Controller (Xbox) mode](#controller-xbox-mode)). For **HID mode**, connect the controller with its **charger cable**, open the [Proteus web app](https://proteusapp.byowave.com/proteus), switch to **HID**, set the stick to **mouse**, then unplug the cable and plug in the USB dongle.
2. **Install the app.** Download **ProteusMac.zip** from [GitHub Releases](https://github.com/gourneau/proteus-mac/releases/latest), unzip it, and move **Proteus Mac** to Applications.
3. **Complete setup.** Open **Proteus Mac** and follow the Setup window:
   - Grant **Input Monitoring** and **Accessibility**. If Proteus Mac isn't already listed in either Privacy list, add it with **+** or click **Show in Finder** and drag it in.
   - Connect the Proteus: plug in the dongle, then turn the controller on with the small power button (the triangle) on its power cube. Its lights turn blue once it's connected to the dongle.
4. **Start scrolling.** Out of the box, pressing the stick in sends **E**, which is the default mode button (in controller mode, the stick click itself, **L3**). Press it to switch between **Pointer** and **Scroll** layers, then push the stick. To pick any other Proteus button, open **Settings** and click **Detect**.

```mermaid
flowchart LR
    P["Proteus controller<br/>(HID mode)"] -->|"radio"| D["USB dongle<br/>(366c:0006)"]
    D -->|"HID reports"| PS["Proteus Mac"]
    PS -->|"Pointer layer"| PT["Moves pointer"]
    PS -->|"Scroll layer"| SC["Analog scrolling"]
    PS -->|"Volume layer"| VL["System volume"]
    PS -->|"App switcher"| AS["Apps & windows (⌘Tab)"]
    PS -->|"Spaces layer"| SP["Spaces, Mission Control,<br/>App Exposé"]
    PS -.->|"layer change"| IND["Menu bar, pop-up,<br/>or Aurora Glass"]
```

## What Proteus Mac does

![Proteus Mac Overview settings](docs/settings-overview.png)

- **Overview & connection status.** The **Overview** page shows a live stick preview, a hint for your switch button ("Press the stick in to switch layers (E)"), and a connection card: dongle status (HID mode, Xbox mode, or not plugged in, from a USB scan), whether the controller is responding or quiet, charger cable status, and permissions.
- **Layers.** The mode button (default **E**, sent when you press the stick in; click **Detect** to pick any Proteus button) steps through layers in its cycle or holds the next one. Each layer sets what the stick does: **pointer**, **scroll**, **volume**, **app switcher** (flick left/right for ⌘Tab, up/down for ⌘\` windows), or **Spaces** (left/right for Spaces, up for Mission Control, down for App Exposé). Layers can be left out of the cycle and given their own button (**While held** or **Switch**), with per-layer remaps and sounds.
- **Smooth, analog scrolling.** Scrolling runs in step with your display's refresh, with ideas borrowed (and credited) from [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix). Pick a scroll style: **Smooth wheel** (default), **Trackpad** (gesture phases and bounce at page edges), or **Classic wheel** (notched lines). Smoothing defaults to 60 ms, with optional glide (momentum) and glide length. Pushing further scrolls faster through a configurable dead zone, response curve, and hold-to-accelerate boost.
- **Pointer lock (on by default).** In stick layers (scroll, volume, app switcher, Spaces), the pointer stays put while you push the stick. When the Proteus's mouse is its own HID device, the app opens it exclusively (seizes it) so macOS gets no movement from it. Otherwise it warps the pointer back on every movement with a 70 ms local-events suppression interval (Mac Mouse Fix's technique). Every movement is matched to the device that made it (the HID sender ID behind each event, which Mac Mouse Fix and Karabiner-Elements also read), so the Proteus can't nudge the pointer by even a pixel, while other mice and trackpads move it right away, even mid-scroll. If macOS can't say which device it was, timing decides instead (40 ms by default, adjustable). While the pointer is held, remapped clicks land exactly where it's held. A small Liquid Glass **scroll badge** next to the pointer is on by default: it pops in, hides as soon as another mouse moves the pointer, and returns after the pointer is still for 1 s (adjustable). Optionally, hide the pointer while scrolling.
- **Button remaps & unmapped keys.** Remap any Proteus button to a mouse button (1–32; held clicks drag and quick presses double-click), a key or shortcut (click **Record** to capture shortcuts like ⌃⌘D), a system **Action** (Mission Control, App Exposé, Show Desktop, next/previous Space, last app, next window — using macOS's default shortcuts), or **Go to layer** (switch or hold), globally or per layer. **Block unmapped keys** is on by default so unused Proteus keys can't type stray letters or trigger system beeps. Your regular keyboard and mouse keep working normally.
- **Layer indicators.** By default, only the menu bar icon updates to show the active stick action (and the menu lets you switch layers directly). Optionally flash layer changes with [Aurora Glass](https://auroraglass.app) or a Liquid Glass pop-up. Sounds are off by default, with one per layer.
- **Stats (on by default).** Converts distance scrolled to real size using your display's physical size, shown in fun units (from bananas to marathons, like "about one Eiffel Tower"), metric, or US units (Automatic follows your Mac's region). Also tracks time spent scrolling with comparisons (from sneezes to movies), plus layer switches, button presses, app switches, and Space changes — for today and all time, with a reset button. Stored only on your Mac and never sent anywhere.
![Stats in Proteus Mac](docs/settings-stats.png)
- **General settings & updates.** Settings → General includes open at login, setup status, stick range, **Export/Import** settings (shareable JSON; stick range is left out), **Reset to Factory Settings**, **About**, and built-in **Updates** (checks GitHub Releases daily or on demand, downloads with a progress bar, verifies the new app is signed by the same developer and app ID, then installs and relaunches).
- **Windows & multiple displays.** The app shows up in ⌘Tab and the Dock while a window is open. It works across multiple displays: scrolling goes to the window under the pointer, pop-ups appear on the active display, and windows move back onto a screen if a display is unplugged.

![Proteus Mac Layers settings](docs/settings-layers.png)

![Proteus Mac Button remaps settings](docs/settings-buttons.png)

### Controller (Xbox) mode

With the dongle in controller (Xbox) mode (`366c:0005`), Proteus Mac talks to it directly over USB with Apple's `IOUSBHost` framework: no driver, no system extension, and nothing to change in Byowave's configurator. It sends only the standard Xbox start-up packets (power on, LED, authentication done, acknowledgements). The stick moves the pointer in pointer layers (speed and dead zone under Settings → Scrolling) and scrolls, changes volume or switches apps and Spaces in the other layers. The left stick click (L3) switches layers, and the buttons start out as A = left click, B = right click, D-pad = arrow keys and Menu = Return, all editable in Settings → Buttons. While Proteus Mac runs it has the dongle to itself; when it quits, the dongle goes back the way it was. HID mode keeps working as before, and both can be plugged in at once. See [HOW-IT-WORKS.md](HOW-IT-WORKS.md#controller-xbox-mode).

### Build from source

The Swift source lives in [`app/Sources`](app/).

```bash
app/build.sh            # ad-hoc local build
app/build.sh --release  # Developer ID sign and notarize
```

## Where it started: Karabiner-Elements

Before Proteus Mac existed, this was a [Karabiner-Elements](https://karabiner-elements.pqrs.org/) rule. It does less (a pointer/scroll toggle and four button remaps, no layers or analog scrolling), but if you already use Karabiner and would rather not run custom software, it works well. ([Aurora Glass](https://auroraglass.app) is optional.) Use it *or* Proteus Mac, not both: Karabiner grabs the Proteus exclusively, so the app can't see it.

### Install

```bash
./install.sh   # backs up karabiner.json, then merges the rules and device settings
```

In the [Proteus web app](https://proteusapp.byowave.com/proteus) (connected by the **charger cable**), switch to **HID** mode, set the stick to **mouse**, and map these buttons:

| Proteus sends | Becomes |
|---|---|
| Backspace | Toggle pointer / scroll |
| X | Left click (hold to drag) |
| Y | Right click |
| Space | Mouse button 5 (starts my speech-to-text app) |
| Down arrow | Enter |

### Tuning

In `karabiner/proteus-scroll-toggle.json`, the `mouse_motion_to_scroll` manipulator's `options` block accepts:

- `"speed_multiplier": 2.0` (or `0.5`) — scales scroll speed for the Proteus only.
- `"momentum_scroll_enabled": true` — adds scroll glide (disabled by default).

The stick's own response curve carries over, while macOS pointer acceleration doesn't; scrolling uses macOS scroll acceleration instead.

### Undo

Restore `~/.config/karabiner/karabiner.json.original-before-proteus` (your config before installing) or a `karabiner.json.bak-*` backup, or remove the `Proteus: ...` rules and device entries in Karabiner-Elements settings.

## Files

| File | What it is |
|---|---|
| `app/` | Proteus Mac menu bar app (Swift). Sources live in `app/Sources/`; build with `app/build.sh` (or `app/build.sh --release` to sign and notarize). |
| `karabiner/proteus-scroll-toggle.json` | Two Karabiner rules scoped to the Proteus (vendor `13932`, product `6`). Backspace flips `proteus_scroll_mode`, enabling `mouse_motion_to_scroll` and running `aurora say ... --visor --for 1`. The second rule maps X, Y, Space, and Down arrow to clicks and Enter. |
| `karabiner/devices.json` | Tells Karabiner to modify the Proteus and **ignore** the built-in keyboard, three external keyboards, and the Touch Bar's virtual keyboard so macOS keeps applying their Modifier Keys settings (Karabiner overrides those for any keyboard it grabs). Find your keyboard IDs with `defaults -currentHost read -g \| grep modifiermapping`. |
| `install.sh` | Backs up `karabiner.json` and merges the Karabiner rules and device settings into the selected profile. |

## Notes

- **Configure through the charger cable (`366c:0002`).** When the dongle is in HID mode (`366c:0006`), Chrome shows "No compatible devices found" because WebHID hides keyboard and mouse devices. The charger cable doesn't carry game input; normal use goes through the dongle, which follows the controller's mode (replug the dongle after switching modes).
- **GIP (Xbox) mode (`366c:0005`) has no macOS driver.** Apple's `XboxGamepad.dext` only matches Microsoft controllers. Proteus Mac reads it directly (above). Other ways to use GIP mode outside Proteus Mac:
  - Build SDL3 3.4.12 or later with `libusb` — it lists `0x366c /* ByoWave */` and reads the controller directly (Homebrew's `sdl3` isn't built this way; see [patodois/gip-pad](https://github.com/patodois/gip-pad)).
  - Read it directly in your own app with `IOUSBHost`.
  - Use a DriverKit driver such as [leetrout/macgip](https://github.com/leetrout/macgip) (requires an Apple Developer account and adding `366c:0005`).
  - Put [HID Remapper](https://www.remapper.org/) hardware in front of it.
- **Research ideas for later:** controlling other Macs from one Proteus ([issue #2](https://github.com/gourneau/proteus-mac/issues/2)).

## Credits

Thanks to [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix) by Noah Nuebling: the pointer freeze (warping with a short event-suppression pause) and the smooth-scrolling ideas (display-synced events, trackpad gesture phases, momentum) come from studying it. Proteus Mac's code is written from scratch; no Mac Mouse Fix code is included.

Controller (Xbox) mode follows the GIP protocol as implemented in Linux's [`xpad.c`](https://github.com/torvalds/linux/blob/master/drivers/input/joystick/xpad.c) and [SDL](https://github.com/libsdl-org/SDL)'s `SDL_hidapi_xboxone.c`, with [patodois/gip-pad](https://github.com/patodois/gip-pad) and [medusalix/xone](https://github.com/medusalix/xone) as further references. Proteus Mac's implementation is its own; none of their code is included.

## License

[Apache License 2.0](LICENSE). You can use, modify, and share this code in free or paid projects. The one requirement is to keep the credit: if you distribute the app or something built from this code, include the [NOTICE](NOTICE) file, which credits Joshua Gourneau and links back to this repository.
