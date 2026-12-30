// tMediaKit web – Làm nhạc chuông iPhone: giải mã bằng Web Audio, gợi ý đoạn sôi động nhất, kéo chọn tối đa 30 / 40 giây,
// fade vào / ra, chuẩn hóa → mã hóa AAC-LC bằng WebCodecs (AudioEncoder) → ghép MP4 (m4r-core.js) → tải .m4r.
// Trình duyệt chưa mã hóa được AAC (VD Firefox) → tải WAV và hướng dẫn. Không gửi file đi đâu.
import { U, $, f, say, download, baseName, tstr, wav } from './ui.js';
import { muxM4a, ascFrom, loudestWindow, AAC_RATES } from './m4r-core.js';

const cv = $('rw'), ctx = cv.getContext('2d'), msg = $('rmsg'), inA = $('ra'), inB = $('rb'), dl = $('rd'), dlw = $('rdw'), playBtn = $('rp'), maxIn = $('rmax');
let buf = null, name = 'ringtone', peaks = [], a = 0, b = 0, drag = null, src = null, ac = null, startAt = 0, aacOk = null;

const audioCtx = () => (ac ||= new (window.AudioContext || window.webkitAudioContext)());
const maxLen = () => +maxIn.value || 30;

function computePeaks() {
  const n = cv.width, ch = buf.getChannelData(0), per = Math.max(1, Math.floor(ch.length / n));
  peaks = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    let m = 0;
    for (let j = i * per, e = Math.min(ch.length, j + per); j < e; j += 4) { const v = Math.abs(ch[j]); if (v > m) m = v; }
    peaks[i] = m;
  }
}

function draw(playPos = -1) {
  const w = cv.width, h = cv.height, css = getComputedStyle(document.documentElement);
  ctx.clearRect(0, 0, w, h);
  if (!buf) return;
  const d = buf.duration, xa = (a / d) * w, xb = (b / d) * w;
  ctx.fillStyle = 'rgba(37,99,235,.15)';
  ctx.fillRect(xa, 0, xb - xa, h);
  ctx.fillStyle = css.getPropertyValue('--c') || '#2563eb';
  for (let x = 0; x < w; x++) { const v = peaks[x] * (h / 2 - 4); ctx.fillRect(x, h / 2 - v, 1, v * 2 + 1); }
  ctx.fillStyle = css.getPropertyValue('--ink') || '#0f172a';
  ctx.fillRect(xa, 0, 2, h);
  ctx.fillRect(xb - 2, 0, 2, h);
  if (playPos >= 0) { ctx.fillStyle = '#dc2626'; ctx.fillRect((playPos / d) * w, 0, 2, h); }
}

/** chọn đoạn [na, nb]; dài quá giới hạn thì cắt bớt phía kéo (keep = đầu giữ nguyên: 'a' | 'b') */
function setSel(na, nb, keep = 'a') {
  const d = buf ? buf.duration : 0, mx = maxLen();
  let x = Math.max(0, Math.min(na, nb, d)), y = Math.min(d, Math.max(na, nb, 0));
  if (y - x > mx) { if (keep === 'a') y = x + mx; else x = y - mx; }
  a = x; b = y;
  inA.value = a.toFixed(1);
  inB.value = b.toFixed(1);
  const ok = b - a > 0.5;
  dl.disabled = !ok || aacOk === false;
  dlw.disabled = !ok;
  say(msg, `${tstr(a)} – ${tstr(b)} (${tstr(b - a)})` + (b - a > 30 ? ' · ' + U.ringOver30 : ''));
  draw();
}

const tAt = (e) => { const r = cv.getBoundingClientRect(); return Math.max(0, Math.min(1, (e.clientX - r.left) / r.width)) * (buf ? buf.duration : 0); };
cv.addEventListener('pointerdown', (e) => { if (!buf) return; drag = tAt(e); cv.setPointerCapture(e.pointerId); setSel(drag, drag); });
cv.addEventListener('pointermove', (e) => { if (drag !== null) { const t = tAt(e); setSel(drag, t, t >= drag ? 'a' : 'b'); } });
cv.addEventListener('pointerup', () => { drag = null; });
inA.onchange = () => setSel(+inA.value || 0, b, 'a');
inB.onchange = () => setSel(a, +inB.value || 0, 'b');
maxIn.onchange = () => { if (buf) setSel(a, b); };

function suggest() {
  if (!buf) return;
  const mx = Math.min(maxLen(), buf.duration), s0 = loudestWindow(buf.getChannelData(0), buf.sampleRate, mx);
  setSel(s0, s0 + mx);
}
$('rs').onclick = () => { stop(); suggest(); };

$('rf').onchange = async (e) => {
  const file = e.target.files[0];
  if (!file) return;
  stop();
  say(msg, U.decoding);
  try {
    buf = await audioCtx().decodeAudioData(await file.arrayBuffer());
  } catch (err) {
    buf = null;
    say(msg, U.badAudio, true);
    return;
  }
  name = baseName(file.name);
  $('rn').textContent = `${file.name} · ${tstr(buf.duration)} · ${buf.sampleRate} Hz · ${buf.numberOfChannels} ch`;
  computePeaks();
  suggest();
};

function stop() {
  if (src) { try { src.stop(); } catch (e) { /* đã dừng */ } src = null; }
  playBtn.lastChild.textContent = U.play;
  draw();
}

