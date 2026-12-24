# Credits and provenance

The shell began with **[Wrayth](https://github.com/bowenbride/wrayth)** by **bowenbride**, a Quickshell desktop for Hyprland. Its GPL-3.0 license, source notices, design document and Chakra Petch OFL notices are retained. This repository is fh1m’s adapted robotics workstation, not a claim to have authored Wrayth from scratch.

| Project | Role | License / attribution |
|---|---|---|
| Wrayth | Starting shell, deck, visual language, helpers, lockscreen | GPL-3.0; `docs/upstream/wrayth-LICENSE` |
| Hyprland | Compositor, Lua bindings, window and workspace control | Upstream BSD license; dependency |
| Quickshell | QML surfaces, D-Bus integrations, capture and IPC | Upstream LGPL/GPL licensing; dependency |
| spotify-player / aome510 | Patched native Spotify Connect player | MIT; `vendor/spotify-player/LICENSE` |
| librespot | Native Spotify streaming underneath the player | Included dependency licenses; see Cargo.lock |
| Plippo/asus-wmi-screenpad | UX581 ScreenPad brightness support | External driver; install from its own upstream |
| KDE Connect, Tailscale, Termux, Syncthing | Phone control, private transport, commands and sync | External dependencies; each project retains its own license |
| [Lan Mouse / feschber](https://github.com/feschber/lan-mouse/tree/v0.11.0) | DTLS input sharing, with maintained local patch in `pc/den` | GPL-3.0; pinned upstream revision in the Den guide |
| PipeWire, WirePlumber, BlueZ | Audio graph, policy and Bluetooth | External dependencies |
| Chakra Petch | Bundled accent font | OFL; bundled `OFL.txt` |
| Zed Mono, Iosevka / Nerd Fonts | Text and glyphs | Installed separately; retain upstream font licenses |

Desktop screenshots show fh1m’s actual setup. Wallpaper references: [main](https://wallhaven.cc/w/w5q8px), [ScreenPad](https://wallhaven.cc/w/6lqvql). The original artwork belongs to its creators and is not redistributed here. Inherited wallpapers have been removed from the current distribution. The optional Digital Den signal field is generated locally from the selected profile colors.

**Night Dive** is an original Blender-rendered interpretation of a SAUVC practice pool. It adapts the gate, navigation flare, drums, target mat, localization flares, and surfacing square from the [SAUVC 2027 rulebook](https://sauvc.org/rulebook/). The vehicle poses use the earlier Mongla CAD with a finish inspired by [Team Compasless’s pool footage](https://fh1m.me/notes/mongla-water-tests/). The build ships rendered plates, alpha mattes, and illustration motion data for the ScreenPad’s route and depth view. The private source model and reference video stay outside this repository. [Asset packer](scripts/render-mongla-night-dive.py)

**Mongla in Blue** is original, non-generative artwork for the Den. The vehicle was rasterized from the local STEP assembly with OpenCascade and OpenGL, then composed with drawn chart graphics and typography. The palette follows the project’s nautical charts. The published assets are finished JPEGs. Historical captures may show earlier artworks. [Mongla project](https://compasless.github.io/arati_ws/)

The custom setup, experiments and documentation were developed by fh1m with coding assistance. Hardware findings are observations on Arete and Homie, not upstream promises. Original source notices are retained rather than replaced.

The Digital Den hoodie avatar is an original AI-assisted illustration generated
with OpenAI image generation at the author's request. It is a fictional stand-in,
not a portrait. The sprite sheet and typing loop are in `docs/assets/digital-den/`.
Screenshot windows show actual public applications; composition and provenance
are documented in `docs/digital-den/GALLERY.md`. Mongla's calibration source is
referenced at a pinned public revision; its full source is not vendored here.
