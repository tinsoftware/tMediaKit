// tMediaKit web – Cắt nhạc: giải mã bằng Web Audio, vẽ dạng sóng, kéo chọn đoạn, nghe thử, fade vào / ra,
// tăng âm lượng tối đa, xuất WAV 16-bit (giữ số kênh & tần số lấy mẫu của file gốc). Không gửi file đi đâu.
import { U, $, say, download, baseName, tstr } from './ui.js';

const cv = $('xw'), ctx = cv.getContext('2d'), msg = $('xmsg'), inA = $('xa'), inB = $('xb'), dl = $('xd'), playBtn = $('xp');
let buf = null, name = 'audio', peaks = [], a = 0, b = 0, drag = null, src = null, ac = null, startAt = 0;

const audioCtx = () => (ac ||= new (window.AudioContext || window.webkitAudioContext)());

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
  ctx.fillStyle = '#0f172a';
  ctx.fillRect(xa, 0, 2, h);
  ctx.fillRect(xb - 2, 0, 2, h);
  if (playPos >= 0) { ctx.fillStyle = '#dc2626'; ctx.fillRect((playPos / d) * w, 0, 2, h); }
}

function setSel(na, nb) {
  const d = buf ? buf.duration : 0;
  a = Math.max(0, Math.min(na, nb, d));
  b = Math.min(d, Math.max(na, nb, 0));
  inA.value = a.toFixed(1);
  inB.value = b.toFixed(1);
  dl.disabled = !(b - a > 0.05);
  say(msg, `${tstr(a)} – ${tstr(b)} (${tstr(b - a)})`);
  draw();
}

const tAt = (e) => { const r = cv.getBoundingClientRect(); return Math.max(0, Math.min(1, (e.clientX - r.left) / r.width)) * (buf ? buf.duration : 0); };
cv.addEventListener('pointerdown', (e) => { if (!buf) return; drag = tAt(e); cv.setPointerCapture(e.pointerId); setSel(drag, drag); });
cv.addEventListener('pointermove', (e) => { if (drag !== null) setSel(drag, tAt(e)); });
cv.addEventListener('pointerup', () => { drag = null; });
inA.onchange = () => setSel(+inA.value || 0, b);
inB.onchange = () => setSel(a, +inB.value || 0);

$('xf').onchange = async (e) => {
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
  $('xn').textContent = `${file.name} · ${tstr(buf.duration)} · ${buf.sampleRate} Hz · ${buf.numberOfChannels} ch`;
  computePeaks();
  setSel(0, buf.duration);
};

function stop() {
  if (src) { try { src.stop(); } catch (e) { /* đã dừng */ } src = null; }
  playBtn.lastChild.textContent = U.play;
  draw();
}

playBtn.onclick = () => {
  if (!buf) return;
  if (src) return stop();
  const c = audioCtx();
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

/** đoạn chọn + fade + tăng âm lượng → AudioBuffer mới */
function render() {
  const sr = buf.sampleRate, i0 = Math.floor(a * sr), i1 = Math.max(i0 + 1, Math.floor(b * sr)), n = i1 - i0;
  const out = audioCtx().createBuffer(buf.numberOfChannels, n, sr);
  const fi = Math.min(n, Math.floor((+$('xi').value || 0) * sr)), fo = Math.min(n, Math.floor((+$('xo').value || 0) * sr));
  let peak = 0;
  for (let c = 0; c < buf.numberOfChannels; c++) {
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
  if ($('xm').checked && peak > 0 && peak < 0.98) {
    const k = 0.98 / peak;
    for (let c = 0; c < out.numberOfChannels; c++) { const d = out.getChannelData(c); for (let i = 0; i < n; i++) d[i] *= k; }
  }
  return out;
}

/** AudioBuffer → WAV PCM 16-bit */
function wav(ab) {
  const ch = ab.numberOfChannels, n = ab.length, sr = ab.sampleRate, size = 44 + n * ch * 2;
  const v = new DataView(new ArrayBuffer(size));
  const str = (o, s) => { for (let i = 0; i < s.length; i++) v.setUint8(o + i, s.charCodeAt(i)); };
  str(0, 'RIFF'); v.setUint32(4, size - 8, true); str(8, 'WAVE'); str(12, 'fmt '); v.setUint32(16, 16, true); v.setUint16(20, 1, true);
  v.setUint16(22, ch, true); v.setUint32(24, sr, true); v.setUint32(28, sr * ch * 2, true); v.setUint16(32, ch * 2, true); v.setUint16(34, 16, true);
  str(36, 'data'); v.setUint32(40, n * ch * 2, true);
  const data = []; for (let c = 0; c < ch; c++) data.push(ab.getChannelData(c));
  let o = 44;
  for (let i = 0; i < n; i++) for (let c = 0; c < ch; c++) { const s = Math.max(-1, Math.min(1, data[c][i])); v.setInt16(o, s < 0 ? s * 0x8000 : s * 0x7fff, true); o += 2; }
  return new Blob([v.buffer], { type: 'audio/wav' });
}

dl.onclick = () => { if (buf) download(wav(render()), `${name} (cut).wav`); };
