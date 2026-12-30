// tMediaKit web – lõi phụ đề: đọc / ghi SRT, WebVTT, ASS / SSA; dời giờ, đồng bộ 2 điểm (co giãn tuyến tính), đổi fps;
// kiểm tra chất lượng (CPS, độ dài dòng, số dòng, thời lượng, khoảng nghỉ, chồng lấn) và tự sửa. Hàm thuần – chạy cả trên Node (kiểm thử).
//
// Câu (cue) = { start, end (mili giây, số nguyên), text, id?, settings? (VTT), ass? { layer, style, name, ml, mr, mv, effect } }.
// text: các dòng nối bằng '\n'; giữ thẻ <i> <b> <u> <font …> và khối điều khiển ASS {\…} nguyên văn – bộ ghi từng định dạng tự đổi.

/** byte → chữ: nhận BOM UTF-8 / UTF-16; không phải UTF-8 hợp lệ → bad = true (bảng mã cũ – ngoài phạm vi bản web) */
export function decodeBytes(u8) {
  if (u8.length >= 3 && u8[0] === 0xef && u8[1] === 0xbb && u8[2] === 0xbf) return { text: new TextDecoder('utf-8').decode(u8.subarray(3)), bom: 'UTF-8 BOM', bad: false };
  if (u8.length >= 2 && u8[0] === 0xff && u8[1] === 0xfe) return { text: new TextDecoder('utf-16le').decode(u8.subarray(2)), bom: 'UTF-16 LE', bad: false };
  if (u8.length >= 2 && u8[0] === 0xfe && u8[1] === 0xff) return { text: new TextDecoder('utf-16be').decode(u8.subarray(2)), bom: 'UTF-16 BE', bad: false };
  try {
    return { text: new TextDecoder('utf-8', { fatal: true }).decode(u8), bom: null, bad: false };
  } catch {
    return { text: new TextDecoder('utf-8').decode(u8), bom: null, bad: true };
  }
}

const norm = (t) => String(t).replace(/^\uFEFF/, '').replace(/\r\n?/g, '\n');

/** đoán định dạng theo nội dung */
export function detect(text) {
  const x = norm(text);
  if (/^\s*WEBVTT/.test(x)) return 'vtt';
  if (/^\s*\[Script Info\]/im.test(x) || /^\s*Dialogue\s*:/m.test(x)) return 'ass';
  return 'srt';
}

// ---- thời gian ----
const TIME = /(?:(\d+):)?(\d{1,2}):(\d{1,2})[,.](\d{1,3})/;
function parseTime(s) {
  const m = TIME.exec(s);
  if (!m) return -1;
  const frac = m[4].padEnd(3, '0');
  return ((+(m[1] || 0) * 60 + +m[2]) * 60 + +m[3]) * 1000 + +frac;
}
const pad = (n, w = 2) => String(n).padStart(w, '0');
function clock(ms, sep) {
  ms = Math.max(0, Math.round(ms));
  const h = Math.floor(ms / 3600000), m = Math.floor(ms / 60000) % 60, s = Math.floor(ms / 1000) % 60;
  return `${pad(h)}:${pad(m)}:${pad(s)}${sep}${pad(ms % 1000, 3)}`;
}
export const srtTime = (ms) => clock(ms, ',');
export const vttTime = (ms) => clock(ms, '.');
export function assTime(ms) {
  const cs = Math.max(0, Math.round(ms / 10));
  const h = Math.floor(cs / 360000), m = Math.floor(cs / 6000) % 60, s = Math.floor(cs / 100) % 60;
  return `${h}:${pad(m)}:${pad(s)}.${pad(cs % 100)}`;
}
/** "1:02:03,5" · "02:03.500" · "75.2" (giây) → ms; sai → -1 */
export function parseClock(s) {
  const x = String(s).trim();
  if (/^-?\d+(?:[.,]\d+)?$/.test(x)) return Math.round(parseFloat(x.replace(',', '.')) * 1000);
  const p = x.replace(',', '.').split(':');
  if (p.length < 2 || p.length > 3 || p.some((v) => v === '' || isNaN(+v))) return -1;
  return Math.round(p.reduce((a, v) => a * 60 + +v, 0) * 1000);
}

