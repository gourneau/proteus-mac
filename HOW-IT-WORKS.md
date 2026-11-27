# How it works

```mermaid
flowchart LR
    C["Proteus controller"] -- radio --> D["USB dongle<br/>HID mode 366c:0006"]
    D -- "keyboard + mouse events" --> K["Karabiner-Elements<br/>(Proteus only)"]
    K -- "pointer or scroll" --> A["Your apps"]
    K -- "aurora say --visor" --> G["Aurora Glass"]
    CH["Charger cable"] -. "configure only" .-> W["Proteus web app"]
    W -. "mapping saved on controller" .-> C
```

1. **The dongle acts as a keyboard and mouse.** In HID mode the stick sends
   mouse movement and the buttons send the keys you mapped in the Proteus web
   app. The mapping lives on the controller.
2. **Karabiner grabs only the Proteus.** It reads the dongle's events, rewrites
   them, and replays them through its own virtual keyboard and mouse. Your other
   keyboards are ignored, so macOS's Modifier Keys settings still apply to them.
3. **Backspace is a toggle.** It's swallowed (nothing gets deleted) and flips the variable
   `proteus_scroll_mode`. While that's on, `mouse_motion_to_scroll` turns stick
   movement into scroll-wheel events; while it's off, movement passes through.
4. **Buttons become clicks.** X is left click, Y right click, Space mouse
   button 5 and Down arrow Enter (Karabiner's `pointing_button`, so holding X
   drags).
5. **Each toggle flashes the new mode** by running
   `aurora say "↕ SCROLL"` (or `"MOUSE"`) `--visor --for 1`. It takes about
   10 ms, so even quick toggles arrive in order.

```mermaid
sequenceDiagram
    actor You
    participant K as Karabiner
    participant A as Aurora Glass
    participant App as Your app
    You->>K: Backspace (from the Proteus)
    Note over K: proteus_scroll_mode = on
    K->>A: aurora say "↕ SCROLL" --visor --for 1
    You->>K: move stick
    K->>App: scroll wheel events
    You->>K: Backspace
    Note over K: proteus_scroll_mode = off
    K->>A: aurora say MOUSE --visor --for 1
    You->>K: move stick
    K->>App: pointer movement
```
