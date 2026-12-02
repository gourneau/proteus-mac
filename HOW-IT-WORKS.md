# How it works

Both options in this repository can use the Proteus controller's **HID mode**, and Proteus Mac also reads the dongle directly in **controller (Xbox) mode** (see [Controller (Xbox) mode](#controller-xbox-mode) below). In HID mode, the USB dongle (`366c:0006`, vendor `0x366c` / `13932`, product `0x0006` / `6`) presents itself to macOS as a standard USB keyboard and mouse: the stick sends mouse motion and the buttons send the keystrokes saved on the controller.

Mappings live on the controller itself and are edited in the [Proteus web app](https://proteusapp.byowave.com/proteus) over the **charger cable** (`366c:0002`), because Chrome's WebHID hides keyboard and mouse devices when the dongle is in HID mode.

Use either **Proteus Mac** or **Karabiner-Elements**, not both. Karabiner takes exclusive control of the Proteus dongle, so Proteus Mac can't read it while Karabiner is managing the device.

## Option 1: Proteus Mac (menu bar app)

Proteus Mac needs no driver or system extension. It combines two standard macOS permissions — **Input Monitoring** and **Accessibility** — to tell the Proteus apart from your regular keyboard and mouse, rewrite its events, and drive smooth analog scrolling, volume control, app switching, and Spaces. It lives in the menu bar and shows up in ⌘Tab and the Dock while a window is open.

```mermaid
flowchart LR
    C["Proteus controller"] -->|"radio"| D["USB dongle<br/>HID mode (366c:0006)"]
    D -->|"HID reports"| HID["IOHIDManager<br/>(Input Monitoring)"]
    D -->|"macOS input events"| TAP["CGEventTap<br/>(Accessibility)"]
    HID -->|"identifies Proteus keys<br/>and stick tilt"| TAP
    TAP -->|"drops Proteus events;<br/>posts clicks, keys, actions"| APP["Your apps"]
    HID -->|"stick tilt<br/>(scroll layer)"| SCR["Display-synced<br/>smooth scroll"]
    SCR -->|"wheel or trackpad<br/>scroll events"| APP
    HID -->|"stick tilt<br/>(volume layer)"| CA["Core Audio<br/>(system volume)"]
    HID -->|"stick flicks<br/>(apps / Spaces)"| SYS["macOS shortcuts"]
    SYS --> APP
    TAP -.->|"layer change"| IND["Menu bar, Liquid Glass,<br/>or Aurora Glass"]
    CH["Charger cable<br/>(366c:0002)"] -.->|"configure only"| W["Proteus web app"]
    W -.->|"mapping saved on controller"| C
```

1. **Input Monitoring identifies Proteus events (`IOHIDManager`) and checks hardware status.** macOS merges input from all keyboards and mice into a shared event stream. With Input Monitoring permission, `IOHIDManager` reads the Proteus dongle's own HID reports directly (vendor `0x366c`, product `0x0006`). That tells Proteus Mac exactly which key presses and motion came from the Proteus, leaving your regular keyboard, mouse, and trackpad untouched. The Overview page also runs a USB scan to report dongle status (HID mode, Xbox mode, or not plugged in), whether the controller is responding or quiet, charger cable status, and permissions.
2. **Accessibility rewrites those events (`CGEventTap`).** With Accessibility permission, a `CGEventTap` intercepts the Proteus's events on the system stream, drops the originals, and posts replacement mouse clicks (buttons 1–32, with held clicks dragging and quick presses double-clicking), keys or recorded shortcuts (such as ⌃⌘D), system actions (Mission Control, App Exposé, Show Desktop, next/previous Space, last app, next window — sent using macOS's default shortcuts), or layer switches. When **Block unmapped keys** is on (the default), any unmapped Proteus key is dropped so it can't type stray letters or cause apps to beep.
3. **Layers control what the stick does.** Pressing the mode button (**E** by default, which pressing the stick in sends out of the box, or any button chosen via **Detect**) steps through layers in its cycle or holds the next layer while pressed. Layers can also stay out of the cycle and get their own button (While held or Switch). Each layer sets the stick to pointer, scroll, volume (via Core Audio), app switcher (flick left/right for ⌘Tab, up/down for ⌘\` windows), or Spaces (left/right for Spaces, up for Mission Control, down for App Exposé), with its own button remaps and optional sound.
4. **Smooth scroll pipeline.** In a scroll layer, scrolling runs in step with the display's refresh and delivers events to the window under the pointer across multiple displays. Stick tilt runs through a dead zone, response curve, and hold-to-accelerate boost, then smoothing (60 ms default) and optional glide (momentum) with configurable length. Output uses **Smooth wheel** (default), **Trackpad** (gesture phases with edge bounce), or **Classic wheel** (notched lines). The pipeline uses ideas studied from [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix), written from scratch.
5. **Pointer lock and scroll badge.** macOS moves the pointer before any app sees mouse motion, so dropping events can't stop it. In stick layers (scroll, volume, app switcher, Spaces), Proteus Mac first tries to open the Proteus's mouse device exclusively (`kIOHIDOptionsTypeSeizeDevice`): macOS lets a normal app seize a mouse (only keyboards need root), so the system gets no movement from it while the app still reads the stick. If the dongle's mouse isn't a separate device, it falls back to Mac Mouse Fix's technique: set the local-events suppression interval to 70 ms and warp the pointer back on every movement. Every movement is matched to the device that made it (the HID sender ID behind each event, which Mac Mouse Fix and Karabiner-Elements also read), so the Proteus can't nudge the pointer by even a pixel, while other mice and trackpads move it right away, even mid-scroll. If macOS can't say which device it was, timing decides instead (40 ms by default, adjustable). While the pointer is held, remapped clicks land exactly where it's held. A small Liquid Glass **scroll badge** next to the pointer is on by default — it pops in, hides as soon as another mouse moves the pointer, and returns after the pointer is still for 1 s (adjustable). Optionally, the pointer can be hidden while scrolling (`SetsCursorInBackground` + `CGDisplayHideCursor`).
6. **Indicators report the active layer.** By default, only the menu bar icon updates to show the active stick action. Layer changes can optionally trigger an [Aurora Glass](https://auroraglass.app) flash, a Liquid Glass pop-up on the active display, or a per-layer sound (off by default).
7. **Local stats.** On by default and stored only on this Mac (never sent anywhere). Proteus Mac converts scrolled distance to real size using the display's physical size, displaying fun units (bananas to marathons), metric, or US units (Automatic follows the Mac's region), along with time spent scrolling (with comparisons from sneezes to movies), layer switches, button presses, app switches, and Space changes — tracked for today and all time, with a reset option.
8. **Settings and built-in updater.** Settings → General covers open at login, setup status, stick range, JSON export/import (leaving out stick range so setups are shareable), and Reset to Factory Settings. The updater checks GitHub Releases daily or on demand, downloads updates with a progress bar, verifies the new app is signed by the same developer and app ID, then installs and relaunches it.

```mermaid
sequenceDiagram
    actor You
    participant HID as IOHIDManager
    participant Tap as CGEventTap + Scroll pipeline
    participant Ind as Menu bar / Pop-up
    participant App as Your app
    You->>HID: Press stick in (E from Proteus)
    HID->>Tap: Mode button pressed (Proteus)
    Note over Tap: Layer = Scroll (pointer lock on)
    Tap->>Tap: Drop E key event
    Tap->>Ind: Update icon / optional flash
    You->>HID: Push stick
    HID->>Tap: Stick tilt (Proteus)
    Tap->>Tap: Seize mouse or warp pointer back
    Tap->>App: Display-synced smooth scroll events
    You->>HID: Press stick in (E from Proteus)
    HID->>Tap: Mode button pressed (Proteus)
    Note over Tap: Layer = Pointer
    Tap->>Tap: Drop E key event
    Tap->>Ind: Update icon / optional flash
    You->>Tap: Push stick
    Tap->>App: Pointer movement passes through
```

### Controller (Xbox) mode

When the dongle is set to Byowave's Xbox output it shows up as `366c:0005`: an Xbox One style controller speaking **GIP** (Gaming Input Protocol), with one vendor-class interface (`FF/47/D0`) and two interrupt endpoints. macOS has no driver for it and leaves it unconfigured, so nothing reaches the system's event stream. Proteus Mac drives it from user space instead (`GIPController.swift`), with no setup in Byowave's configurator:

1. **Open it with `IOUSBHost`.** A matching notification on `IOUSBHostDevice` (vendor `0x366c`, product `0x0005`) starts one session per dongle, each on its own queue. The session opens the device (no capture, no entitlement, no permission prompt), sets configuration 1, opens interface 0, and copies the interrupt IN and OUT pipes from the descriptors. Opening it gives Proteus Mac sole use of the dongle while the app runs; on quit it is put back unconfigured, the way macOS left it.
2. **Start the controller like an Xbox does.** It sends only standard GIP host packets: power on (`05`), LED on (`0A`), authentication done (`06`), and an acknowledgement (`01`) for any packet that asks for one. This dongle doesn't always announce itself (it remembers the session), so these go out right after opening; an announce (`02`) later means the controller (re)connected, so everything is released and the start packets are sent again. It never sends Byowave configuration commands or the serial-number request.
3. **Read its input.** `20` reports carry the buttons, two 10-bit triggers and two absolute 16-bit sticks (the standard Xbox One layout); `07` is the Guide button; `03` status packets (about every 20 s) say whether a controller is connected and give a coarse battery level. Input only arrives when something changes. Packets for other GIP client ids (a second controller or accessory) are noted but not used.
4. **Turn it into Mac input.** The sticks are absolute, so in **pointer** layers Proteus Mac moves the pointer itself, in step with the display: dead zone, response curve, then a speed setting, posted as ordinary mouse motion (or drags while a remapped click is held) and kept on the displays. In the other layers the stick's tilt feeds the same scroll, volume, app-switcher and Spaces pipeline as HID mode. There's nothing to lock or drop, because the system never sees the controller. Buttons become triggers on their own page (`0xFF47`), so **Detect**, remaps, per-layer remaps and the mode button all work as in HID mode. The left stick click (L3) is the mode button, and the first time it connects, A = left click, B = right click, D-pad = arrow keys and Menu = Return (edit or remove them in Settings → Buttons).

Both kinds of dongle can be plugged in at once; each works its own way. Linux's `xpad.c` and SDL's `SDL_hidapi_xboxone.c` (both of which list the Proteus as an Xbox One controller) were the references for the protocol; Proteus Mac's code is its own.

## Option 2: Karabiner-Elements rule

```mermaid
flowchart LR
    C["Proteus controller"] -->|"radio"| D["USB dongle<br/>HID mode (366c:0006)"]
    D -->|"keyboard + mouse events"| K["Karabiner-Elements<br/>(Proteus only)"]
    K -->|"pointer, scroll, clicks, Enter"| A["Your apps"]
    K -->|"aurora say --visor"| G["Aurora Glass"]
    CH["Charger cable<br/>(366c:0002)"] -.->|"configure only"| W["Proteus web app"]
    W -.->|"mapping saved on controller"| C
```

1. **The dongle acts as a keyboard and mouse.** In HID mode, the stick sends mouse movement and the buttons send the keys mapped in the Proteus web app.
2. **Karabiner grabs only the Proteus.** `karabiner/proteus-scroll-toggle.json` filters rules with `device_if` (`vendor_id: 13932`, `product_id: 6`), and `karabiner/devices.json` ignores your other keyboards so macOS keeps applying their Modifier Keys settings. Karabiner reads the dongle's events, rewrites them, and replays them through its virtual keyboard and mouse.
3. **Backspace toggles scroll mode.** `delete_or_backspace` is swallowed (nothing gets deleted) and flips the `proteus_scroll_mode` variable. While it's `true`, `mouse_motion_to_scroll` (`momentum_scroll_enabled: false` by default) converts stick movement into scroll-wheel events; while it's `false`, movement passes through as pointer motion.
4. **Buttons become clicks and keys.** A second rule maps `x` to left click (`pointing_button: "button1"`, so holding X drags), `y` to right click (`button2`), `spacebar` to mouse button 5 (`button5`), and `down_arrow` to Enter (`return_or_enter`).
5. **Each toggle flashes the new mode.** Switching modes runs `"$HOME/.local/bin/aurora" say '↕ SCROLL' --visor --for 1` or `MOUSE`. It takes about 10 ms, so even quick toggles arrive in order.

```mermaid
sequenceDiagram
    actor You
    participant K as Karabiner-Elements
    participant A as Aurora Glass
    participant App as Your app
    You->>K: Backspace (from Proteus)
    Note over K: proteus_scroll_mode = true
    K->>A: aurora say '↕ SCROLL' --visor --for 1
    You->>K: Move stick
    K->>App: Scroll wheel events
    You->>K: Backspace (from Proteus)
    Note over K: proteus_scroll_mode = false
    K->>A: aurora say MOUSE --visor --for 1
    You->>K: Move stick
    K->>App: Pointer movement
```
