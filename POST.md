# Turning a modular game controller into a one-handed mouse

The [Byowave Proteus](https://link.amazon/B0fV9rfmP) is a game controller built with accessibility at its core: a set of blocks you snap together into whatever shape fits your hand, then customize the hell out of. I've never played a game with mine. It's my mouse. With one hand and my voice, I use it to write, code, dictate, and drive my AI coding agents on my Mac.

To make it work exactly the way I wanted, I built [Proteus Mac](https://github.com/gourneau/proteus-mac), a free, open-source app, with Claude Code. Here's [the source code](https://github.com/gourneau/proteus-mac), here's what it looks like, and if you're curious, the rest of this post has all the details. Welcome to personal computing now: hardware you can reshape, and software built for an audience of one.

![Proteus Builder cubes, one with the thumbstick and one with the ABXY buttons](docs/builder-hands.jpg)

![Proteus Mac](docs/settings-overview.png)

## The details

The first thing you do with a Proteus is take it apart.

The Proteus is made by Byowave, a small startup in Galway, Ireland, and it doesn't come in one shape. It comes as a set of blocks. At the center is the power cube, which holds the battery and the wireless radio. Everything else attaches to it: a thumbstick block, connector cubes that add more faces, and button pads (ABXY, a d-pad, menu buttons) that snap onto whichever face you choose. The blocks lock together at different angles, so there's no single right way to hold it. You build something that fits your hand, live with it for a day, then pull it apart and build a better one.

It feels like Lego for your hands. Byowave named it after [Proteus](https://en.wikipedia.org/wiki/Proteus), the shape-shifting Greek sea god, and the name fits.

It's sold as a gaming controller, and by all accounts it's a good one. I set mine up on my Mac in Chrome, with no Windows PC, no drivers, and no installer. And today, with Proteus Mac, a new Proteus works on a Mac straight out of the box.

## Why a thumbstick

I've used a mouse for as long as I could hold one, and I have a callus on my right hand from a lifetime of pivoting on the same spot. I own more ergonomic keyboards and mice than I'd like to admit, custom mechanical keyboards included. Typing is probably the thing I'm best at compared with most people: well over 120 words per minute.

My main insight is about scrolling. Rolling a wheel is the same small motion repeated thousands of times a day, for reading, watching, and getting around. Holding a thumbstick gets the same result with far less movement: push, hold, and let go when you're there.

The other change is my voice. More and more, I dictate instead of typing, including when I program. Speech-to-text is genuinely great now, and some of the best models are open-weights and run right on your own computer. The best keyboard is no keyboard. That's a little hyperbolic, but not by much, because I just don't need to type that much anymore. What's left for my hands is pointing at where the words should go, clicking, scrolling through what comes back, and nudging a coding agent in the right direction.

That's a job for one hand and a thumbstick. I first tried it with an [8BitDo Lite SE](https://www.8bitdo.com/lite-se/), a small Bluetooth controller designed for gamers with limited mobility, paired with [Recontrol](https://recontrol.danneu.com/), a free Mac app that turns any gamepad into a mouse and keyboard. It's a great, inexpensive combo, and if you have a controller in a drawer, it's the easiest way to try this. The Proteus took the idea further, because I could shape the controller itself around my hand.

## Built to be taken apart

Mine is the [Proteus Builder](https://link.amazon/B0fV9rfmP), the compact one-handed kit. You get the power cube, a thumbstick cube, and snap-on ABXY, d-pad, and menu buttons. You can rearrange the blocks while the controller is switched on, shifting the stick until it lands under your thumb and placing each button right where your fingers fall.

Byowave sells a few kits. The full [Proteus Controller Kit](https://www.amazon.com/dp/B09F9CHH5J) comes with more blocks for bigger builds, but the Builder covers everything I need. Price matters too. The Builder launched on Amazon at [$150](https://byowave.com/blogs/community/byowave-brings-limited-edition-proteus-controllers-to-amazon-with-lithos-and-neonpixel-collections-1), which is a lot to spend on a curiosity. When I wrote this, it was $33.73, and at that price it's an easy decision. Prices move around, so check the current one.

![The Builder's cubes with the d-pad and ABXY buttons, next to its 3D-printed hand rest](docs/builder-blocks.jpg)

<!-- Add a photo of your own Proteus here:
![My Proteus Builder](docs/my-proteus.jpg) -->

Even the small details say "change me." Mine came with the [Neonpixels](https://link.amazon/B0fV9rfmP) set of snap-on pixel-art caps for the unused faces. It's a modest touch, and it tells you how to treat the device: make it yours.

The Builder also ships with a 3D-printed hand rest, and some people criticize it for not being molded plastic. To me, that's part of the charm. Byowave prototyped the whole controller on 3D printers and [publishes 3D models](https://byowave.com/collections/3d-printed-parts) so you can print your own shells and stick caps, like the [Builder Shell](https://byowave.com/products/builder-shell-universal) that works in either hand. The community makes its own too, including this [pilot stick base](https://www.printables.com/model/1129428-pilot-stick-base-for-byowave-proteus-controller) that turns it into a flight stick. The hand rest in the box is a starting point, not the final word. I don't use mine at all. As for the controller itself, the cubes, stick, and buttons all feel solid and precise.

That philosophy goes back to [the beginning](https://byowave.com/). Co-founder Eibhlin O'Riordan has [Ehlers-Danlos syndrome](https://en.wikipedia.org/wiki/Ehlers%E2%80%93Danlos_syndromes), which made standard controllers hard to use with one hand. When her friend Brandon Blacoe began 3D-printing prototypes in 2020, every tester they met wanted a different layout. So they stopped trying to design one perfect shape and built a controller you can remix into your own.

## Software crafted with the same care

Small hardware companies usually pour their energy into the object and ship whatever bare-minimum software they have to. Byowave is an exception. You can tell they cared a lot about both the hardware and the software, which have a polish you rarely see from a small team.

The [configurator](https://proteusapp.byowave.com/proteus) lives in the browser. Open it in [Chrome](https://www.google.com/chrome/), plug the controller in with its charging cable, and your exact physical layout appears as a lit, animated 3D model that updates as you rebuild it. From there you can remap every button and stick, tell a sideways-mounted stick which way is up, add a second layer of inputs, record macros, pick an LED color, switch modes, and update the firmware. It runs the same on Mac, Windows, and Linux, and it's a pleasure to use.

![The configurator's welcome screen](docs/configurator-start.png)

![Setting which way is up for the stick, in the configurator](docs/configurator-stick.jpg)

By default, the Proteus ships in Xbox-style gamepad mode. Because it's [officially licensed for Xbox](https://byowave.com/products/proteus-builder-aurora-series), it shows up on Windows, Xbox consoles, and the Steam Deck as a standard Xbox controller with nothing to install.

Linux gets rare first-class treatment too. The Proteus has official support inside the Linux kernel, listed by name in the [Xbox controller driver](https://github.com/torvalds/linux/blob/master/drivers/input/joystick/xpad.c#L418), so gamepad mode works natively on Linux 6.16 and later.

What first unlocked the Proteus for me is **HID mode** ([Byowave's guides](https://byowave.com/pages/proteus-controller-guides) cover it). Switch it on and the controller presents itself to your computer as a plain keyboard and mouse, with your mappings stored on the controller itself. You can plug the dongle into any machine and get your one-handed mouse and keyboard with zero software installed. That works the same on Windows, Linux, and Mac, so the mouse part of this story isn't Mac-only. Proteus Mac, below, is my extra layer on top for the Mac.

Byowave keeps sharpening the firmware, too. A recent update made input response [up to 7× faster](https://byowave.com/blogs/community/proteus-controller-firmware-update-up-to-7x-faster-input-response), averaging around 10 ms. On a pointer, you feel that right away: the cursor stops trailing your thumb and sticks to it.

![Remapping the Builder in the configurator](docs/configurator-remap.jpg)

![Byowave's configurator in Chrome on my Mac, showing my build in 3D](docs/configurator-mac-chrome.png)

*Product photos and earlier configurator images: Byowave. For a closer look at the configurator, see [Jacek Fedoryński's write-up](https://blog.jfedor.org/2026/02/byowave-proteus-controller.html).*


## What mine does

| Button | Does |
|---|---|
| Stick | moves the pointer, or scrolls |
| Stick click | switches between pointer and scroll |
| X / Y | left click / right click |
| Space | starts my dictation app |
| Down | Enter |

Here's a normal minute at my Mac. I point at a text box, click, press the dictation button, say what I want to say, and tap Down to send it. Then I click the stick to switch into scroll mode and read the reply. An entire back-and-forth with one hand and my voice, without ever reaching for the keyboard.

## Remixing the software: my Mac app

To get thumbstick scrolling, custom layers, and full button remapping on macOS, I built **[Proteus Mac](https://github.com/gourneau/proteus-mac/releases/latest)**, a free, open-source Mac menu bar app (signed and notarized for macOS 26+). I built it with Anthropic's [Claude Code](https://claude.com/claude-code), and I'm proud of how it turned out. There are no drivers to install, just one or two standard macOS permissions that the app walks you through.

Proteus Mac works with the Proteus straight out of the box. The controller ships in Xbox-style gamepad mode, and the app reads that mode directly: plug in the dongle, open the app, done. No Byowave account, no configurator, and no settings to change. HID mode (keyboard and mouse, with mappings stored on the controller) works too, and the app shows which mode it's in. Byowave's web configurator stays completely optional.

- **Layers.** One button cycles through layers (or holds the next one), and each layer decides what the stick does: move the pointer, scroll, adjust volume, switch apps and windows, or move between Spaces. Layers can also sit outside the cycle on their own hold or press button, and each one can carry its own button mappings.
- **Scrolling that matches your thumb.** Nudge the stick and the page creeps. Push it to the edge and it flies, picking up speed the longer you hold it. It runs in step with your display's refresh rate, with Smooth wheel, Trackpad, or Classic wheel styles, optional glide, and a small Liquid Glass scroll badge. Pointer lock hands right back to your regular mouse or trackpad, and several of these scrolling ideas are borrowed (and credited) from [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix).
- **Remap anything.** Turn any button into a click, a key or recorded shortcut, a macOS action like Mission Control or switching Spaces, a jump to another layer, or one of mouse buttons 6 to 32. Because no ordinary mouse has those buttons, they make clean shortcut triggers. Unmapped Proteus keys are blocked by default so you don't get stray letters or beeps.
- **Point and press.** Click Detect, press any button on the Proteus, and the app learns it automatically. You never have to guess what key code it sends. The Overview page also shows a live stick preview and a connection card for your dongle and controller.
- **Fun stats and shareable setups.** It keeps a private, on-Mac tally of how far you've scrolled, converted to real distance from your display size in metric, US units, or fun units from bananas to marathons, plus time spent scrolling, layer switches, and more. You can export your setup as JSON to share, and the app handles updates from GitHub on its own.

![Layers in Proteus Mac](docs/settings-layers.png)

The **Controller** page shows your battery: a rough level wirelessly in gamepad mode, or a percentage with the USB cable plugged in. Over the USB cable, it also reads your build straight from the controller, block by block, and lets you change the light color. The light can't be changed over the dongle, and the power cube's ring stays blue to show it's connected.

![The Controller page in Proteus Mac, showing the build read from the controller](docs/settings-controller.png)

![Stats in Proteus Mac](docs/settings-stats.png)

**Want to build your own tools?** [PROTOCOL.md](https://github.com/gourneau/proteus-mac/blob/main/PROTOCOL.md) in the repo documents how the Proteus talks over USB, covering gamepad mode, the configurator protocol, and reading the build layout.

**Where it started.** Before I built the app, I did all of this with [Karabiner-Elements](https://karabiner-elements.pqrs.org/). That [configuration](https://github.com/gourneau/proteus-mac/blob/main/karabiner/proteus-scroll-toggle.json) is still in [my repo](https://github.com/gourneau/proteus-mac): one button toggles the stick between pointer and scroll wheel, and X, Y, Space, and Down become clicks and Enter. If you already use Karabiner and would rather not run custom software, it's a good way to go. Just use one or the other, not both.

## A few things I learned

- **Plug in the charging cable to use the configurator.** If you connect over the dongle in HID mode, Chrome reports "No compatible devices found," because [WebHID](https://developer.mozilla.org/en-US/docs/Web/API/WebHID_API) blocks websites from accessing keyboards and mice. Over the cable, the configurator connects immediately.
- **macOS has no driver for gamepad mode.** On its own, macOS ignores the Proteus in Xbox-style gamepad mode; Proteus Mac talks to the dongle directly instead.
- **Want to use it for games on a Mac?** There are a few routes, though I haven't tested them and they'll likely need small tweaks (the kind an AI agent handles well): [SDL3](https://github.com/libsdl-org/SDL) built with libusb already knows the Proteus ([gip-pad](https://github.com/patodois/gip-pad) shows how), [macgip](https://github.com/leetrout/macgip) is a macOS driver for Xbox-protocol controllers that would need the Proteus's device ID added, and [HID Remapper](https://www.remapper.org/) handles the translation in hardware. The repo also has an [Xbox/GIP mode thread](https://github.com/gourneau/proteus-mac/issues/1) and notes on [controlling other Macs from one Proteus](https://github.com/gourneau/proteus-mac/issues/2).
- **Watch Karabiner around your other keyboards.** If you go the Karabiner route and remap keys in macOS System Settings, configure Karabiner to ignore your regular keyboards. The [rule in my repo](https://github.com/gourneau/proteus-mac/blob/main/karabiner/devices.json) already does.

## Computers are personal again

There's a bigger reason I'm so taken with this little controller.

I've been building software since I was a kid, for more than 20 years. Working with Claude Code, the speed at which I can now turn an idea into something real is staggering, and honestly beautiful. It isn't effortless, because you still have to test and steer. Yes, it has changed my profession, and it won't change back. For me personally, it's a huge win.

What excites me most is what it does to the economics of making things. Building something used to make sense only if enough people wanted it. Now the cost of creation has dropped so far that an audience of one is big enough. You can build exactly the tool you need, tune it to your habits, and keep adjusting until it fits you perfectly. Computers get to be personal again.

That goes far beyond a menu bar app. Things that used to be economically unthinkable are turning real. Paul Conyngham, a tech entrepreneur with no biology background, [used ChatGPT and AlphaFold to design an mRNA vaccine protocol](https://x.com/paul_conyngham/article/2036940410363535823) for his rescue dog Rosie's cancer, which [caught Demis Hassabis's eye](https://x.com/demishassabis/status/2033010713413754987).

The Proteus is the physical version of that idea: a controller with no fixed shape, built around one hand at a time. Proteus Mac is the software version, and I'm happy to add it, open source, as my small celebration of the era we're in.

## Why it stays on my desk

Every other mouse and keyboard I own was finished the day I opened the box. The Proteus never quite is, in hardware or in software, and that's the best thing about it.

Byowave is a small company, so I bought a spare, just in case. Even in the worst case, mine keeps working: the mappings live on the controller, HID mode needs no software, and Proteus Mac and the USB protocol docs are open source. But I'd much rather they thrive, and the best way to help with that is to try one.

**[Get the Proteus Builder on Amazon](https://link.amazon/B0fV9rfmP)**

More reading: [Byowave](https://byowave.com/) · [3D-printable parts](https://byowave.com/collections/3d-printed-parts) · [How Proteus Mac works](https://github.com/gourneau/proteus-mac/blob/main/HOW-IT-WORKS.md) · [USB protocol docs](https://github.com/gourneau/proteus-mac/blob/main/PROTOCOL.md) · [Jacek Fedoryński's hardware deep dive](https://blog.jfedor.org/2026/02/byowave-proteus-controller.html) · Can I Play That? reviews of the [Builder](https://caniplaythat.com/2026/03/31/byowave-proteus-builder-accessibility-review/) and the [Controller Kit](https://caniplaythat.com/2026/03/30/byowave-proteus-controller-kit-v2-accessibility-review/)

---

*As an Amazon Associate I earn from qualifying purchases.*
