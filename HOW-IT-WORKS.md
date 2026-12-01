# How it works

Both options in this repository rely on the Proteus controller's **HID mode**. Over radio, the USB dongle (`366c:0006`, vendor `0x366c` / `13932`, product `0x0006` / `6`) presents itself to macOS as a standard USB keyboard and mouse: the stick sends mouse motion and the buttons send the keystrokes saved on the controller.

Mappings live on the controller itself and are edited in the [Proteus web app](https://proteusapp.byowave.com/proteus) over the **charger cable** (`366c:0002`), because Chrome's WebHID hides keyboard and mouse devices when the dongle is in HID mode.

Use either **Proteus Mac** or **Karabiner-Elements**, not both. Karabiner takes exclusive control of the Proteus dongle, so Proteus Mac cannot read it while Karabiner is managing the device.

## Option 1: Proteus Mac (menu bar app)

Proteus Mac needs no driver or system extension. It combines two standard macOS permissions — **Input Monitoring** and **Accessibility** — to distinguish the Proteus from your regular keyboard and mouse, rewrite its events, and drive smooth analog scrolling and volume control.

```mermaid
flowchart LR
    C["Proteus controller"] -->|"radio"| D["USB dongle<br/>HID mode (366c:0006)"]
    D -->|"HID reports"| HID["IOHIDManager<br/>(Input Monitoring)"]
    D -->|"macOS input events"| TAP["CGEventTap<br/>(Accessibility)"]
    HID -->|"identifies Proteus keys<br/>and stick tilt"| TAP
    TAP -->|"drops Proteus events;<br/>posts clicks, keys,<br/>pointer lock"| APP["Your apps"]
    HID -->|"stick tilt<br/>(scroll layer)"| TMR["120 Hz timer"]
    TMR -->|"pixel scroll events"| APP
    HID -->|"stick tilt<br/>(volume layer)"| CA["Core Audio<br/>(system volume)"]
    TAP -.->|"layer change"| IND["Menu bar, Liquid Glass,<br/>or Aurora Glass"]
    CH["Charger cable<br/>(366c:0002)"] -.->|"configure only"| W["Proteus web app"]
    W -.->|"mapping saved on controller"| C
```

1. **Input Monitoring identifies Proteus events (`IOHIDManager`).** macOS merges input from all keyboards and mice into a shared event stream. With Input Monitoring permission, `IOHIDManager` reads the Proteus dongle's own HID reports directly (vendor `0x366c`, product `0x0006`). That tells Proteus Mac exactly which key presses and motion came from the Proteus, leaving your regular keyboard, mouse, and trackpad unaffected.
2. **Accessibility rewrites those events (`CGEventTap`).** With Accessibility permission, a `CGEventTap` intercepts the Proteus's events on the system stream, drops the originals, and posts replacement mouse clicks (buttons 1–32, with held clicks dragging and quick presses double-clicking), key presses with modifiers, or layer switches. When **Block unmapped keys** is on (the default), any Proteus key that is not the mode button or remapped is also dropped so it cannot type stray letters or cause apps to beep.
3. **Layers control what the stick does.** Pressing the mode button (**E** by default, which pressing the stick in sends out of the box, or any button chosen via **Detect**) steps through layers or temporarily holds the next layer while pressed. Remapped buttons can also switch to or hold a specific layer. Each layer sets the stick to pointer, scroll, or volume mode, and can have its own button remaps and sound.
4. **A 120 Hz timer drives analog scrolling.** In a scroll layer, a 120 Hz timer turns the stick's tilt into smooth pixel scroll events delivered to the window under the pointer across displays. Further tilt scrolls faster through a configurable dead zone and response curve, and holding at full tilt increases speed further (hold boost).
5. **Pointer lock keeps the pointer still.** macOS moves the pointer before any app sees mouse motion, so dropping events can't stop it. In stick layers (scroll, volume, app switcher, Spaces), Proteus Mac first tries to open the Proteus's mouse device exclusively (`kIOHIDOptionsTypeSeizeDevice`): macOS lets a normal app seize a mouse (only keyboards need root), and while it's held the system gets no movement from it, while the app still reads the stick. If the dongle's mouse isn't a separate device, it falls back to the technique Mac Mouse Fix uses: set the local events suppression interval to 70 ms and warp the pointer back on every movement, so each warp briefly pauses hardware movement and the pointer stays put. A trackpad still moves it. Optionally the pointer is hidden (`SetsCursorInBackground` + `CGDisplayHideCursor`) or shown with a small scroll badge.
6. **Core Audio handles volume layers.** In a volume layer, stick tilt adjusts the macOS system output volume through Core Audio.
7. **Indicators report the active layer.** The menu bar icon reflects the active stick action, and layer changes can trigger an [Aurora Glass](https://auroraglass.app) flash, a Liquid Glass pop-up on the active display, and an optional per-layer sound.

```mermaid
sequenceDiagram
    actor You
    participant HID as IOHIDManager
    participant Tap as CGEventTap + 120 Hz timer
    participant Ind as Menu bar / Pop-up
    participant App as Your app
    You->>HID: Press stick in (E from Proteus)
    HID->>Tap: Mode button pressed (Proteus)
    Note over Tap: Layer = Scroll (pointer lock on)
    Tap->>Tap: Drop E key event
    Tap->>Ind: Update icon / flash layer
    You->>HID: Push stick
    HID->>Tap: Stick tilt (Proteus)
    Tap->>Tap: Drop motion and restore pointer position
    Tap->>App: Smooth pixel scroll events (120 Hz)
    You->>HID: Press stick in (E from Proteus)
    HID->>Tap: Mode button pressed (Proteus)
    Note over Tap: Layer = Pointer
    Tap->>Tap: Drop E key event
    Tap->>Ind: Update icon / flash layer
    You->>Tap: Push stick
    Tap->>App: Pointer movement passes through
```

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
3. **Backspace toggles scroll mode.** `delete_or_backspace` is swallowed (nothing gets deleted) and flips the `proteus_scroll_mode` variable. While it is `true`, `mouse_motion_to_scroll` (`momentum_scroll_enabled: false` by default) converts stick movement into scroll-wheel events; while it is `false`, movement passes through as pointer motion.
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