// ---- đọc ----
function parseSrt(x) {
  const cues = [];
  for (const block of x.split(/\n[ \t]*\n/)) {
    const lines = block.split('\n').filter((l, i, a) => !(i === 0 && !l.trim() && a.length > 1));
    const ti = lines.findIndex((l) => l.includes('-->'));
    if (ti < 0 || ti > 1) continue;
    const [a, b] = lines[ti].split('-->');
    const start = parseTime(a), end = parseTime(b);
    if (start < 0 || end < 0) continue;
    const text = lines.slice(ti + 1).join('\n').replace(/\s+$/, '');
    cues.push({ start, end, text, id: ti === 1 ? lines[0].trim() : '' });
  }
  return { cues };
}

const unesc = (t) => t.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&nbsp;/g, '\u00a0').replace(/&lrm;/g, '\u200e').replace(/&rlm;/g, '\u200f').replace(/&amp;/g, '&');
function parseVtt(x) {
  const cues = [];
  const blocks = x.split(/\n[ \t]*\n/);
  for (let k = 1; k < blocks.length; k++) {   // khối 0: WEBVTT + phần đầu
    const lines = blocks[k].split('\n').filter((l, i) => !(i === 0 && !l.trim()));
    if (!lines.length || /^(NOTE|STYLE|REGION)\b/.test(lines[0])) continue;
    const ti = lines.findIndex((l) => l.includes('-->'));
    if (ti < 0 || ti > 1) continue;
    const m = /^\s*(\S+)\s+-->\s+(\S+)\s*(.*)$/.exec(lines[ti]);
    if (!m) continue;
    const start = parseTime(m[1]), end = parseTime(m[2]);
    if (start < 0 || end < 0) continue;
    cues.push({ start, end, text: unesc(lines.slice(ti + 1).join('\n').replace(/\s+$/, '')), id: ti === 1 ? lines[0].trim() : '', settings: m[3].trim() });
  }
  return { cues };
}

const ASS_DEF_FMT = ['Layer', 'Start', 'End', 'Style', 'Name', 'MarginL', 'MarginR', 'MarginV', 'Effect', 'Text'];
function parseAss(x) {
  const cues = [], head = [];
  let fmt = ASS_DEF_FMT, inEv = false, headDone = false;
  for (const line of x.split('\n')) {
    const sec = /^\s*\[(.+)\]\s*$/.exec(line);
    if (sec) { inEv = /^events$/i.test(sec[1].trim()); if (!headDone) head.push(line); continue; }
    if (inEv && /^\s*Format\s*:/i.test(line)) {
      fmt = line.slice(line.indexOf(':') + 1).split(',').map((s) => s.trim());
      if (!headDone) { head.push(line); headDone = true; }
      continue;
    }
    if (inEv && /^\s*Dialogue\s*:/i.test(line)) {
      headDone = true;
      const body = line.slice(line.indexOf(':') + 1).replace(/^ /, '');
      const parts = [];
      let rest = body;
      for (let i = 0; i < fmt.length - 1; i++) { const c = rest.indexOf(','); if (c < 0) break; parts.push(rest.slice(0, c)); rest = rest.slice(c + 1); }
      parts.push(rest);
      const f = Object.fromEntries(fmt.map((k, i) => [k.toLowerCase(), parts[i] ?? '']));
      const start = parseTime(f.start), end = parseTime(f.end);
      if (start < 0 || end < 0) continue;
      const text = String(f.text).replace(/\\[Nn]/g, '\n').replace(/\\h/g, '\u00a0');
      cues.push({ start, end, text, ass: { layer: f.layer || '0', style: f.style || 'Default', name: f.name || '', ml: f.marginl || '0', mr: f.marginr || '0', mv: f.marginv || '0', effect: f.effect || '' } });
      continue;
    }
    if (!headDone && !inEv) head.push(line);
  }
  // phần đầu dùng lại khi ghi ASS (giữ kiểu chữ, cỡ khung) – chỉ khi có [V4+ Styles] / [V4 Styles]
  const h = head.join('\n').replace(/\s+$/, '');
  return { cues, assHead: /\[V4\+? Styles\]/i.test(h) ? h : '' };
}

