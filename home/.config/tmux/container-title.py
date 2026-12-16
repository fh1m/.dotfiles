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


def main():
    tty, fallback = sys.argv[1:]
    try:
        result = subprocess.run(
            ["ps", "-t", tty.removeprefix("/dev/"), "-o", "pid=,pgid=,tpgid="],
            capture_output=True, text=True, timeout=1,
        )
    except (OSError, subprocess.TimeoutExpired):
        print(fallback)
        return
    for row in result.stdout.splitlines():
        pid, group, foreground = row.split()
        if group != foreground:
            continue
        try:
            args = os.fsdecode(Path(f"/proc/{pid}/cmdline").read_bytes()).rstrip("\0").split("\0")
        except OSError:
            continue
        label = container(args)
        if label and all(c.isascii() and (c.isalnum() or c in "_.-") for c in label):
            print(label[:24])
            return
    print(fallback)


if __name__ == "__main__":
    main()
