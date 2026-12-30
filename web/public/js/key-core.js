// tMediaKit web – lõi Đổi tông (không phụ thuộc DOM – chạy trong Web Worker và trong kiểm thử Node):
//  - fft: FFT cơ số 2 tại chỗ.
//  - resample: nội suy sinc có cửa sổ (lọc chống răng cưa khi đọc nhanh hơn).
//  - stretch: phase vocoder khóa pha theo đỉnh (identity phase locking – Laroche & Dolson 1999) → giãn / nén thời gian giữ cao độ.
//  - shift: đổi tông ±n nửa cung giữ tốc độ (giãn × r rồi đọc lại × r) và / hoặc đổi tốc độ giữ tông.
//  - detectKey: chroma 12 cao độ từ STFT (log biên độ) → tương quan với hồ sơ Krumhansl–Kessler trưởng / thứ.
//  - detectBpm: đường onset (spectral flux) → tự tương quan 60–200 BPM, ưu tiên quanh 120 BPM, tinh chỉnh theo nhiều bội chu kỳ.
// Mã tự viết (tinsoftware), không dùng thư viện ngoài.

const TAU = 2 * Math.PI;
const plans = new Map();

function plan(n) {
  let p = plans.get(n);
  if (p) return p;
  const bits = Math.round(Math.log2(n)), rev = new Uint32Array(n), cos = new Float64Array(n / 2), sin = new Float64Array(n / 2);
  for (let i = 0; i < n; i++) { let r = 0; for (let b = 0, x = i; b < bits; b++, x >>= 1) r = (r << 1) | (x & 1); rev[i] = r; }
  for (let i = 0; i < n / 2; i++) { cos[i] = Math.cos(TAU * i / n); sin[i] = Math.sin(TAU * i / n); }
  p = { rev, cos, sin };
  plans.set(n, p);
  return p;
}

/** FFT phức tại chỗ (n = lũy thừa của 2); inverse = true → biến đổi ngược, đã chia n */
export function fft(re, im, inverse = false) {
  const n = re.length, { rev, cos, sin } = plan(n), sg = inverse ? 1 : -1;
  for (let i = 0; i < n; i++) {
    const j = rev[i];
    if (j > i) { let t = re[i]; re[i] = re[j]; re[j] = t; t = im[i]; im[i] = im[j]; im[j] = t; }
  }
  for (let size = 2; size <= n; size <<= 1) {
    const half = size >> 1, step = n / size;
    for (let st = 0; st < n; st += size) {
      for (let k = 0, t = 0; k < half; k++, t += step) {
        const wr = cos[t], wi = sg * sin[t], a = st + k, b = a + half;
        const xr = re[b] * wr - im[b] * wi, xi = re[b] * wi + im[b] * wr;
        re[b] = re[a] - xr; im[b] = im[a] - xi; re[a] += xr; im[a] += xi;
      }
    }
  }
  if (inverse) for (let i = 0; i < n; i++) { re[i] /= n; im[i] /= n; }
}

/** cửa sổ Hann tuần hoàn (chồng 75 % cộng lại phẳng) */
export function hann(n) {
  const w = new Float64Array(n);
  for (let i = 0; i < n; i++) w[i] = 0.5 - 0.5 * Math.cos(TAU * i / n);
  return w;
}

// ---- đổi tần số lấy mẫu: sinc có cửa sổ Blackman, bảng tra ----
const SW = 16, SRES = 512;
let stab = null;
function sincTable() {
  if (stab) return stab;
  stab = new Float64Array(SW * SRES + 2);
  for (let i = 0; i < stab.length; i++) {
    const u = i / SRES, w = u >= SW ? 0 : 0.42 + 0.5 * Math.cos(Math.PI * u / SW) + 0.08 * Math.cos(TAU * u / SW);
    stab[i] = (u === 0 ? 1 : Math.sin(Math.PI * u) / (Math.PI * u)) * w;
  }
  return stab;
}

