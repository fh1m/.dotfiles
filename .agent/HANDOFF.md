# Digital Den reliability — continuation

## Authority and boundaries

The current repair audit is `docs/digital-den/AUDIT-2026-11-27.md`.
PR #58 is merged at `d51f5b438862a29c19bae6a2ac75ba82d269ff9b`.
It preserves unrelated uncommitted Noesis/Hermes/Spock work; do not reset,
blanket-stage or silently publish that work. The local development branch is
still `feat/zondo-hermes-den`; repair publication used
`fix/digital-den-reliability`. Do not rewrite either branch.

## Applied and verified

- Scoped deployments on both desktops; canonical `.local` host identities and
  pinned SSH identities, without DHCP/static-address changes.
- Watcher/child ownership, event-driven workspace state, truthful health,
  bounded jobs, backup integrity/restore checks, privacy and clipboard recovery.
- Actual Mesa allocation failure and Qt failed-commit freeze reproduced, then
  repaired through stamped private library prefixes, not distro replacement.
- Separate cursor THP policy supported by a same-workload allocation comparison;
  no global allocator, THP or compute-policy change.
- Native decoded-video handoffs across every currently connected output.
- Protected input/cursor/clipboard services retained their identities during
  final main-shell graphics adoption.
- Final PR workflow: 665 passed, 14 environment-specific skips, 57 subtests;
  install-safety passed. Hosted CI is not physical desktop acceptance.
- Fifty-three issues closed with per-issue verification receipts. #2, #3 and #6
  deliberately remain open pending extended memory/survival observations.

## In progress: do not claim 24-hour completion

The first finite samplers were interrupted by the 28 November OOMd event.
Keep their partial evidence; do not report a completed 24-hour observation.
Start replacement independently supervised cohorts after the final activation,
with PID plus process-start ticks as identity. A deployment/restart resets the
uninterrupted-survival clock for that role.

Analyze completed samples for cold/1h/8h/24h PSS, swap, THP, CPU, descriptors and
PID survival; record workload/topology. Distinguish retained memory from live
allocations and swapped pages from a leak. Preserve prior observations rather
than merging incompatible cohorts. If an observed defect requires another
restart, document it and restart the relevant acceptance clock.

Private raw evidence, cores, logs, samples and rollback manifests belong in the
machine-local audit state, never this repository. Locate the existing private
continuation receipt before resuming; do not start duplicate samplers.

## Follow-up verification

A permanent opt-in native wallpaper-allocation regression was added after PR #58.
It exercises the actual production component in an isolated software Qt runtime:
original source exceeds the memory boundary (178.04 MiB peak RSS); repaired source
passes on both hosts. Hosted acceptance belongs to the follow-up PR record.
It does not launch a second live desktop, copy credentials or touch user content.

The user explicitly approved a fixed-path read-only rootfs helper after an
actual backup found unreadable root-owned SDK files. The reader is inode-pinned,
root-owned and limited to inspect/export; no general passwordless sudo or saved
password. The ordinary user backup includes a private atomic archive only after
successful preparation. See `docs/digital-den/PROTECTED-SDK-BACKUP.md`.
Actual primary backups now succeed on both hosts and the current Homie checkpoint
has been copied to Arete. Actual off-device restoration verified the archive
checksum and a protected member's content, mode and numeric UID/GID. The temporary
restore was removed; archive creation was not substituted for recovery proof.

The former 80 GiB peer-copy admission threshold was reconciled with the measured
56 MiB source repository: 80 GiB remains the working-space warning target,
20 GiB is the hard copy floor, and reserve checks remain active. No user data
was deleted. Preserve that explicit distinction in future changes.

## Requested subsequent phase

