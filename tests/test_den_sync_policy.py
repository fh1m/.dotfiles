import importlib.machinery
import importlib.util
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]


def load(name, path):
    loader = importlib.machinery.SourceFileLoader(name, str(path))
    spec = importlib.util.spec_from_loader(name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


setup = load('den_sync_setup', ROOT / 'scripts/setup-den-sync.py')
den = load('den_sync_status', ROOT / 'home/.local/bin/sensei-den')


def test_explicit_data_disk_placement_survives_reconfiguration():
    folder = {'id': 'den-videos'}
    registered = [{'id': 'den-videos', 'path': '/mounted/data/Den/Videos'}]
    assert setup.peer_folder_path(folder, registered) == '/mounted/data/Den/Videos'
    with pytest.raises(ValueError):
        setup.peer_folder_path(folder, registered + registered)


@pytest.mark.parametrize('state,errors,needed,healthy', [
    ('idle', 0, 0, True),
    ('idle', 58, 0, False),
    ('idle', 0, 12, False),
    ('error', 0, 0, False),
    (None, 0, None, False),
    ('idle', None, 0, False),
])
def test_sync_health_requires_known_complete_error_free_state(tmp_path, monkeypatch, state, errors, needed, healthy):
    monkeypatch.setattr(den, 'read', lambda path: {'folders': [
        {'id': 'learning', 'label': 'Learning', 'path': str(tmp_path), 'floorGiB': 0},
    ]})
    monkeypatch.setattr(den, 'service', lambda name: 'active')
    monkeypatch.setattr(den, 'sync_api', lambda *args: {
        'state': state, 'pullErrors': errors, 'needFiles': needed,
    })
    result = den.sync_status()
    assert result['healthy'] is healthy
    assert result['completion'][0]['pullErrors'] == errors


def test_idle_folder_below_reserve_is_visible_even_without_pending_files(tmp_path, monkeypatch):
    from types import SimpleNamespace
    monkeypatch.setattr(den, 'read', lambda path: {'folders': [
        {'id': 'learning', 'label': 'Learning', 'path': str(tmp_path), 'floorGiB': 20},
        {'id': 'detached', 'label': 'Detached', 'path': str(tmp_path/'missing'/'folder'), 'floorGiB': 20},
    ]})
    monkeypatch.setattr(den.shutil, 'disk_usage', lambda path: SimpleNamespace(free=20*2**30-1))
    monkeypatch.setattr(den, 'service', lambda name: 'active')
    monkeypatch.setattr(den, 'sync_api', lambda *args: {
        'state': 'idle', 'pullErrors': 0, 'needFiles': 0, 'needBytes': 0,
    })
    status = den.sync_status()
    summary = den.sync_summary(status)
    assert not status['healthy']
    assert summary['belowReserve'] == 1
    assert summary['unavailableFolders'] == 1
    assert summary['neededFiles'] == 0


def test_connected_peer_errors_do_not_inherit_local_health(monkeypatch):
    import json
    local = {'service': 'active', 'healthy': True, 'folders': [{'reserveOk': True}],
             'completion': [{'neededFiles': 0, 'neededBytes': 0, 'pullErrors': 0}]}
    peer = dict(local, healthy=False, completion=[{'neededFiles': 8, 'neededBytes': 100, 'pullErrors': 4}])
    monkeypatch.setattr(den, 'host', lambda: 'arete')
    monkeypatch.setattr(den, 'sync_status', lambda: local)
    monkeypatch.setattr(den, 'remote', lambda *args, **kwargs: json.dumps(peer))
    report = den.sync_report()
    assert report['local']['healthy']
    assert report['peer']['pullErrors'] == 4
    assert report['peer']['neededFiles'] == 8
    assert not report['peer']['healthy']


def test_running_syncthing_without_configured_folders_has_no_verified_health(monkeypatch):
    monkeypatch.setattr(den, 'read', lambda path: {})
    monkeypatch.setattr(den, 'service', lambda name: 'active')

    result = den.sync_status()

    assert result['completion'] == []
    assert result['healthy'] is False
    assert result['healthScope'] == 'local folders'
