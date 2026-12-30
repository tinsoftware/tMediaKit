// tMediaKit web – tín hiệu thử cho lõi đo âm lượng (lufs-core.js): sinh tất định (PRNG có hạt giống) để so với ffmpeg ebur128.
// Kết quả ffmpeg đã tính sẵn ở lufs-fixture.json (CI không có ffmpeg vẫn kiểm được); có ffmpeg thì test đo lại trực tiếp.

function rng(seed) {
  let s = seed >>> 0;
  return () => { s = (s + 0x6d2b79f5) >>> 0; let t = s; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
/** nhiễu hồng (bộ lọc Paul Kellet) chuẩn hóa ~ RMS 1 */
function pink(n, seed) {
  const r = rng(seed), out = new Float32Array(n);
  let b0 = 0, b1 = 0, b2 = 0, b3 = 0, b4 = 0, b5 = 0, b6 = 0;
  for (let i = 0; i < n; i++) {
    const w = r() * 2 - 1;
    b0 = 0.99886 * b0 + w * 0.0555179; b1 = 0.99332 * b1 + w * 0.0750759; b2 = 0.969 * b2 + w * 0.153852;
    b3 = 0.8665 * b3 + w * 0.3104856; b4 = 0.55 * b4 + w * 0.5329522; b5 = -0.7616 * b5 - w * 0.016898;
    out[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.11 * 3.2;
    b6 = w * 0.115926;
  }
  return out;
}
const g = (db) => Math.pow(10, db / 20);
const sine = (n, fs, f, amp, ph = 0) => Float32Array.from({ length: n }, (_, i) => amp * Math.sin(2 * Math.PI * f * i / fs + ph));
/** nối các đoạn [Float32Array, hệ số] */
const seq = (parts) => { const n = parts.reduce((s, [x]) => s + x.length, 0), out = new Float32Array(n); let o = 0; for (const [x, k] of parts) { for (let i = 0; i < x.length; i++) out[o + i] = x[i] * k; o += x.length; } return out; };

export const SIGNALS = {
  sine1k: () => { const fs = 48000, x = sine(fs * 10, fs, 1000, g(-20)); return { fs, ch: [x, x.slice()] }; },
  pinkSteps: () => {
    const fs = 44100, s = 5 * fs;
    const L = seq([[pink(s, 1), g(-30)], [pink(s, 2), g(-20)], [pink(s, 3), g(-25)], [pink(s, 4), g(-18)]]);
    const R = seq([[pink(s, 5), g(-30)], [pink(s, 6), g(-20)], [pink(s, 7), g(-25)], [pink(s, 8), g(-18)]]);
    return { fs, ch: [L, R] };
  },
  gatedMix: () => {
    const fs = 48000, t = sine(4 * fs, fs, 1000, 1), z = new Float32Array(8 * fs);
    return { fs, ch: [seq([[t, g(-18)], [z, 1], [pink(4 * fs, 9), g(-26)]]), seq([[t, g(-18)], [z, 1], [pink(4 * fs, 10), g(-26)]])] };
  },
  interSample: () => { const fs = 48000, x = sine(fs * 5, fs, 12000, 0.9, Math.PI / 4); return { fs, ch: [x, x.slice()] }; },
  surround51: () => {
    const fs = 48000, n = 6 * fs;
    return { fs, ch: [-24, -24, -21, -6, -27, -27].map((d, i) => seq([[pink(n, 20 + i), g(d)]])) };
  },
};

/** WAV PCM float 32-bit (để ffmpeg đọc đúng từng mẫu như lõi JS) */
export function wavF32({ fs, ch }) {
  const nc = ch.length, n = ch[0].length, size = 44 + n * nc * 4, v = new DataView(new ArrayBuffer(size));
  const str = (o, s) => { for (let i = 0; i < s.length; i++) v.setUint8(o + i, s.charCodeAt(i)); };
  str(0, 'RIFF'); v.setUint32(4, size - 8, true); str(8, 'WAVE'); str(12, 'fmt '); v.setUint32(16, 16, true); v.setUint16(20, 3, true);
  v.setUint16(22, nc, true); v.setUint32(24, fs, true); v.setUint32(28, fs * nc * 4, true); v.setUint16(32, nc * 4, true); v.setUint16(34, 32, true);
  str(36, 'data'); v.setUint32(40, n * nc * 4, true);
  let o = 44;
  for (let i = 0; i < n; i++) for (let c = 0; c < nc; c++) { v.setFloat32(o, ch[c][i], true); o += 4; }
  return new Uint8Array(v.buffer);
}

/** phần Summary của ffmpeg -af ebur128=peak=true:framelog=quiet → { I, LRA, TP } */
export function parseEbur128(txt) {
  const s = txt.slice(txt.lastIndexOf('Summary:'));
  const num = (re) => { const m = re.exec(s); return m ? +m[1] : null; };
  return { I: num(/I:\s+(-?[\d.]+|-inf) LUFS/), LRA: num(/LRA:\s+(-?[\d.]+) LU/), TP: num(/True peak:\s+Peak:\s+(-?[\d.]+|-inf) dBFS/) };
}
