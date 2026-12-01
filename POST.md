# I bought a game controller. It became my favorite mouse.

The first thing you do with a [Byowave Proteus](https://link.amazon/B0fV9rfmP)
is take it apart.

It arrives as a few rounded cubes and a handful of buttons. The cubes lock
together at all sorts of angles. The buttons press onto any face you like.
There's no right way to hold it, because there's no fixed shape to hold. You
build something that fits your hand, use it for a day, then pull it apart and
build a better one. It's the closest thing I've found to Lego for your hands.
Byowave named it after Proteus, the Greek sea god who could take any shape he
wanted, and it's the right name.

![Proteus Builder cubes, one with the thumbstick and one with the ABXY buttons](docs/builder-hands.jpg)

It's sold as a gaming controller, and by all accounts it's a good one. I've
never played a game with mine. It's a one-handed mouse and keyboard for my
Mac, and I set the whole thing up on that same Mac, in Chrome. No Windows PC.
No drivers. No installer.

## Every part is meant to be changed

Mine is the [Proteus Builder](https://link.amazon/B0fV9rfmP), the compact
one-handed kit: a cube with the battery and radio, a cube with a thumbstick,
and snap-on ABXY buttons, a d-pad and menu buttons. You can rebuild it while
it's switched on, so you move the stick to wherever your thumb lands and the
buttons to wherever your fingers rest, and keep going until it feels right.

![The Builder's cubes with the d-pad and ABXY buttons, next to its 3D-printed hand rest](docs/builder-blocks.jpg)

<!-- Add a photo of your own Proteus here:
![My Proteus Builder](docs/my-proteus.jpg) -->

Even the decoration is swappable. Mine came with the Neonpixels set of little
pixel-art caps for the open faces. It's a small touch, but it tells you how
to think about the thing: it's yours to change.

The Builder also comes with a 3D-printed hand rest, and some people knock it
for not being molded plastic. I see it differently. Byowave prototyped the
whole controller on 3D printers, and they publish files so you can print
your own shells and stick caps. The rest in the box is their first draft,
handed to you, not the final word. I don't use mine at all. The parts that
matter, the cubes, the stick and the buttons, feel solid and precise.

That attitude goes back to the start. Co-founder Eibhlin O'Riordan has
Ehlers-Danlos syndrome, which made ordinary controllers hard to use with one
hand. When her friend Brandon Blacoe began 3D-printing prototypes in 2020,
every tester they met wanted something different. So they stopped trying to
design the right controller and built one you could rearrange into your own.

## The software is as good as the hardware

Small hardware companies usually ship the hardware they love and the
software they have to. Byowave didn't.

Their configurator is a web page. Open it in Chrome, plug the controller in
by its charging cable, and your exact build appears as a 3D model, animated
and lit, updating as you change it. From there you can remap every button and
stick, tell a sideways-mounted stick which way is up, add a second layer of
inputs, record macros, pick the LED color and update the firmware. It works
the same on a Mac as on Windows or Linux, and it's genuinely lovely to use.

As a game controller, it's at home on Windows and Xbox. It's officially
licensed for Xbox, so in game mode Windows sees a standard Xbox controller
with nothing to install, and it works on Xbox consoles and the Steam Deck
too.

Linux deserves a special mention: the Proteus has official support in the
Linux kernel itself. It's listed by name in the kernel's
[Xbox controller driver](https://github.com/torvalds/linux/blob/master/drivers/input/joystick/xpad.c#L418),
so in game mode it just works on Linux 6.16 and later. That's a rare
nicety for hardware from a small company.

![The configurator's welcome screen](docs/configurator-start.png)

![Setting which way is up for the stick, in the configurator](docs/configurator-stick.jpg)

The setting that changed everything for me is **HID mode**. Flip it on and
the Proteus tells your computer it's a plain keyboard and mouse. Your
mappings are saved on the controller itself, so it works on any computer you
plug the dongle into, with nothing installed. With nothing but the
configurator, you can turn it into a one-handed mouse and keyboard that goes
anywhere.

And it keeps improving. A recent firmware update made input
[up to 7× faster](https://byowave.com/blogs/community/proteus-controller-firmware-update-up-to-7x-faster-input-response),
around 10 ms on average. For a mouse, that's the difference between a pointer
that trails your thumb and one that's glued to it.

![Remapping the Builder in the configurator](docs/configurator-remap.jpg)

*Product photos and configurator images: Byowave. For a closer look at the
configurator, see
[Jacek Fedoryński's write-up](https://blog.jfedor.org/2026/02/byowave-proteus-controller.html).*

<!-- Swap in your own screenshot when the controller's connected:
![My build in the configurator](docs/configurator-build.png) -->

## What mine does

| Button | Does |
|---|---|
| Stick | moves the pointer, or scrolls |
| Stick click | switches between pointer and scroll |
| X / Y | left click / right click |
| Space | starts my dictation app |
| Down | Enter |

Here's a typical minute. Point at a text box, click, press the dictation
button, say what I want, press Down to send. Click the stick, and now it
scrolls, so I can read the reply. That's a whole conversation with one hand
and my voice, without touching the keyboard.

## Going further on a Mac

The configurator gets you most of the way. For the rest, scrolling with the
stick, layers and turning buttons into clicks, there are two options, both
free in **[my repo](https://github.com/gourneau/proteus-mac)**.

**Proteus Scroll** is a small menu bar app I built for it. No drivers, just
two standard macOS permissions, and it walks you through both.

I built it with an AI coding agent, and that's the quiet other half of this
story. The hardware begs to be remixed, and agents have made remixing the
software easy too. Not effortless, but a weekend project instead of a
career. If you want your Proteus to do something no one has built yet, you
can just describe it and build it.

![Proteus Scroll](docs/settings-overview.png)

- **Layers.** One button steps through layers, and each decides what the
  stick does: move the pointer, scroll, or change the volume. Each layer can
  have its own button mappings.
- **Scrolling that follows your thumb.** Push the stick a little and it
  creeps. Push it all the way and it flies, and keeps speeding up the longer
  you hold it there.
- **Remap anything.** Any button can become a click, a key, or one of mouse
  buttons 6 to 32, which no real mouse has, so they make perfect shortcut
  triggers.
- **Point and press.** Click Detect, press any button on the Proteus, and the
  app learns it. No need to know what it sends.

![Layers in Proteus Scroll](docs/settings-layers.png)

**Karabiner-Elements** works too, if you already use it. My repo has a
ready-made rule that only touches the Proteus: one button toggles the stick
between pointer and scroll wheel, and X, Y, Space and Down become clicks and
Enter. Use one or the other, not both.

## A few things I learned

- **Configure it over the charging cable.** With the dongle in HID mode,
  Chrome says "No compatible devices found," because browsers hide keyboards
  and mice from websites. The cable connects right away.
- **Use HID mode on a Mac.** The Proteus's Xbox-style game mode isn't
  recognized by macOS out of the box, and you don't need it for
  mouse-and-keyboard use.
- **Want it as a game controller on a Mac anyway?** There are routes, though
  I haven't tried them and they'll probably need small tweaks (the kind an AI
  agent makes easy): [SDL3](https://github.com/libsdl-org/SDL) built with
  libusb already knows the Proteus
  ([gip-pad](https://github.com/patodois/gip-pad) shows how),
  [macgip](https://github.com/leetrout/macgip) is a macOS driver for
  Xbox-protocol controllers that would need the Proteus's ID added, and
  [HID Remapper](https://www.remapper.org/) does it in hardware.
- **Karabiner can override your keyboard settings.** If you've remapped keys
  in System Settings, tell Karabiner to leave your regular keyboards alone.
  My rule does.

## Worth it

Every other input device I own was finished the day I unboxed it. The Proteus never quite is, and that's the best thing
about it.

**[Get the Proteus Builder on Amazon](https://link.amazon/B0fV9rfmP)**

More reading: [Byowave](https://byowave.com/) ·
[Jacek Fedoryński's hardware deep dive](https://blog.jfedor.org/2026/02/byowave-proteus-controller.html) ·
Can I Play That? reviews of the
[Builder](https://caniplaythat.com/2026/03/31/byowave-proteus-builder-accessibility-review/)
and the [Controller Kit](https://caniplaythat.com/2026/03/30/byowave-proteus-controller-kit-v2-accessibility-review/)

---

*Disclosure: the Amazon links are affiliate links. As an Amazon Associate I
earn from qualifying purchases, at no extra cost to you.*
