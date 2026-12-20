#!/usr/bin/env python3
"""Set Homie's pre-login background without replacing its greeter config."""
import argparse
import datetime
import os
import re
import stat
import tempfile
import tomllib
from pathlib import Path


TARGET = Path('/var/lib/noctalia-greeter/greeter.toml')
WALLPAPER = TARGET.with_name('night-dive-dock.jpg')
SOURCE = Path(__file__).resolve().parents[1] / 'home/Pictures/wallpapers/sensei' / WALLPAPER.name
OLD_SETTINGS = {'path': 'color:#000000', 'fill_color': '#000000'}
SETTINGS = f'[appearance.wallpaper]\npath = "{WALLPAPER}"\nfill_mode = "crop"\nfill_color = "#000000"\n'
CURRENT_SETTINGS = tomllib.loads(SETTINGS)['appearance']['wallpaper']
PREVIOUS_SETTINGS = tuple(dict(CURRENT_SETTINGS, path=str(TARGET.with_name(name)))
                          for name in ('deep-watch.jpg', 'deep-watch.webp', 'mongla-sonar.jpg'))


def render(text):
    current = tomllib.loads(text)
    appearance = current.get('appearance', {})
    if 'wallpapers' in appearance:
        raise ValueError('Preserving explicit per-display greeter wallpapers; remove them intentionally first.')
    if 'wallpaper' in appearance:
        wallpaper = appearance['wallpaper']
        if wallpaper == CURRENT_SETTINGS:
            return text
        if wallpaper not in (OLD_SETTINGS, *PREVIOUS_SETTINGS):
            raise ValueError('Preserving an existing administrator-controlled wallpaper.')
        after, count = re.subn(r'(?m)^\[appearance\.wallpaper\][^\S\n]*\n(?:[^\[\n][^\n]*\n|\n)*',
                               SETTINGS + '\n', text + ('' if text.endswith('\n') else '\n'), count=1)
        updated = tomllib.loads(after)
        current['appearance']['wallpaper'] = CURRENT_SETTINGS
        if count != 1 or updated != current:
            raise ValueError('Could not safely replace the old Den greeter default.')
        return after
    return text.rstrip() + '\n\n' + SETTINGS


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--apply', action='store_true', help='Back up and update the existing Homie greeter config')
    args = parser.parse_args()
    if os.uname().nodename.split('.')[0].lower() != 'homie':
        parser.error('This setup is scoped to Homie.')
    if TARGET.is_symlink() or not TARGET.is_file():
        parser.error('No regular administrator-controlled greeter.toml; leaving login configuration unchanged.')
    before = TARGET.read_text()
    after = render(before)
    if WALLPAPER.is_symlink():
        parser.error('Refusing to overwrite a symlink at the greeter image path.')
    asset = SOURCE.read_bytes()
    asset_matches = WALLPAPER.is_file() and WALLPAPER.read_bytes() == asset
    if before == after and asset_matches:
        print('Homie greeter already uses the Night Dive wallpaper.')
        return
    if not args.apply:
        print('Would install the Night Dive wallpaper under [appearance.wallpaper].')
        return
    if os.geteuid() != 0:
        parser.error('--apply requires root; no files changed.')
    if not asset_matches:
        with tempfile.NamedTemporaryFile(dir=TARGET.parent, delete=False) as stream:
            image = Path(stream.name)
            os.fchmod(stream.fileno(), 0o644)
            stream.write(asset)
        image.replace(WALLPAPER)
    original = TARGET.stat()
    stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    backup = TARGET.with_name(f'{TARGET.name}.bak-{stamp}')
    with backup.open('x') as stream:
        os.fchmod(stream.fileno(), 0o600)
        stream.write(before)
    with tempfile.NamedTemporaryFile(dir=TARGET.parent, mode='w', delete=False) as stream:
        replacement = Path(stream.name)
        os.fchown(stream.fileno(), original.st_uid, original.st_gid)
        os.fchmod(stream.fileno(), stat.S_IMODE(original.st_mode))
        stream.write(after)
        stream.flush()
        os.fsync(stream.fileno())
    try:
        if TARGET.read_text() != before:
            raise RuntimeError('Greeter config changed while preparing the replacement.')
        replacement.replace(TARGET)
    finally:
        replacement.unlink(missing_ok=True)
    print(f'Night Dive greeter background scheduled for the next login. Backup: {backup}')


if __name__ == '__main__':
    main()
