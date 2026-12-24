// Plays the game's MIDI files with the sound of an 8-bit console: two square waves, a triangle and drums.
// The browser version uses it instead of recorded music. A port of tools/audio/apu.py, so both sound the same.
//
// The file runs in two places. In a worker it turns a MIDI file into sound, so the game never stutters.
// In the page it is HelioMidi, which scripts/core/song_player.gd talks to.
'use strict';

const HelioSynth = (() => {
	const CPU = 1789773, RATE = 44100, OVER = 2, FS = RATE * OVER, FRAME = FS / 60;
	const DUTY = [0.125, 0.25, 0.5, 0.75];
	const PERIOD = [4, 8, 16, 32, 64, 96, 128, 160, 202, 254, 380, 508, 762, 1016, 2034, 4068];
	const ENV = [[1], [1, 1, .9, .8, .75, .7, .65, .6, .55, .5, .46, .43, .4, .37, .34, .32, .3], [1, .9, .7, .5, .3, .15, 0],
		[.4, .6, .8, .9, 1, 1, .95, .9, .85, .8], [1, .95, .85, .8, .75, .7, .68, .66, .64, .62, .6], [1, .6, .4, .3, .22, .16, .12, .08, .05, .03, 0]];
	// noise: [period, volume of each frame]; hit: [from Hz, to Hz, seconds, loudness, hiss]
	const KICK = {noise: [12, [7, 3]], hit: [210, 48, .16, 46, 0]}, SNARE = {noise: [5, [12, 9, 7, 5, 4, 3, 2, 1]], hit: [260, 150, .13, 34, .8]};
	const HAT = {noise: [2, [5, 2, 1]]}, OPEN = {noise: [3, [6, 5, 4, 4, 3, 3, 2, 2, 1, 1]]}, TOM = {hit: [260, 90, .17, 42, 0]};
	const CRASH = {noise: [4, [12, 11, 10, 9, 8, 8, 7, 7, 6, 6, 5, 5, 4, 4, 3, 3, 2, 2, 2, 1, 1, 1]]};
	const DRUMS = {35: KICK, 36: KICK, 37: SNARE, 38: SNARE, 39: SNARE, 40: SNARE, 42: HAT, 44: HAT, 46: OPEN, 41: TOM, 43: TOM, 45: TOM, 47: TOM, 48: TOM, 50: TOM,
		49: CRASH, 51: HAT, 52: CRASH, 55: CRASH, 57: CRASH};
	const hz = (m) => 440 * 2 ** ((m - 69) / 12);
	const step = (f, div, low) => CPU / (div * (Math.min(Math.max(Math.round(CPU / (div * Math.max(f, 1)) - 1), low), 2047) + 1));

	let hiss = null;
	function noiseBits() {
		if (hiss) return hiss;
		hiss = new Uint8Array(32767);
		for (let i = 0, r = 1; i < hiss.length; i++) {
			hiss[i] = r & 1;
			r = (r >> 1) | (((r & 1) ^ ((r >> 1) & 1)) << 14);
		}
		return hiss;
	}

	/** Reads a standard MIDI file: {ticks, division, tempo, notes[16]}. */
	function read(buffer) {
		const d = new DataView(buffer);
		if (d.byteLength < 14 || d.getUint32(0) !== 0x4d546864) throw new Error('This is not a MIDI file.');
		const song = {division: d.getUint16(12), tempo: [], ticks: 0, notes: Array.from({length: 16}, () => [])};
		let at = 8 + d.getUint32(4);
		while (at + 8 <= d.byteLength) {
			const track = d.getUint32(at) === 0x4d54726b;
			const end = Math.min(at + 8 + d.getUint32(at + 4), d.byteLength);
			let p = at + 8, tick = 0, status = 0;
			at = end;
			if (!track) continue;
			const num = () => { let n = 0, b; do { b = d.getUint8(p++); n = n << 7 | b & 127; } while (b & 128); return n; };
			const open = {}, cc = {};
			while (p < end) {
				tick += num();
				if (d.getUint8(p) & 128) status = d.getUint8(p++);
				if (status === 0xff) {
					const kind = d.getUint8(p++), len = num();
					if (kind === 0x51) song.tempo.push([tick, d.getUint8(p) << 16 | d.getUint8(p + 1) << 8 | d.getUint8(p + 2)]);
					p += len;
					continue;
				}
				if (status >= 0xf0) { p += num(); continue; }
				const kind = status >> 4, ch = status & 15, a = d.getUint8(p++), b = kind === 12 || kind === 13 ? 0 : d.getUint8(p++);
				const key = ch << 7 | a;
				if (kind === 11) cc[ch << 7 | a] = b;
				if (kind === 9 || kind === 8) {
					if (open[key]) { open[key].end = tick; delete open[key]; }
					if (kind === 9 && b) {
						const get = (n, other) => cc[ch << 7 | n] === undefined ? other : cc[ch << 7 | n];
						open[key] = {t: tick, end: tick, key: a, vol: Math.round(b / 8), duty: get(16, 2) & 3, env: Math.min(get(17, 4), 5), vib: get(1, 0) > 0};
						song.notes[ch].push(open[key]);
					}
				}
			}
			for (const k in open) open[k].end = tick;
			song.ticks = Math.max(song.ticks, tick);
		}
		song.tempo.sort((x, y) => x[0] - y[0]);
		return song;
	}

	/** Turns a MIDI file into samples at 44100 Hz. A loop begins again without a seam. */
	function render(buffer, loop) {
		const song = read(buffer);
		const marks = [[0, 0, 500000]];                  // [tick, frame, microseconds per beat]
		const frame = (t) => {
			let m = marks[0];
			for (const x of marks) if (x[0] <= t) m = x;
			return m[1] + (t - m[0]) * m[2] * 60 / 1e6 / song.division;
		};
		for (const [t, us] of song.tempo) marks.push([t, frame(t), us]);
		const frames = Math.max(1, Math.round(frame(song.ticks))), size = frames * FRAME;
		const [p1, p2, tri] = [0, 1, 2].map((ch) => tonal(song.notes[ch], frames, frame, ch === 2));
		const per = new Uint8Array(frames), loud = new Uint8Array(frames), hits = new Float64Array(size), bits = noiseBits();
		for (const n of song.notes[9].sort((x, y) => x.t - y.t)) {
			const drum = DRUMS[n.key], a = Math.round(frame(n.t));
			if (!drum) continue;
			if (drum.noise) drum.noise[1].forEach((v, k) => { if (a + k < frames) { per[a + k] = drum.noise[0]; loud[a + k] = v; } });
			if (!drum.hit) continue;
			const [from, to, len, amp, mix] = drum.hit, count = Math.floor(len * FS);
			for (let i = 0, ph = 0; i < count && a * FRAME + i < size; i++) {
				const t = i / FS;
				ph += to + (from - to) * Math.exp(-t * 38);
				let w = Math.sin(2 * Math.PI * ph / FS) * Math.exp(-t * 9 / len * .45);
				if (mix) w = w * .6 + mix * (bits[Math.floor(i / 5) % 32767] * 2 - 1) * Math.exp(-t * 22);
				hits[a * FRAME + i] = Math.round(w * amp / 2) * 2;
			}
		}
		const out = new Float32Array(frames * FRAME / OVER), pulses = new Float64Array(31);
		for (let i = 1; i < 31; i++) pulses[i] = 95.88 / (8128 / i + 100);
		let a1 = 0, a2 = 0, a3 = 0, a4 = 0, gate = 0, sum = 0, half = 0;
		const ease = 1 / 32;                             // the triangle fades in and out over a few samples, or it would click
		for (let f = 0, i = 0; f < frames; f++) {
			const s1 = step(p1.f[f], 16, 7) / FS, s2 = step(p2.f[f], 16, 7) / FS, s3 = step(tri.f[f], 32, 1) / FS, s4 = CPU / PERIOD[per[f]] / FS;
			const v1 = p1.v[f], v2 = p2.v[f], v4 = loud[f], on = tri.v[f] > 0 ? 1 : 0, d1 = p1.d[f], d2 = p2.d[f];
			for (let k = 0; k < FRAME; k++, i++) {
				a1 += s1; if (a1 >= 1) a1 -= 1;
				a2 += s2; if (a2 >= 1) a2 -= 1;
				a3 += s3; if (a3 >= 1) a3 -= 1;
				a4 += s4; if (a4 >= 32767) a4 -= 32767;
				gate += (on - gate) * ease;
				const s = Math.floor(a3 * 32), t = (s < 16 ? 15 - s : s - 16) * gate + 7.5 * (1 - gate);
				const z = t / 8227 + bits[Math.floor(a4)] * v4 / 12241 + (hits[i] + 64) / 22638;
				const x = pulses[Math.min((a1 < d1 ? v1 : 0) + (a2 < d2 ? v2 : 0), 30)] + 159.79 / (1 / z + 100);
				if (i & 1) { half = (half + x) / 2; out[i >> 1] = half; sum += half; } else half = x;
			}
		}
		// The console's output stage: a high-pass at 38 Hz and a low-pass at 13 kHz. A loop runs through twice so that its ends fit.
		const mean = sum / out.length, hp = Math.exp(-2 * Math.PI * 38 / RATE), lp = 1 - Math.exp(-2 * Math.PI * 13000 / RATE);
		let last = 0, y = 0, z = 0, peak = 0;
		for (let i = loop ? Math.max(0, out.length - RATE) : 0; loop && i < out.length; i++) { const x = out[i] - mean; y = hp * (y + x - last); last = x; z += lp * (y - z); }
		for (let i = 0; i < out.length; i++) {
			const x = out[i] - mean;
			y = hp * (y + x - last); last = x; z += lp * (y - z);
			out[i] = z;
			peak = Math.max(peak, Math.abs(z));
		}
		for (let i = 0; peak > 0 && i < out.length; i++) out[i] *= .72 / peak;
		return out;
	}

	/** Pitch, volume and width of one voice for every frame. Notes that sound together take turns, one frame each. */
	function tonal(notes, frames, frame, bass) {
		const f = new Float64Array(frames), v = new Uint8Array(frames), d = new Float32Array(frames).fill(.5);
		notes.forEach((n, i) => { n.i = i; });
		notes.sort((x, y) => x.t - y.t || x.i - y.i);
		for (let i = 0; i < notes.length;) {
			let j = i + 1;
			while (j < notes.length && notes[j].t === notes[i].t) j++;
			const chord = notes.slice(i, j), n = chord[0], next = j < notes.length ? notes[j].t : Infinity;
			const a = Math.round(frame(n.t)), b = Math.min(Math.round(frame(Math.min(n.end, next))), frames), env = ENV[n.env];
			for (let k = 0; k < b - a; k++) {
				let m = chord[k % chord.length].key;
				if (n.vib && b - a > 14 && k > 12) m += .18 * Math.sin(k * .75);
				const quiet = bass ? b - a > 4 && k >= b - a - 2 : b - a > 3 && k === b - a - 1;
				f[a + k] = hz(m);
				v[a + k] = quiet ? 0 : Math.round(n.vol * env[Math.min(k, env.length - 1)]);
				d[a + k] = DUTY[n.duty];
			}
			i = j;
		}
		return {f, v, d};
	}
	return {read, render, RATE};
})();