/** out[i] = x(i · ratio) – ratio > 1 đọc nhanh (lọc thông thấp theo 1 / ratio); outLen mặc định = x.length / ratio */
export function resample(x, ratio, outLen = Math.round(x.length / ratio)) {
  const tb = sincTable(), fc = Math.min(1, 1 / ratio), half = Math.ceil(SW / fc), out = new Float32Array(outLen), n = x.length;
  for (let i = 0; i < outLen; i++) {
    const t = i * ratio, c = Math.floor(t);
    let acc = 0;
    const j0 = Math.max(0, c - half + 1), j1 = Math.min(n - 1, c + half);
    for (let j = j0; j <= j1; j++) {
      const u = Math.abs(t - j) * fc * SRES, k = u | 0;
      if (k >= SW * SRES) continue;
      acc += x[j] * (tb[k] + (tb[k + 1] - tb[k]) * (u - k));
    }
    out[i] = acc * fc;
  }
  return out;
}

const princ = (a) => a - TAU * Math.round(a / TAU);

/** phase vocoder: giãn thời gian × alpha (alpha > 1 dài hơn), giữ cao độ. n = cỡ khung (lũy thừa 2); prog(0..1) báo tiến độ */
export function stretch(x, alpha, n = 4096, prog = null) {
  const len = x.length, outLen = Math.max(1, Math.round(len * alpha));
  if (Math.abs(alpha - 1) < 1e-9) return Float32Array.from(x);
  const hs = n / 4, ha = hs / alpha, nb = n / 2 + 1, w = hann(n);
  const re = new Float64Array(n), im = new Float64Array(n);
  const mag = new Float64Array(nb), ph = new Float64Array(nb), prevPh = new Float64Array(nb), syn = new Float64Array(nb), newSyn = new Float64Array(nb);
  const peaks = new Int32Array(nb), out = new Float64Array(outLen + n), frames = Math.ceil(outLen / hs) + 2;
  let prevPos = 0;
  for (let k = 0; k < frames; k++) {
    const pos = Math.round(k * ha) - n / 2;            // khung phân tích (căn giữa tại k · ha)
    for (let i = 0; i < n; i++) { const j = pos + i; re[i] = j >= 0 && j < len ? x[j] * w[i] : 0; im[i] = 0; }
    fft(re, im);
    for (let b = 0; b < nb; b++) { mag[b] = Math.hypot(re[b], im[b]); ph[b] = Math.atan2(im[b], re[b]); }
    if (k === 0) syn.set(ph);
    else {
      const hop = pos - prevPos;
      // đỉnh phổ: lớn hơn 2 bin mỗi bên
      let np = 0;
      for (let b = 2; b < nb - 2; b++) {
        const m = mag[b];
        if (m > mag[b - 1] && m >= mag[b + 1] && m > mag[b - 2] && m >= mag[b + 2] && m > 1e-9) peaks[np++] = b;
      }
      const adv = (b) => {
        const om = TAU * b / n;
        return syn[b] + hs * (om + (hop > 0 ? princ(ph[b] - prevPh[b] - om * hop) / hop : 0));
      };
      if (!np) for (let b = 0; b < nb; b++) newSyn[b] = adv(b);
      else {
        // vùng ảnh hưởng của mỗi đỉnh: tới bin nhỏ nhất giữa hai đỉnh liền kề; pha các bin trong vùng giữ nguyên chênh lệch với đỉnh
        let lo = 0;
        for (let q = 0; q < np; q++) {
          const p = peaks[q];
          let hi = nb;
          if (q + 1 < np) { hi = p; for (let b = p + 1; b < peaks[q + 1]; b++) if (mag[b] < mag[hi]) hi = b; hi++; }
          const sp = adv(p);
          for (let b = lo; b < hi; b++) newSyn[b] = b === p ? sp : sp + ph[b] - ph[p];
          lo = hi;
        }
      }
      for (let b = 0; b < nb; b++) syn[b] = princ(newSyn[b]);
    }
    prevPh.set(ph);
    prevPos = pos;
    // dựng lại phổ: biên độ cũ, pha tổng hợp
    for (let b = 0; b < nb; b++) { re[b] = mag[b] * Math.cos(syn[b]); im[b] = mag[b] * Math.sin(syn[b]); }
    for (let b = 1; b < n / 2; b++) { re[n - b] = re[b]; im[n - b] = -im[b]; }
    im[0] = 0; im[n / 2] = 0;
    fft(re, im, true);
    const o = k * hs - n / 2;
    for (let i = 0; i < n; i++) { const j = o + i; if (j >= 0 && j < out.length) out[j] += re[i] * w[i]; }
    if (prog && (k & 63) === 0) prog(k / frames);
  }
  // Hann² chồng 75 % → tổng 1,5
  const y = new Float32Array(outLen);
  for (let i = 0; i < outLen; i++) y[i] = out[i] / 1.5;
  return y;
}

