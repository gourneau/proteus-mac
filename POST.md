# The controller that invites you to play

Most gadgets are finished when they reach you. The
[Byowave Proteus](https://link.amazon/B0fV9rfmP) feels like an invitation.

It comes as a handful of rounded blocks, a bit like Lego. You snap them into a
shape, try it, pull it apart and try another. Even the little colored art caps
in the box (mine are the Neonpixels set) ask you to join in. There's no
"correct" shape, and that feeling of being invited to tinker runs through the
whole product, from the hardware to the software.

It's sold as a gaming controller, and it's a great one. But it's so much more
than that. I don't game with mine at all: it's a one-handed mouse and keyboard
for my Mac. And I set it all up **from a Mac, in a web browser**. No Windows
PC, no drivers, nothing to install. Here's what makes it special, and what I
did with it.

<!-- Add a photo of your own Proteus here:
![My Proteus Builder](docs/my-proteus.jpg) -->

## Blocks you can rearrange

Mine is the [Proteus Builder](https://link.amazon/B0fV9rfmP), the compact
one-handed kit:

- **A power cube** holds the battery and the wireless link to a USB dongle.
- **An analog cube** looks the same, with a thumbstick on one face.
- **Attachments** press onto any free face: ABXY buttons, a d-pad and menu
  buttons. A light magnet holds each one while you line it up.
- **A left-handed 3D-printed shell** holds it steady on a desk, and the art
  caps cover the open faces.

The cubes lock together at 16 angles, and you can rebuild while it's still on.
Move the stick and buttons to wherever your fingers land. Byowave even
publishes 3D-printable files, so people make their own shells and stick caps.
The bigger Controller Kit has enough pieces for a full two-handed controller.

Some people knock the Builder because its shell is 3D-printed. I think that's
part of the charm. It's one take on a shape, made the way the whole thing was
prototyped, and it reads as another invitation: here's a starting point, now
make your own. I don't even use mine. And the parts that matter, the cubes,
stick and buttons, feel solid and well made.

It started with one hand. Co-founder Eibhlin O'Riordan has Ehlers-Danlos
syndrome, which made standard controllers hard to use one-handed. Her friend
Brandon Blacoe began 3D-printing prototypes in 2020, and when every tester
wanted something different, the design became modular blocks. So it feels
right that mine became a one-handed tool too.

## The configurator is a joy

![A build rendered by the Proteus configurator](docs/configurator-render.png)

Byowave's configurator runs in Chrome, on a Mac as happily as anywhere else.
Plug in the controller over its charger cable and it shows a live, animated 3D
model of whatever you built. Every button and stick is yours to remap. You can
set which way is "up" for a stick that's facing sideways, add a shift layer,
record macros, change the LED color and update the firmware.

![The configurator's welcome screen](docs/configurator-start.png)

You can tell this thing was crafted with love, from the hardware to the
software. Byowave is a small company, but nothing about it feels small: the 3D
models, the smooth animations, the little details. It carries the same
invitation as the hardware. The shape is only a starting point.

![The configurator's settings](docs/configurator-settings.png)

*Images: Byowave. For a full look at the configurator, see
[Jacek Fedoryński's write-up](https://blog.jfedor.org/2026/02/byowave-proteus-controller.html).*

<!-- Swap in your own screenshot when the controller's connected:
![My build in the configurator](docs/configurator-build.png) -->

Two things make it great for everyday use:

- **HID mode.** Flip it on and the Proteus becomes a plain keyboard and mouse.
  The mapping lives on the controller, so it works on any computer, with no
  drivers. With just the configurator, you can turn it into a one-handed mouse
  and keyboard that goes anywhere.
- **It keeps getting better.** A recent firmware update made input up to
  [7× faster](https://byowave.com/blogs/community/proteus-controller-firmware-update-up-to-7x-faster-input-response)
  (about 10 ms on average). For a mouse, that's the difference between a
  pointer that trails your thumb and one that sticks to it.

## A fitting name

Proteus (PRO-tee-us) was the Greek sea god who could change his shape at
will, the ocean's restless nature in a body. The controller earns the name.
It isn't really a game controller, or a mouse, or a keyboard. It's whatever
you make of it.

## What I made of it

My Proteus is a one-handed mouse with a few superpowers:

| Button | Does |
|---|---|
| Stick | moves the pointer, or scrolls in the scroll layer |
| Stick click | switches layers |
| X / Y | left click / right click |
| Space | starts my dictation app (mouse button 5) |
| Down | Enter |

A normal loop: point at a text box, click, press the dictation button, say
what I want, press Down to send. Then switch to scrolling and read the reply.
A whole conversation with one hand and my voice.

Most of that comes straight from the configurator. For the rest (scrolling,
layers, clicks on any button) I wanted even more room to remix, so there are
two ways to add it on a Mac, both in
**[my repo](https://github.com/gourneau/proteus-mac)**.

### Option 1: Proteus Scroll, my free app

![Proteus Scroll](docs/settings-overview.png)

Proteus Scroll is a small, free and open-source menu bar app. It needs no
drivers, only two standard macOS permissions, and walks you through them.

- **Layers.** The mode button steps through layers, and each one decides what
  the stick does: move the pointer, scroll, or change the volume. Layers can
  have their own button remaps, and any button can jump to a layer (or hold
  one while pressed).
- **Analog scrolling.** Push further and it scrolls faster. Hold the stick at
  the edge and it keeps speeding up.
- **Remap any button** to a click, a key, or mouse buttons 6–32 that no real
  mouse sends, which makes them perfect for shortcuts.
- **Detect.** Click Detect, press any button on the Proteus, and the app
  learns it. That's how my stick click becomes the layer switch.
- It shows the current layer in the menu bar, with an optional pop-up and
  sound, and works across multiple displays.

![Layers in Proteus Scroll](docs/settings-layers.png)

![Remapping buttons in Proteus Scroll](docs/settings-buttons.png)

### Option 2: Karabiner-Elements

If you already use [Karabiner-Elements](https://karabiner-elements.pqrs.org/),
my repo has a ready-made rule and a one-line installer. It only touches the
Proteus: the mode button toggles the stick between pointer and scroll wheel,
and X, Y, Space and Down become clicks and Enter. On each switch, my menu bar
app [Aurora Glass](https://auroraglass.app) flashes "MOUSE" or "SCROLL" for a
second (any notifier works).

Use one or the other, not both: Karabiner takes over the Proteus, so the app
can't see it.

## Things I learned the hard way

- **Configure through the charger cable, not the dongle.** In HID mode, Chrome
  says "No compatible devices found" for the dongle, because browsers hide
  keyboards and mice from websites. The cable works right away.
- **Use HID mode on a Mac.** The Xbox-style game mode isn't recognized by
  macOS, and for mouse-and-keyboard use you don't need it.
- **Karabiner can override your keyboard settings.** If you remapped keys in
  System Settings, tell Karabiner to ignore your regular keyboards. My rule
  does this.

## Make one yours

A normal mouse makes your hand fit the mouse. The Proteus hands you the blocks
and invites you to play until it fits you.
**[Proteus Builder on Amazon](https://link.amazon/B0fV9rfmP)**

More reading:
[Byowave](https://byowave.com/) ·
[Jacek Fedoryński's hardware deep dive](https://blog.jfedor.org/2026/02/byowave-proteus-controller.html) ·
Can I Play That? reviews of the
[Builder](https://caniplaythat.com/2026/03/31/byowave-proteus-builder-accessibility-review/)
and the [Controller Kit](https://caniplaythat.com/2026/03/30/byowave-proteus-controller-kit-v2-accessibility-review/)

---

*Disclosure: the Amazon links are affiliate links. As an Amazon Associate I
earn from qualifying purchases, at no extra cost to you.*
