"""Builds a version of the game to hand to other people. Needs Godot 4.8 with its export templates.

    python tools/release.py          Windows: a folder and a .zip in build/
    python tools/release.py --web    the browser version as well, a .zip ready for itch.io

The browser version has MIDI files and tools/web/midi_player.js instead of recorded music, its own loading screen, and
the small engine tools/web/engine.zip if that fits the installed Godot (tools/web/README.md). It works on a temporary copy, starts the finished Windows game once to see that it runs, and never touches your save.
The version number is config/version in project.godot. Nothing is uploaded anywhere."""
import argparse, os, re, shutil, subprocess, sys, tempfile
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(PROJECT / 'tests')); sys.dont_write_bytecode = True
from run import find_godot, NOISE

WEB = PROJECT / 'tools' / 'web'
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


def prepare_web(game, program, work):
    """Settings that only the itch.io version has; exporting from the Godot editor gives a plain, larger one."""
    songs = sorted(p.stem for p in (PROJECT / 'assets/audio/midi').glob('*.mid'))
    recorded = sorted(p.stem for p in (PROJECT / 'assets/audio/music').glob('*.ogg'))
    if songs != recorded:
        fail(f'the MIDI files and the recorded music differ: {sorted(set(songs) ^ set(recorded))}. Run tools/audio/gen_midi.py.')
    shell = (WEB / 'shell.html').read_text(encoding='utf8').replace('$SONGS', ' '.join(songs))
    (work / 'shell.html').write_text(shell, encoding='utf8')
    f = game / 'export_presets.cfg'
    web, rest = f.read_text(encoding='utf8').split('[preset.1]')
    changes = {'html/custom_html_shell': (work / 'shell.html').as_posix(), 'exclude_filter': 'documents/*, tools/*, build/*, tests/*, references/*, assets/audio/music/*'}
    engine, version = WEB / 'engine.zip', subprocess.run([str(program), '--version'], stdout=subprocess.PIPE).stdout.decode().strip()
    made_for = (WEB / 'engine.txt').read_text(encoding='utf8').strip() if engine.exists() else ''
    if made_for and version.startswith(made_for):
        changes['custom_template/release'] = engine.as_posix()
    else:
        print(f'  tools/web/engine.zip is for Godot {made_for or "?"}, this is {version}: using the standard engine, which is larger.')
    for k, v in changes.items():
        web, n = re.subn(rf'(?m)^{re.escape(k)}=".*"$', lambda _: f'{k}="{v}"', web)
        if n != 1:
            fail(f'export_presets.cfg has no {k} for the web.')
    f.write_text(web + '[preset.1]' + rest, encoding='utf8')


def finish_web(made):
    (made / 'music').mkdir()
    for f in (PROJECT / 'assets/audio/midi').glob('*.mid'):
        shutil.copy(f, made / 'music' / f.name)
    shutil.copy(WEB / 'midi_player.js', made)
    shutil.copy(PROJECT / 'assets/gfx/logo.png', made)
    (made / 'index.png').unlink(missing_ok=True)      # the standard loading picture, not used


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
            if kind == 'Web':
                prepare_web(game, program, work)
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
            else:
                finish_web(made)
            for f in ('LICENSE.txt', 'COPYRIGHT.txt'):
                if (Path(program).parent / f).exists():
                    shutil.copy(Path(program).parent / f, made / ('GODOT_' + f))
            target = PROJECT / 'build'
            target.mkdir(exist_ok=True)
            if (target / name).exists():
                shutil.rmtree(target / name)          # an earlier build of the same version
            shutil.copytree(made, target / name)
            # itch.io looks for index.html, so the browser version has no folder around it
            shutil.make_archive(str(target / name), 'zip', *((made,) if kind == 'Web' else (work, name)))
            print(f'Done: build/{name}.zip  ({(target / (name + ".zip")).stat().st_size / 1e6:.0f} MB)')
    finally:
        shutil.rmtree(work, ignore_errors=True)       # only the folder made above


if __name__ == '__main__':
    main()
