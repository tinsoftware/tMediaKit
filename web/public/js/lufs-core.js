// tMediaKit web – lõi đo âm lượng theo ITU-R BS.1770-4 / EBU R128 (EBU Tech 3341, 3342). Hàm thuần, chạy được trên trình duyệt
// (Web Worker – lufs-worker.js), lẫn Node (kiểm thử so với ffmpeg -af ebur128=peak=true).
//  - Lọc K (2 bậc biquad: kệ cao + thông cao) tính hệ số cho mọi tần số lấy mẫu (công thức của libebur128).
//  - Trọng số kênh: L, R, C = 1; vòm Ls, Rs = 1,41; LFE bỏ (thứ tự kênh WAV / Web Audio: L R C LFE Ls Rs).
//  - Khối 400 ms chồng 75% (bước 100 ms) → Integrated (cổng tuyệt đối −70 LUFS, cổng tương đối −10 LU), Momentary max;
//    khối 3 s bước 100 ms → Short-term max, LRA (cổng −70 / −20 LU, phân vị 10–95%).
//  - True Peak: nội suy 4× (3 pha lẻ, sinc cửa sổ Kaiser 16 điểm / pha) → dBTP; Sample peak → dBFS.

const LOG = (z) => (z > 0 ? -0.691 + 10 * Math.log10(z) : -Infinity);
export const dB = (x) => (x > 0 ? 20 * Math.log10(x) : -Infinity);

