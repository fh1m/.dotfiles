"""Print the container attached to a tmux pane's foreground process group."""
import os
from pathlib import Path
import subprocess
import sys


def container(args):
    name = Path(args[0]).name
    if name == "distrobox" and args[1:2] == ["enter"]:
        args = args[2:]
    elif name == "distrobox-enter":
        args = args[1:]
    elif name in {"docker", "podman"} and args[1:2] == ["exec"]:
        args = iter(args[2:])
        for arg in args:
            if arg in {"-e", "--env", "--env-file", "-u", "--user", "-w", "--workdir", "--detach-keys"}:
                next(args, None)
            elif not arg.startswith("-"):
                return arg
        return ""
    else:
        return ""
    if args[:1] in (["-n"], ["--name"]):
        args = args[1:]
    return args[0] if args and not args[0].startswith("-") else ""


def refresh():
    listing = subprocess.run(
        ["tmux", "list-panes", "-a", "-F", "#{pane_id} #{pane_tty} #{@sensei_container}"],
        capture_output=True, text=True, timeout=3,
    )
    if listing.returncode:
        if "no sessions" in listing.stderr or "no server running" in listing.stderr:
            return
        listing.check_returncode()
    panes = listing.stdout.splitlines()
    processes = subprocess.run(
        ["ps", "-eo", "pid=,tty=,pgid=,tpgid="],
        capture_output=True, text=True, timeout=3, check=True,
    ).stdout.splitlines()
    foreground = {}
    for row in processes:
        pid, tty, group, tpgid = row.split()
        if group == tpgid:
            foreground.setdefault(tty, []).append(pid)
    changes = []
    for row in panes:
        pane, tty, previous = row.split(" ", 2)
        label = ""
        for pid in foreground.get(tty.removeprefix("/dev/"), []):
            try:
                args = os.fsdecode(Path(f"/proc/{pid}/cmdline").read_bytes()).rstrip("\0").split("\0")
            except OSError:
                continue
            candidate = container(args)
            if candidate and all(c.isascii() and (c.isalnum() or c in "_.-") for c in candidate):
                label = candidate[:24]
                break
        if label != previous:
            if changes:
                changes.append(";")
            changes.extend(["set-option", "-p", "-t", pane, "@sensei_container", label])
    if changes:
        subprocess.run(["tmux", *changes], check=True, timeout=3)


if __name__ == "__main__":
    try:
        refresh()
    except (OSError, subprocess.SubprocessError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
