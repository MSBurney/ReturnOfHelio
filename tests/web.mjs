// Plays the browser version in a real browser. Needs Node 22+ and Edge, Chrome or Firefox, nothing else.
//
//     python tools/release.py --web
//     node tests/web.mjs build/ReturnOfHelio-0.3.2-web              Edge or Chrome
//     node tests/web.mjs build/ReturnOfHelio-0.3.2-web --firefox
//
// The page runs inside a frame of another address, as on itch.io, in a new, empty browser profile.
// The gamepad at the end is simulated: plug <name>, then pad <button number of the browser's standard layout>.
// Options: --shots folder   screenshots, --steps "..."   other steps than the ones below, --slow 4   a processor that much slower
import http from 'node:http';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import {spawn} from 'node:child_process';

const args = process.argv.slice(2);
const option = (n) => args.includes(n) ? args[args.indexOf(n) + 1] : null;
const root = path.resolve(args[0] || '.'), firefox = args.includes('--firefox'), shots = option('--shots'), slow = Number(option('--slow') || 1);
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const PLACES = firefox ? ['C:/Program Files/Mozilla Firefox/firefox.exe', '/usr/bin/firefox', '/Applications/Firefox.app/Contents/MacOS/firefox']
	: ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe', '/usr/bin/google-chrome', '/usr/bin/chromium', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'];
const program = process.env.BROWSER_PATH || PLACES.find((p) => fs.existsSync(p));
if (!fs.existsSync(path.join(root, 'index.html')) || !program) { console.log(program ? `No index.html in ${root}` : 'No browser found. Set BROWSER_PATH.'); process.exit(1); }

// ---- two servers: the game, compressed like on itch.io, and a page around it
const TYPES = {'.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.mid': 'audio/midi'};
let sent = 0;
const packed = {};
const game = http.createServer((q, r) => {
	const f = path.join(root, decodeURIComponent(q.url.split('?')[0]).replace(/\/$/, '/index.html'));
	if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404).end(); return; }
	const type = TYPES[path.extname(f)] || 'application/octet-stream', zip = /\.(html|js|wasm|pck)$/.test(f);
	const body = packed[f] ??= zip ? zlib.gzipSync(fs.readFileSync(f), {level: 6}) : fs.readFileSync(f);
	sent += body.length;
	r.writeHead(200, {'content-type': type, 'content-length': body.length, ...(zip ? {'content-encoding': 'gzip'} : {})}).end(body);
});
const outer = http.createServer((q, r) => r.writeHead(200, {'content-type': 'text/html'}).end(`<body style="margin:0;background:#246"><p id="beside" style="height:20px;margin:0">page around the game</p>
<iframe id="g" src="http://127.0.0.1:${game.address().port}/index.html" width="1278" height="720" style="border:0" allow="autoplay; fullscreen *; gamepad" allowfullscreen></iframe>`));
await new Promise((r) => game.listen(0, '127.0.0.1', r));
await new Promise((r) => outer.listen(0, 'localhost', r));

// Notes what the music does, before the game's own scripts run.
const SPY = `(() => { if (window.top === window) return;
	window.spy = {plays: [], volume: [], errors: []};
	const play = AudioBufferSourceNode.prototype.start;
	AudioBufferSourceNode.prototype.start = function (...a) { if (this.buffer && this.buffer.duration > 1) spy.plays.push([+this.buffer.duration.toFixed(1), this.loop]); return play.apply(this, a); };
	const to = AudioParam.prototype.setTargetAtTime;
	AudioParam.prototype.setTargetAtTime = function (v, ...a) { if (spy.volume.at(-1) !== v) spy.volume.push(v); return to.call(this, v, ...a); };
	const pad = window.testPad = {id: '', index: 0, connected: true, mapping: 'standard', timestamp: 0, axes: [0, 0, 0, 0], buttons: Array.from({length: 17}, () => ({pressed: false, touched: false, value: 0}))};
	navigator.getGamepads = () => [pad.id ? pad : null, null, null, null];
	addEventListener('error', (e) => spy.errors.push(e.message)); addEventListener('unhandledrejection', (e) => spy.errors.push(String(e.reason)));
	let last = 0; spy.frames = []; const tick = (t) => { if (last) spy.frames.push(t - last); last = t; requestAnimationFrame(tick); }; requestAnimationFrame(tick); })()`;

