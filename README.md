# Byowave Proteus on macOS

Use a Byowave Proteus controller (modular, snap-together blocks) as a one-handed mouse and keyboard on a Mac — straight out of the box in **controller (Xbox) mode**, or in **HID mode**. For the architecture, see [HOW-IT-WORKS.md](HOW-IT-WORKS.md). For the story behind the project, see [POST.md](POST.md). Building your own tools for the Proteus? [PROTOCOL.md](PROTOCOL.md) documents its USB devices, gamepad mode, and the configurator's protocol.

I use the [Proteus Builder](https://link.amazon/B0fV9rfmP) (affiliate link).

**[Proteus Mac](#quick-start-proteus-mac)** (formerly Proteus Scroll) is a free, open-source macOS menu bar app (macOS 26 Tahoe or later, Apple silicon and Intel, signed and notarized). No driver or system extension required.

I built Proteus Mac with [Claude Code](https://claude.com/claude-code), Anthropic's AI coding agent.

## Quick start: Proteus Mac

<img src="docs/proteus-scroll-icon.png" width="96" alt="Proteus Mac icon" align="right">

1. **Plug in the dongle.** In **controller (Xbox) mode** (how the Proteus ships), there's nothing to set up: Proteus Mac reads the dongle directly (see [Controller (Xbox) mode](#controller-xbox-mode)). For **HID mode**, connect the controller with its **charger cable**, open the [Proteus web app](https://proteusapp.byowave.com/proteus), switch to **HID**, set the stick to **mouse**, then unplug the cable and plug in the USB dongle.
2. **Install the app.** Download **ProteusMac.zip** from [GitHub Releases](https://github.com/gourneau/proteus-mac/releases/latest), unzip it, and move **Proteus Mac** to Applications.
3. **Complete setup.** Open **Proteus Mac** and follow the Setup window:
   - Grant **Accessibility** (and **Input Monitoring** if using **HID mode**; controller mode doesn't need Input Monitoring). If Proteus Mac isn't already listed in either Privacy list, add it with **+** or click **Show Proteus Mac in Finder** and drag it in.
   - Connect the Proteus: plug in the dongle, then turn the controller on with the small power button (the triangle) on its power cube. Its ring turns blue once it's connected to the dongle.
4. **Start scrolling.** Out of the box, pressing the stick in is the mode button (**L3** in controller mode, **E** in HID mode). Press it to switch between **Pointer** and **Scroll** layers, then push the stick. To pick any other Proteus button, open **Settings → Layers** and click **Detect**.

```mermaid
flowchart LR
    P["Proteus controller"] -->|"radio"| DG["USB dongle — Controller mode<br/>(366c:0005, IOUSBHost)"]
    P -->|"radio"| DH["USB dongle — HID mode<br/>(366c:0006, HID reports)"]
    DG --> PS["Proteus Mac"]
    DH --> PS
    P -.->|"USB cable (366c:0002)<br/>build, LED, battery %"| PS
    GP["Other gamepads<br/>(optional, GameController)"] -.-> PS
    PS -->|"Pointer layer"| PT["Moves pointer"]
    PS -->|"Scroll layer"| SC["Analog scrolling"]
    PS -->|"Volume layer"| VL["System volume"]
    PS -->|"App switcher"| AS["Apps & windows (⌘Tab)"]
    PS -->|"Spaces layer"| SP["Spaces, Mission Control,<br/>App Exposé"]
    PS -.->|"layer change"| IND["Menu bar, pop-up,<br/>or Aurora Glass"]
```

## What Proteus Mac does

![Proteus Mac Overview settings](docs/settings-overview.png)

- **Overview & connection status.** The **Overview** page shows a live stick preview, your active mode and battery status, a hint for your switch button, and a connection card: dongle status (controller mode, HID mode, or not plugged in), whether the controller is responding or quiet, USB cable status, other connected gamepads (with a **Use It** button), and permissions.
- **Controller page.** **Settings → Controller** shows connection mode, battery level (a rough level wirelessly in controller mode, or a percentage over the USB cable), and a **Use other gamepads** toggle. While plugged in over the USB cable, it also reads your physical build block by block (updating live as you snap blocks on or off) and lets you change the blocks' light color with presets or a color picker.

![Controller settings in Proteus Mac](docs/settings-controller.png)

- **Layers.** The mode button (**L3** in controller mode, **E** in HID mode; click **Detect** to pick any button) steps through layers in its cycle or holds the next one. Each layer sets what the stick does: **pointer**, **scroll**, **volume**, **app switcher** (flick left/right for ⌘Tab, up/down for ⌘\` windows), or **Spaces** (left/right for Spaces, up for Mission Control, down for App Exposé). Layers can be left out of the cycle and given their own button (**While held** or **Switch**), with per-layer remaps and sounds.
- **Smooth, analog scrolling.** Scrolling runs in step with your display's refresh, with ideas borrowed (and credited) from [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix). Pick a scroll style: **Smooth wheel** (default), **Trackpad** (gesture phases and bounce at page edges), or **Classic wheel** (notched lines). Smoothing defaults to 60 ms, with optional glide (momentum) and glide length. Pushing further scrolls faster through a configurable dead zone, response curve, and hold-to-accelerate boost (**Settings → Acceleration**). In controller mode, **Settings → Scrolling** also tunes pointer speed and stick dead zone.
- **Pointer lock (HID mode, on by default).** In stick layers (scroll, volume, app switcher, Spaces), the pointer stays put while you push the stick. When the Proteus's mouse is its own HID device, the app opens it exclusively (seizes it) so macOS gets no movement from it; otherwise it warps the pointer back on every movement with a 70 ms local-events suppression interval (Mac Mouse Fix's technique). Every movement is matched to the device that made it (via the HID sender ID, which Mac Mouse Fix and Karabiner-Elements also read), so the Proteus can't nudge the pointer by even a pixel while other mice and trackpads move it right away, even mid-scroll. If macOS can't identify the device, timing decides instead (40 ms by default, adjustable). While locked, remapped clicks land right where the pointer is held. A small Liquid Glass **scroll badge** next to the pointer is on by default: it pops in, hides as soon as another mouse moves the pointer, waits for Proteus input (on by default), and returns once the pointer is still for 1 s (all adjustable). Optionally, hide the pointer while scrolling. *(In controller mode, macOS never sees the stick directly, so pointer lock isn't needed.)*
- **Button remaps & unmapped keys.** Remap any Proteus button to a mouse button (1–32; held clicks drag and quick presses double-click; buttons 6–32 and F13–F20 make clean shortcut triggers), a key or shortcut (click **Record** to capture shortcuts like ⌃⌘D), a system **Action** (Mission Control, App Exposé, Show Desktop, next/previous Space, last app, next window — using macOS's default shortcuts), or **Go to layer** (switch or hold), globally or per layer. **Block unmapped keys** is on by default so unused HID-mode keys can't type stray letters or trigger system beeps. Your regular keyboard and mouse keep working normally.
- **Layer indicators.** By default, only the menu bar icon updates to show the active stick action (and the menu lets you switch layers directly). Optionally flash layer changes with [Aurora Glass](https://auroraglass.app) or a Liquid Glass pop-up. Sounds are off by default, with one per layer.
- **Stats (on by default).** Converts distance scrolled to real size using your display's physical size, shown in fun units (from bananas to marathons, like "about one Eiffel Tower"), metric, or US units (Automatic follows your Mac's region). Also tracks time spent scrolling with comparisons (from sneezes to movies), plus layer switches, button presses, app switches, and Space changes — for today and all time, with a reset button. Stored only on your Mac and never sent anywhere.

![Stats in Proteus Mac](docs/settings-stats.png)

- **General settings & updates.** **Settings → General** includes open at login, setup status, stick range, **Export/Import** settings (shareable JSON; stick range is left out), **Reset to Factory Settings**, **About**, and built-in **Updates** (checks GitHub Releases daily or on demand, downloads with a progress bar, verifies the new app is signed by the same developer and app ID, then installs and relaunches).
- **Windows & multiple displays.** The app shows up in ⌘Tab and the Dock while a window is open. It works across multiple displays: scrolling goes to the window under the pointer, pop-ups appear on the active display, and windows move back onto a screen if a display is unplugged.

![Proteus Mac Layers settings](docs/settings-layers.png)

![Proteus Mac Button remaps settings](docs/settings-buttons.png)

### Controller (Xbox) mode

With the dongle in controller (Xbox) mode (`366c:0005`), Proteus Mac talks to it directly over USB with Apple's `IOUSBHost` framework: no driver, no system extension, no Input Monitoring permission, and nothing to change in Byowave's configurator. It sends only the standard Xbox start-up packets (power on, LED, authentication done, acknowledgements). The stick moves the pointer in pointer layers (speed and dead zone under **Settings → Scrolling**) and scrolls, changes volume, or switches apps and Spaces in the other layers. The left stick click (**L3**) switches layers, and the buttons start out as **A** = left click, **B** = right click, **D-pad** = arrow keys, and **Menu** = Return, all editable in **Settings → Buttons**. While Proteus Mac runs it has the dongle to itself; when it quits, the dongle goes back the way it was. HID mode keeps working as before, and both can be plugged in at once. See [HOW-IT-WORKS.md](HOW-IT-WORKS.md#controller-xbox-mode).

### Other gamepads

The Proteus is what Proteus Mac is built for, and nothing about it changes. As an optional extra, other gamepads that macOS supports itself (Xbox, PlayStation DualShock 4 and DualSense, Switch Pro, and others, over USB or Bluetooth) can work the same way as the Proteus in controller mode: same layers and remaps, the left stick click switches layers, A clicks and B right-clicks (on a PlayStation controller, Cross is A and Circle is B). The first time one connects, Proteus Mac asks whether to use it. The Overview lists what's connected, and **Settings → Controller → Use other gamepads** turns it on or off. Games still get the controller's input too, so turn it off if it gets in the way while you play.

### Build from source

The Swift source lives in [`app/Sources`](app/Sources/).

```bash
app/build.sh            # ad-hoc local build
app/build.sh --release  # Developer ID sign and notarize
```

## Files

| Path | What it is |
|---|---|
| `app/` | Proteus Mac menu bar app (Swift). Sources live in `app/Sources/`; build with `app/build.sh` (or `app/build.sh --release` to sign and notarize). |
| `POST.md` | The story behind turning a Byowave Proteus into a one-handed mouse and building Proteus Mac. |
| `HOW-IT-WORKS.md` | Technical walkthrough of controller (Xbox) mode, HID mode, the USB cable channel, other gamepads, scrolling, and pointer lock. |
| `PROTOCOL.md` | Unofficial USB and protocol notes for the Proteus (GIP gamepad mode and the `0xFF` vendor channel). |
| `legacy/karabiner/` | Historical Karabiner-Elements rule from before Proteus Mac existed (unmaintained). |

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

---

<sub>Where it started: before Proteus Mac, this was a [Karabiner-Elements rule](legacy/karabiner/), kept for anyone who'd rather not run a custom app. It isn't maintained. If you use it, don't run both: Karabiner takes over the Proteus, so Proteus Mac can't see it.</sub>
