#!/usr/bin/env python3
"""Verify rendering, generic monitor safety, backup and idempotent installation."""
import importlib.util, tempfile
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('installer', Path(__file__).with_name('install.py'))
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
with tempfile.TemporaryDirectory(prefix='dotfiles-test-') as directory:
    home = Path(directory)
    original = home / '.tmux.conf'; original.write_text('existing configuration\n')
    dry = m.install(home); assert dry['changed'] and original.read_text() == 'existing configuration\n'
    applied = m.install(home, True)
    assert (Path(applied['backup'])/'.tmux.conf').read_text() == 'existing configuration\n'
    config = (home/'.config/hypr/custom-setup.lua').read_text()
    assert '@HOME@' not in config and 'position = "0x1080"' not in config
    assert str(home) in (home/'.config/hypr/hyprland.lua').read_text()
    assert (home/'.local/bin/sensei-shell').is_symlink()
    assert m.install(home, True)['changed'] == []
    # Live layout: each linked path is a symlink to its external file, and the target exists.
    for relative, target in m.LINKS.items():
        assert (home/relative).is_symlink() and (home/relative).resolve() == (home/target).resolve(), relative
        assert (home/target).exists(), target
    # Every file the desktop loads by path must exist after install.
    import re,json
    external=json.loads((ROOT/'scripts/service-dependencies.json').read_text())
    wallpaper_state = home/'.config/sensei/wallpapers.json'
    assert json.loads(wallpaper_state.read_text())['lockedFile'] == str(home/m.DEN_WALLPAPER)
    assert (home/m.DEN_WALLPAPER).is_file()
    assert not list((home/'Pictures/wallpapers/sensei').glob('*.png'))
    # Retire the known stock copy, but never a user's same-named art.
    from hashlib import sha256
    stock = home/'Pictures/wallpapers/sensei/net-circuit.png'
    stock.write_bytes(b'fixture-stock-art')
    original = home/'.config/quickshell/sensei/assets/wallpapers/net-circuit.png'
    original.parent.mkdir(parents=True, exist_ok=True)
    original.write_bytes(b'user replacement')
    expected = m.RETIRED_WALLPAPERS[stock.name]
    m.RETIRED_WALLPAPERS[stock.name] = sha256(stock.read_bytes()).hexdigest()
    assert str(stock.relative_to(home)) in m.install(home)['changed'] and stock.is_file()
    retired = m.install(home, True)
    assert not stock.exists() and (Path(retired['backup'])/stock.relative_to(home)).read_bytes() == b'fixture-stock-art'
    assert original.read_bytes() == b'user replacement' and not m.install(home, True)['changed']
    m.RETIRED_WALLPAPERS[stock.name] = expected
    legacy_folder = home/'Pictures/wallpapers/wrayth'
    legacy_folder.mkdir()
    old_wallpaper = legacy_folder/'net-circuit.png'
    old_wallpaper.write_bytes(b'fixture-stock-art')
    m.RETIRED_WALLPAPERS[old_wallpaper.name] = sha256(old_wallpaper.read_bytes()).hexdigest()
    original_state = dict(folder=str(legacy_folder), lockedFile=str(old_wallpaper), dynamic=False,
                          displays={'external': {'file': str(old_wallpaper), 'mode': 2},
                                    'personal': {'file': str(original), 'mode': 1}})
    wallpaper_state.write_text(json.dumps(original_state))
    assert str(wallpaper_state.relative_to(home)) in m.install(home)['changed']
    retired = m.install(home, True)
    assert json.loads((Path(retired['backup'])/wallpaper_state.relative_to(home)).read_text()) == original_state
    current = json.loads(wallpaper_state.read_text())
    assert current['folder'] == str((home/m.DEN_WALLPAPER).parent)
    assert current['lockedFile'] == current['displays']['external']['file'] == str(home/m.DEN_WALLPAPER)
    assert current['displays']['personal'] == original_state['displays']['personal']
    assert not old_wallpaper.exists() and not m.install(home)['changed']
    m.RETIRED_WALLPAPERS[old_wallpaper.name] = expected
    current['lockedFile'] = str((home/m.DEN_WALLPAPER).with_name('deep-watch.jpg'))
    current['displays']['external']['file'] = str((home/m.DEN_WALLPAPER).with_name('deep-watch.webp'))
    wallpaper_state.write_text(json.dumps(current))
    m.install(home, True)
    migrated = json.loads(wallpaper_state.read_text())
    assert migrated['lockedFile'] == migrated['displays']['external']['file'] == str(home/m.DEN_WALLPAPER)
    assert migrated['displays']['personal'] == original_state['displays']['personal']
    for name in ['hyprland.lua', 'custom-setup.lua']:
        for ref in re.findall(r'dofile\("([^"]+)"\)', (home/'.config/hypr'/name).read_text()):
            assert Path(ref).is_file(), (name, ref)
    for unit in (home/'.config/systemd/user').glob('*.service'):
        for ref in re.findall(r'ExecStart=%h/(\S+)', unit.read_text()):
            if unit.name in external:
                dependency=external[unit.name]
                assert ref==dependency['path'],(unit.name,ref)
                assert (ROOT/dependency['provision'].split()[-1]).is_file()
                print('EXTERNAL:',unit.name,'provision with',dependency['provision'])
            else:
                assert (home/ref).exists(), (unit.name, ref)
    # A live directory link into the repo must not be rendered back over the repo source.
    linked = Path(tempfile.mkdtemp(prefix='dotfiles-dirlink-'))
    (linked/'.config').mkdir(); (linked/'.config/nvim').symlink_to(ROOT/'home/.config/nvim')
    assert not any(c.startswith('.config/nvim/') for c in m.install(linked)['changed'])
    # Machine-local files keep the live content, even when the repo copy differs.
    phone = home/'.config/quickshell/sensei/services/PhoneBridge.qml'
    phone.write_text('live phone address\n')
    m.install(home, True, 'generic')
    assert phone.read_text() == 'live phone address\n'
    # A live GTK3 palette keeps its color but loses the prior incompatible GTK4 block.
    gtk = home/'.config/gtk-3.0/colors.css'
    current = '@define-color accent_bg_color #4499aa;\n'
    legacy = current + '\n/*\n adw-gtk-theme colors\n Generated with Matugen\n\n GTK 4.16+\n url\n*/\n\n:root {\n    --accent-bg-color: @accent_bg_color;\n}\n'
    gtk.write_text(legacy)
    preview = m.install(home)
    assert str(gtk.relative_to(home)) in preview['changed'] and gtk.read_text() == legacy
    migrated = m.install(home, True)
    assert gtk.read_text().strip() == current.strip()
    assert (Path(migrated['backup'])/gtk.relative_to(home)).read_text() == legacy
    assert not m.install(home)['changed']
    # A live symlink must be replaced by a link, never written through.
    live = Path(tempfile.mkdtemp(prefix='dotfiles-live-'))
    other = live/'elsewhere.conf'; other.write_text('keep me\n')
    (live/'.config/hypr').mkdir(parents=True); (live/'.config/hypr/hypr-sensei.lua').symlink_to(other)
    m.install(live, True, 'generic')
    assert other.read_text() == 'keep me\n'
    assert (live/'.config/hypr/hypr-sensei.lua').resolve() == (live/'.config/quickshell/sensei/external/hypr-sensei.lua').resolve()
    # Caches never reach the home directory.
    assert not any('__pycache__' in p.parts or p.suffix == '.pyc' for p in home.rglob('*'))
    # Seed-only state keeps a live value, and is seeded only when missing.
    state = home/'.config/hypr/zenbook-controls.json'
    state.write_text('{"touchpad": false}\n')
    assert '.config/hypr/zenbook-controls.json' not in m.install(home, True)['changed']
    assert state.read_text() == '{"touchpad": false}\n'
    fresh = Path(tempfile.mkdtemp(prefix='dotfiles-seed-'))
    m.install(fresh, True, 'zenbook')
    assert (fresh/'.config/hypr/zenbook-controls.json').is_file()
    screenpad = json.loads((fresh/'.config/sensei/wallpapers.json').read_text())['displays']['DP-2']
    assert Path(screenpad['file']).is_file() and Path(screenpad['file']).name == 'night-dive-screenpad.jpg'
with tempfile.TemporaryDirectory(prefix='dotfiles-pc-test-') as directory:
    desktop = Path(directory)
    m.install(desktop, True, 'pc')
    helper = '.local/bin/sensei-displays'
    assert (desktop / helper).read_bytes() == (ROOT / 'home' / helper).read_bytes()
    config = (desktop / '.config/hypr/custom-setup.lua').read_text()
    assert 'hyprctl setcursor Sensei-Pool 24' in config
    assert 'Sensei-Signal' not in config
    assert str(desktop / '.local/bin/sensei-chrome') + ' launch' in config
print('PASS: dry run, home rendering, backup, generic monitors, helper links, idempotence, seed-only state, no caches')
# --apply needs an explicit hardware choice; the CLI refuses an implicit one.
import subprocess, sys
refused = subprocess.run([sys.executable, str(Path(__file__).with_name('install.py')), '--apply'], capture_output=True, text=True)
assert refused.returncode != 0 and '--hardware' in refused.stderr, refused.stderr
print('PASS: --apply without --hardware is refused')
