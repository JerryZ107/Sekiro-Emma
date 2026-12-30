"""Correlate Emma action starts with nearby player damage. Time alone cannot identify the attacker."""
import argparse
from datetime import datetime, timedelta
from pathlib import Path

from nativefinish.combat_log import latest_session


def compare(game, actions):
    lines = latest_session(game/'EmmaCombat.csv').decode().splitlines()
    start = datetime.fromisoformat(lines[0].split(' pid=')[0].removeprefix('# session '))
    print(lines[0])
    hits = []
    for path in (game/'battle_instinct.log.1', game/'battle_instinct.log'):
        if not path.exists():
            continue
        for line in path.read_text(encoding='utf-8', errors='replace').splitlines():
            if ' PAPER_HIT ' in line:
                hits.append((datetime.fromisoformat(line[:23]), line.split(' PAPER_HIT ')[1].split()[1]))
    active = None
    for line in lines[2:]:
        us, _, event, info = line.split(',', 3)
        when = start + timedelta(microseconds=int(us))
        if event == 'ACTION':
            active = int(info.split('=')[1])
            if active in actions:
                origin = when
                print(when.time(), active)
                for stamp, damage in hits:
                    dt = (stamp - origin).total_seconds()
                    if 0 <= dt < 1.5:
                        print(f'  +{dt:.3f}s nearby PAPER_HIT {damage}')
        elif active in actions and event in ('FOLLOW', 'WOLF_BREAK'):
            print(f'  +{(when-origin).total_seconds():.3f}s {event} {info}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('actions', nargs='+', type=int)
    parser.add_argument('--game', type=Path, default=Path(__file__).resolve().parents[3])
    args = parser.parse_args()
    compare(args.game, args.actions)