/** chữ → { fmt, cues, assHead? } */
export function parse(text, fmt = '') {
  const x = norm(text);
  const f = fmt || detect(x);
  const r = f === 'vtt' ? parseVtt(x) : f === 'ass' || f === 'ssa' ? parseAss(x) : parseSrt(x);
  return { fmt: f === 'ssa' ? 'ass' : f, ...r };
}

// ---- ghi ----
/** khối ASS {\i1} {\b0}… → thẻ HTML; khối khác bỏ (giữ {\anN} cho SRT – nhiều trình phát hiểu) */
function assBlocksToHtml(t, keepAn) {
  return t.replace(/\{([^}]*)\}/g, (all, body) => {
    if (!body.includes('\\')) return '';   // chú thích {…}
    let out = '';
    for (const m of body.matchAll(/\\([ibu])([01])(?![0-9])/g)) out += m[2] === '1' ? `<${m[1]}>` : `</${m[1]}>`;
    const an = /\\an([1-9])/.exec(body);
    if (keepAn && an) out = `{\\an${an[1]}}` + out;
    return out;
  });
}
const vttEsc = (t) => t.replace(/&(?!(?:amp|lt|gt|nbsp|lrm|rlm);)/g, '&amp;').replace(/<(?!\/?(?:i|b|u|c|v|lang|ruby|rt)\b|\d+:\d)/g, '&lt;').replace(/\u00a0/g, '&nbsp;');

export function toSrt(cues) {
  return cues.map((c, i) => {
    const t = assBlocksToHtml(c.text, true).replace(/<\/?(?:c|v|lang|ruby|rt)(?:[.\s][^>]*)?>/g, '').replace(/<\d[^>]*>/g, '');
    return `${i + 1}\n${srtTime(c.start)} --> ${srtTime(c.end)}\n${t}\n`;
  }).join('\n');
}

export function toVtt(cues) {
  return 'WEBVTT\n\n' + cues.map((c) => {
    const t = assBlocksToHtml(c.text, false).replace(/<\/?font[^>]*>/gi, '');
    const id = c.id && !/^\d+$/.test(c.id) ? c.id + '\n' : '';
    return `${id}${vttTime(c.start)} --> ${vttTime(c.end)}${c.settings ? ' ' + c.settings : ''}\n${vttEsc(t)}\n`;
  }).join('\n');
}

export const ASS_HEAD = `[Script Info]
; tMediaKit – https://tmediakit.tinsoftware.net
ScriptType: v4.00+
PlayResX: 1920
PlayResY: 1080
WrapStyle: 0
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,64,&H00FFFFFF,&H000000FF,&H00000000,&H80000000,0,0,0,0,100,100,0,0,1,3,1,2,60,60,50,1`;

function htmlToAss(t) {
  return t.replace(/<(\/?)([ibu])>/gi, (_, cl, k) => `{\\${k.toLowerCase()}${cl ? 0 : 1}}`)
    .replace(/<[^>]*>/g, '').replace(/\u00a0/g, '\\h').replace(/\n/g, '\\N');
}

/** head: phần đầu ASS gốc (giữ kiểu chữ) hoặc mặc định */
export function toAss(cues, head = '') {
  const ev = cues.map((c) => {
    const a = c.ass || { layer: '0', style: 'Default', name: '', ml: '0', mr: '0', mv: '0', effect: '' };
    const style = head ? a.style : 'Default';
    return `Dialogue: ${a.layer},${assTime(c.start)},${assTime(c.end)},${style},${a.name},${a.ml},${a.mr},${a.mv},${a.effect},${htmlToAss(c.text)}`;
  });
  return `${head || ASS_HEAD}\n\n[Events]\nFormat: ${ASS_DEF_FMT.join(', ')}\n${ev.join('\n')}\n`;
}

