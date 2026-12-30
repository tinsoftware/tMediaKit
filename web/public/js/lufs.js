// tMediaKit web – Đo âm lượng LUFS / True Peak / LRA (ITU-R BS.1770-4, EBU R128): giải mã bằng Web Audio, đo trong Web Worker
// (lufs-worker.js → lufs-core.js), bảng so với mức đích của từng nền tảng, biểu đồ short-term. Không gửi file đi đâu.
import { U, $, f, say } from './ui.js';
import { analyze, TARGETS, gainTo, sniffRate } from './lufs-core.js';

const inp = $('lf'), note = $('ln'), prog = $('lp'), msg = $('lm'), stats = $('ls'), warn = $('lw'), tbl = $('lt'), cv = $('lc');
const LANG = document.documentElement.lang || 'vi';
let ac = null, last = null;

const esc = (x) => String(x).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
/** số 1 chữ số thập phân theo ngôn ngữ trang, dấu trừ thật; −∞ khi không đo được */
const num = (v, sign = false) => {
  if (v == null) return '–';
  if (!isFinite(v)) return v < 0 ? '−∞' : '∞';
  const t = Math.abs(v).toLocaleString(LANG, { minimumFractionDigits: 1, maximumFractionDigits: 1 });
  return (v < -0.05 ? '−' : sign && v > 0.05 ? '+' : '') + t;
};

function measure(buf) {
  const ch = [];
  for (let c = 0; c < buf.numberOfChannels; c++) ch.push(buf.getChannelData(c).slice());
  return new Promise((resolve) => {
    let w = null;
    try { w = new Worker(new URL('./lufs-worker.js', import.meta.url), { type: 'module' }); } catch { w = null; }
    const local = () => { if (w) w.terminate(); resolve(analyze(Array.from({ length: buf.numberOfChannels }, (_, c) => buf.getChannelData(c)), buf.sampleRate)); };
    if (!w) return local();
    w.onmessage = (e) => {
      if (e.data.r) { w.terminate(); resolve(e.data.r); return; }
      prog.value = e.data.p;
      say(msg, f(U.luWork, Math.round(e.data.p * 100)));
    };
    w.onerror = (e) => { e.preventDefault(); w = null; local(); };   // trình duyệt cũ không có module worker → đo ngay trên trang
    w.postMessage({ ch, fs: buf.sampleRate }, ch.map((x) => x.buffer));
  });
}

async function run(file) {
  if (!file) return;
  warn.hidden = true; tbl.hidden = true; cv.hidden = true; stats.innerHTML = '';
  prog.hidden = false; prog.value = 0;
  say(msg, U.decoding);
  let buf;
  try {
    const data = await file.arrayBuffer();
    // giải mã đúng tần số gốc (không để trình duyệt đổi tần số – True Peak / Sample peak sai); tần số thấp (HE-AAC lõi 24 kHz…) → mặc định
    const fs = sniffRate(new Uint8Array(data, 0, Math.min(data.byteLength, 1 << 20)));
    if (fs >= 32000 && fs <= 192000 && window.OfflineAudioContext) {
      try { buf = await new OfflineAudioContext(1, 1, fs).decodeAudioData(data.slice(0)); } catch { buf = null; }
    }
    if (!buf) {
      ac ||= new (window.AudioContext || window.webkitAudioContext)();
      buf = await ac.decodeAudioData(data);
    }
  } catch {
    prog.hidden = true;
    say(msg, U.badAudio, true);
    return;
  }
  const t0 = performance.now();
  const r = await measure(buf);
  prog.hidden = true;
  last = r;
  note.textContent = `${file.name} · ${(r.duration / 60 | 0)}:${String(Math.round(r.duration % 60)).padStart(2, '0')} · ${r.sampleRate} Hz · ${r.channels} ch`;
  say(msg, isFinite(r.integrated) ? f(U.luDone, ((performance.now() - t0) / 1000).toLocaleString(LANG, { minimumFractionDigits: 1, maximumFractionDigits: 1 })) : U.luShort, !isFinite(r.integrated));
  show(r);
}