// ---- the browser: Edge and Chrome speak CDP, Firefox speaks WebDriver BiDi
const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'helio_web_'));
const url = `http://localhost:${outer.address().port}/`;
const child = spawn(program, firefox ? ['--headless', '--remote-debugging-port', '0', '--profile', profile, '--no-remote', '--width', '1300', '--height', '900']
	: [...(args.includes('--window') ? ['--window-position=30,30'] : ['--headless=new']), '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', '--no-default-browser-check', '--window-size=1300,900', '--mute-audio', '--disable-renderer-backgrounding', '--disable-background-timer-throttling', '--disable-backgrounding-occluded-windows', 'about:blank'], {stdio: ['ignore', 'pipe', 'pipe']});
const address = await new Promise((yes, no) => {
	let text = '';
	const see = (d) => { text += d; const m = text.match(/(?:DevTools|WebDriver BiDi) listening on (ws:\S+)/); if (m) yes(m[1]); };
	child.stderr.on('data', see); child.stdout.on('data', see);
	setTimeout(() => no(new Error('The browser did not start.\n' + text)), 30000).unref();
});
const socket = new WebSocket(firefox ? address + '/session' : address);
await new Promise((r) => { socket.onopen = r; });
const open = {}, log = [];
let count = 0, frameSession = null, page = null, context = null;
const send = (method, params = {}, sessionId) => new Promise((yes, no) => { open[++count] = [yes, no]; socket.send(JSON.stringify({id: count, method, params, ...(sessionId ? {sessionId} : {})})); });
const note = (kind, text) => { if (!/AudioContext was (not allowed|prevented)|GL Driver Message|favicon/.test(text)) log.push([kind, text]); };
socket.onmessage = async (e) => {
	const m = JSON.parse(e.data);
	if (m.id) { const o = open[m.id]; delete open[m.id]; if (m.error) o[1](new Error(JSON.stringify(m))); else o[0](m.result); return; }
	if (m.method === 'Runtime.consoleAPICalled') note(m.params.type, m.params.args.map((a) => a.value ?? a.description).join(' '));
	if (m.method === 'Runtime.exceptionThrown') note('error', m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text);
	if (m.method === 'log.entryAdded') note(m.params.level, m.params.text || '');
	if (m.method === 'Target.attachedToTarget' && m.params.targetInfo.type === 'iframe') {
		frameSession = m.params.sessionId;
		const s = m.params.sessionId;
		await Promise.all([send('Runtime.enable', {}, s), send('Page.enable', {}, s), send('Emulation.setFocusEmulationEnabled', {enabled: true}, s).catch(() => {}), send('Page.addScriptToEvaluateOnNewDocument', {source: SPY}, s), ...(slow > 1 ? [send('Emulation.setCPUThrottlingRate', {rate: slow}, s)] : [])]);
		await send('Runtime.runIfWaitingForDebugger', {}, s);
	}
};
let run, key, click, shot;
const KEYS = {Enter: ['\r', 13, '\uE006'], Escape: ['', 27, '\uE00C'], ArrowUp: ['', 38, '\uE013'], ArrowDown: ['', 40, '\uE015'], ArrowLeft: ['', 37, '\uE012'], ArrowRight: ['', 39, '\uE014'], Space: [' ', 32, ' ']};
if (firefox) {
	await send('session.new', {capabilities: {}});
	await send('session.subscribe', {events: ['log.entryAdded']});
	context = (await send('browsingContext.create', {type: 'tab'})).context;
	await send('browsingContext.setViewport', {context, viewport: {width: 1300, height: 800}});
	await send('script.addPreloadScript', {functionDeclaration: `() => { ${SPY} }`});
	let inner = null;                                  // the frame with the game; Firefox takes keys and clicks there
	run = async (code) => {
		inner = (await send('browsingContext.getTree', {root: context})).contexts[0].children[0]?.context;
		const r = await send('script.evaluate', {expression: `JSON.stringify(${code})`, target: {context: inner}, awaitPromise: true});
		return r.result?.value === undefined ? null : JSON.parse(r.result.value);
	};
	key = async (k, ms) => { const v = KEYS[k]?.[2] || k.replace('Key', '').toLowerCase(); await send('input.performActions', {context: inner, actions: [{type: 'key', id: 'k', actions: [{type: 'keyDown', value: v}, {type: 'pause', duration: ms}, {type: 'keyUp', value: v}]}]}); };
	click = (x, y) => send('input.performActions', {context: y < 20 ? context : inner, actions: [{type: 'pointer', id: 'm', actions: [{type: 'pointerMove', x, y: y < 20 ? y : y - 20}, {type: 'pointerDown', button: 0}, {type: 'pause', duration: 60}, {type: 'pointerUp', button: 0}]}]});
	shot = async () => (await send('browsingContext.captureScreenshot', {context})).data;
} else {
	const target = (await send('Target.getTargets')).targetInfos.find((t) => t.type === 'page');
	page = (await send('Target.attachToTarget', {targetId: target.targetId, flatten: true})).sessionId;
	await send('Page.enable', {}, page);
	await send('Emulation.setFocusEmulationEnabled', {enabled: true}, page);
	setInterval(() => send('Page.bringToFront', {}, page).catch(() => {}), 300).unref();      // Edge opens a welcome page of its own after a while
	await send('Target.setAutoAttach', {autoAttach: true, waitForDebuggerOnStart: true, flatten: true}, page);
	run = async (code) => { const r = (await send('Runtime.evaluate', {expression: `JSON.stringify(${code})`, awaitPromise: true}, frameSession)).result; return r?.value === undefined ? null : JSON.parse(r.value); };
	key = async (k, ms) => {
		const [text, code] = KEYS[k] || [k.replace('Key', '').toLowerCase(), k.replace('Key', '').charCodeAt(0)], name = k.startsWith('Key') ? text : k === 'Space' ? ' ' : k;
		await send('Input.dispatchKeyEvent', {type: 'keyDown', code: k, key: name, windowsVirtualKeyCode: code, ...(text ? {text} : {})}, page);
		await wait(ms);
		await send('Input.dispatchKeyEvent', {type: 'keyUp', code: k, key: name, windowsVirtualKeyCode: code}, page);
	};
	click = async (x, y) => { for (const type of ['mouseMoved', 'mousePressed', 'mouseReleased']) { await send('Input.dispatchMouseEvent', {type, x, y, button: type === 'mouseMoved' ? 'none' : 'left', clickCount: 1}, page); await wait(60); } };
	shot = async () => (await send('Page.captureScreenshot', {format: 'png'}, page)).data;
}