/** đổi tông semis nửa cung (giữ tốc độ) và tốc độ tempo (giữ tông) cho một kênh */
export function shift(x, sr, semis = 0, tempo = 1, prog = null) {
  const r = Math.pow(2, semis / 12), outLen = Math.max(1, Math.round(x.length / tempo));
  if (!semis && Math.abs(tempo - 1) < 1e-9) return Float32Array.from(x);
  const n = sr > 64000 ? 8192 : sr >= 32000 ? 4096 : 2048;
  const y = stretch(x, r / tempo, n, prog && ((p) => prog(p * 0.85)));
  const z = Math.abs(r - 1) < 1e-9 ? y.subarray(0, outLen) : resample(y, r, outLen);
  if (prog) prog(1);
  return z.length === outLen ? z : Float32Array.from({ length: outLen }, (_, i) => z[i] || 0);
}

// ---- dò tông ----
export const KK_MAJOR = [6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88];
export const KK_MINOR = [6.33, 2.68, 3.52, 5.38, 2.60, 3.53, 2.54, 4.75, 3.98, 2.69, 3.34, 3.17];

function pearson(a, b) {
  const n = a.length;
  let ma = 0, mb = 0;
  for (let i = 0; i < n; i++) { ma += a[i]; mb += b[i]; }
  ma /= n; mb /= n;
  let s = 0, sa = 0, sb = 0;
  for (let i = 0; i < n; i++) { const da = a[i] - ma, db = b[i] - mb; s += da * db; sa += da * da; sb += db * db; }
  return sa && sb ? s / Math.sqrt(sa * sb) : 0;
}

/** về khoảng 11 kHz cho phân tích (đủ tới 5 kHz) → { x, sr } */
export function forAnalysis(x, sr) {
  if (sr <= 12000) return { x, sr };
  const ratio = sr / 11025;
  return { x: resample(x, ratio), sr: sr / ratio };
}

/** chroma 12 cao độ (C = 0) – mỗi nốt (55 Hz – 5 kHz) lấy log biên độ lớn nhất trong dải ±½ nửa cung; mỗi khung chuẩn hóa */
export function chroma(x, sr, n = 4096, hop = 2048) {
  const nb = n / 2 + 1, w = hann(n), re = new Float64Array(n), im = new Float64Array(n), mag = new Float64Array(nb), c = new Float64Array(12);
  const notes = [];
  for (let m = 33; m <= 98; m++) {                     // A1 (55 Hz) … D7 (~2,35 kHz) gốc; họa âm tới 5 kHz vẫn nằm trong phổ
    const f = 440 * Math.pow(2, (m - 69) / 12);
    if (f > 5000) break;
    let b0 = Math.round(f * Math.pow(2, -1 / 24) * n / sr), b1 = Math.round(f * Math.pow(2, 1 / 24) * n / sr);
    if (b1 < b0) b1 = b0;
    if (b1 >= nb) break;
    notes.push([m % 12, b0, b1]);
  }
  const norm = 2 / (n / 2);
  let frames = 0;
  for (let pos = 0; pos < x.length; pos += hop) {
    let e = 0;
    for (let i = 0; i < n; i++) { const v = (x[pos + i] || 0) * w[i]; re[i] = v; im[i] = 0; e += v * v; }
    if (e < 1e-6 * n) { if (pos + n > x.length) break; continue; }    // bỏ khung lặng
    fft(re, im);
    for (let b = 0; b < nb; b++) mag[b] = Math.log1p(100 * norm * Math.hypot(re[b], im[b]));
    const fc = new Float64Array(12);
    for (const [pc, b0, b1] of notes) { let m = 0; for (let b = b0; b <= b1; b++) if (mag[b] > m) m = mag[b]; fc[pc] += m; }
    let mx = 0;
    for (let i = 0; i < 12; i++) if (fc[i] > mx) mx = fc[i];
    if (mx > 0) for (let i = 0; i < 12; i++) c[i] += fc[i] / mx;
    frames++;
    if (pos + n > x.length) break;
  }
  return { chroma: c, frames };
}

