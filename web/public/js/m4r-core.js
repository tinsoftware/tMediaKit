// tMediaKit web – ghép khung AAC thô thành file MP4 âm thanh (.m4a / .m4r nhạc chuông iPhone). Không phụ thuộc DOM
// (dùng trong trình duyệt và kiểm thử Node). Mã tự viết theo ISO/IEC 14496-12 (ISO BMFF) và 14496-14 / -1 (esds):
//   ftyp (M4A) · moov { mvhd · trak { tkhd · mdia { mdhd · hdlr soun · minf { smhd · dinf/dref · stbl { stsd mp4a+esds · stts · stsc · stsz · stco } } } } } · mdat
// Thêm parseAdts (tách khung ADTS → khung thô + AudioSpecificConfig) để kiểm thử với AAC do ffmpeg tạo.

export const AAC_RATES = [96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350];

/** AudioSpecificConfig 2 byte: loại đối tượng (2 = AAC-LC), chỉ số tần số, số kênh */
export function ascFrom(objectType, sampleRate, channels) {
  const si = AAC_RATES.indexOf(sampleRate);
  if (si < 0) throw new Error('unsupported sample rate ' + sampleRate);
  return new Uint8Array([(objectType << 3) | (si >> 1), ((si & 1) << 7) | (channels << 3)]);
}

/** đọc AudioSpecificConfig → { objectType, sampleRate, channels } (cho stsd) */
export function ascInfo(asc) {
  const ot = asc[0] >> 3, si = ((asc[0] & 7) << 1) | (asc[1] >> 7);
  let sampleRate = AAC_RATES[si], ch = (asc[1] >> 3) & 15;
  if (si === 15) { sampleRate = ((asc[1] & 0x7f) << 17) | (asc[2] << 9) | (asc[3] << 1) | (asc[4] >> 7); ch = (asc[4] >> 3) & 15; }
  return { objectType: ot, sampleRate, channels: ch };
}

/** tách luồng ADTS → { frames: Uint8Array[] (không đầu ADTS), asc, sampleRate, channels } */
export function parseAdts(u8) {
  const frames = [];
  let i = 0, hdr = null;
  while (i + 7 <= u8.length) {
    if (u8[i] !== 0xff || (u8[i + 1] & 0xf6) !== 0xf0) { i++; continue; }
    const prot = u8[i + 1] & 1, profile = (u8[i + 2] >> 6) + 1, si = (u8[i + 2] >> 2) & 15, ch = ((u8[i + 2] & 1) << 2) | (u8[i + 3] >> 6);
    const len = ((u8[i + 3] & 3) << 11) | (u8[i + 4] << 3) | (u8[i + 5] >> 5), hl = prot ? 7 : 9;
    if (len < hl || i + len > u8.length) break;
    if (!hdr) hdr = { profile, si, ch };
    frames.push(u8.subarray(i + hl, i + len));
    i += len;
  }
  if (!hdr) throw new Error('no ADTS frames');
  const sampleRate = AAC_RATES[hdr.si];
  return { frames, asc: ascFrom(hdr.profile, sampleRate, hdr.ch), sampleRate, channels: hdr.ch };
}

// ---- ghi hộp ----
const enc = new TextEncoder();
function box(type, ...parts) {
  const body = parts.flat(Infinity).filter((p) => p != null), size = 8 + body.reduce((s, p) => s + p.length, 0);
  const out = new Uint8Array(size), dv = new DataView(out.buffer);
  dv.setUint32(0, size);
  out.set(enc.encode(type), 4);
  let o = 8;
  for (const p of body) { out.set(p, o); o += p.length; }
  return out;
}
const full = (type, version, flags, ...parts) => box(type, u8(version, flags >> 16, flags >> 8, flags), ...parts);
const u8 = (...a) => Uint8Array.from(a.map((x) => x & 255));
const u16 = (x) => u8(x >> 8, x);
const u32 = (x) => u8(x >>> 24, x >>> 16, x >>> 8, x);
const zeros = (n) => new Uint8Array(n);
const MATRIX = [0x10000, 0, 0, 0, 0x10000, 0, 0, 0, 0x40000000].map(u32);

/** mô tả MPEG-4 (thẻ + độ dài dạng 4 byte 0x80 0x80 0x80 n – như phần lớn bộ ghép) */
function desc(tag, ...parts) {
  const body = parts.flat(Infinity), n = body.reduce((s, p) => s + p.length, 0);
  return [u8(tag, 0x80 | (n >> 21), 0x80 | (n >> 14), 0x80 | (n >> 7), n & 0x7f), ...body];
}

