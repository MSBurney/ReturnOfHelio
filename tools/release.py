"""Builds a version of the game to hand to other people. Needs Godot 4.8 with its export templates.

    python tools/release.py          Windows: a folder and a .zip in build/
    python tools/release.py --web    the browser version as well

It works on a temporary copy, starts the finished Windows game once to see that it runs, and never touches your save.
The version number is config/version in project.godot. Nothing is uploaded anywhere."""
import argparse, os, re, shutil, subprocess, sys, tempfile
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(PROJECT / 'tests')); sys.dont_write_bytecode = True
from run import find_godot, NOISE

SKIP = {'.git', '.godot', 'build', 'references', 'documents', 'tests', 'tools', '__pycache__', '_t'}
README = """RETURN OF HELIO - demo {version}

Start ReturnOfHelio.exe. Windows may warn about an unknown publisher, because the game is not signed:
choose "More info", then "Run anyway".

CONTROLS        Left hand       Right hand      Gamepad
{keys}
Alone, both sets of keys work. With two players, player 1 has the left-hand set and player 2 the
right-hand set. Player 2 can join or leave at any time with F2. Esc pauses.
Every key can be changed under Options > Controls.

GOOD TO KNOW
- New to platform games? Choose Easy when you start. It can be changed at any time.
- White salt on a ledge: you can jump up there. Purple nightweed: too high, look for another way.
- The game saves by itself, on the world map and after every level.
- Your save and your own levels are in %APPDATA%\\Godot\\app_userdata\\Return of Helio

Made with Godot Engine. Its license is in the file GODOT_LICENSE.txt.
"""

KEYS = """Move            W A S D         Arrow keys      Stick / D-pad
Jump            J or Space      Z               A        (again in the air: double jump, or home in)
Attack          K               X               X or B   (hold: charged blast)
Dash            L or Shift      C               RB or Y  (also once in the air)
Room map        Tab or M                        Back"""


def fail(text):
    sys.exit('Release stopped: ' + text)


def godot(program, args, home, limit=300):
    env = dict(os.environ, APPDATA=str(home), XDG_DATA_HOME=str(home))
    p = subprocess.run([str(program), *map(str, args)], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=limit)
    out = p.stdout.decode('utf8', 'replace')
    return p.returncode, [l for l in out.splitlines() if 'ERROR' in l and not NOISE.search(l)], out


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument('--web', action='store_true'); a = a.parse_args()
    program = find_godot()
    version = re.search(r'config/version="(.*)"', (PROJECT / 'project.godot').read_text(encoding='utf8'))[1]
    work = Path(tempfile.mkdtemp(prefix='helio_release_'))
    try:
        game = work / 'game'
        print('Copying and importing...', flush=True)
        shutil.copytree(PROJECT, game, ignore=lambda d, names: [n for n in names if n in SKIP])
        godot(program, ['--path', game, '--headless', '--import'], work)
        for kind, file in [('Windows', 'ReturnOfHelio.exe')] + ([('Web', 'index.html')] if a.web else []):
            print(f'Building {kind}...', flush=True)
            name = f'ReturnOfHelio-{version}-{kind.lower()}'
            made = work / name
            made.mkdir()
            code, errors, out = godot(program, ['--path', game, '--headless', '--export-release', kind, made / file], work)
            if code or errors or not (made / file).exists():
                fail(f'{kind} could not be built.\n' + '\n'.join(errors or out.splitlines()[-15:]))
            if kind == 'Windows':
                if os.name == 'nt':
                    code, errors, out = godot(made / file, ['--audio-driver', 'Dummy', '--position', '4000,4000', '--quit-after', '300'], work / 'home', 60)
                    if code or errors:
                        fail('the finished game does not start properly.\n' + '\n'.join(errors or [f'It ended with code {code}.']))
                    print('The finished game starts.')
                (made / 'READ ME.txt').write_text(README.format(version=version, keys=KEYS), encoding='utf8', newline='\r\n')
                for f in ('LICENSE.txt', 'COPYRIGHT.txt'):
                    if (Path(program).parent / f).exists():
                        shutil.copy(Path(program).parent / f, made / ('GODOT_' + f))
            target = PROJECT / 'build'
            target.mkdir(exist_ok=True)
            if (target / name).exists():
                shutil.rmtree(target / name)          # an earlier build of the same version
            shutil.copytree(made, target / name)
            shutil.make_archive(str(target / name), 'zip', work, name)
            print(f'Done: build/{name}.zip  ({(target / (name + ".zip")).stat().st_size / 1e6:.0f} MB)')
    finally:
        shutil.rmtree(work, ignore_errors=True)       # only the folder made above


if __name__ == '__main__':
    main()
