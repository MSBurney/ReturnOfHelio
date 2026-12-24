"""Writes every song of songs.py as a standard MIDI file for the browser version.
Usage: gen_midi.py [assets/audio/midi]   (needs numpy, like gen_audio.py)

Channel 1 and 2 are the two square waves, 3 is the triangle bass, 10 the drums (General MIDI keys).
tools/web/midi_player.js plays them with the sound of the console. Beyond plain notes it reads:
  CC 16  width of the square wave: 0-3      CC 17  how a note fades: 0-5, ENV in apu.py
  CC 1   vibrato on or off                  a chord on one channel is played as a fast arpeggio
Any other MIDI file with notes on these channels works too."""
import os, struct, sys
from apu import parse, expand
import songs

PPQ = 48
DRUMS = dict(k=36, s=38, h=42, o=46, t=45, c=49)


def var(n):
    out = [n & 127]
    while n > 127:
        n >>= 7
        out.insert(0, n & 127 | 128)
    return bytes(out)


def chunk(events, end):
    """events: (tick, order, bytes); note ends come before settings, settings before new notes"""
    out, now = b'', 0
    for t, _, b in sorted(events, key=lambda e: e[:2]):
        out += var(t - now) + b
        now = t
    out += var(end - now) + b'\xff\x2f\x00'
    return b'MTrk' + struct.pack('>I', len(out)) + out


def text(kind, s):
    return bytes([255, kind, len(s)]) + s.encode()


def voice(mml, ch, name, program):
    notes, total = parse(mml, name)
    ev = [(0, 0, text(3, name)), (0, 1, bytes([0xC0 | ch, program]))]
    now = [None] * 3
    for t, length, m, vol, duty, env, arp, vib in notes:
        if m is None:
            continue
        for i, (cc, x) in enumerate(((16, duty), (17, env), (1, 64 if vib else 0))):
            if now[i] != x:
                now[i] = x
                ev.append((t, 1, bytes([0xB0 | ch, cc, x])))
        for k, a in enumerate(arp):
            ev.append((t, 2 + k, bytes([0x90 | ch, m + a, vol * 8])))
            ev.append((t + length, 0, bytes([0x80 | ch, m + a, 0])))
    return ev, total


def drums(pattern):
    ev = [(0, 0, text(3, 'drums'))]
    for i, c in enumerate(expand(pattern).replace(' ', '').replace('|', '')):
        if c in DRUMS:
            ev += [(i * 12, 2, bytes([0x99, DRUMS[c], 100])), (i * 12 + 6, 0, bytes([0x89, DRUMS[c], 0]))]
    return ev


def song(name, d):
    p1, total = voice(d['p1'], 0, 'square 1', 80)
    parts = [p1, voice(d['p2'], 1, 'square 2', 80)[0], voice(d['tri'], 2, 'triangle', 38)[0], drums(d['dr'])]
    tempo = [(0, 0, text(3, name)), (0, 1, b'\xff\x51\x03' + round(60e6 / d['bpm']).to_bytes(3, 'big')), (0, 1, b'\xff\x58\x04\x04\x02\x18\x08')]
    return b'MThd' + struct.pack('>IHHH', 6, 1, len(parts) + 1, PPQ) + b''.join(chunk(p, total) for p in [tempo] + parts)


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'assets/audio/midi'
    os.makedirs(out, exist_ok=True)
    size = 0
    for n, d in {**songs.S, **songs.J}.items():
        data = song(n, d)
        size += len(data)
        with open(f'{out}/{n}.mid', 'wb') as f:
            f.write(data)
    print(f'{len(songs.S) + len(songs.J)} songs, {size / 1000:.0f} KB')
