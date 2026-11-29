"""Read recent visible turns from one exact Zondo thread, without changing it."""
import argparse
import json
from pathlib import Path
import sqlite3

THREADS = {'fast': 'Zondo', 'deep': 'Zondo Deep Review'}


def recent_turns(profile, mode):
    profile = Path(profile).resolve()
    with sqlite3.connect((profile / 'state/state.db').as_uri() + '?mode=ro', uri=True, timeout=2) as db:
        rows = db.execute('''SELECT role, substr(content, 1, 1800) FROM messages
            WHERE session_id = (SELECT id FROM sessions WHERE title = ? AND cwd = ?
              ORDER BY started_at DESC LIMIT 1)
            AND role IN ('user', 'assistant') AND active = 1
            AND (role != 'user' OR platform_message_id IS NOT NULL)
            AND coalesce(_compressed_summary, 0) = 0
            AND typeof(content) = 'text' AND content != ''
            ORDER BY id DESC LIMIT 12''', (THREADS[mode], str(profile))).fetchall()
    return [{'role': role, 'text': text} for role, text in reversed(rows)]


def memory_cards(profile):
    cards = []
    for filename, label in [('USER.md', 'Your preferences'), ('MEMORY.md', 'Den facts')]:
        path = profile / 'state/memories' / filename
        try:
            with path.open('rb') as stream:
                data = stream.read(8193)
        except FileNotFoundError:
            data = b''
        if len(data) > 8192:
            raise ValueError('Memory exceeds the display limit')
        cards.append({'label': label, 'text': data.decode('utf-8-sig').strip()})
    return cards


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode', choices=[*THREADS, 'memory'])
    profile = Path.home() / '.local/state/den-local-llm/hermes-arete'
    try:
        mode = parser.parse_args().mode
        print(json.dumps({'memory': memory_cards(profile)} if mode == 'memory'
                         else {'turns': recent_turns(profile, mode)}))
    except (sqlite3.Error, ValueError, OSError):
        parser.exit(1, 'Zondo saved state is unavailable.\n')