export function serialize(cues, fmt, assHead = '') {
  return fmt === 'vtt' ? toVtt(cues) : fmt === 'ass' ? toAss(cues, assHead) : toSrt(cues);
}

// ---- đổi thời gian ----
const clone = (cues) => cues.map((c) => ({ ...c, ass: c.ass ? { ...c.ass } : undefined }));

/** dời mọi câu (hoặc từ câu thứ from – chỉ số 0) thêm ms */
export function shift(cues, ms, from = 0) {
  return clone(cues).map((c, i) => (i < from ? c : { ...c, start: Math.max(0, Math.round(c.start + ms)), end: Math.max(0, Math.round(c.end + ms)) }));
}

/** t → k·t + d cho mọi câu */
export function linear(cues, k, d) {
  return clone(cues).map((c) => ({ ...c, start: Math.max(0, Math.round(c.start * k + d)), end: Math.max(0, Math.round(c.end * k + d)) }));
}

/** đồng bộ 2 điểm: câu i bắt đầu lúc ti, câu j bắt đầu lúc tj (ms) → co giãn tuyến tính; null nếu không hợp lệ */
export function twoPoint(cues, i, ti, j, tj) {
  if (!cues[i] || !cues[j] || i === j) return null;
  const a = cues[i].start, b = cues[j].start;
  if (a === b || ti < 0 || tj < 0) return null;
  const k = (tj - ti) / (b - a);
  if (!(k > 0)) return null;
  return linear(cues, k, ti - a * k);
}

/** phụ đề canh cho bản srcFps, video thật là dstFps (VD 23,976 → 25 khi bản PAL chạy nhanh hơn 4%) */
export const changeFps = (cues, srcFps, dstFps) => linear(cues, srcFps / dstFps, 0);

// ---- kiểm tra chất lượng ----
/** chữ thuần (bỏ thẻ, khối ASS) – dùng đếm ký tự */
export const plain = (t) => String(t).replace(/\{[^}]*\}/g, '').replace(/<[^>]*>/g, '').replace(/\u00a0/g, ' ');
export const lineLens = (t) => plain(t).split('\n').map((l) => [...l.trim()].length);
/** ký tự mỗi giây: đếm cả khoảng trắng, không đếm dấu xuống dòng */
export const cps = (c) => { const d = (c.end - c.start) / 1000; const n = lineLens(c.text).reduce((a, b) => a + b, 0); return d > 0 ? n / d : Infinity; };

export const QC_DEFAULT = { maxCps: 20, maxLine: 42, maxLines: 2, minDur: 833, maxDur: 7000, gapFrames: 2, fps: 25 };
const minGapMs = (o) => Math.round(o.gapFrames * 1000 / o.fps);

/** danh sách lỗi: { i (chỉ số), n (số thứ tự câu), code, val } – code: empty, order, overlap, gap, short, long, cps, len, lines */
export function check(cues, opts = {}) {
  const o = { ...QC_DEFAULT, ...opts }, out = [], gap = minGapMs(o);
  cues.forEach((c, i) => {
    const add = (code, val = '') => out.push({ i, n: i + 1, code, val });
    const lens = lineLens(c.text);
    if (!plain(c.text).trim()) add('empty');
    const d = c.end - c.start;
    if (d <= 0) add('short', d);
    else if (d < o.minDur) add('short', d);
    else if (d > o.maxDur) add('long', d);
    const r = cps(c);
    if (d > 0 && r > o.maxCps) add('cps', Math.round(r * 10) / 10);
    const ml = Math.max(0, ...lens);
    if (ml > o.maxLine) add('len', ml);
    if (lens.length > o.maxLines) add('lines', lens.length);
    const nx = cues[i + 1];
    if (nx) {
      if (nx.start < c.start) add('order');
      else if (nx.start < c.end) add('overlap', c.end - nx.start);
      else if (nx.start - c.end < gap) add('gap', nx.start - c.end);
    }
  });
  return out;
}

