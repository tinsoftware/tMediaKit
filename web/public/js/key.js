// tMediaKit web – Đổi tông bài hát: giải mã bằng Web Audio → dò tông (Krumhansl–Kessler) + BPM → đổi tông ±6 nửa cung giữ tốc độ,
// đổi tốc độ 0,8–1,2 giữ tông (phase vocoder trong Web Worker, mỗi kênh một worker) → nghe thử, tải WAV 16-bit. Không gửi file đi đâu.
import { U, $, f, say, download, baseName, tstr, wav } from './ui.js';
import { chordOf, transpose } from './key-core.js';

const msg = $('tkm'), semIn = $('tks'), semOut = $('tksv'), tempoIn = $('tkt'), playBtn = $('tkp'), dl = $('tkd'), go = $('tkg');
const NOTES = String(U.keyNotes || '').split('|');
let buf = null, name = 'song', key = null, out = null, outFor = '', busy = false, ac = null, src = null, seq = 0;
const workers = [];
const audioCtx = () => (ac ||= new (window.AudioContext || window.webkitAudioContext)());

/** gửi việc cho worker i → Promise kết quả; onProg(0..1) */
function job(i, data, transfer = [], onProg = null) {
  if (!workers[i]) workers[i] = new Worker(new URL('./key-worker.js', import.meta.url), { type: 'module' });
  const w = workers[i], id = ++seq;
  return new Promise((res, rej) => {
    const h = (e) => {
      if (e.data.id !== id) return;
      if (e.data.progress != null) { if (onProg) onProg(e.data.progress); return; }
      w.removeEventListener('message', h);
      if (e.data.error) rej(new Error(e.data.error)); else res(e.data.result);
    };
    w.addEventListener('message', h);
    w.postMessage({ id, ...data }, transfer);
  });
}

const keyName = (tonic, minor) => `${NOTES[tonic] || ''} ${minor ? U.keyMin : U.keyMaj} · ${chordOf(tonic, minor)}`;
const semis = () => Math.max(-6, Math.min(6, Math.round(+semIn.value || 0)));
const tempo = () => Math.max(0.8, Math.min(1.2, +tempoIn.value || 1));
const sig = () => `${semis()}|${tempo()}`;

function showSettings() {
  const st = semis();
  semOut.textContent = (st > 0 ? '+' : st < 0 ? '−' : '') + Math.abs(st);
  $('tkx').textContent = key ? keyName(transpose(key.tonic, st), key.minor) : '–';
  $('tkbn').textContent = bpmText(tempo());
  dl.disabled = !buf || busy;
  go.disabled = !buf || busy;
}

const bpmText = (k = 1) => {
  const b = buf && buf.bpm;
  if (!b) return '–';
  const v = (x) => (Math.round(x * k * 10) / 10).toLocaleString(U.keyLocale || 'vi');
  return v(b.bpm) + ' BPM' + (b.alt ? ` (${U.keyOr} ${v(b.alt)})` : '');
};

semIn.oninput = () => { showSettings(); };
tempoIn.onchange = () => { showSettings(); };
$('tkup').onclick = () => { semIn.value = 5; showSettings(); };
$('tkdown').onclick = () => { semIn.value = -5; showSettings(); };
$('tkzero').onclick = () => { semIn.value = 0; tempoIn.value = '1'; showSettings(); };