// Opens the page and waits until the title screen is there. A second time, the same browser still has the save.
async function load() {
	const began = Date.now();
	if (firefox) await send('browsingContext.navigate', {context, url, wait: 'none'}); else await send('Page.navigate', {url}, page);
	for (;;) {
		await wait(100);
		if (await run('typeof spy !== "undefined" && document.readyState === "complete" && !document.getElementById("loading")').catch(() => false)) break;
		const problem = await run('document.getElementById("problem")?.textContent').catch(() => '');
		if (problem || Date.now() - began > 60000) throw new Error('The game did not load: ' + (problem || 'no end after a minute') + JSON.stringify(log));
	}
	console.log(`loaded in ${((Date.now() - began) / 1000).toFixed(1)} s, ${(sent / 1e6).toFixed(1)} MB sent`);
}

// ---- the steps
let bad = 0;
const check = (name, ok, info = '') => { if (!ok) bad++; console.log(ok ? 'ok  ' : 'FAIL', name, info); };
const spy = () => run('({plays: spy.plays, volume: spy.volume, errors: spy.errors, state: HelioMidi.state()})');
const TOUR = `check loaded; shot title; click 640 400; wait 1200; check sound; shot menu; key Enter; wait 900; key Enter; wait 2500; shot story;
	key Escape; wait 3500; shot flight; key Escape; wait 600; check quiet; shot pause; key ArrowDown; key ArrowDown; key ArrowDown; key ArrowDown; key Enter; wait 3000; shot restarted; check loud;
	click 600 10; wait 700; check quiet; shot beside; click 60 400; wait 300; key ArrowDown; key ArrowDown; key ArrowDown; key ArrowDown; key ArrowDown; key Enter; wait 3000; shot fort;
	key Escape; wait 3000; shot opening; key Escape; wait 3000; shot map; reload; click 640 400; wait 1200; shot continue; key Enter; wait 2500; shot mapagain;
	plug DualSense_(Vendor:_054c); pad 0; wait 3500; shot padlevel; pad 9; wait 500; check quiet; shot padpause; pad 1; wait 500; check loud`;