function esds(asc, maxBitrate, avgBitrate, bufferSize) {
  return full('esds', 0, 0,
    desc(3, u16(1), u8(0),                                                  // ES_ID, cờ
      desc(4, u8(0x40, (0x05 << 2) | 1), u8(bufferSize >> 16, bufferSize >> 8, bufferSize), u32(maxBitrate), u32(avgBitrate),
        desc(5, asc)),                                                     // DecoderSpecificInfo = AudioSpecificConfig
      desc(6, u8(2))));                                                    // SLConfigDescriptor: MP4
}

/**
 * Ghép khung AAC thô (mỗi khung 1024 mẫu) thành MP4 âm thanh.
 * o = { frames: Uint8Array[], asc: Uint8Array, sampleRate?, channels?, samplesPerFrame = 1024, brand = 'M4A ' } → Uint8Array
 */
export function muxM4a(o) {
  const frames = o.frames, asc = o.asc, info = ascInfo(asc);
  const sr = o.sampleRate || info.sampleRate, ch = o.channels || info.channels || 2, spf = o.samplesPerFrame || 1024;
  if (!frames.length) throw new Error('no frames');
  const n = frames.length, total = frames.reduce((s, f) => s + f.length, 0), dur = n * spf;
  const secs = dur / sr, avg = Math.round(total * 8 / Math.max(secs, 1e-3));
  let maxF = 0;
  for (const f of frames) if (f.length > maxF) maxF = f.length;
  const maxBr = Math.round(maxF * 8 * sr / spf), msDur = Math.round(secs * 1000);
  const ftyp = box('ftyp', enc.encode(o.brand || 'M4A '), u32(0), enc.encode('M4A '), enc.encode('mp42'), enc.encode('isom'));
  const build = (chunkOffset) => box('moov',
    full('mvhd', 0, 0, u32(0), u32(0), u32(1000), u32(msDur), u32(0x10000), u16(0x100), zeros(10), MATRIX, zeros(24), u32(2)),
    box('trak',
      full('tkhd', 0, 3, u32(0), u32(0), u32(1), u32(0), u32(msDur), zeros(8), u16(0), u16(0), u16(0x100), u16(0), MATRIX, u32(0), u32(0)),
      box('mdia',
        full('mdhd', 0, 0, u32(0), u32(0), u32(sr), u32(dur), u16(0x55c4), u16(0)),     // ngôn ngữ 'und'
        full('hdlr', 0, 0, u32(0), enc.encode('soun'), zeros(12), enc.encode('SoundHandler\0')),
        box('minf',
          full('smhd', 0, 0, u16(0), u16(0)),
          box('dinf', full('dref', 0, 0, u32(1), full('url ', 0, 1))),
          box('stbl',
            full('stsd', 0, 0, u32(1),
              box('mp4a', zeros(6), u16(1), zeros(8), u16(ch), u16(16), u16(0), u16(0), u32(sr * 65536 > 0xffffffff ? 0 : sr * 65536), esds(asc, maxBr, avg, maxF))),
            full('stts', 0, 0, u32(1), u32(n), u32(spf)),
            full('stsc', 0, 0, u32(1), u32(1), u32(n), u32(1)),
            full('stsz', 0, 0, u32(0), u32(n), frames.map((f) => u32(f.length))),
            full('stco', 0, 0, u32(1), u32(chunkOffset)))))));
  const moov0 = build(0), off = ftyp.length + moov0.length + 8, moov = build(off);
  const out = new Uint8Array(off + total), dv = new DataView(out.buffer);
  out.set(ftyp, 0);
  out.set(moov, ftyp.length);
  dv.setUint32(ftyp.length + moov.length, 8 + total);
  out.set(enc.encode('mdat'), ftyp.length + moov.length + 4);
  let p = off;
  for (const f of frames) { out.set(f, p); p += f.length; }
  return out;
}

/** đoạn có năng lượng lớn nhất dài len giây (gợi ý điệp khúc cho nhạc chuông) – x: một kênh, trả giây bắt đầu */
export function loudestWindow(x, sr, len) {
  const blk = Math.max(1, Math.round(sr / 4)), nb = Math.ceil(x.length / blk), e = new Float64Array(nb);
  for (let b = 0; b < nb; b++) { let s = 0; for (let i = b * blk, end = Math.min(x.length, i + blk); i < end; i += 2) s += x[i] * x[i]; e[b] = s; }
  const w = Math.min(nb, Math.round(len * 4));
  if (w >= nb) return 0;
  let s = 0;
  for (let b = 0; b < w; b++) s += e[b];
  let best = s, at = 0;
  for (let b = w; b < nb; b++) { s += e[b] - e[b - w]; if (s > best * 1.0001) { best = s; at = b - w + 1; } }
  return at * blk / sr;
}
