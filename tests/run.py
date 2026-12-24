"""Runs the automated tests of Return of Helio. Needs Python 3.9+ and Godot 4.8, nothing else.

    python tests/run.py                 everything that needs no window (a few minutes)
    python tests/run.py --quick         the short version, for after every change
    python tests/run.py --screens       also the menus, stories and battles, in real windows, with screenshots
    python tests/run.py checks routes   only the tests whose name contains one of these words
    python tests/run.py --list          show the names

The tests run on a temporary copy of the project with its own save folder: your save and your files are never touched.
Godot is looked for in the GODOT environment variable, on the PATH and in the usual Steam folders."""
import argparse, glob, os, re, shutil, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent
SKIP = {'.git', '.godot', 'build', 'references', 'documents', 'isometric_platformer_prototype', '__pycache__', '_t'}
LEVELS = ['higuera_hills', 'copperline_mine', 'frostbell_peaks', 'tempura_keep']
ROUTES = ['higuera_hills_normal', 'higuera_hills_secret', 'copperline_mine_normal', 'copperline_mine_secret', 'frostbell_peaks_normal', 'tempura_keep_normal']
SCREENS = ('title secret fox credits world level over editor menu8 menustick marker behind newplay folks swap army field battle1 ends help redo restart '
           'coop pointer prompts pmap story story2 storyquit finale modesui newspots flight omoa1 omoa2 tour1 tour2 tour3 tour4').split()
FAST = ['--headless', '--fixed-fps', '60', '--audio-driver', 'Dummy']
# Godot prints these when a test quits in the middle of things (and one test pastes a broken level code on purpose)
NOISE = re.compile(r'b64_decode|RID|resources still|Pages in use|static string|ObjectDB instances|shader|Raster')


def find_godot():
    tries = [os.environ.get('GODOT', '')] + [shutil.which(n) or '' for n in ('godot', 'godot4', 'Godot')]
    for root in (os.environ.get('ProgramFiles(x86)', ''), os.environ.get('ProgramFiles', ''), 'D:/SteamLibrary', str(Path.home() / '.steam/steam'),
                 str(Path.home() / '.local/share/Steam'), str(Path.home() / 'Library/Application Support/Steam')):
        for sub in ('Steam/steamapps', 'steamapps'):
            tries += glob.glob(f'{root}/{sub}/common/Godot Engine/godot*tools*') if root else []
    tries.append('/Applications/Godot.app/Contents/MacOS/Godot')
    for t in tries:
        if t and os.path.isfile(t):
            return t
    sys.exit('Godot was not found. Set the GODOT environment variable to the full path of the Godot 4.8 program.')