function show(r) {
  const tile = (label, v, unit, hot = false) => `<div class="stat${hot ? ' hot' : ''}"><small>${esc(label)}</small><b>${num(v)}</b> ${unit}</div>`;
  stats.innerHTML = tile(U.luI, r.integrated, 'LUFS') + tile(U.luTP, r.truePeak, 'dBTP', r.truePeak > -1) + tile(U.luLRA, r.lra, 'LU') +
    tile(U.luS, r.shortTermMax, 'LUFS') + tile(U.luM, r.momentaryMax, 'LUFS') + tile(U.luSP, r.samplePeak, 'dBFS');
  warn.hidden = !(r.truePeak > -1);
  if (!warn.hidden) warn.textContent = f(U.luTpWarn, num(r.truePeak));
  if (isFinite(r.integrated)) {
    const rows = TARGETS.map(([name, lufs, ceil]) => {
      const g = gainTo(r, lufs, ceil);
      const ok = Math.abs(g.gain) <= 1 && !g.clip;
      return `<tr><th scope="row">${esc(name)}</th><td>${num(lufs)} LUFS</td><td class="${ok ? 'good' : ''}">${ok ? esc(U.luOk) + ' · ' : ''}${num(g.gain, true)} dB</td>` +
        `<td class="${g.clip ? 'bad' : ''}">${num(g.after)} dBTP${g.clip ? ' · ' + esc(f(U.luLimit, num(ceil))) : ''}</td></tr>`;
    }).join('');
    tbl.innerHTML = `<table><thead><tr><th scope="col">${esc(U.luPlat)}</th><th scope="col">${esc(U.luTarget)}</th><th scope="col">${esc(U.luGain)}</th><th scope="col">${esc(U.luAfter)}</th></tr></thead><tbody>${rows}</tbody></table>`;
    tbl.hidden = false;
  }
  cv.hidden = !(r.shortTerm && r.shortTerm.length > 1);
  if (!cv.hidden) chart(r);
}

/** biểu đồ short-term theo thời gian + vạch −14 / −23 LUFS và Integrated */
function chart(r) {
  const ctx = cv.getContext('2d'), css = getComputedStyle(document.documentElement), col = (v, d) => css.getPropertyValue(v).trim() || d;
  const w = cv.width, h = cv.height, padL = 44, padB = 22, st = r.shortTerm;
  const fin = Array.from(st).filter(isFinite);
  const hi = Math.min(0, Math.ceil((Math.max(-14, ...fin) + 3) / 6) * 6), lo = Math.max(-72, Math.floor((Math.min(-30, ...fin) - 3) / 6) * 6);
  const X = (i) => padL + (i / (st.length - 1)) * (w - padL - 6), Y = (v) => 6 + (hi - Math.max(lo, Math.min(hi, v))) / (hi - lo) * (h - padB - 6);
  ctx.clearRect(0, 0, w, h);
  ctx.font = '12px "Exo 2", system-ui, sans-serif';
  ctx.fillStyle = col('--muted', '#5b6474'); ctx.strokeStyle = col('--line', '#dfe5ee'); ctx.lineWidth = 1;
  for (let v = hi; v >= lo; v -= 6) { ctx.beginPath(); ctx.moveTo(padL, Y(v)); ctx.lineTo(w, Y(v)); ctx.stroke(); ctx.fillText(num(v).replace(/,0$|\.0$/, ''), 4, Y(v) + 4); }
  // trục thời gian (giây; điểm i ứng với 3 + i/10 giây)
  const dur = r.duration, stepS = [10, 15, 30, 60, 120, 300, 600].find((x) => dur / x <= 10) || 1200;
  for (let s = stepS; s < dur; s += stepS) { const i = (s - 3) * 10; if (i <= 0) continue; ctx.fillText(`${s / 60 | 0}:${String(s % 60).padStart(2, '0')}`, X(i) - 12, h - 6); }
  const ref = (v, c, dash) => { if (v < lo || v > hi) return; ctx.save(); ctx.strokeStyle = c; ctx.setLineDash(dash); ctx.beginPath(); ctx.moveTo(padL, Y(v)); ctx.lineTo(w, Y(v)); ctx.stroke(); ctx.restore(); };
  ref(-14, col('--ok', '#3E8C66'), [6, 4]); ref(-23, col('--muted', '#5b6474'), [2, 4]);
  if (isFinite(r.integrated)) ref(r.integrated, col('--err', '#c81e1e'), [8, 3]);
  ctx.strokeStyle = col('--c', '#2563eb'); ctx.lineWidth = 2; ctx.beginPath();
  let pen = false;
  for (let i = 0; i < st.length; i++) {
    if (!isFinite(st[i])) { pen = false; continue; }
    if (pen) ctx.lineTo(X(i), Y(st[i])); else { ctx.moveTo(X(i), Y(st[i])); pen = true; }
  }
  ctx.stroke();
  ctx.fillStyle = col('--ok', '#3E8C66'); if (-14 <= hi && -14 >= lo) ctx.fillText('−14', w - 30, Y(-14) - 4);
  ctx.fillStyle = col('--muted', '#5b6474'); if (-23 >= lo) ctx.fillText('−23', w - 30, Y(-23) - 4);
}

inp.onchange = (e) => run(e.target.files[0]);
// kéo thả file vào khung công cụ
const box = $('tool');
box.addEventListener('dragover', (e) => { e.preventDefault(); box.classList.add('drop'); });
box.addEventListener('dragleave', () => box.classList.remove('drop'));
box.addEventListener('drop', (e) => { e.preventDefault(); box.classList.remove('drop'); run(e.dataTransfer.files[0]); });
// đổi sáng / tối → vẽ lại biểu đồ theo màu mới
new MutationObserver(() => { if (last && !cv.hidden) chart(last); }).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