playBtn.onclick = async () => {
  if (!buf) return;
  if (src) return stop();
  const c = audioCtx();
  if (c.state === 'suspended') await c.resume();
  src = c.createBufferSource();
  src.buffer = render();
  src.connect(c.destination);
  src.onended = () => { if (src) stop(); };
  startAt = c.currentTime;
  src.start();
  playBtn.lastChild.textContent = U.pause;
  const tick = () => { if (!src) return; draw(a + (c.currentTime - startAt)); requestAnimationFrame(tick); };
  requestAnimationFrame(tick);
};

/** đoạn chọn + fade + chuẩn hóa (đỉnh −1 dBFS – chừa chỗ cho AAC) → AudioBuffer (tối đa 2 kênh) */
function render() {
  const sr = buf.sampleRate, i0 = Math.floor(a * sr), i1 = Math.max(i0 + 1, Math.floor(b * sr)), n = i1 - i0, chs = Math.min(2, buf.numberOfChannels);
  const out = audioCtx().createBuffer(chs, n, sr);
  const fi = Math.min(n, Math.floor((+$('ri').value || 0) * sr)), fo = Math.min(n, Math.floor((+$('ro').value || 0) * sr));
  let peak = 0;
  for (let c = 0; c < chs; c++) {
    const s = buf.getChannelData(c).subarray(i0, i1), d = out.getChannelData(c);
    for (let i = 0; i < n; i++) {
      let g = 1;
      if (i < fi) g = i / fi;
      if (i > n - fo) g = Math.min(g, (n - i) / fo);
      d[i] = s[i] * g;
      const v = Math.abs(d[i]);
      if (v > peak) peak = v;
    }
  }
  const target = 0.89;
  if ($('rm').checked && peak > 0 && Math.abs(peak - target) > 0.01) {
    const k = target / peak;
    for (let c = 0; c < chs; c++) { const d = out.getChannelData(c); for (let i = 0; i < n; i++) d[i] *= k; }
  }
  return out;
}

/** tần số mà bộ mã hóa AAC nhận: 44,1 / 48 kHz; khác thì đổi bằng OfflineAudioContext */
async function toRate(ab) {
  if (ab.sampleRate === 44100 || ab.sampleRate === 48000) return ab;
  const sr = ab.sampleRate > 44100 ? 48000 : 44100, oc = new OfflineAudioContext(ab.numberOfChannels, Math.ceil(ab.duration * sr), sr);
  const s = oc.createBufferSource();
  s.buffer = ab;
  s.connect(oc.destination);
  s.start();
  return oc.startRendering();
}

const aacCfg = (sr, ch, bitrate) => ({ codec: 'mp4a.40.2', sampleRate: sr, numberOfChannels: ch, bitrate });

/** trình duyệt mã hóa được AAC-LC không (WebCodecs) */
async function checkAac() {
  if (typeof AudioEncoder === 'undefined') return false;
  try {
    const r = await AudioEncoder.isConfigSupported(aacCfg(44100, 2, 160000));
    return !!r.supported;
  } catch (e) { return false; }
}

/** AudioBuffer → khung AAC thô + AudioSpecificConfig */
async function encodeAac(ab, bitrate) {
  const sr = ab.sampleRate, ch = ab.numberOfChannels, n = ab.length, frames = [];
  let asc = null, fail = null;
  const enc = new AudioEncoder({
    output: (chunk, meta) => {
      const d = meta && meta.decoderConfig && meta.decoderConfig.description;
      if (d && !asc) asc = ArrayBuffer.isView(d) ? new Uint8Array(d.buffer, d.byteOffset, d.byteLength).slice() : new Uint8Array(d).slice();
      const x = new Uint8Array(chunk.byteLength);
      chunk.copyTo(x);
      frames.push(x);
    },
    error: (e) => { fail = e; },
  });
  enc.configure(aacCfg(sr, ch, bitrate));
  const step = 8192;
  for (let o = 0; o < n && !fail; o += step) {
    const m = Math.min(step, n - o), data = new Float32Array(m * ch);
    for (let c = 0; c < ch; c++) data.set(ab.getChannelData(c).subarray(o, o + m), c * m);
    const ad = new AudioData({ format: 'f32-planar', sampleRate: sr, numberOfFrames: m, numberOfChannels: ch, timestamp: Math.round(o * 1e6 / sr), data });
    enc.encode(ad);
    ad.close();
  }
  await enc.flush();
  enc.close();
  if (fail) throw fail;
  if (!frames.length) throw new Error('AAC encoder returned no data');
  return { frames, asc: asc || ascFrom(2, sr, ch), sampleRate: sr, channels: ch };
}

dl.onclick = async () => {
  if (!buf || dl.disabled) return;
  stop();
  dl.disabled = true;
  say(msg, U.ringEncoding);
  try {
    const ab = await toRate(render());
    if (!AAC_RATES.includes(ab.sampleRate)) throw new Error('sample rate');
    const enc = await encodeAac(ab, +$('rbr').value || 160000);
    const file = muxM4a(enc);
    download(new Blob([file], { type: 'audio/mp4' }), `${name}.m4r`);
    say(msg, f(U.ringDone, (b - a).toFixed(1), Math.max(1, Math.round(file.length / 1024))));
  } catch (err) {
    say(msg, U.ringFail + ' ' + String(err && err.message || err), true);
  } finally {
    dl.disabled = !(b - a > 0.5);
  }
};

dlw.onclick = () => { if (buf) download(wav(render()), `${name} (ringtone).wav`); };

checkAac().then((ok) => {
  aacOk = ok;
  if (!ok) {
    $('rno').hidden = false;
    dl.disabled = true;
  }
});