The user clarified that background observations must not stop unrelated audit
or implementation work. They still gate the corresponding issue closures, not
the whole project. Systems and visual source-audit lanes are running in the
background; a failed image-bound visual context was replaced without changing
provider. Exact coverage is incomplete and must remain explicit.
Account for every repository code file/line and verify actual Arete/Homie
behavior rather than trusting docs. The native todo list retains the full scope:
boot/resources, detailed visual parity
(including Homie's cursor), stale/hard-coded state, multi-account Codex controls,
current supported Claude usage, badge/Nerd Talk, drives and bidirectional file
access, existing audio/input/clipboard/sync, justified two-host capabilities,
Linux ecosystem research, issue-backed repairs and verified final PRs.
GTK themes, application icons and cross-host UI/UX coherence are explicitly
included. The broad audit has not been completed.

## Account audit checkpoint

A bounded source/native slice opened #61 (Codex multi-account lifecycle), #62
(Claude quota authority/freshness) and #63 (account-response ownership).
Unmodified production `CodeDesk.qml` reproduced `selected=second` while
`shown=default` in an isolated native runtime with controlled external responses.
The request-ownership fix is implemented and activated on both desktops. Seven
native regressions cover discovery order, account switching, date ranges,
removal, closure/reopen, provider changes and mismatched replies. The original
source fails the discovery regression. First live discovery and screenshots were
checked on both hosts; a synthetic invalid selection also distinguishes the
loaded fix from the old controller.

The main shell disables hot reload. Copying files was not activation: a live
probe caught old behavior until the existing supervisors replaced only the main
shells. Input, cursor and clipboard service identities/restart counts remained
unchanged. Preserve the recorded observation boundary rather than calling the
new main processes the same 24-hour cohort. `code.page` also now uses the central
monitor-aware open route rather than assigning the global dropdown name directly.

The Codex multi-account backend is integrated and activated. Five existing Arete
contexts and Homie's native profile returned real limits. Monitoring add/remove
does not alter sign-in or active-account selection; cancelled/removed generations
cannot repopulate the current view. Nineteen Bun regressions passed.

Native Claude `/usage` now succeeds through the pinned CodexBar CLI, explicitly
using its CLI source and a user-approved isolated probe directory. There is no
model prompt, cookie import or credential copying. The new `claude_quota.py`
adapter and `sensei-code` cutover were exercised against the real account:
identity matched, subscription windows were returned, and transcript analytics
were not loaded. Source tests cover identity/organization isolation, invalid
measurements, age preservation, bounded refresh and authentication changes.
The widget cutover is deployed; Homie's provider trust/refresh acceptance remains
separate and requires interactive approval. Never copy another host's trust.
Never reintroduce saved status-line activity as current provider quota.

## Recovery

Use the audit's documented scoped fallback and retained private-prefix backups.
Do not restart input services to test shell recovery. Keep physical input and
emergency recovery independent of shell rendering. Never turn off safety
reserves or delete user history to make a check appear healthy.

## OMP crash recovery — current

The 28 November 03:13:49 interruption was **systemd-oomd** selecting the old
terminal scope under global RAM/swap pressure. There was no coredump or verified
individual allocation culprit. Do not call it a fixed Bun exception or confuse
it with the separately proven Mesa/Qt defects.

Arete's recovered main now runs in `sensei-shell.service`, independent of the
coding terminal. The real launching-unit termination smoke passed. The new
GUI helper must use transient **services**, not synchronous scopes: the actual
scope negative control lost its test app on launcher termination. The service
version survived and preserved cwd, literal arguments and ROS/CUDA paths.
Do not restart the main before checking that its cgroup contains only owned
watchers, not already-launched user applications.

The owned app, quota, UI-freshness, rollback, CPU and companion repairs are
integrated. Both main shells run in their independent `sensei-shell.service`.
The integrated native run passed 764 tests and 57 subtests, with three skips;
later companion/peer-path changes passed 45- and 40-case targeted batches.
The full source audit remains partial and #2/#3/#6 retain independent 24-hour
acceptance gates. Do not call an interrupted cohort complete.

Named LAN SSH uses `den-peer-connect` discovery with existing host-key pins;
global mDNS return-path success is NOT established on Arete. The typed operator
ping must use the explicit paired executable path: noninteractive SSH lacks
the user bin directory. Actual application presence now reports Together.
Input startup resolves/pin-checks the peer and waits for root policy readiness.
The native preflight passed without starting capture; preserve user-paused
state and independent input/clipboard service identities.

All eleven Syncthing folders reached idle/error-free on both hosts; a real
forward/reverse/deletion journey passed. Generated vendor images/rootfs are
excluded, not deleted. Homie's video replica moved to the data volume with its
former copy retained. Synchronization is not backup.

Actual native GTK3/4 windows were inspected on both hosts. GTK3's invalid
`:root` rule is removed; `Adwaita-dark` and its required `gnome-themes-extra`
asset now work on Homie as well. Keep Zed Mono/Iosevka, Kora, OLED/pink overrides
and the existing artwork. Screenshot targets must be checked against the actual
invoking output and allowed to settle, not assumed to be the primary monitor.

Zondo's location controls no longer erase reduced motion. Reduced-motion Homie
can receive a static lease; quiet/suspended gates remain. Live compositor state
verified one actor on Homie and none on Arete. Canonical roaming is now enabled;
private preimages exist. Physical drag/toss/games and long animation acceptance
remain unclaimed.

Git-AI's global Trace2 consumer wrote late into disposable test repositories.
The test-session-only event override prevents that race; ordinary development
attribution and global Git configuration remain unchanged.


Native provider safety follow-up: pinned CodexBar can auto-accept its dedicated
probe's trust prompt. `claude_quota.py` now refuses a provider process unless
that exact native profile already trusts the dedicated directory. It never
writes/copies that consent. The guarded Arete refresh succeeded; Homie has the
pinned binary installed but its real backend honestly requires approval.
Nineteen native-quota tests passed, including a harmless child that must never
launch without consent.

Actual SSHFS forward/reverse/delete and both file-manager launches passed.
The separate completed one-minute samples measured main-render CPU medians
0.30%/0.25% of one core on Arete/Homie, with final PSS158.6/358.6MiB and
swap221.8/199.4MiB. Do not report those as total-desktop CPU or a long soak.

The final intended-source export passed 764 tests, 57 subtests and three skips
in 151.98 seconds, independently of original Noesis/Notion working changes.
Homie Hacker News also loaded eight Show/eight Ask items through its native UI.
Two Homie-only Bluetooth commits are preserved at
`refs/remotes/homie-reviewed/main`; their full three-component delta is already
retained by canonical source, with its additional corrected power-action label.
Reconcile history without resetting Homie's checkout or including unrelated WIP.

PR #65's first CI run found nine Qt-query fixture timeouts on the clean runner.
The supervisor now discovers `qtpaths6`, Arch's explicit Qt6 path, then `qtpaths`;
fixtures model the query protocol independently. Thirteen selection cases passed.
Both actual supervisors completed version-mode smoke at Qt 6.12.0 after scoped
deployment without main-shell restarts. The original ABI safeguards remain.

## Post-merge companion/session follow-up

PR #65 merged at `75dcf82`; #68 at `7289d8d`; #70 at `2cec54b`.
Issues #61/#66/#67/#69 are closed. The effects follow-up (#71) remains separate
from original unstaged Noesis/Notion work.

New reproduced issues: #66 reaction-round counters survived restart; #67
companion queries forced compositor index zero even with a selected session.
The reaction initializer is shared. The existing socket-validated selector moved
to `desktop_session.py` and is reused by the launcher/operator. Two session
regressions failed before; 62 related cases pass after. Both native context-free
protocol probes work. Backend deployment restarted only `den-watch`.

The games UI defers guest configuration behind an explicit control; native
before/after screenshots verify that games no longer hide below that list.
`shell.qml` disables unsafe file-triggered reloads, so activation used only the
inspected shell services. Input, clipboard and cursor service identities stayed
unchanged. Never clear the user's input-pause marker or restart those services
as a side effect of UI deployment.

Real layout-test jobs passed on both hosts: four tests each, matching input
hashes/source commit, explicit 1 CPU/512 MiB/60s/1 MiB-log bounds. Both checksummed
JUnit artifacts were fetched privately and parsed. This is not a GPU benchmark.

The games/session export passed 767 tests, 57 subtests and three skips in
156.87s, peak1GiB/no swap. Later shell-only activations preserved the protected
input/clipboard/cursor service identities. Native mixer screenshots retain
coherent fonts/icons.
An actual 74-frame/2.43s audio-free native recording captured open/close/reopen;
observed readiness0.490/0.195/0.484s is not a percentile or global-FPS guarantee.

One final finite collector per host follows the effects activation. Its identity
and process boundary are recorded in the private final-observation manifest.
Superseded files are retained, not passed. Never poll collectors or close
#2/#3/#6 from a short sample. Physical input remains unavailable to this Wayland
harness; no actual pointer/gameplay/keyboard-traversal claim.

## Audio recovery follow-up

Issue #69: actual CLI failures were falsely reported as empty devices; native
QML also erased last-known context. New code preserves that context, blocks
stale controls, separates query/action errors and recovers without hiding failed
actions. Errors are visible above controls; semantic tab icons are explicit.
The full intended-source suite passed 773 tests/57 subtests/3 skips in157.40s,
peak1GiB/swap392KiB. Actual healthy metadata and native UI were checked on both
hosts. All audio defaults/gains/mutes/ports/profiles stayed identical; the stopped
Den route remains off. No microphone/conversation recording or audio-server
restart occurred. Protected physical-control identities remain unchanged.

## Effects and audit-memory follow-up

The audit itself retained two completed source-export buffers. Measured release
reduced current Eval PSS319.0→52.1MiB and swap281.5→21.5MiB; source/evidence files
remain. This does not identify the earlier OOM's individual allocator. Export
fixed test trees through a private index and native `checkout-index --prefix`,
not retained whole tar/BytesIO buffers. The repository index and original work
must remain independent.

#71 reproduces independent-preview gating, stolen clock ownership and malformed
timing coercion. Actual native pages on both hosts now animate two preview bands
while shown and hold zero after close. Saved preferences are byte-identical.
The picker shares the primary wallpaper fallback, and stale benchmark prose is
removed. On-demand performance IPC exposes band count/phase; no idle poll added.

Pinned suite771pass/57subtests/8skip; installed-native suite774/57/5skip,
157.37s, peak765.5MiB/swap163.5MiB. Separate opt-in app-lifetime batch3passed.
Do not aggregate duplicate cases or call these exhaustive source coverage.
Actual screenshots include a settled Homie capture, not just its entry fade.

Homie's native Claude folder-approval terminal is open. The user must approve
it interactively; no native trust was accepted or copied. Fresh Homie provider
usage and #62 remain gated. Input remains user-paused on Arete; never clear that
marker or restart input/clipboard/cursor as a side effect of shell deployment.

Separate real EGL fault acceptance: Arete3passed (allocator plus basic/threaded
swap recovery); Homie2passed/1explicitNVIDIA-DRI-skip. These checked resumed
compositor pixels, not only timers. Small dark click-through probes took under
nine seconds; neither used swap or grabbed input. Production render-loop and
effect preferences stayed unchanged. This is not a completed 24-hour soak.

## Remaining official-player launch path

#73 found a missed direct `Popen` in `spotify_control.py`, despite earlier launch
migration work. It now uses `sensei-app-run`, with explicit launch failure and no
unmanaged fallback. Real kernel/user-manager regression failed before (stopping
caller killed stand-in client), passed after on BOTH hosts. No actual client or
credentials used. Eleven related cases passed on each; full intended native
suite779passed/57subtests/0skip,160.23s,1.1GiBpeak/no swap.

Only the backend Python module was hot-deployed; do not restart renderers or
interrupt the current final observations for it. Original Noesis/Notion work
remains separate. Current paused-music resume smoke advanced actual playback,
restored exact paused position and retained queue/player service identity.
Its sub-second sample did NOT prove Zondo dancing/singing; that remains to test.

Subsequent bounded real-music verification DID observe one actor transition
into dance mode. Private audio-free native video158frames/2.93s,96×96 and its
inspected frame grid show sprite/rotation changes. Original pause/position,
ordered queue and player service/restart count restored. No broad-FPS or
physical-input acceptance claim.

#75 follows actual Node20 warnings in both PR74 hosted workflows. Checkout is
pinned to verified officialv7.0.1 SHA3d3c42e5aac5ba805825da76410c181273ba90b1,
whose action.yml usesNode24. Standard push/PR triggers only; contentsread,
persist-credentialsfalse, no unsafe-fork override. Validate in the real hosted
workflows, not source-wiring assertions. No local runtime restart required.

PR76 merged atbbed4413443c6545abe2e95755833187f7bfb21c. Push/PR workflows both
passed; all four hosted jobs have zero annotations. Both checkoutsmain match.

#77: native reproduction showed engineering receipts consumed before the card
could present. Guard now checks allowed actor, card space, guest ownership and
Den-wide DND before acknowledgement. Four native blocker/recovery/persisted-ID
cases pass on each host, isolated from actual receipts and physical input.
Only Companion.qml deployed with CAS/preimages. Existing Loader reload activated
both without restarting cursor/input, changing focus or clearing user pause.
Activation used the existing exact-config `ipc --any-display` route. The initial
test sender omitted DISPLAY/QT_QPA_PLATFORM; copying the full native graphical
environment also makes filtered IPC work. This was not a proved daemon defect;
do not restart a healthy cursor renderer to repair an incomplete sender context.
Private manifest records component activation times; long cohorts were not
rearmed. Account for that operation when interpreting resource results.

Full intended-source native acceptance for #77:788passed/57subtests/0skip,
182.17s; bounded independent test service1GiBpeak/0swap. Original WIP excluded;
the snapshot was exported through a private Git index, not retained tar bytes.
Do not confuse test-worker memory with a desktop improvement measurement.


## Night Dive art and companion palette

The pool plates and projected vehicle poses come from a shared
Blender scene in Robotics / den-sauvc-wallpaper (`ws_d5b871ff/pj_8803f211`).
Run its `components/cinematic.py` and `components/cinematic-actors.py -- --actors`
with Blender, then run `python3 scripts/render-mongla-night-dive.py RENDER_DIR`
with the resulting `out/cinematic` folder. The workspace retains the private
source model; only flattened art, cropped pose atlases and projected geometry
ship in dotfiles. Keep the installed Night Dive filenames for compatibility.

Qt Quick interpolates projected positions and blends the baked 3D poses in
premultiplied alpha via `mission-pose.qsb`. Rebuild Qt shaders with qsb and GLSL
targets `100 es,120,150`. The wallpaper honors the shell-wide reduced-motion
setting, independently of Zondo’s reduced motion on either host.

Zondo observes the generated wallpaper palette. The clipped sprite, perch,
guest listener, chat portrait and arrival surfaces share its palette shader.
Reload with `den-cursor reloadCompanion` IPC to refresh the QML graph without
restarting input sharing.

The OLED always selects the navigation scene. With no external output it
rehearses a full gate pass, clockwise turn and return. The docked run uses
the forward pass only and proceeds through launch, gate, target acquisition,
flare localization and surfacing. Arete's external output shows launch;
Homie's secondary shows acquisition and its primary shows surfacing. The
ScreenPad plots the same run's baked world-space route and depth. These
positions are illustration data and do not come from a robot or recorder.

## Den desktop maintenance

Spotify uses the local MPRIS position only while the managed player and
displayed track agree. Quiet or remotely retained state uses the control
snapshot. Keep track offsets and the explicit no-timed-lyrics states. Live
Arete playback advanced the lyric index, then the previous position and pause
were restored. Homie's stopped player reported no MPRIS metadata as expected.

The wallpaper picker separates independent per-output images from legacy
Night Dive role aliases. Manual changes also take precedence over a running
story background. Both hosts passed a temporary external override and primary
wallpaper advance, then returned to their original settings. Homie's DP-3
DDC readback changed from 100% to 98% and back to 100%. Apply the display helper
together with the bar changes. The per-host deployment rollback files live
under `~/.local/state/den-polish-*`.

Arete's protected-backup reader fails because its enrolled Jetson SDK rootfs
is absent. Keep existing backup history and the reader's safety checks. Recover
the original path or verify the relocated SDK before changing enrollment.
The installed Qt/Mesa compatibility guard rejected a stale Mesa build after
the library upgrade. It did not load the rejected build.

Homie initially failed both native visible-frame recovery probes with the
installed stock Qt because its private Qt manifest had drifted. Arete's
reviewed Qt 6.12.1 build matched all five Homie system-library hashes. The
transferred build passed both render-loop probes on Homie before restart.
Homie's previous prefix is `~/.local/opt/sensei-qt-wayland.before-den-polish-1797837768`.
Arete also passed both visible-frame probes. The Mesa allocator fixture is
pinned to 26.2.4 and skipped on the installed newer driver, so these results
cover visible-frame recovery only. Arete's Mongla repo-map timer reports
snapshot storage pressure and preserves old snapshots.

## ScreenPad rehearsal and pointer

The ScreenPad now crossfades through the same four SAUVC pool shots as the
rest of the Den. Its filmstrip highlights the current phase, with a visual
progress mark, moving course trace and synchronized depth cursor. The picture
is illustrative mission rehearsal. The companion samples one atlas tile
directly in its shader so the phone pose cannot reveal an entire sprite sheet.

The replacement Xcursor theme uses the new Sensei-Pool name to invalidate
Hyprland's old pink cursor cache. Session, Hyprland, GTK, default Xcursor and
manual input recovery all name the new theme. An application that has already
uploaded its own cursor buffers may keep those until it opens a fresh process.

Older Mongla graph snapshots were moved to a private backup directory with
the previous active index preserved. The rebuild passed the storage check,
then the native analyzer reported per-file parse timeouts. Retain the last
published index until a candidate passes. The protected SDK archive passed
its SHA-256 and Zstandard integrity checks. The live source is still missing
and is enrolled by inode, so the archive was preserved without re-enrollment.

## Den performance audit — 2026-12-21

The first slow Arete sample had about 1 GiB available, 19 GiB logical swap
use, and roughly 7.5 GiB physical zram occupancy. The active robotics test,
Prodex, browser processes, live tmux history and graph indexing all contributed
different kinds of pressure. Homie was mostly idle with about 12 GiB available.
Use `sensei-status pressure` for on-demand PSI, available memory, swap use and
the actual compressed resident cost. Unknown readings stay unreported.

A native isolated tmux fixture fed the same 36,000 lines to both settings.
History allocation fell from 32.3 to 10.8 MiB. Arete's installed tmux 3.8a also
enforced the live 12,000-line limit on an existing large pane, contrary to the
documented behavior we expected. Its retained history went from 622.6 MB to
80.0 MB without stopping its process. The user asked to preserve ongoing
work and its scrollback. The original 200,000-line limit was restored in
source and in the active sessions on both hosts. Arete's OMP journal remains
attached to its live agent process; it is separate from console scrollback.
`Alt+W` now uses the existing host-specific Chrome launcher.

Scheduled Mongla indexing now shares the desktop slice with idle CPU weight
and lower process priority. A retry finished the analyzer but correctly
refused to publish after the source changed. Keep the last consistent index,
and use the existing timer for later attempts. The backup's missing live SDK
and the long-running latency acceptance remain open.

The current Mesa 26.3.2 package passed the roleless Wayland allocation probe
against the stock EGL library. The reviewed 26.3.2 fixture observed four
injected allocation failures, EGL_BAD_ALLOC and successful subsequent swaps.
Both Qt render-loop recovery probes passed on Arete. Keep #3 open until the
long-running multi-display acceptance completes.

Private 24-hour cohorts run on Arete and Homie as
`den-desktop-soak-20261221.service`. The profiling script records process
identity, CPU, PSS, swap and descriptors. Do not combine samples across
process restarts when evaluating retention. Spock did not answer its saved
Tailscale endpoint or either documented LAN address during this pass.

The PC installer now uses the shared display helper and retains the new cursor
theme. On-demand native Claude quota refresh returned a new provider
measurement on Arete. The badge ages readings locally without making provider
requests, removes expired progress bars and rejects malformed peer timestamps.


Automatic indexing now defers if available memory is below 3 GiB or
whole-system memory stalls reach 1% over ten seconds. This protects active
work while the existing timer remains available to try later. The analyzer
peaked at 1.6 GiB with 1 GiB swap during a retry; it refused to publish
when concurrent changes invalidated the captured source.

A fresh, pinned SSH connection to Homie previously failed during multicast
name resolution while direct authenticated LAN access still worked. The
proxy now checks the current connected subnet and may use the recently
verified address when local name resolution misses. Both live watchers
reported together after verification. Input sharing remains user-paused.

The complete Homie regression run at `7fe0ac6` passed 770 tests and 65
subtests, with 61 skips. The install smoke test passed. Source parse,
repository symlink and image container checks covered the tracked files
in those formats. The first 32 minutes of monitoring observed no main
Quickshell restart on either host. Keep the entire 24-hour observation
before judging memory retention.

Homie's Syncthing was connected but could not receive files because root
free space was below its 20 GiB floor. Four unused model weights were
moved to the Storage drive with verified hashes and symlinks at their
original paths. Neither model directory is included in Homie's backup
scope. The relocation manifest is on Homie's Storage drive at
`.sensei-models/migration.jsonl`. Root free space rose from about 14 to
34 GiB. After a scoped Syncthing restart, pending files began transferring
with zero reported pull errors.

On Arete, `den-sync-catchup-20261221.service` waits for the Homie backlog
to drain and then runs an owned Documents fixture in both directions.
Before catch-up completed, a Documents fixture timed out and was cleaned up.
The catch-up log and round-trip receipt are private in the active
`den-resource-audit.*` state directory. Check those receipts before
reporting full convergence. Transfers are using the direct LAN connection.

Arete's canonical Jetson SDK path is still absent, and the previous verified
archive is retained. The daily job now records a separate
`digital-den-user-data` checkpoint in that case. It preserves the full-backup
failure status and full snapshot tag. Disposable Restic tests restored the old
full version and the new user-data version independently. Other protected
source preparation failures continue to stop the job.

Homie's backup volume was below its own 20 GiB reserve. A 9,924,348,800-byte
inactive model download fragment was copied to Storage, read back by checksum,
and relocated. Its recovery receipt is in
`.sensei-models/incomplete-downloads/migration.json` on Storage. Datasets
returned to about 27 GiB available. The reserve was unchanged.

During a real backup, a reserve check on the interactive SSH socket timed
out at ten seconds with nearly 2 MB of pending writes. A new connection per
check also failed. The dedicated reserve connection completed its first 48
checks during the same backup workload, with the slowest taking 2.506 seconds.
The setup and installed configuration now also isolate bulk SFTP from
interactive SSH. A read-only Restic query on the dedicated backup connection
found the existing full checkpoint. A read-only restore of `sync.json` from
that checkpoint matched the current local file byte for byte. The live
user-data backup runs as
`den-backup-reserve-isolated-20261221.service`; verify its final Restic
receipt before reporting a fresh checkpoint.

The first 51 minutes of the desktop observation retained the same main shell
PIDs. Arete main PSS ranged from 117 to 192 MiB and Homie's from 481 to
535 MiB. Homie's largest current main-shell anonymous mapping measured
about 46 MiB PSS in a point sample. Its current THP policy is `always`
and Arete's is `madvise`. These samples show a configuration difference
and do not attribute allocator ownership or prove long-session stability.

At 64 minutes the observed main, cursor and compositor PIDs were unchanged
on both desktops. Main Quickshell's median CPU was 6.96% of one core on Arete
and 3.43% on Homie. Its sampled PSS ranges remained 117–192 and 481–535 MiB,
respectively. Arete's main process still had about 323 MiB in swap. The
24-hour survival and long-session latency gates remain open.

Homie's remaining four Work errors were tombstones for a deleted SDK
directory whose ignored rootfs and 7,262,060,608-byte image were preserved
by Syncthing. After checking the exact tree, open handles and mount layout,
the retained tree was moved atomically outside the sync root on Homie.
Its recovery manifest is private under `den-sdk-recovery.*`; its directory,
rootfs and image inodes were unchanged. A fresh native Work fixture then
verified Arete → Homie, Homie → Arete and deletion on both machines. The
other folders' backlog still needs the catch-up receipt. Keep the
protected Arete SDK enrollment unchanged until its intended source is known.

Den → Sync status checks both desktops from Arete on demand and preserves
an explicit local scan. Connected does not imply converged or above
reserve. The native offscreen QML fixture passed backlog, reserve and
scan-to-status refresh checks. Install this QML normally without restarting
the active shells during the observation. The backup changes at
`78f664c` passed 779 tests and 65 subtests on Homie, with 61 skips.