/** vị trí khoảng trắng nằm ngoài thẻ <…> / {…} */
function spaces(t) {
  const out = [];
  let depth = 0;
  for (let k = 0; k < t.length; k++) {
    const ch = t[k];
    if (ch === '<' || ch === '{') depth++;
    else if ((ch === '>' || ch === '}') && depth) depth--;
    else if (ch === ' ' && !depth) out.push(k);
  }
  return out;
}

/** ngắt dòng lại: 2 dòng cân nhau tại khoảng trắng gần giữa nhất; không đủ thì ngắt tham lam theo maxLine */
export function rewrap(text, maxLine = 42) {
  const one = text.split('\n').map((l) => l.trim()).filter(Boolean).join(' ');
  const len = (s) => [...plain(s).trim()].length;
  if (len(one) <= maxLine) return one;
  const sp = spaces(one);
  let best = null;
  for (const k of sp) {
    const a = one.slice(0, k), b = one.slice(k + 1), m = Math.max(len(a), len(b));
    if (!best || m < best.m || (m === best.m && len(b) > len(a))) best = { a, b, m };   // hòa thì dòng dưới dài hơn (hình kim tự tháp)
  }
  if (best && best.m <= maxLine) return best.a + '\n' + best.b;
  // tham lam
  const lines = [];
  let cur = '', last = 0;
  for (const k of [...sp, one.length]) {
    const w = one.slice(last, k);
    last = k + 1;
    if (cur && len(cur + ' ' + w) > maxLine) { lines.push(cur); cur = w; } else cur = cur ? cur + ' ' + w : w;
  }
  if (cur) lines.push(cur);
  return lines.join('\n');
}

/**
 * Tự sửa: bỏ câu trống, xếp theo giờ, gộp câu trùng chữ chồng nhau, cắt chồng lấn (chừa khoảng nghỉ tối thiểu),
 * kéo dài câu quá ngắn / đọc quá nhanh khi còn chỗ trước câu sau, ngắt lại dòng quá dài.
 * → { cues, changed } (changed = số câu bị sửa / gộp / bỏ)
 */
export function autoFix(cues, opts = {}) {
  const o = { ...QC_DEFAULT, ...opts }, gap = minGapMs(o);
  const key = (c) => `${c.start}|${c.end}|${c.text}`;
  const before = new Map(cues.map((c) => [key(c), true]));
  let L = clone(cues).filter((c) => plain(c.text).trim());
  let dropped = cues.length - L.length;
  L.sort((a, b) => a.start - b.start || a.end - b.end);
  for (const c of L) if (c.end < c.start) c.end = c.start;
  // gộp câu cùng chữ chồng / sát nhau
  const M = [];
  for (const c of L) {
    const p = M[M.length - 1];
    if (p && plain(p.text).trim() === plain(c.text).trim() && c.start <= p.end + gap) { p.end = Math.max(p.end, c.end); dropped++; } else M.push(c);
  }
  L = M;
  // ngắt dòng
  for (const c of L) {
    const lens = lineLens(c.text);
    if (Math.max(0, ...lens) > o.maxLine || lens.length > o.maxLines) c.text = rewrap(c.text, o.maxLine);
  }
  // chồng lấn / khoảng nghỉ quá ngắn: kết thúc câu trước sớm hơn
  for (let i = 0; i + 1 < L.length; i++) {
    const c = L[i], nx = L[i + 1];
    if (c.end > nx.start - gap) {
      const e = nx.start - gap;
      c.end = e > c.start ? e : Math.max(c.start, Math.min(c.end, nx.start));
    }
  }
  // quá ngắn / đọc quá nhanh: kéo dài nếu còn chỗ
  for (let i = 0; i < L.length; i++) {
    const c = L[i], nx = L[i + 1];
    const limit = nx ? nx.start - gap : Infinity;
    const chars = lineLens(c.text).reduce((a, b) => a + b, 0);
    const want = Math.min(Math.max(o.minDur, Math.ceil(chars / o.maxCps * 1000)), o.maxDur);
    if (c.end - c.start < want) {
      const e = Math.min(c.start + want, limit);
      if (e > c.end) c.end = e;
    }
  }
  const changed = dropped + L.filter((c) => !before.has(key(c))).length;
  return { cues: L, changed };
}
