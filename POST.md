# I bought a game controller. It became my favorite mouse.

The first thing you do with a [Byowave Proteus](https://link.amazon/B0fV9rfmP) is take it apart.

Out of the box, it's a few rounded cubes and a handful of buttons. The cubes lock together at different angles, and the buttons press onto whichever face you choose. There's no fixed shape, so there's no right way to hold it. You snap together something that fits your hand, live with it for a day, then pull it apart and build a better one.

It feels like Lego for your hands. Byowave named it after [Proteus](https://en.wikipedia.org/wiki/Proteus), the shape-shifting Greek sea god, and the name fits.

![Proteus Builder cubes, one with the thumbstick and one with the ABXY buttons](docs/builder-hands.jpg)

It's sold as a gaming controller, and by all accounts it's a good one. I've never played a single game with mine. On my desk, it's a one-handed mouse and keyboard for my Mac. I set the whole thing up on that same Mac in Chrome, with no Windows PC, no drivers, and no installer.

## Built to be taken apart

Mine is the [Proteus Builder](https://link.amazon/B0fV9rfmP), the compact one-handed kit. You get a cube with the battery and radio, a cube with a thumbstick, and snap-on ABXY buttons, a d-pad, and menu buttons. You can rearrange the blocks while the controller is switched on, shifting the stick until it lands under your thumb and placing each button right where your fingers fall.

![The Builder's cubes with the d-pad and ABXY buttons, next to its 3D-printed hand rest](docs/builder-blocks.jpg)

<!-- Add a photo of your own Proteus here:
![My Proteus Builder](docs/my-proteus.jpg) -->

Even the little details say "change me." Mine came with the [Neonpixels](https://link.amazon/B0fV9rfmP) set of snap-on pixel-art caps for the unused faces. It's a small touch, and it tells you how to treat the device: make it yours.

The Builder also ships with a 3D-printed hand rest, and some people criticize it for not being molded plastic. To me, that's part of the charm. Byowave prototyped the whole controller on 3D printers and [publishes 3D models](https://byowave.com/collections/3d-printed-parts) so you can print your own shells and stick caps, like the [Builder Shell](https://byowave.com/products/builder-shell-universal) that works in either hand. The community makes its own too, like this [pilot stick base](https://www.printables.com/model/1129428-pilot-stick-base-for-byowave-proteus-controller) that turns it into a flight stick. The rest in the box is a first draft and a starting point, handed straight to you, not the final word. I don't use mine at all. As for build quality, the parts that matter, the cubes, the stick, and the buttons, feel solid and precise.

That philosophy goes back to [the beginning](https://byowave.com/). Co-founder Eibhlin O'Riordan has [Ehlers-Danlos syndrome](https://en.wikipedia.org/wiki/Ehlers%E2%80%93Danlos_syndromes), which made standard controllers hard to use with one hand. When her friend Brandon Blacoe began 3D-printing prototypes in 2020, every tester they met wanted a different layout. So they stopped trying to design one perfect shape and built a controller you can remix into your own.

## Software crafted with the same care

Small hardware companies usually pour their energy into the object and ship whatever bare-minimum software they have to. Byowave feels different. Both the hardware and the software feel crafted with love, with a polish you rarely see from a small team.

The [configurator](https://proteusapp.byowave.com/proteus) lives in the browser. Open it in [Chrome](https://www.google.com/chrome/), plug the controller in with its charging cable, and your exact physical layout appears as a lit, animated 3D model that updates as you rebuild it. From there you can remap every button and stick, tell a sideways-mounted stick which way is up, add a second layer of inputs, record macros, pick an LED color, and update the firmware. It runs the same on Mac, Windows, and Linux, and it's genuinely lovely to use.

![The configurator's welcome screen](docs/configurator-start.png)

![Setting which way is up for the stick, in the configurator](docs/configurator-stick.jpg)

If you do want a gaming controller, it's ready out of the box on Windows, Xbox consoles, and the Steam Deck. Because it's [officially licensed for Xbox](https://byowave.com/products/proteus-builder-aurora-series), game mode shows up on Windows as a standard Xbox controller with nothing to install.

Linux gets rare first-class treatment too. The Proteus has official support inside the Linux kernel itself, listed by name in the [Xbox controller driver](https://github.com/torvalds/linux/blob/master/drivers/input/joystick/xpad.c#L418), so game mode works natively on Linux 6.16 and later.

What unlocked the Proteus for me is **HID mode** ([Byowave's guides](https://byowave.com/pages/proteus-controller-guides) cover it). Switch it on and the controller presents itself to your computer as a plain keyboard and mouse. Your mappings live on the controller itself, so you can plug the dongle into any machine and get your one-handed mouse and keyboard with zero software installed.

Byowave keeps sharpening it, too. A recent firmware update made input response [up to 7× faster](https://byowave.com/blogs/community/proteus-controller-firmware-update-up-to-7x-faster-input-response), averaging around 10 ms. On a pointer, you feel that right away: the cursor stops trailing your thumb and sticks to it.

![Remapping the Builder in the configurator](docs/configurator-remap.jpg)

![Byowave's configurator in Chrome on my Mac, showing my build in 3D](docs/configurator-mac-chrome.png)

*Product photos and configurator images: Byowave. For a closer look at the configurator, see [Jacek Fedoryński's write-up](https://blog.jfedor.org/2026/02/byowave-proteus-controller.html).*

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

Here's a normal minute at my Mac. I point at a text box, click, press the dictation button, say what I want to say, and tap Down to send it. Then I click the stick to switch into scroll mode and read the reply. An entire back-and-forth with one hand and my voice, without ever reaching for the keyboard.

## Remixing the software on a Mac

Byowave's configurator gets you most of the way there. For the rest, scrolling with the thumbstick, custom layers, and turning buttons into mouse clicks, I built **[Proteus Mac](https://github.com/gourneau/proteus-mac/releases/latest)**, a free, open-source Mac menu bar app (signed and notarized for macOS 26+). There are no drivers to install, only two standard macOS permissions that the app walks you through.

I built Proteus Mac with an AI coding agent ([Claude Code](https://claude.com/claude-code)), and that's the quiet second half of this story. Here's the plain truth: AI agents have made customizing software very easy now. Not effortless, because you still have to test and steer, but easy enough that a custom utility is a weekend project instead of a career. The Proteus gives you hardware made to be rearranged, and coding agents give you software that's just as easy to shape around your habits.

![Proteus Mac](docs/settings-overview.png)

- **Layers.** One button cycles through layers (or holds the next one), and each layer decides what the stick does: move the pointer, scroll, adjust volume, switch apps and windows, or move between Spaces. Layers can also stay out of the cycle with their own hold or press button, and every layer can carry its own button mappings.
- **Scrolling that matches your thumb.** Nudge the stick and the page creeps. Push it to the edge and it flies, picking up speed the longer you hold it. It runs in step with your display's refresh — with Smooth wheel, Trackpad, or Classic wheel styles, optional glide, pointer lock that hands right back to your regular mouse or trackpad, and a small Liquid Glass scroll badge — using ideas borrowed (and credited) from [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix).
- **Remap anything.** Turn any button into a click, a key or recorded shortcut, a macOS action like Mission Control or switching Spaces, a jump to another layer, or one of mouse buttons 6 to 32. Because no ordinary mouse has those buttons, they make clean shortcut triggers. Unmapped Proteus keys are blocked by default so you don't get stray letters or beeps.
- **Fun stats and shareable setups.** It keeps a private, on-Mac tally of how far you've scrolled — converted to real size from your display, in fun units from bananas to marathons or metric and US units — plus time spent scrolling, layer switches, and more. You can export your setup as JSON to share, and the app handles updates from GitHub on its own.
- **Plug in and go.** The Proteus ships in Xbox-style gamepad mode, and Proteus Mac reads that mode directly: no Byowave account, no configurator, no extra permissions. The Overview shows whether you're in gamepad or HID mode, and HID mode still works exactly as before.
- **Point and press.** Click Detect, press any button on the Proteus, and the app learns it automatically. You never have to guess what key code it sends. The Overview page also gives you a live stick preview and a connection card for your dongle and controller.

![Layers in Proteus Mac](docs/settings-layers.png)

![Stats in Proteus Mac](docs/settings-stats.png)

**Where it started.** Before I built the app, I did all of this with **[Karabiner-Elements](https://karabiner-elements.pqrs.org/)**. That [configuration](https://github.com/gourneau/proteus-mac/blob/main/karabiner/proteus-scroll-toggle.json) is still in [my repo](https://github.com/gourneau/proteus-mac): one button toggles the stick between pointer and scroll wheel, and X, Y, Space, and Down become clicks and Enter. If you already use Karabiner and would rather not run custom software, it's a good way to go. Just use one or the other, not both.

## A few things I learned

- **Plug in the charging cable to configure it.** If you connect over the dongle in HID mode, Chrome reports "No compatible devices found," because [WebHID](https://developer.mozilla.org/en-US/docs/Web/API/WebHID_API) blocks websites from accessing keyboards and mice. Over the cable, the configurator connects immediately.
- **On a Mac, either mode works with Proteus Mac.** macOS has no driver for the Proteus's Xbox-style gamepad mode, so on its own the Mac ignores it. Proteus Mac talks to the dongle directly in that mode, so a Proteus straight out of the box (it ships in gamepad mode) works with no setup at all. HID mode works too, if you'd rather keep your mappings on the controller.
- **Want to use it as a game controller for games on a Mac?** There are a few routes, though I haven't tested them and they'll likely need small tweaks (the exact kind an AI agent handles well): [SDL3](https://github.com/libsdl-org/SDL) built with libusb already knows the Proteus ([gip-pad](https://github.com/patodois/gip-pad) shows how), [macgip](https://github.com/leetrout/macgip) is a macOS driver for Xbox-protocol controllers that would need the Proteus's device ID added, and [HID Remapper](https://www.remapper.org/) handles the translation in hardware. (I'm tracking [Xbox/GIP mode support](https://github.com/gourneau/proteus-mac/issues/1) and [controlling other Macs from one Proteus](https://github.com/gourneau/proteus-mac/issues/2) as research ideas for later.)
- **Watch Karabiner around your other keyboards.** If you remap keys in macOS System Settings, configure Karabiner to ignore your regular keyboards. The [rule in my repo](https://github.com/gourneau/proteus-mac/blob/main/karabiner/devices.json) already does.

## Why it stays on my desk

Every other mouse and keyboard I own was finished the day I opened the box. The Proteus never quite is, in hardware or in software, and that's the best thing about it.

**[Get the Proteus Builder on Amazon](https://link.amazon/B0fV9rfmP)**

More reading: [Byowave](https://byowave.com/) · [3D-printable parts](https://byowave.com/collections/3d-printed-parts) · [How Proteus Mac works](https://github.com/gourneau/proteus-mac/blob/main/HOW-IT-WORKS.md) · [Jacek Fedoryński's hardware deep dive](https://blog.jfedor.org/2026/02/byowave-proteus-controller.html) · Can I Play That? reviews of the [Builder](https://caniplaythat.com/2026/03/31/byowave-proteus-builder-accessibility-review/) and the [Controller Kit](https://caniplaythat.com/2026/03/30/byowave-proteus-controller-kit-v2-accessibility-review/)

---

*Disclosure: the Amazon links are affiliate links. As an Amazon Associate I earn from qualifying purchases, at no extra cost to you.*
