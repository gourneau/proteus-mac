# My Byowave Proteus isn't a game controller. It's my one-handed mouse and keyboard

The [Byowave Proteus](https://www.byowave.com/) is not shaped like a normal
controller, and that's the point. It's modular: you snap its pieces together
into whatever shape fits your hand, and you remap every input in a web app.
Byowave built it for accessibility, and it works as a game controller too.

But I don't play games with it. I use it as a **very customizable mouse and
keyboard** that works anywhere, and I wanted to see whether I could run my Mac
with one hand on it. It took an afternoon. Now I can point, click, scroll,
talk to my computer and hit Enter without touching the keyboard or trackpad.

## Blocks you can rearrange

The Proteus is a set of rounded cubes that lock together:

- **Power cubes** hold the battery and the wireless link to the USB dongle.
  The kit comes with two, and with a firmware update called **Akimbo** both
  can connect to one dongle, so you can build a split controller with a piece
  in each hand.
- **Analog cubes** look the same but have a thumbstick built into one face.
- **Attachments** press onto any free cube face: ABXY buttons, a d-pad, a big
  single button, bumpers and triggers, a mini stick, and grips. A light magnet
  holds each one in place while you line it up, and each face accepts it in
  16 orientations.
- **Connectors**, including an angled half cube and the charging piece with
  the USB-C port.

Cubes join with a sliding lock on one corner, and you can take a build apart
and snap it into a new shape while it's still on and connected. Use every
piece for a full two-handed controller, or just a stick and a few buttons for
one hand. Byowave also publishes 3D-printable files, so people print their own
shells, mounts and stick caps.

It started with one hand. Co-founder Eibhlin O'Riordan has Ehlers-Danlos
syndrome, which made standard controllers hard to use one-handed. Brandon
Blacoe began 3D-printing prototypes in 2020. When testers each wanted
something different, the design became modular cubes, and it launched in
2024. So it seems right that mine became a one-handed tool too.

## The web app is the best part

Byowave's controller app runs right in the browser
([proteusapp.byowave.com](https://proteusapp.byowave.com/proteus), in Chrome
or Edge). There's nothing to install. Plug the controller in, open
the page, and you're remapping buttons and tuning the stick within a minute.
It shows a live 3D model of whatever shape you built, and it lets you set
which way is "up" for each stick, since a stick can face any direction. You
can also add a shift layer, record keyboard macros, change the LED color and
update the firmware there. It's honestly one of the nicest controller setup
tools I've used.

Its killer feature is **HID mode**. Flip it on and the controller shows up as
a plain **keyboard and mouse**: the stick moves the pointer and every button
sends whatever key you picked. Because the mapping is saved on the controller
itself, it just works anywhere a keyboard and mouse work. That means Mac,
Windows, Linux, a tablet or someone else's computer, with no drivers and no
software on that machine.

## What one hand can do now

| Button | What it does |
|---|---|
| Stick | move the pointer, or scroll (see the mode button) |
| Mode button | switch the stick between pointer and scroll |
| X | left click (hold to drag) |
| Y | right click |
| Space | start speech-to-text (sent as mouse button 5) |
| Down | Enter |

A normal loop: point at a text box, click, press the speech button, say what
I want, press Down to send it. Then flip to scroll mode and read the reply.
That's a whole conversation with one hand and my voice.

The speech button is just mouse button 5, which my dictation app listens for.
Any app that can be started by a mouse button works the same way.

## How it works

No custom driver and nothing exotic, just three pieces that each do one thing.

1. **The Proteus does the mapping.** In the web app I put it in HID mode, set
   the stick to mouse, and picked a key for each button. That alone gives you
   a working one-handed mouse on any computer.
2. **[Karabiner-Elements](https://karabiner-elements.pqrs.org/) adds the
   tricks.** One rule, limited to the Proteus only, turns the mode button into
   a toggle. While it's on, stick movement becomes scrolling. A second rule
   turns the other keys into real mouse clicks and Enter. My regular
   keyboards aren't touched.
3. **A tiny on-screen flash** shows "MOUSE" or "↕ SCROLL" for a second on each
   toggle, so I always know what the stick will do. That comes from my own
   menu-bar app, [Aurora Glass](https://auroraglass.app), which Karabiner
   calls with one command (`aurora say`). Any notifier would work.

The whole setup is one JSON rule file and a short install script:
**[github.com/gourneau/proteus-mac](https://github.com/gourneau/proteus-mac)**.

## Things I learned the hard way

- **Configure it through the charger cable, not the dongle.** With the dongle
  in HID mode, Chrome says "No compatible devices found." That's because the
  browser hides keyboards and mice from websites on purpose. Plug in the
  controller's cable and the web app finds it right away.
- **Use HID mode, not game mode, on a Mac.** The Proteus's Xbox-style game
  mode isn't recognized by macOS (it only supports Microsoft's own Xbox
  controllers that way). For mouse-and-keyboard use you don't need it anyway.
- **Karabiner can override your macOS keyboard settings.** If you remapped
  Caps Lock or similar in System Settings, tell Karabiner to ignore your normal
  keyboards and only modify the Proteus. My repo does this.

## Why I like it

A normal mouse makes your hand fit the mouse. The Proteus fits your hand
instead: you build the shape, you pick what every button does in a great web
app, and HID mode lets you take it to any computer. Add a scroll toggle and a speech button, and it
becomes a one-handed helper for the whole computer, whether your other hand is
busy, resting, or not an option at all.

## A fitting name

In Greek myth, Proteus was a sea god who could change his shape at will.
Because he was a shape-shifter, modern scholars often see him as the physical
form of the ocean's constantly changing nature. The controller earns the name:
it changes shape to fit your hand, and it changes what it *is* (game
controller, mouse, keyboard) to fit what you need.

Don't let the word "controller" fool you. If you've ever wanted a mouse and
keyboard shaped for *you*, that you can carry to any computer, it's worth a
look.

## More about the Proteus

- [Byowave](https://byowave.com/): the kits, guides and their story
- [Jacek Fedoryński's write-up](https://blog.jfedor.org/2026/02/byowave-proteus-controller.html)
  (the author of HID Remapper), a thorough look at the V2 hardware
- [Can I Play That? accessibility review](https://caniplaythat.com/2026/03/30/byowave-proteus-controller-kit-v2-accessibility-review/)
  of the Controller Kit V2