if (typeof module !== 'undefined') {
	module.exports = HelioSynth;
} else if (typeof window === 'undefined') {
	onmessage = (e) => {
		try {
			const sound = HelioSynth.render(e.data.file, e.data.loop);
			postMessage({id: e.data.id, sound}, [sound.buffer]);
		} catch (err) { postMessage({id: e.data.id, error: String(err)}); }
	};
} else {
	window.HelioMidi = (() => {
		const KEEP = 4;                                    // songs held in memory; making one again takes a moment
		const here = document.currentScript.src;
		const files = {}, songs = new Map(), waiting = {};
		let context = null, output = null, worker = null, id = 0;

		function start() {
			if (!context) {
				context = new (window.AudioContext || window.webkitAudioContext)();
				output = context.createGain();
				output.connect(context.destination);
			}
			if (context.state !== 'running' && !document.hidden) context.resume().catch(() => {});
		}
		// Browsers keep a page silent until it is clicked or a key is pressed.
		for (const e of ['pointerdown', 'pointerup', 'keydown', 'touchend']) window.addEventListener(e, start, {capture: true, passive: true});
		document.addEventListener('visibilitychange', () => {
			if (!context) return;
			if (document.hidden) context.suspend().catch(() => {}); else start();
		});

		const file = (name) => files[name] = files[name] || fetch(new URL(`music/${name}.mid`, here)).then((r) => {
			if (!r.ok) throw new Error(`${name}.mid is missing (${r.status})`);
			return r.arrayBuffer();
		}).catch((e) => { delete files[name]; throw e; });

		function make(data, loop) {
			if (!worker) {
				worker = new Worker(here);
				worker.onmessage = (e) => { const w = waiting[e.data.id]; delete waiting[e.data.id]; if (e.data.sound) w[0](e.data.sound); else w[1](new Error(e.data.error)); };
				worker.onerror = () => { for (const k in waiting) { waiting[k][1](new Error('worker')); delete waiting[k]; } };
			}
			return new Promise((yes, no) => { waiting[++id] = [yes, no]; worker.postMessage({id, file: data, loop}); });
		}

		function song(name, loop) {
			let s = songs.get(name);
			if (!s) {
				s = file(name).then((data) => make(data, loop).catch(() => HelioSynth.render(data, loop))).then((sound) => {
					const b = context.createBuffer(1, sound.length, HelioSynth.RATE);
					b.copyToChannel(sound, 0);
					return b;
				});
				s.catch((e) => { console.warn('Music:', e.message); songs.delete(name); });
			}
			songs.delete(name);
			songs.set(name, s);                              // most recently used last
			if (songs.size > KEEP) songs.delete(songs.keys().next().value);
			return s;
		}

		/** One tune at a time: play, pause, stop. ended is called when a tune that does not loop is over. */
		class Voice {
			constructor() {
				start();
				this.gain = context.createGain();
				this.gain.connect(output);
				this.ended = null;
				this.playing = false;
				this.paused = false;
				this.turn = 0;
			}
			play(name, loop) {
				this.stop();
				this.playing = true;
				this.paused = false;
				this.loop = loop;
				this.at = 0;
				this.buffer = null;
				const turn = this.turn;
				song(name, loop).then((b) => {
					if (turn !== this.turn) return;
					this.buffer = b;
					if (!this.paused) this._run();
				}, () => { if (turn === this.turn) this._over(); });
			}
			_run() {
				const s = this.source = context.createBufferSource();
				s.buffer = this.buffer;
				s.loop = this.loop;
				s.connect(this.gain);
				s.onended = () => { if (this.source === s) this._over(); };
				this.since = context.currentTime - this.at;
				s.start(0, this.at);
			}
			_over() {
				this.source = null;
				this.playing = false;
				if (this.ended) this.ended();
			}
			_halt() {
				const s = this.source;
				this.source = null;
				if (s) { s.onended = null; s.stop(); s.disconnect(); }
			}
			pause(on) {
				if (on === this.paused || !this.playing) return;
				this.paused = on;
				if (!this.buffer) return;
				if (on) {
					if (!this.source) return;
					this.at = (context.currentTime - this.since) % this.buffer.duration;
					this._halt();
				} else this._run();
			}
			stop() {
				this.turn++;
				this.playing = false;
				this._halt();
			}
			volume(v) { this.gain.gain.setTargetAtTime(v, context.currentTime, .015); }
		}
		return {
			voice: () => new Voice(),
			/** loads the small MIDI files ahead of time */
			preload: (names) => names.split(' ').forEach((n) => file(n).catch(() => {})),
			state: () => context ? context.state : 'none',
		};
	})();
}
