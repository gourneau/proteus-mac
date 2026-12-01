# Byowave Proteus on macOS

Tools for using a Byowave Proteus controller (modular, snap-together blocks) as a one-handed mouse and keyboard on a Mac in HID mode. For the architecture behind both approaches, see [HOW-IT-WORKS.md](HOW-IT-WORKS.md). For the story behind the project, see [POST.md](POST.md).

I use the [Proteus Builder](https://link.amazon/B0fV9rfmP) (affiliate link).

The main thing here is **[Proteus Mac](#quick-start-proteus-mac)**, a free, open-source macOS menu bar app (macOS 26 Tahoe or later, Apple silicon and Intel, signed and notarized). No driver or system extension required.

This project started as a [Karabiner-Elements rule](#where-it-started-karabiner-elements), which is still here if you already use Karabiner and would rather not run custom software. Use one or the other, not both: Karabiner takes over the Proteus, so the app can't see it.

## Quick start: Proteus Mac

<img src="docs/proteus-scroll-icon.png" width="96" alt="Proteus Mac icon" align="right">

1. **Put the Proteus in HID mode.** Connect the controller to your Mac with its **charger cable**, open the [Proteus web app](https://proteusapp.byowave.com/proteus), switch to **HID** mode, and set the stick to **mouse**. Then unplug the cable and plug in the USB dongle.
2. **Install the app.** Download **ProteusMac.zip** from [GitHub Releases](https://github.com/gourneau/proteus-mac/releases/latest), unzip it, and move **Proteus Mac** to Applications.
3. **Complete setup.** Open **Proteus Mac** and follow the Setup window:
   - Grant **Input Monitoring** and **Accessibility**. If Proteus Mac is not already listed in either Privacy list, add it with **+** or click **Show in Finder** and drag it in.
   - Connect the Proteus: plug in the dongle, then turn the controller on until it responds.
4. **Start scrolling.** Out of the box, pressing the stick in sends **E**, which is the default mode button. Press it to switch between **Pointer** and **Scroll** layers, then push the stick. To pick any other Proteus button, open **Settings** and click **Detect**.

```mermaid
flowchart LR
    P["Proteus controller<br/>(HID mode)"] -->|"radio"| D["USB dongle<br/>(366c:0006)"]
    D -->|"HID reports"| PS["Proteus Mac"]
    PS -->|"Pointer layer"| PT["Moves pointer"]
    PS -->|"Scroll layer"| SC["Analog scrolling"]
    PS -->|"Volume layer"| VL["System volume"]
    PS -.->|"layer change"| IND["Menu bar, pop-up,<br/>or Aurora Glass"]
```

## What Proteus Mac does

![Proteus Mac Overview settings](docs/settings-overview.png)

- **Layers.** The mode button steps through layers (or holds the next layer while pressed). Each layer defines what the stick does: move the pointer, scroll, change system volume, switch apps and windows, or move between Spaces. Default layers are **Pointer** and **Scroll**, and you can add your own with per-layer button remaps and sounds. Any layer can also have its **own button** that jumps straight to it (hold it for just a moment, or press to switch), and layers can be left out of the mode button's cycle, for example an app switcher you only want while holding a button.
- **Any Proteus button as the mode button.** Defaults to **E** (pressing the stick in out of the box). Click **Detect** and press any Proteus button to change it. The **Overview** page shows which button currently switches layers.
- **Analog scrolling.** Pushing further scrolls faster, with a configurable dead zone and response curve. Holding the stick at full tilt ramps up speed further (hold boost).
- **Smooth, trackpad-style scrolling.** Scrolling runs in step with your display's refresh, is sent as a trackpad gesture (so apps scroll natively and bounce at the edges), and speed changes are smoothed. Pick the scroll style: Smooth wheel (default), Trackpad (with the bounce at page edges), or Classic wheel (notched steps). Optional glide keeps a page moving briefly after you let go.
- **App switcher and Spaces layers.** In an app switcher layer, flick the stick right or left to step through apps (⌘Tab) and let go to pick one; flick down or up for the next or previous window of the current app (⌘\`). In a Spaces layer, flick right or left to change Space, up for Mission Control, and down for App Exposé. Hold the stick to keep stepping.
- **Pointer lock (on by default).** In scroll, volume, app switcher and Spaces layers the pointer stays put while you push the stick; a trackpad still moves it. When the Proteus's mouse is its own HID device, the app opens it exclusively while you're in those layers, so macOS gets no movement from it at all. Otherwise it puts the pointer back on every movement with a short event-suppression pause, the technique [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix) uses. Optional: a small scroll badge next to the pointer, or hide the pointer entirely while scrolling (both off by default).
- **Block unmapped keys (on by default).** Proteus keys that are not remapped are swallowed so they cannot type stray letters or trigger system beeps.
- **Button remaps.** Remap any Proteus button to a mouse click (buttons 1–32), a key or shortcut (click **Record** and press it, for example ⌃⌘D), a system **action** (Mission Control, App Exposé, Show Desktop, next or previous Space, last app, next window), or **go to layer** (switch or hold), either on every layer or on a single layer. Held clicks drag, and quick presses double-click. Only the Proteus's presses change; your regular keyboard and mouse keep working normally.
- **Layer indicators.** The menu bar icon shows the current stick action (and the menu lets you switch layers directly). Optionally flash layer changes with [Aurora Glass](https://auroraglass.app) or a Liquid Glass pop-up. Sounds are off by default, with a configurable sound per layer.
- **Updates.** Settings → General shows the version, checks GitHub Releases (once a day, or on demand), downloads a new version with a progress bar, and installs and relaunches it after checking it's signed by the same developer. The menu shows when an update is available.
- **Fun stats.** See how far you've scrolled (in Eiffel Towers, football fields and marathons), how long you've spent scrolling, and how often you switch layers and apps. On by default, stored only on your Mac, never sent anywhere, and easy to turn off.
![Stats in Proteus Mac](docs/settings-stats.png)
- **Share your setup.** Settings → General can export your settings, layers and remaps to a file and import one someone shared, or reset everything to factory settings.
- **Multi-display support.** Scrolling goes to the window under the pointer, the pop-up appears on the active display, and app windows move back onto a screen if a display is unplugged.

![Proteus Mac Layers settings](docs/settings-layers.png)

![Proteus Mac Button remaps settings](docs/settings-buttons.png)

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

The stick's own response curve carries over, while macOS pointer acceleration does not; scrolling uses macOS scroll acceleration instead.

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

- **Configure through the charger cable (`366c:0002`).** When the dongle is in HID mode (`366c:0006`), Chrome shows "No compatible devices found" because WebHID hides keyboard and mouse devices. The charger cable does not carry game input; normal use goes through the dongle, which follows the controller's mode (replug the dongle after switching modes).
- **GIP (Xbox) mode (`366c:0005`) has no macOS driver.** Apple's `XboxGamepad.dext` only matches Microsoft controllers. Workarounds if you need GIP mode:
  - Build SDL3 3.4.12 or later with `libusb` — it lists `0x366c /* ByoWave */` and reads the controller directly (Homebrew's `sdl3` is not built this way; see [patodois/gip-pad](https://github.com/patodois/gip-pad)).
  - Read it directly in your own app with `IOUSBHost`.
  - Use a DriverKit driver such as [leetrout/macgip](https://github.com/leetrout/macgip) (requires an Apple Developer account and adding `366c:0005`).
  - Put [HID Remapper](https://www.remapper.org/) hardware in front of it.

## Credits

Thanks to [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix) by Noah Nuebling: the pointer freeze (warping with a short event-suppression pause) and the smooth-scrolling ideas (display-synced events, trackpad gesture phases, momentum) come from studying it. Proteus Mac's code is written from scratch; no Mac Mouse Fix code is included.

## License

[Apache License 2.0](LICENSE). You can use, modify, and share this code in free or paid projects. The one requirement is to keep the credit: if you distribute the app or something built from this code, include the [NOTICE](NOTICE) file, which credits Joshua Gourneau and links back to this repository.