$('tkf').onchange = async (e) => {
  const file = e.target.files[0];
  if (!file) return;
  stop();
  buf = null; key = null; out = null; outFor = '';
  ['tkk', 'tkb'].forEach((id) => { $(id).textContent = '…'; });
  say(msg, U.decoding);
  showSettings();
  let b;
  try {
    b = await audioCtx().decodeAudioData(await file.arrayBuffer());
  } catch (err) {
    say(msg, U.badAudio, true);
    ['tkk', 'tkb'].forEach((id) => { $(id).textContent = '–'; });
    return;
  }
  buf = b;
  name = baseName(file.name);
  $('tkn').textContent = `${file.name} · ${tstr(buf.duration)} · ${buf.sampleRate} Hz · ${buf.numberOfChannels} ch`;
  showSettings();
  say(msg, U.keyAnalyzing);
  // trộn mono cho phân tích
  const n = buf.length, mono = new Float32Array(n);
  for (let c = 0; c < buf.numberOfChannels; c++) { const d = buf.getChannelData(c); for (let i = 0; i < n; i++) mono[i] += d[i] / buf.numberOfChannels; }
  const mine = buf;
  try {
    const r = await job(0, { cmd: 'analyze', x: mono, sr: buf.sampleRate }, [mono.buffer]);
    if (buf !== mine) return;
    key = r.key;
    buf.bpm = r.bpm;
    $('tkk').textContent = key ? keyName(key.tonic, key.minor) : '–';
    $('tkkc').textContent = key ? f(U.keyConf, Math.round(Math.max(0, key.corr) * 100)) + (key.margin < 0.05 ? ' · ' + U.keyUnsure : '') : '';
    $('tkb').textContent = bpmText();
    $('tkbc').textContent = r.bpm ? f(U.keyConf, Math.round(r.bpm.conf * 100)) : '';
    say(msg, U.keyReady);
  } catch (err) {
    say(msg, U.badAudio + ' ' + err.message, true);
  }
  showSettings();
};

/** đổi tông / tốc độ cả bài (mỗi kênh một worker) → AudioBuffer */
async function process() {
  if (!buf || busy) return null;
  if (out && outFor === sig()) return out;
  const st = semis(), tp = tempo();
  if (!st && tp === 1) return buf;
  busy = true;
  showSettings();
  const t0 = performance.now(), chs = buf.numberOfChannels, prog = new Array(chs).fill(0);
  const tick = () => say(msg, f(U.keyWorking, Math.round(prog.reduce((a, p) => a + p, 0) / chs * 100)));
  tick();
  try {
    const res = await Promise.all(Array.from({ length: chs }, (_, c) => {
      const x = buf.getChannelData(c).slice();
      return job(c % 2, { cmd: 'shift', x, sr: buf.sampleRate, semis: st, tempo: tp }, [x.buffer], (p) => { prog[c] = p; tick(); });
    }));
    const len = res[0].length, ab = audioCtx().createBuffer(chs, len, buf.sampleRate);
    let peak = 0;
    for (const r of res) for (let i = 0; i < len; i++) { const v = Math.abs(r[i]); if (v > peak) peak = v; }
    const k = peak > 0.99 ? 0.99 / peak : 1;      // phase vocoder có thể vượt đỉnh gốc một chút → hạ cho khỏi rè
    res.forEach((r, c) => { const d = ab.getChannelData(c); for (let i = 0; i < len; i++) d[i] = r[i] * k; });
    out = ab;
    outFor = `${st}|${tp}`;
    say(msg, f(U.keyDone, ((performance.now() - t0) / 1000).toLocaleString(U.keyLocale || 'vi', { maximumFractionDigits: 1 })));
    return ab;
  } catch (err) {
    say(msg, String(err.message || err), true);
    return null;
  } finally {
    busy = false;
    showSettings();
  }
}

function stop() {
  if (src) { try { src.stop(); } catch (e) { /* đã dừng */ } src = null; }
  playBtn.lastChild.textContent = U.keyPlay;
}

playBtn.onclick = async () => {
  if (src) return stop();
  if (!buf) return say(msg, U.keyNeed, true);
  const ab = await process();
  if (!ab) return;
  const c = audioCtx();
  if (c.state === 'suspended') await c.resume();
  src = c.createBufferSource();
  src.buffer = ab;
  src.connect(c.destination);
  src.onended = () => { if (src) stop(); };
  src.start();
  playBtn.lastChild.textContent = U.pause;
};

go.onclick = () => { stop(); process(); };

dl.onclick = async () => {
  const ab = await process();
  if (!ab) return;
  const st = semis(), tp = tempo();
  const tag = [st ? (st > 0 ? '+' : '-') + Math.abs(st) : '', tp !== 1 ? 'x' + tp : ''].filter(Boolean).join(' ');   // tên file chỉ dùng ký tự ASCII
  download(wav(ab), `${name}${tag ? ` (${tag})` : ''}.wav`);
};

showSettings();