class Runner:
    def __init__(s, godot, work, shots):
        s.godot, s.work, s.shots = godot, work, shots
        s.game = work / 'game'

    def copy(s):
        shutil.copytree(PROJECT, s.game, ignore=lambda d, names: [n for n in names if n in SKIP])
        f = s.game / 'project.godot'
        text, n = re.subn(r'(?m)^(config/name=".*)"', r'\1 TEST"', f.read_text(encoding='utf8'))
        assert n == 1, 'project.godot has no config/name'
        f.write_text(text, encoding='utf8')

    def run(s, name, args, limit):
        """starts Godot with a save folder of its own; returns everything it printed"""
        home = s.work / 'saves' / re.sub(r'\W', '_', name)
        home.mkdir(parents=True, exist_ok=True)
        env = dict(os.environ, APPDATA=str(home), XDG_DATA_HOME=str(home))
        if sys.platform == 'darwin':
            env['HOME'] = str(home)
        try:
            p = subprocess.run([s.godot, '--path', str(s.game), *args], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=limit)
            return p.stdout.decode('utf8', 'replace')
        except subprocess.TimeoutExpired as e:
            return (e.stdout or b'').decode('utf8', 'replace') + f'\nFAIL no end after {limit} seconds'

    def test(s, t):
        name, kind, args, limit = t
        began = time.time()
        if kind == 'python':
            p = subprocess.run([sys.executable, str(HERE / args[0]), *args[1:]], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            out = p.stdout.decode('utf8', 'replace') + ('' if p.returncode == 0 else '\nFAIL ended with an error')
        elif kind == 'screens':
            out = s.run(name, ['--audio-driver', 'Dummy', '--position', '4000,4000', 'res://tests/godot/screens.tscn', '--', *args], limit)
        else:
            out = s.run(name, [*FAST, f'res://tests/godot/{kind}.tscn', '--', *args], limit)
        bad = problems(kind, out)
        (s.work / 'logs').mkdir(exist_ok=True)
        (s.work / 'logs' / (re.sub(r'\W', '_', name) + '.log')).write_text(out, encoding='utf8')
        return name, bad, time.time() - began


def problems(kind, out):
    lines = out.splitlines()
    bad = []
    for i, l in enumerate(lines):
        if re.match(r'\s*(FAIL|BAD|SOFTLOCK|NAN|SNAP)\b', l) or ('ERROR' in l and not NOISE.search(l)):
            bad.append(l.strip() + ('  ' + lines[i + 1].strip() if 'ERROR' in l and i + 1 < len(lines) else ''))
    ends = {'route_bot': 'FINISHED', 'random_play': 'FUZZ done', 'flight_bot': 'FLIGHT done', 'random_battles': 'BFUZZ done', 'checks': ': ok ', 'parse': 'ok ', 'battle_odds': 'hints: won'}
    if kind in ends and ends[kind] not in out:
        bad.append('did not get to the end')
    if kind == 'battle_odds':           # someone who follows the hints should nearly always win
        for m in re.finditer(r'(Easy|Normal) hints: won (\d+)%', out):
            if int(m[2]) < 85:
                bad.append(f'{m[1]}: following the hints wins only {m[2]}%')
    if kind == 'limits':
        for m in re.finditer(r'"(snap|inside|ghost_homing|far_homing)": ([1-9]\d*)', out):
            bad.append(f'{m[1]} happened {m[2]} times')
        for m in re.finditer(r'walls (plain|enemy|above) (\w+): climbs (\d+)', out):
            if int(m[3]) > (4 if m[2] == 'serpent' else 2):
                bad.append(f'{m[2]} climbs {m[3]} blocks ({m[1]})')
        if not re.search(r'(?m)^(walls|gaps|levels) ', out):
            bad.append('measured nothing')
    return list(dict.fromkeys(bad))


def suite(work, shots, quick, screens):
    routes = work / 'routes'
    out = [('locks', 'python', ['locks.py'], 60)]
    out += [(f'checks {g}', 'checks', [g], 90) for g in 'moves combat things edit flow fresh spots modes magnet fists ledges flight boxes controls'.split()]
    out += [(f'routes {r}', 'route_bot', [str(routes / f'{r}.json'), 'enemies'], 120) for r in ROUTES]
    frames, seeds = (6000, (1,)) if quick else (14000, (1, 2, 3))
    for i in seeds:
        out += [(f'random {l} {i}', 'random_play', [l, str(i), str(frames), 'helio' if i % 2 else 'anigi'], 150) for l in LEVELS]
        out.append((f'random battles {i}', 'random_battles', [str(i), str(frames // 2), str(i % 2 + 1)], 150))
    flights = [(1, 1, 'Normal'), (2, 2, 'Normal')] + ([] if quick else [(1, 3, 'Easy'), (2, 4, 'Easy'), (1, 5, 'Hard'), (1, 6, 'Normal')])
    out += [(f'flight {p} {d} {i}', 'flight_bot', [str(p), str(i), '16000', d, 'pilot'], 150) for p, i, d in flights]
    out += [(f'flight random {i}', 'flight_bot', [str(i % 2 + 1), str(i), str(frames), 'Normal', 'random'], 150) for i in seeds]
    if not quick:
        out += [(f'odds battle {b + 1} {d}', 'battle_odds', [d, str(b), xp], 150) for b, xp in ((0, '0'), (1, '100'), (2, '200')) for d in ('Easy', 'Normal')]
        out += [(f'limits walls {k}', 'limits', ['walls', k, '3'], 150) for k in ('plain', 'enemy', 'above', 'barrel')] + [('limits gaps', 'limits', ['gaps'], 90)]
        out += [(f'limits {l}', 'limits', ['levels', l, '5', '20000'], 150) for l in LEVELS]
    if screens:
        out += [(f'screens {n}', 'screens', [str(shots / 'shot').replace('\\', '/'), n], 150) for n in SCREENS]
    return out


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument('words', nargs='*', help='only tests whose name contains one of these')
    a.add_argument('--quick', action='store_true'); a.add_argument('--screens', action='store_true'); a.add_argument('--list', action='store_true')
    a.add_argument('--keep', action='store_true', help='keep the temporary copy and the logs')
    a.add_argument('--jobs', type=int, default=max(1, min(8, (os.cpu_count() or 2) // 2)), help='how many at the same time')
    a = a.parse_args()
    work = Path(tempfile.mkdtemp(prefix='helio_tests_'))
    shots = Path(tempfile.gettempdir()) / 'helio_test_screenshots'
    failed = []
    try:
        tests = suite(work, shots, a.quick, a.screens or any(w.startswith('screen') for w in a.words))
        if a.words:
            tests = [t for t in tests if any(w in t[0] for w in a.words)]
        if a.list or not tests:
            print('\n'.join(t[0] for t in tests) or 'No test has that name. Try --list.')
            return 0 if a.list else 1
        r = Runner(find_godot(), work, shots)
        shots.mkdir(exist_ok=True)
        print('Copying the project and importing it...', flush=True)
        r.copy()
        r.run('import', ['--headless', '--import'], 300)
        name, bad, _ = r.test(('scripts compile', 'parse', [], 60))
        print('ok  ' if not bad else 'FAIL', name)
        if bad:
            print('\n'.join('     ' + b for b in bad))
            return 1
        if any(t[1] == 'route_bot' for t in tests):
            (work / 'routes').mkdir()
            bad = r.test(('route planning', 'python', ['routes.py', str(work / 'routes')], 120))[1]
            if bad:
                failed.append('route planning'); print('FAIL route planning\n     ' + '\n     '.join(bad))
        windows = [t for t in tests if t[1] == 'screens']
        for group, jobs in (([t for t in tests if t[1] != 'screens'], a.jobs), (windows, min(4, a.jobs))):     # windows run in real time and need room
            with ThreadPoolExecutor(jobs) as pool:
                for name, bad, secs in pool.map(r.test, group):
                    print(f"{'ok  ' if not bad else 'FAIL'} {name}  ({secs:.0f} s)", flush=True)
                    for b in bad[:8]: print('     ' + b[:220])
                    if bad: failed.append(name)
        print(f'\n{len(tests) + 1 - len(failed)} passed, {len(failed)} failed' + (': ' + ', '.join(failed) if failed else ''))
        if windows: print('Screenshots:', shots)
        if a.keep: print('Copy and logs:', work)
        return 1 if failed else 0
    finally:
        if not a.keep:
            shutil.rmtree(work, ignore_errors=True)          # only the folder made above


if __name__ == '__main__':
    sys.exit(main())