/** tông của bài: { tonic 0..11 (C = 0), minor, corr (tương quan tốt nhất), margin (so với tông thứ hai), scores[24] } */
export function detectKey(x, sr, pre = false) {
  const a = pre ? { x, sr } : forAnalysis(x, sr), { chroma: c, frames } = chroma(a.x, a.sr);
  if (!frames) return null;
  const scores = [];
  for (let t = 0; t < 12; t++) for (const minor of [false, true]) {
    const prof = minor ? KK_MINOR : KK_MAJOR, rot = new Array(12);
    for (let i = 0; i < 12; i++) rot[(i + t) % 12] = prof[i];
    scores.push({ tonic: t, minor, corr: pearson(c, rot) });
  }
  scores.sort((p, q) => q.corr - p.corr);
  return { tonic: scores[0].tonic, minor: scores[0].minor, corr: scores[0].corr, margin: scores[0].corr - scores[1].corr, chroma: Array.from(c), scores };
}

// ---- dò nhịp ----
/** đường onset (spectral flux trên log biên độ, đã trừ trung bình trượt) → { env, fps } */
export function onsetEnv(x, sr, n = 1024, hop = 128) {
  const nb = n / 2 + 1, w = hann(n), re = new Float64Array(n), im = new Float64Array(n);
  const top = Math.min(nb, Math.round(5000 * n / sr) + 1);
  let prev = new Float64Array(top), cur = new Float64Array(top);
  const count = Math.max(0, Math.floor((x.length - n) / hop) + 1), raw = new Float64Array(count);
  for (let k = 0; k < count; k++) {
    const pos = k * hop;
    for (let i = 0; i < n; i++) { re[i] = x[pos + i] * w[i]; im[i] = 0; }
    fft(re, im);
    let fl = 0;
    for (let b = 1; b < top; b++) { cur[b] = Math.log1p(1000 * Math.hypot(re[b], im[b]) / n); if (k) { const d = cur[b] - prev[b]; if (d > 0) fl += d; } }
    raw[k] = fl;
    const t = prev; prev = cur; cur = t;
  }
  // trừ trung bình trượt ~0,4 s, chỉ giữ phần dương, làm mượt Gauss (σ = 1 khung)
  const fps = sr / hop, half = Math.max(1, Math.round(0.2 * fps)), env = new Float64Array(count);
  let acc = 0, lo = 0, hi = -1;
  for (let k = 0; k < count; k++) {
    while (hi < Math.min(count - 1, k + half)) acc += raw[++hi];
    while (lo < k - half) acc -= raw[lo++];
    env[k] = Math.max(0, raw[k] - acc / (hi - lo + 1));
  }
  const g = [0.054, 0.242, 0.399, 0.242, 0.054], sm = new Float64Array(count);
  for (let k = 0; k < count; k++) { let s2 = 0; for (let j = -2; j <= 2; j++) { const i = k + j; if (i >= 0 && i < count) s2 += env[i] * g[j + 2]; } sm[k] = s2; }
  return { env: sm, fps };
}

/** nhịp: { bpm, conf, alt } – alt = nhịp gấp đôi cũng hợp lý (khi có); null nếu bài quá ngắn / không có nhịp.
 *  pre = true: x đã qua forAnalysis */
