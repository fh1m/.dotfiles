"""Explicit Zondo memory review using Hermes's native pending queue and store."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import sys


from zondo_history import THREADS

def digest(record):
    return hashlib.sha256(json.dumps(record, sort_keys=True, ensure_ascii=False).encode()).hexdigest()


def text(value):
    if not isinstance(value, str) or not 1 <= len(value.strip()) <= 1000 or any(ord(c) < 32 for c in value):
        raise ValueError('Use one line of memory text (1–1000 characters).')
    return value.strip()


def manage(request):
    from tools import write_approval as wa
    from tools.memory_tool import apply_memory_pending, load_on_disk_store
    if not wa.write_approval_enabled(wa.MEMORY):
        raise ValueError('Native memory approval is not enabled. No change was made.')
    operation = request.get('op')
    records = [r for r in wa.list_pending(wa.MEMORY)
               if r.get('payload', {}).get('zondo') == 'explicit-review-v1']
    if operation == 'list':
        store = load_on_disk_store()
        return {'pending': [{**r, 'digest': digest(r)} for r in records],
                'saved': [{'target': target, 'text': entry}
                          for target, entries in [('user', store.user_entries), ('memory', store.memory_entries)]
                          for entry in entries]}
    if operation == 'stage':
        target = request.get('target', 'user')
        action = request.get('action')
        if target not in {'user', 'memory'} or action not in {'add', 'patch', 'remove'}:
            raise ValueError('Select a memory store and add, patch, or remove.')
        if len(records) >= 12:
            raise ValueError('Review existing memory proposals before adding another.')
        payload = {'action': action, 'target': target, 'zondo': 'explicit-review-v1'}
        if action != 'remove':
            payload['content'] = text(request.get('content'))
        if action != 'add':
            old = request.get('old_text')
            if not isinstance(old, str) or not old or len(old) > 8192:
                raise ValueError('Select an existing saved entry.')
            matched = load_on_disk_store().resolve_entry(target, old, action)
            if not matched.get('success') or matched.get('matched_entry') != old:
                raise ValueError('Provide the full, unchanged entry from Memory.')
            payload.update(old_text=old, matched_entry=old)
        record = wa.stage_write(wa.MEMORY, payload, summary=f'Zondo: {action} {target}', origin='foreground')
        if wa.get_pending(wa.MEMORY, record['id']) != record:
            raise ValueError('Hermes could not store the proposal.')
        return {'pending': [{**record, 'digest': digest(record)}]}
    if operation in {'approve', 'reject'}:
        identifier = request.get('id', '')
        if not isinstance(identifier, str) or not re.fullmatch('[a-f0-9]{8}', identifier):
            raise ValueError('Select one proposal ID.')
        record = next((r for r in records if r['id'] == identifier), None)
        if record is None or digest(record) != request.get('digest'):
            raise ValueError('Proposal missing or changed. List pending memory again before deciding.')
        if operation == 'approve':
            result = apply_memory_pending(record['payload'], load_on_disk_store())
            if not result.get('success'):
                raise ValueError(result.get('error', 'Hermes refused the memory change.'))
        if not wa.discard_pending(wa.MEMORY, identifier):
            raise ValueError('Could not retire the proposal. Check memory before retrying.')
        if operation == 'approve':
            from persistence_assembly import open_persistence, profile_scope
            try:
                with open_persistence(profile_scope(home=Path(os.environ['HERMES_HOME'])), eager=True) as persistence:
                    for title in THREADS.values():
                        sid = persistence.sessions.resolve_id(title)
                        if sid:
                            persistence.sessions.request_prompt_refresh(persistence.lineage.tip(sid) or sid)
            except Exception:
                return {'approved': True, 'id': identifier, 'warning': 'Saved, but existing chats could not be refreshed.'}
        return {'approved': operation == 'approve', 'id': identifier}
    raise ValueError('Use list, stage, approve or reject.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('profile', type=Path)
    args = parser.parse_args()
    os.umask(0o077)
    os.environ['HERMES_HOME'] = str(args.profile)
    try:
        raw = sys.stdin.read(65537)
        if len(raw) > 65536:
            raise ValueError('Memory request exceeds the input limit.')
        request = json.loads(raw)
        if not isinstance(request, dict):
            raise ValueError('Expected one memory request object.')
        with (args.profile / 'zondo-memory.lock').open('a') as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            print(json.dumps(manage(request), ensure_ascii=False))
    except (OSError, ValueError, TypeError) as error:
        print(json.dumps({'error': str(error)}))
        sys.exit(1)


if __name__ == '__main__':
    main()
