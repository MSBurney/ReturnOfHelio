"""Can anything behind a lock be reached without its key, switch or form, using the longest jumps the heroes really have?"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools', 'levels'))
import build
from kit import Check

LONGEST = {'default': ((0, 8), (16, 7), (34, 5)), 'bush': ((0, 8), (16, 7), (34, 5)), 'metal': ((0, 6), (16, 5), (33, 3)),
           'phocid': ((0, 9), (16, 8), (36, 6)), 'serpent': ((0, 14), (16, 13), (34, 11), (50, 9), (66, 6))}
# room/object that must stay out of reach until its lock is opened. Not listed: the Tempura Keep key,
# whose shortcut is wanted, and the Frostbell goal, where the check is stricter than the game.
SHUT = {'higuera': ['hollow/relic', 'hollow/goal'], 'copperline': ['shaft/goal', 'vault/relic', 'vault/goal'],
        'frostbell': ['slopes/relic'], 'tempura': ['tower/relic', 'throne/boss', 'throne/goal']}

def check(name):
    lv = getattr(build, name)()
    for r in lv.rooms:
        for o in r.o: o['_r'] = r.id
    c = Check(lv); c.LIM = LONGEST
    start = next((r.id, o['x'], o['y'], 'default', 0) for r in lv.rooms for o in r.o if o['t'] == 'start')
    cells = {s[:3] for s in c.bfs(start)}
    found = {f"{r.id}/{o['t']}": (r.id, o['x'], o['y']) in cells for r in lv.rooms for o in r.o if o['t'] in ('goal', 'relic', 'boss')}
    bad = [k for k in SHUT[name] if found[k]]
    print(('FAIL reachable without the key: ' + ', '.join(bad)) if bad else 'ok   locks hold', name)
    return len(bad)

if __name__ == '__main__':
    from multiprocessing import Pool
    with Pool(min(4, os.cpu_count() or 1)) as pool: sys.exit(1 if sum(pool.map(check, SHUT)) else 0)