export function detectBpm(x, sr, pre = false, lo = 60, hi = 200) {
  const a = pre ? { x, sr } : forAnalysis(x, sr), { env, fps } = onsetEnv(a.x, a.sr), n = env.length;
  const maxLag = Math.min(n - 2, Math.ceil(fps * 60 / lo * 4) + 4);
  if (maxLag < fps * 60 / lo + 2) return null;
  let mean = 0;
  for (let i = 0; i < n; i++) mean += env[i];
  mean /= n;
  const e = Float64Array.from(env, (v) => v - mean), ac = new Float64Array(maxLag + 1);
  for (let L = 0; L <= maxLag; L++) { let s2 = 0; for (let i = 0; i + L < n; i++) s2 += e[i] * e[i + L]; ac[L] = s2 / (n - L); }
  if (ac[0] <= 0) return null;
  const at = (t) => { const i = Math.floor(t), f = t - i; return i + 1 > maxLag ? 0 : ac[i] * (1 - f) + ac[i + 1] * f; };
  // điểm từng nhịp: tự tương quan tại chu kỳ và các bội (đỉnh thật lặp lại), nhân ưu tiên log-Gauss quanh 120 BPM
  let best = null;
  for (let bpm = lo; bpm <= hi; bpm += 0.25) {
    const L = fps * 60 / bpm;
    let sc = 0, wsum = 0;
    for (let m = 1; m <= 4 && m * L < maxLag; m++) { sc += at(m * L) / m; wsum += 1 / m; }
    sc = (sc / wsum) * Math.exp(-0.5 * Math.pow(Math.log2(bpm / 120) / 1.0, 2));
    if (!best || sc > best.sc) best = { bpm, sc };
  }
  if (!best || best.sc <= 0) return null;
  // tinh chỉnh: đỉnh (nội suy parabol) gần m · L, chu kỳ = bình phương tối thiểu Σ m·p / Σ m²
  const L0 = fps * 60 / best.bpm;
  let num = 0, den = 0;
  for (let m = 1; m * L0 + m + 2 < maxLag && m <= 8; m++) {
    const c = Math.round(m * L0), r = 1 + Math.ceil(m / 2);
    let k = c;
    for (let j = c - r; j <= c + r; j++) if (j > 0 && j < maxLag && ac[j] > ac[k]) k = j;
    if (k <= 0 || k >= maxLag || ac[k] <= 0) continue;
    const y0 = ac[k - 1], y1 = ac[k], y2 = ac[k + 1], d = y0 - 2 * y1 + y2, off = d < 0 ? 0.5 * (y0 - y2) / d : 0;
    const p = k + Math.max(-0.5, Math.min(0.5, off));
    num += m * p * ac[k]; den += m * m * ac[k];
  }
  const L = den > 0 ? num / den : L0, bpm = Math.round(600 * fps / L) / 10;
  // nhịp gấp đôi cũng có đỉnh rõ → gợi ý thêm (nhạc chỉ có phách mạnh không phân biệt được 87 với 174)
  let alt = 0;
  if (bpm * 2 <= hi && at(L / 2) > 0.6 * at(L)) alt = Math.round(bpm * 20) / 10;
  return { bpm, conf: Math.max(0, Math.min(1, at(L) / ac[0])), alt };
}

/** dò tông + nhịp một lượt (hạ tần số lấy mẫu một lần) */
export function analyze(x, sr) {
  const a = forAnalysis(x, sr);
  return { key: detectKey(a.x, a.sr, true), bpm: detectBpm(a.x, a.sr, true) };
}

/** tên tông: NOTES[pc] (C = 0) + trưởng / thứ; ký hiệu hợp âm (C, Am, F#m…) */
export const CHORD = ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'];
export const chordOf = (tonic, minor) => CHORD[((tonic % 12) + 12) % 12] + (minor ? 'm' : '');
export const transpose = (tonic, semis) => (((tonic + semis) % 12) + 12) % 12;