const steps = (option('--steps') || TOUR).split(';').map((s) => s.trim().split(/\s+/)).filter((s) => s[0]);
try {
	await load();
	await wait(1500);
	for (const [what, a, b] of steps) {
		if (what === 'wait') await wait(Number(a));
		else if (what === 'key') { await key(a, Number(b || 80)); await wait(180); }
		else if (what === 'click') await click(Number(a), Number(b));
		else if (what === 'plug') { await run(`(testPad.id = ${JSON.stringify(a.replaceAll('_', ' '))}, dispatchEvent(Object.assign(new Event('gamepadconnected'), {gamepad: testPad})), 1)`); await wait(300); }
		else if (what === 'pad') { for (const on of [1, 0]) { await run(`(testPad.buttons[${a}] = {pressed: !!${on}, touched: !!${on}, value: ${on}}, testPad.timestamp = performance.now(), 1)`); await wait(on ? 120 : 200); } }
		else if (what === 'reload') { await wait(1500); await load(); await wait(1500); }
		else if (what === 'shot') { if (shots) { fs.mkdirSync(shots, {recursive: true}); fs.writeFileSync(path.join(shots, (firefox ? 'firefox_' : 'edge_') + a + '.png'), Buffer.from(await shot(), 'base64')); } }
		else if (what === 'until') { for (let i = 0; i < 600 && !log.some(([, t]) => t.includes(a.replaceAll("_", " "))); i++) { await wait(100); }
			console.log(log.map(([, t]) => t).filter((t) => t.includes(b || a)).join('\n')); }
		else if (what === 'spy') console.log(a || '', JSON.stringify(await spy()));
		else if (what === 'speed') { await run('(spy.frames.length = 0, 1)'); await wait(Number(b || 4000)); const f = (await run('spy.frames')).sort((x, y) => x - y); if (!f.length) { console.log(`speed ${a}: no picture at all`); continue; } console.log(`speed ${a}: ${(1000 * f.length / f.reduce((x, y) => x + y, 0)).toFixed(0)} pictures a second, 99% within ${f[Math.floor(f.length * .99)].toFixed(0)} ms, longest ${f.at(-1).toFixed(0)} ms`); }
		else if (what === 'check') {
			const s = await spy();
			if (a === 'loaded') check('starts without errors', s.errors.length === 0, s.errors.join());
			if (a === 'sound') check('music plays after the first click', s.state === 'running' && s.plays.length > 0 && s.plays[0][1], JSON.stringify(s.plays));
			if (a === 'quiet') { const v = s.volume; check('music is quieter while paused', v.at(-1) < Math.max(...v.slice(1)) * .5, JSON.stringify(v)); }
			if (a === 'loud') { const v = s.volume; check('music is back to full volume', v.at(-1) === Math.max(...v.slice(1)), JSON.stringify(v)); }
		}
	}
	const wrong = log.filter(([k, t]) => /error|warn/i.test(k) || /ERROR|SCRIPT/.test(t));
	check('no errors in the browser console', wrong.length === 0, JSON.stringify(wrong.slice(0, 6)));
} catch (e) { check('finished', false, e.message); }
finally {
	try { await Promise.race([send(firefox ? 'browser.close' : 'Browser.close'), wait(3000)]); } catch {}
	await Promise.race([new Promise((r) => { if (child.exitCode !== null) r(); child.on('exit', r); }), wait(5000)]);
	child.kill(); game.close(); outer.close();
	for (let i = 0; i < 20 && fs.existsSync(profile); i++) { try { fs.rmSync(profile, {recursive: true, force: true}); } catch { await wait(400); } }     // the profile made above
}
process.exit(bad ? 1 : 0);
