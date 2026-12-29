"""Compare logged 3040 posture writes with the proposed animation threshold."""
from argparse import ArgumentParser
from io import BytesIO
from pathlib import Path
if __package__:
    from .combat_log import latest_session
else:
    from combat_log import latest_session


def report(log, threshold):
    print(log.readline().decode().strip())
    # Each tick logs its writes just before FRAME on the same thread.
    pending = {}
    candidate = actual = None
    previous = 0
    for raw in iter(log.readline, b''):
        if raw.startswith(b'# lost'):
            print(raw.decode().strip())
            pending.clear()
            candidate = actual = None
        row = raw.rstrip().split(b',', 3)
        if len(row) != 4 or not row[0].isdigit():
            continue
        us, thread, kind, data = row
        if kind not in (b'BREATH_POSTURE', b'BREATH', b'SP_HEAL', b'FRAME'):
            continue
        if kind == b'FRAME':
            tick = pending.pop(thread, {})
            if not data.startswith(b'id=3040;'):
                continue
        fields = dict(pair.split('=', 1) for pair in data.decode().split(';') if '=' in pair)
        if kind != b'FRAME':
            pending.setdefault(thread, {})[kind] = (int(us), fields)
            continue
        a, b = float(fields['a']), float(fields['b'])
        if b <= a:
            continue
        if a < .001 or b + .001 < previous:
            candidate = actual = None
        previous = b
        if candidate is None and b + .00002 >= threshold:
            candidate = int(us)
        stage = tick.get(b'BREATH', (0, {}))[1]
        if b'BREATH_POSTURE' in tick or (stage.get('stage') == '3' and int(stage['sp']) > 0):
            if b'SP_HEAL' in tick:
                t, sp = tick[b'SP_HEAL']
                actual = t
                print(f"{t/1e6:.6f}s clip={b:.5f} SP {sp['old']} -> {sp['new']}")
            else:
                print(f'clip={b:.5f} final trigger, no SP write logged')
        if b >= float(fields['dur']) and candidate is not None:
            lead = f'{(int(us)-actual)/1000:.1f}ms' if actual else 'n/a'
            print(f'  before end: observed={lead}, projected at {threshold:.3f}s={(int(us)-candidate)/1000:.1f}ms')
            candidate = actual = None


if __name__ == '__main__':
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('log', type=Path, nargs='?', default=Path(__file__).resolve().parents[3]/'EmmaCombat.csv')
    parser.add_argument('--threshold', type=float, default=2.056)
    args = parser.parse_args()
    session = latest_session(args.log)
    if session:
        report(BytesIO(session), args.threshold)
    else:
        print('No combat session recorded yet.')
