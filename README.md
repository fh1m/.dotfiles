<div align="center">
<h1>Digital Den</h1>
<p><strong>A Linux cockpit for building robots, studying the hard parts, and picking up where I left off.</strong></p>
<img src="docs/assets/digital-den/den-after-dark.webp" alt="Original illustration of the Digital Den after dark, with a dual-screen laptop, pink canopy wallpapers and Zondo at the desk" width="100%">
<sub>After Dark · original Codex ImageGen illustration. Live desktop captures appear below.</sub>
<p><a href="#the-desk">The desk</a> · <a href="#a-robotics-run-from-idea-to-receipt">Robotics</a> · <a href="#noesis--study-with-a-paper-trail">Noesis</a> · <a href="#the-desktop-while-work-is-running">Desktop</a> · <a href="#after-hours">After hours</a> · <a href="#install-and-verify">Install</a></p>
</div>

I’m **fh1m**. I build underwater robots. This desk is where a suspicious IMU reading turns into a plot, a reproducible test, and occasionally a long evening. **Arete** comes with me. **Homie** handles longer builds, GPU work, and most of the drives. They run CachyOS, Hyprland, and the same Quickshell desktop. A cursor that crosses the desk can still find its way home. So can I.

## The desk

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/assets/digital-den/den-screen-map.webp">
  <img src="docs/assets/digital-den/den-screen-map.gif" alt="Animated connector map. Arete drives its OLED, ScreenPad and an HDMI monitor. Homie drives its DisplayPort and HDMI monitors." width="100%">
</picture>

| Node | Role at the desk | Hardware |
|---|---|---|
| **Arete** | Portable editor, lab notebook, capture and desk input | ASUS ZenBook Pro Duo, i7-9750H, Intel display path, RTX 2060, OLED and touch ScreenPad |
| **Homie** | Long jobs, simulation, native NVIDIA work and storage | Ryzen 5 3600X, GTX 1660 SUPER, five drives, two external displays under CachyOS |
| **Spock** | Small ARM node for reachable services and hardware experiments | Raspberry Pi 4B, 8 GB |

The display map follows connector ownership. Each computer has its own coordinate system, and either can keep working when the other is away. The ScreenPad keeps its utility workspace, so it can show a gauge or a run receipt while the main screens change workspaces. Each host derives its accent from its own wallpaper. The terminal keeps a black base. [Hardware and display history](docs/digital-den/HARDWARE.md) · [Gallery and capture provenance](docs/digital-den/GALLERY.md) · [Spock deployment plan](docs/digital-den/SPOCK-PLAN.md)

## A robotics run, from idea to receipt

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/assets/digital-den/den-workflow.webp">
  <img src="docs/assets/digital-den/den-workflow.gif" alt="Four animated stages: select a reviewed task on Arete, run it on Homie, inspect the receipt, and save the evidence in Noesis" width="100%">
</picture>