/** hệ số lọc K cho tần số lấy mẫu fs: { b1, a1 } kệ cao (pre-filter) · { b2, a2 } thông cao RLB – như libebur128 */
export function kCoeffs(fs) {
  let f0 = 1681.974450955533, G = 3.999843853973347, Q = 0.7071752369554196;
  let K = Math.tan(Math.PI * f0 / fs);
  const Vh = Math.pow(10, G / 20), Vb = Math.pow(Vh, 0.4996667741545416);
  let a0 = 1 + K / Q + K * K;
  const b1 = [(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0];
  const a1 = [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0];
  f0 = 38.13547087602444; Q = 0.5003270373238773;
  K = Math.tan(Math.PI * f0 / fs);
  a0 = 1 + K / Q + K * K;
  const b2 = [1, -2, 1];
  const a2 = [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0];
  return { b1, a1, b2, a2 };
}

/** trọng số kênh theo số kênh (thứ tự WAV / Web Audio): 6 kênh = 5.1 (L R C LFE Ls Rs), 5 kênh = L R C Ls Rs */
export function channelWeights(n) {
  if (n === 6) return [1, 1, 1, 0, 1.41, 1.41];
  if (n === 5) return [1, 1, 1, 1.41, 1.41];
  return Array.from({ length: n }, () => 1);
}

/** nhân nội suy cho 3 pha lẻ (1/4, 2/4, 3/4): mỗi pha TAPS hệ số, tổng = 1 */
const TAPS = 16, HALF = TAPS / 2;
function i0(x) { let s = 1, t = 1; for (let k = 1; k < 30; k++) { t *= (x / (2 * k)) ** 2; s += t; } return s; }
const PHASES = (() => {
  const beta = 6, out = [];
  for (let p = 1; p < 4; p++) {
    const fr = p / 4, h = new Float64Array(TAPS);
    let sum = 0;
    for (let k = 0; k < TAPS; k++) {
      const d = k - (HALF - 1) - fr;             // khoảng cách từ điểm nội suy (n + fr) tới mẫu n − (HALF − 1) + k
      const sinc = d === 0 ? 1 : Math.sin(Math.PI * d) / (Math.PI * d);
      const r = d / (HALF + 1);
      const w = Math.abs(r) < 1 ? i0(beta * Math.sqrt(1 - r * r)) / i0(beta) : 0;
      h[k] = sinc * w;
      sum += h[k];
    }
    for (let k = 0; k < TAPS; k++) h[k] /= sum;
    out.push(h);
  }
  return out;
})();
const [H1, H2, H3] = PHASES;
const L1 = Math.max(...PHASES.map((h) => h.reduce((s, x) => s + Math.abs(x), 0)));

/** đỉnh thật (biên độ tuyến tính) của một kênh: max(|mẫu|, |giá trị nội suy 4×|) */
export function truePeak(x) {
  const n = x.length;
  let tp = 0;
  for (let i = 0; i < n; i++) { const v = Math.abs(x[i]); if (v > tp) tp = v; }
  const B = 256;
  for (let b0 = 0; b0 < n; b0 += B) {
    // bỏ qua khối mà giá trị nội suy chắc chắn không vượt đỉnh hiện có (|y| ≤ max|x| lân cận · Σ|h|)
    const lo = Math.max(0, b0 - HALF), hi = Math.min(n, b0 + B + HALF);
    let m = 0;
    for (let i = lo; i < hi; i++) { const v = Math.abs(x[i]); if (v > m) m = v; }
    if (m * L1 <= tp) continue;
    for (let i = b0, e = Math.min(n - 1, b0 + B); i < e; i++) {
      const base = i - (HALF - 1);
      let y1 = 0, y2 = 0, y3 = 0;
      if (base >= 0 && base + TAPS <= n) {
        for (let k = 0; k < TAPS; k++) { const v = x[base + k]; y1 += H1[k] * v; y2 += H2[k] * v; y3 += H3[k] * v; }
      } else {
        for (let k = 0; k < TAPS; k++) { const j = base + k; if (j >= 0 && j < n) { const v = x[j]; y1 += H1[k] * v; y2 += H2[k] * v; y3 += H3[k] * v; } }
      }
      const v = Math.max(Math.abs(y1), Math.abs(y2), Math.abs(y3));
      if (v > tp) tp = v;
    }
  }
  return tp;
}

/** lọc K một kênh, cộng bình phương vào từng đoạn 100 ms (seg: Float64Array, bounds: chỉ số mẫu đầu mỗi đoạn) */
function kEnergy(x, c, bounds, seg, onStep) {
  const { b1, a1, b2, a2 } = c;
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0, z1 = 0, z2 = 0;   // trạng thái 2 tầng (tầng 2 nhận y của tầng 1)
  const nSeg = seg.length;
  for (let k = 0; k < nSeg; k++) {
    let acc = 0;
    for (let i = bounds[k], e = bounds[k + 1]; i < e; i++) {
      const xi = x[i];
      const y = b1[0] * xi + b1[1] * x1 + b1[2] * x2 - a1[1] * y1 - a1[2] * y2;
      x2 = x1; x1 = xi;
      const z = y - 2 * y1 + y2 - a2[1] * z1 - a2[2] * z2;   // b2 = [1, −2, 1]
      y2 = y1; y1 = y;
      z2 = z1; z1 = z;
      acc += z * z;
    }
    seg[k] += acc;
    if (onStep && (k & 255) === 255) onStep(k / nSeg);
  }
}

/** độ lồng tiếng tích hợp từ dãy công suất khối z (đã trọng số kênh) với cổng tuyệt đối / tương đối */
function gated(z, rel) {
  let s = 0, c = 0;
  for (const v of z) if (LOG(v) > -70) { s += v; c++; }
  if (!c) return { value: -Infinity, kept: [] };
  const gate = LOG(s / c) + rel;
  const kept = z.filter((v) => { const l = LOG(v); return l > -70 && l > gate; });
  return { value: kept.length ? LOG(kept.reduce((a, b) => a + b, 0) / kept.length) : -Infinity, kept };
}

/**
 * Đo âm lượng. channels: mảng Float32Array (mỗi kênh một mảng, cùng độ dài), fs: tần số lấy mẫu.
 * opts.onProgress(0..1) – gọi thưa; opts.truePeak (mặc định true).
 * Trả về { integrated, momentaryMax, shortTermMax, lra, lraLow, lraHigh, truePeak (dBTP), samplePeak (dBFS), duration,
 *          shortTerm: Float32Array (LUFS mỗi 100 ms, từ giây thứ 3), channels, sampleRate } – không đo được thì −Infinity / null.
 */
export function analyze(channels, fs, opts = {}) {
  const nch = channels.length, n = nch ? channels[0].length : 0;
  const prog = opts.onProgress || null, doTp = opts.truePeak !== false;
  const nSeg = Math.floor(n / (fs / 10) + 1e-9);
  const bounds = new Float64Array(nSeg + 1);
  for (let k = 0; k <= nSeg; k++) bounds[k] = Math.round(k * fs / 10);
  const w = channelWeights(nch), c = kCoeffs(fs);
  const P = new Float64Array(nSeg);                 // tổng bình phương đã trọng số mỗi đoạn 100 ms
  let tp = 0, sp = 0;
  const work = nch * (doTp ? 2 : 1);
  nch && channels.forEach((x, ch) => {
    const base = ch * (doTp ? 2 : 1);
    if (w[ch] > 0) {
      const seg = new Float64Array(nSeg);
      kEnergy(x, c, bounds, seg, prog && ((f) => prog((base + f) / work)));
      for (let k = 0; k < nSeg; k++) P[k] += w[ch] * seg[k];
    }
    for (let i = 0; i < n; i++) { const v = Math.abs(x[i]); if (v > sp) sp = v; }
    if (doTp) { if (prog) prog((base + 1) / work); const t = truePeak(x); if (t > tp) tp = t; }
  });
  // khối trượt bước 100 ms: len đoạn → công suất trung bình
  const blocks = (len) => {
    const out = new Float64Array(Math.max(0, nSeg - len + 1));
    let s = 0;
    for (let k = 0; k < nSeg; k++) {
      s += P[k];
      if (k >= len) s -= P[k - len];
      if (k >= len - 1) out[k - len + 1] = Math.max(0, s) / (bounds[k + 1] - bounds[k + 1 - len]);
    }
    return out;
  };
  const M = blocks(4), ST = blocks(30);
  const maxL = (z) => (z.length ? LOG(z.reduce((a, b) => (b > a ? b : a), 0)) : -Infinity);
  const integrated = gated(M, -10).value;
  let lra = null, lraLow = null, lraHigh = null;
  const g = gated(ST, -20).kept.map(LOG).sort((a, b) => a - b);
  if (g.length) {
    const q = (p) => g[Math.floor((g.length - 1) * p + 0.5)];
    lraLow = q(0.10); lraHigh = q(0.95); lra = lraHigh - lraLow;
  }
  if (prog) prog(1);
  return {
    integrated, momentaryMax: maxL(M), shortTermMax: maxL(ST), lra, lraLow, lraHigh,
    truePeak: doTp ? dB(tp) : null, samplePeak: dB(sp), duration: n / fs, channels: nch, sampleRate: fs,
    shortTerm: Float32Array.from(ST, LOG),
  };
}

/** đích âm lượng phổ biến: [tên, LUFS, trần đỉnh dBTP] */
export const TARGETS = [
  ['Spotify', -14, -1], ['YouTube', -14, -1], ['Amazon Music', -14, -2], ['TikTok / Instagram', -14, -1],
  ['Apple Music', -16, -1], ['Podcast', -16, -1], ['EBU R128 (TV)', -23, -1], ['ATSC A/85 (TV US)', -24, -2],
];

/** độ lợi cần để đạt đích (dB) và đỉnh thật sau khi đổi; vượt trần → cần limiter */
export function gainTo(res, lufs, ceiling = -1) {
  if (!isFinite(res.integrated)) return null;
  const gain = lufs - res.integrated;
  const peak = res.truePeak ?? res.samplePeak;
  const after = peak + gain;
  return { gain, after, clip: after > ceiling };
}

/**
 * Tần số lấy mẫu gốc đọc từ phần đầu file (WAV, FLAC, MP3, AAC ADTS, OGG Vorbis / Opus, MP4 / M4A, WebM) – để giải mã đúng tần số gốc
 * (OfflineAudioContext cùng tần số → trình duyệt không đổi tần số lấy mẫu, True Peak / Sample peak đúng như file). Không nhận ra → 0.
 */
export function sniffRate(u8) {
  const n = u8.length, str = (o, s) => o + s.length <= n && [...s].every((c, i) => u8[o + i] === c.charCodeAt(0));
  const u32le = (o) => (u8[o] | (u8[o + 1] << 8) | (u8[o + 2] << 16) | (u8[o + 3] << 24)) >>> 0;
  if (str(0, 'RIFF') && str(8, 'WAVE')) {
    for (let o = 12; o + 8 <= n;) {
      const sz = u32le(o + 4);
      if (str(o, 'fmt ')) return u32le(o + 12);
      o += 8 + sz + (sz & 1);
    }
    return 0;
  }
  if (str(0, 'fLaC')) return (u8[18] << 12) | (u8[19] << 4) | (u8[20] >> 4);
  if (str(0, 'OggS')) {
    for (let o = 0; o + 16 < Math.min(n, 4096); o++) {
      if (u8[o] === 1 && str(o + 1, 'vorbis')) return u32le(o + 12);
      if (str(o, 'OpusHead')) return 48000;
    }
    return 0;
  }
  if (u8[0] === 0x1a && u8[1] === 0x45 && u8[2] === 0xdf && u8[3] === 0xa3) return 48000;   // WebM / Matroska – thường là Opus
  // MP4 / M4A / MOV: hộp mẫu 'mp4a' – tần số 16.16 ở byte 28 tính từ tên hộp
  if (str(4, 'ftyp')) {
    for (let o = 8; o + 32 < n; o++) if (u8[o] === 0x6d && str(o, 'mp4a')) return (u8[o + 28] << 8) | u8[o + 29];
    return 0;
  }
  // MP3 (bỏ thẻ ID3v2) / AAC ADTS: tìm khung đầu tiên
  let o = 0;
  if (str(0, 'ID3') && n > 10) o = 10 + ((u8[6] & 0x7f) << 21 | (u8[7] & 0x7f) << 14 | (u8[8] & 0x7f) << 7 | (u8[9] & 0x7f));
  for (const e = Math.min(n - 4, o + 65536); o < e; o++) {
    if (u8[o] !== 0xff || (u8[o + 1] & 0xe0) !== 0xe0) continue;
    const ver = (u8[o + 1] >> 3) & 3, layer = (u8[o + 1] >> 1) & 3;
    if (layer === 0 && (u8[o + 1] & 0xf6) === 0xf0) {   // ADTS
      const i = (u8[o + 2] >> 2) & 15;
      const R = [96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350];
      if (i < R.length) return R[i];
      continue;
    }
    const bi = u8[o + 2] >> 4, si = (u8[o + 2] >> 2) & 3;
    if (ver === 1 || layer === 0 || bi === 15 || bi === 0 || si === 3) continue;
    return [[11025, 12000, 8000], null, [22050, 24000, 16000], [44100, 48000, 32000]][ver][si];
  }
  return 0;
}
