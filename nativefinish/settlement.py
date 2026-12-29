from pathlib import Path
from datetime import datetime, timedelta
import re

def timeline(session, paper):
    start = datetime.fromisoformat(session[:23])
    events, breaks = [], []
    for line in session.splitlines():
        parts = line.split(',',3)
        if len(parts)!=4 or not parts[0].isdigit():
            continue
        t,_,kind,detail=parts
        t=int(t)
        if kind=='WOLF_BREAK' or (kind=='BREATH_REQUEST' and detail=='reason=4'):
            if not breaks or t-breaks[-1]>200000:
                breaks.append(t)
        if kind in ('EMMA_ATTACK','WOLF_PROTECT_TAE','WOLF_BREAK_TAE'):
            if 'begin=0;end=0' in detail:
                continue
        elif kind=='WOLF_VITALS':
            if 'source=blade' not in detail and 'hp=' in detail:
                hp=detail.split('hp=')[1].split(';')[0]
                if events and events[-1][1]=='WOLF_VITALS' and f';hp={hp};' in events[-1][2]:
                    continue
        elif kind=='WOLF':
            if not re.match(r'id=(190000|50190100|191000);a=0\.0000;',detail):
                continue
        elif kind not in ('WOLF_BREAK','WOLF_WRITE','BREATH_REQUEST','BREATH_START'):
            continue
        events.append((t,kind,detail))
    for line in paper:
        if 'PAPER_' not in line: continue
        try: t=round((datetime.fromisoformat(line[:23])-start).total_seconds()*1e6)
        except ValueError: continue
        events.append((t,'BI',line[line.index('PAPER_'):].strip()))
    events.sort()
    for b in breaks:
        yield str(start+timedelta(microseconds=b))
        for t,k,d in events:
            if -600000<=t-b<=1600000:
                yield f'{(t-b)/1000:+9.3f} ms {k} {d}'

if __name__=='__main__':
    if __package__:
        from .combat_log import latest_session
    else:
        from combat_log import latest_session
    root=Path(__file__).resolve().parents[3]
    data=latest_session(root/'EmmaCombat.csv')
    if not data:
        print('No combat session recorded yet.')
        raise SystemExit(0)
    session=data.removeprefix(b'# session ').decode(errors='replace')
    paper=(line for name in ('battle_instinct.log.1','battle_instinct.log') if (root/name).exists()
           for line in (root/name).read_text(encoding='utf8',errors='replace').splitlines())
    for line in timeline(session,paper): print(line)