A camera pipeline can boast good throughput while feeding the controller old frames. In [Mongla](https://github.com/fh1m/mongla_ws), a ROS 2 underwater autonomy stack, the useful metric was frame age at consumption. The [frame-age write-up](https://fh1m.github.io/notes/the-frame-age-problem) explains what changed once the queue got an instrument panel of its own.

1. **Pick up the project.** `sensei-dev open` finds the host or Distrobox environment and resumes the project’s tmux window. Alacritty is the viewport. Neovim brings the file tree, language servers, debugger, tests, and Git review to the runtime that can resolve the project’s dependencies.
2. **Pick the machine.** Engineering presents the reviewed task and its arguments. The runner validates the request again on the chosen host. A failed connection leaves the launch unresolved on that host.
3. **Read the receipt.** A finished job records its revision, inputs, exit code, and artifacts. A lab run can also save measured values, units, and a baseline. A passing test tells me which test passed. The plot still gets a vote.
4. **Keep the evidence.** Capture can attach a screenshot and a bounded log excerpt to a run. Noesis can link that evidence to a question, a mistaken prediction, or a practice attempt worth revisiting.

![Live Arete desktop showing an isolated optical-flow terminal fixture over the desk wallpaper](docs/assets/digital-den/den-oled-live.webp)

*Live shell capture with a disposable optical-flow fixture.*

```mermaid
flowchart TD
    UI["Launcher · Engineering · ScreenPad"] --> Registry["Reviewed actions and explicit host"]
    Registry --> Arete["Arete · host or Distrobox"]
    Registry --> Homie["Homie · build or evaluation"]
    Arete --> Receipt["Private run receipt"]
    Homie --> Receipt
    Receipt --> Study["Noesis · notebook and evidence"]
    Receipt --> Zondo["Zondo · curated result or failure"]
```

Task definitions carry exact arguments, declared inputs, and resource limits. Changes to a trusted task invalidate the old approval. Hardware passports associate known devices with a project and diagnostic procedure. The ROS graph view reports what it observed. An explicit MCAP capture adds topic, duration, and size bounds. Each GPU belongs to its host, so dispatch picks a machine with the capabilities the job needs. [Engineering and action registry](docs/digital-den/ENGINEERING.md) · [Editor](docs/development.md) · [Robotics environments](docs/robotics.md)

## Noesis · study with a paper trail

A lecture can be watched, a derivation attempted, and a skill demonstrated. Noesis tracks those events separately. Zotero holds bibliography, Obsidian holds durable reasoning and handwriting, and Notion holds connected plans and scheduled work. Noesis brings the pieces together while preserving their owners. University planning uses a versioned UIU curriculum and calendar. Enrollments, grades, and waivers come from private academic records.

| Journey | What I can return to |
|---|---|
| Paper → derivation → experiment | Source, assumptions, the notebook, runnable code, and the observed result |
| Course → lecture → assignment | Independent unit progress, deadlines, a handwritten page, and earned credit when recorded |
| Problem → hint → retry | Three distinct events, including the help I used and what I later solved independently |
| Study block → review | The planned work, what I actually did, and a prompt for reconstructing it later |

The pen opens a scratchpad for quick work and preserves ink as an artifact. Across displays, one view can hold the source while another holds the notebook. Shared vault replicas make work available on both hosts. Backups serve recovery when replicas disagree or a disk fails. [Learning system](docs/learning-system/README.md) · [Noesis visual walkthrough](docs/learning-system/ui-gallery.md) · [Pen and display mapping](docs/digital-den/PEN-AND-PRESENCE.md)

<img src="docs/learning-system/assets/dijkstra/independent-changed-problem.png" alt="Native Noesis practice view showing a disposable Dijkstra transfer exercise with a changed destination" width="100%">

*A disposable Dijkstra exercise in Noesis. The retry preserves the original attempt and tests transfer to a changed problem.*

## The desktop while work is running

![Live Arete ScreenPad console showing the mode rail, direct system controls, CPU, RAM, output and battery gauges, a network trace and the current project](docs/assets/digital-den/den-screenpad-console-live.webp)

*The current ScreenPad console in System mode. Display chrome and connection status are cropped.*

<table><tr><td width="47%"><img src="docs/assets/digital-den/den-system-live.webp" alt="Live Arete System panel with quick actions, hardware and Den tabs, audio and display levels"></td><td width="53%"><img src="docs/assets/digital-den/den-monitor-live.webp" alt="Live Homie telemetry showing CPU, memory pressure and GTX 1660 SUPER GPU"></td></tr></table>

| Surface | What it owns |
|---|---|
| **ScreenPad console** | A full-display touch console with Normal, Simulation, Coding, Hardware, and Drawing contexts. It remembers its project, reuses an existing project pane, and yields the display to fullscreen work. |
| **Workspace rail and switcher** | Windows across local monitors, active placement, and the distinct ScreenPad utility workspace. |
| **System → Den** | Cross-host services and recovery controls. A known exit from input sharing matters more than a clever edge transition. |
| **Code badge** | GitHub and provider usage views with distinct accounts, observed limits, and stale readings. |
| **Sound studio** | Hardware routes, per-app streams, microphones, and playback from Homie through a selected Arete output. |
| **Hardware and radio** | A device passport for engineering gear and a receive-only bench when a compatible RTL-SDR is attached. |
| **Backup and sync** | Versioned snapshots, mounted-target checks, restore receipts, and separately scoped file replication. |

| Get there | Keys |
|---|---|
| Focus the daily shell / start an independent one | **Super+Enter** / **Super+Shift+Enter** |
| Toggle the ScreenPad console | **Super+Ctrl+I** |
| Open Engineering | **Super+Ctrl+E** |
| Switch workspaces and windows | **Super+Tab**, then **F6** to change the display filter |
| Capture an area to disk and clipboard | **Super+Shift+S** |
| Locate the cursor / bring it home | **Ctrl × 2** / **Ctrl × 3** |
| Release input capture | **Ctrl+Alt+Esc** |
| Look up bindings in the Field Guide | **Super+F2** |

Blur and short transitions give widgets a place in the desktop. The ScreenPad digitizer and display engine occasionally remind us that polish is also a driver problem. The display editor arms a rollback before changing a layout. [ScreenPad setup](docs/installation.md#arete-screenpad-plus) · [Input recovery](docs/digital-den/README.md#input-recovery) · [Graphics recovery](docs/digital-den/GRAPHICS-RECOVERY.md) · [Radio](docs/digital-den/RADIO.md)

<details>
<summary>What happens when the desk stops cooperating?</summary>

| Failure | What remains usable | Where to inspect |
|---|---|---|
| Homie drops off the network | Arete’s editor, local tools, and existing work. A remote job has an explicit host and can be reconciled from its receipt after reconnect. | System → Den and Engineering jobs |
| The browser or terminal closes | Persistent tmux work and separately launched jobs keep their owners. | Project picker and run receipts |
| A display layout makes the controls unreachable | The display editor’s rollback worker can restore the last layout after its confirmation timer expires. | Displays and the graphics recovery guide |
| A verse has no timing for this recording | Focus can still show the artwork and metadata. The Lyrics view can show plain text when available or use an existing local LRC file. | Listening Room and Lyrics view |
| A backup volume disappears or fills | The mount and reserve guards refuse the write, and the previous snapshots remain available. A restore check gives the next backup run something concrete to prove. | Den backup status and recovery ledger |

</details>

## After hours

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/assets/digital-den/zondo-field-reading.webp">
  <img src="docs/assets/digital-den/zondo-field-reading.gif" alt="Illustrated Zondo reading reel with Shannon on frame freshness, Bourdain on clean handoffs, and West on a calmer room" width="100%">
</picture>

**Zondo** is the desk companion. He reads, sketches, delivers job results, and can turn a disconnected board into a small, useful interruption. One desktop at a time owns his presence. Quiet mode and fullscreen work get priority. His conversation pane uses the Den’s scoped chat path, and an explicit approval keeps a memory. If nobody broke anything, he may go and have tea. This is also a valid state for a computer.

The guest reel is original commentary. Zondo’s guest reader links sourced excerpts and longer reading back to their authors. His jokes about stale frame queues are his own. [Zondo’s controls, privacy, and memory](docs/digital-den/ZONDO.md) · [Guest sources](docs/digital-den/SENSEI-GUESTS.md)

**Listening Room** gives the cover one side and scrolling lyrics the other. Timed lines follow the playback clock. Focus leaves a small clock visible and brings transport back on hover. When a provider only has plain text, the room can keep looking for a timed copy of the same recording. The wider media center gives Spotify, YouTube and Twitch dedicated views. Their availability follows the underlying account, player, and provider. [Listening Room](docs/digital-den/MUSIC-LISTENING-ROOM.md) · [Media Center](docs/digital-den/MEDIA-CENTER.md) · [Audio routing](docs/audio-and-spotify.md)

## Install and verify

Choose `zenbook`, `pc`, or `generic` to match the hardware. Preview first. The installer saves replaced configuration under `~/.local/state/dotfiles-backups/` and preserves machine-local state managed by the desktop.

```sh
git clone https://github.com/fh1m/.dotfiles.git ~/.dotfiles
cd ~/.dotfiles
python3 scripts/install.py --hardware generic
python3 scripts/install.py --hardware generic --apply
bash scripts/build-native.sh
python3 scripts/doctor.py
```

| Where to look | What is there |
|---|---|
| [`home/`](home/) | Portable shell, compositor, editor, widgets and CLI helpers |
| [`profiles/`](profiles/) | Hardware overlays |
| [`pc/`](pc/) | Homie provisioning, storage, and boot notes |
| [`docs/digital-den/`](docs/digital-den/) | Operating guides, design decisions, and field verification |
| [`tests/`](tests/) | Contracts for installation, routing, jobs, presentation, and recovery |

```sh
python3 scripts/test-install.py
python3 -m pytest -q tests
```

The public repo contains configuration and curated examples. Accounts, pairing credentials, research, actual clipboard history, and study records stay with the machines that own them. Automated tests cover the software contracts. The validation log distinguishes those from physical checks such as display handoff and input recovery. [Install guide](docs/installation.md) · [Validation ledger](docs/digital-den/VALIDATION.md) · [Homie boot checks](pc/BOOT-EXPERIENCE.md) · [Older gallery](docs/gallery.md)

**Night Dive** follows a small Mongla-inspired vehicle out of the mangroves, through a survey gate, and back to Homie’s dock. The ScreenPad has its own wide survey view. Each scene is a drawn background with a small animated vehicle layer. [Mangroves](home/Pictures/wallpapers/sensei/night-dive-mangroves.jpg) · [Survey](home/Pictures/wallpapers/sensei/night-dive-survey.jpg) · [Dock](home/Pictures/wallpapers/sensei/night-dive-dock.jpg) · [Mongla project](https://compasless.github.io/arati_ws/) · [Artwork and licenses](THIRD_PARTY.md) · [Workflow animation source](scripts/render-den-workflow.py)
