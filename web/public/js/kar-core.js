// tMediaKit web – lõi karaoke (bản JS của src/tmk_karcore.pas trong app máy tính: cùng định dạng ASS / LRC kết quả).
// Bài hát = mảng dòng; dòng = mảng chữ { text, t0, t1 } (giây; -1 = chưa canh). Chạy được cả trên trình duyệt lẫn Node (kiểm thử).

const words = (line) => line.split(/[ \t]+/).filter(Boolean).map((text) => ({ text, t0: -1, t1: -1 }));

export function fromText(text) {
  return String(text).split(/\r?\n/).map((l) => words(l.trim())).filter((w) => w.length);
}

export const toText = (L) => L.map((ln) => ln.map((w) => w.text).join(' ')).join('\n') + (L.length ? '\n' : '');
export const lineStart = (ln) => (ln.length ? ln[0].t0 : -1);
export const lineEnd = (ln) => (ln.length ? ln[ln.length - 1].t1 : -1);
export const timedCount = (L) => L.filter((ln) => lineStart(ln) >= 0).length;

export function shift(L, d) {
  for (const ln of L) for (const w of ln) {
    if (w.t0 >= 0) w.t0 = Math.max(0, w.t0 + d);
    if (w.t1 >= 0) w.t1 = Math.max(0, w.t1 + d);
  }
}

/** dòng có mốc đầu nhưng chữ thiếu thời gian: đủ mốc đầu từng chữ → điền mốc cuối; chỉ có mốc dòng → chia theo độ dài chữ */
export function fillTimes(L, dur = 0) {
  L.forEach((ln, i) => {
    if (!ln.length || ln[0].t0 < 0) return;
    const a = ln[0].t0;
    const nxt = i < L.length - 1 ? lineStart(L[i + 1]) : -1;
    let b = ln[ln.length - 1].t1;
    if (b <= a) {
      b = nxt > a ? Math.min(nxt - 0.1, a + 8) : a + 4;
      if (dur > 0) b = Math.min(b, dur);
      b = Math.max(b, a + 0.5);
    }
    if (ln.every((w) => w.t0 >= 0)) {
      ln.forEach((w, j) => { if (w.t1 <= w.t0) w.t1 = j < ln.length - 1 ? ln[j + 1].t0 : Math.max(b, w.t0 + 0.2); });
      return;
    }
    const total = ln.reduce((s, w) => s + Math.max(1, [...w.text].length), 0);
    let acc = 0;
    for (const w of ln) {
      w.t0 = a + (b - a) * acc / total;
      acc += Math.max(1, [...w.text].length);
      w.t1 = a + (b - a) * acc / total;
    }
  });
}

/** "01:02.50" / "1:02:03.5" → giây; -1 nếu sai */
export function clockSec(s) {
  const p = String(s).trim().replace(',', '.').split(':');
  if (!p.length || p.length > 3 || p.some((x) => x === '' || isNaN(+x))) return -1;
  return p.reduce((acc, x) => acc * 60 + +x, 0);
}

function loadLrc(text) {
  const L = [];
  let off = 0, multi = false;
  for (const raw of text.split(/\r?\n/)) {
    let s = raw.trim();
    const o = /^\[offset:\s*([+-]?\d+(?:\.\d+)?)\s*\]/i.exec(s);   // [offset:+500] – ms, dương = lời sớm hơn
    if (o) { off = +o[1] / 1000; continue; }
    // một hay nhiều mốc đầu dòng: [00:12.00][01:30.00]điệp khúc (LRC rút gọn) – giống LoadLrc của tmk_karcore.pas
    const times = [];
    let m;
    while ((m = /^\[([^\]]*)\]/.exec(s))) {
      const t = clockSec(m[1]);
      if (t < 0) break;   // [ar:…] [ti:…]
      times.push(t);
      s = s.slice(m[0].length).trimStart();
    }
    if (!times.length) continue;
    if (times.length > 1) multi = true;
    const t0 = times[0];
    let txt = s.trim();
    if (!txt) continue;
    if (!txt.includes('<')) {
      for (const t of times) {
        const ws = words(txt);
        if (ws.length) ws[0].t0 = t;
        if (ws.length) L.push(ws);
      }
      continue;
    }
    const ws = [];
    let wt = t0;
    while (txt) {
      if (txt[0] === '<') {
        const q = txt.indexOf('>');
        if (q < 0) break;
        const c = clockSec(txt.slice(1, q));
        if (c >= 0) wt = c;
        txt = txt.slice(q + 1);
        if (ws.length && ws[ws.length - 1].t1 < 0) ws[ws.length - 1].t1 = wt;
        continue;
      }
      let q = txt.indexOf('<');
      if (q < 0) q = txt.length;
      const w = txt.slice(0, q).trim();
      txt = txt.slice(q);
      if (w) ws.push({ text: w, t0: wt, t1: -1 });
    }
    if (ws.length) L.push(ws);
  }
  if (multi) L.sort((x, y) => x[0].t0 - y[0].t0);   // sort ổn định – dòng cùng mốc giữ thứ tự
  if (off) for (const ln of L) for (const w of ln) { if (w.t0 >= 0) w.t0 = Math.max(0, w.t0 - off); if (w.t1 >= 0) w.t1 = Math.max(0, w.t1 - off); }
  return L;
}

function loadAss(text) {
  const L = [];
  for (const raw of text.split(/\r?\n/)) {
    if (!/^Dialogue:/i.test(raw)) continue;
    const s = raw.slice(9);
    let p = -1, k = 0;
    while (k < 9 && p < s.length - 1) { p++; if (s[p] === ',') k++; }
    if (k < 9) continue;
    const t0 = clockSec(s.split(',')[1]);
    let txt = s.slice(p + 1).replace(/\\[Nn]/g, ' ');
    if (!/\\k/i.test(txt)) {
      const ws = words(txt.replace(/\{[^}]*\}/g, '').trim());
      if (ws.length) { ws[0].t0 = t0; L.push(ws); }
      continue;
    }
    const ws = [];
    let cur = t0, dur = 0, endSpace = true;
    while (txt) {
      if (txt[0] === '{') {
        const q = txt.indexOf('}');
        if (q < 0) break;
        const tag = txt.slice(1, q);
        txt = txt.slice(q + 1);
        const m = /\\k[fFoO]?(\d+)/i.exec(tag);
        if (m) { cur += dur; dur = +m[1] / 100; }
        continue;
      }
      let q = txt.indexOf('{');
      if (q < 0) q = txt.length;
      const piece = txt.slice(0, q);
      txt = txt.slice(q);
      if (!piece.trim()) continue;
      const parts = words(piece), n = parts.length;
      const glue = ws.length && !endSpace && !/^[ \t]/.test(piece);
      parts.forEach((pt, j) => {
        if (j === 0 && glue) { ws[ws.length - 1].text += pt.text; ws[ws.length - 1].t1 = cur + dur / n; }
        else ws.push({ text: pt.text, t0: cur + dur * j / n, t1: cur + dur * (j + 1) / n });
      });
      endSpace = /[ \t]$/.test(piece);
      cur += dur;
      dur = 0;
    }
    if (ws.length) L.push(ws);
  }
  return L;
}

function loadSrt(text) {
  const L = [], lines = text.split(/\r?\n/);
  for (let i = 0; i < lines.length; i++) {
    const p = lines[i].indexOf('-->');
    if (p < 0) continue;
    const t0 = clockSec(lines[i].slice(0, p).trim());
    const t1 = clockSec(lines[i].slice(p + 3).trim().split(/\s+/)[0]);   // giờ kết thúc = mốc cuối dòng
    let txt = '';
    for (i++; i < lines.length && lines[i].trim(); i++) txt = (txt + ' ' + lines[i].trim()).trim();
    const ws = words(txt.replace(/<[^>]*>|\{\\[^}]*\}/g, '').trim());   // bỏ <i>, <font…>, {\an8}
    if (ws.length) { ws[0].t0 = t0; if (t1 > t0) ws[ws.length - 1].t1 = t1; L.push(ws); }
  }
  return L;
}

/** đọc lời theo đuôi file: lrc · ass / ssa · srt · còn lại là lời thường */
export function load(text, ext) {
  const e = String(ext || '').toLowerCase().replace(/^\./, '');
  if (e === 'lrc') return loadLrc(text);
  if (e === 'ass' || e === 'ssa') return loadAss(text);
  if (e === 'srt') return loadSrt(text);
  return fromText(text);
}

const p2 = (n) => String(n).padStart(2, '0');
export function assTime(t) {
  let cs = Math.round(Math.max(0, t) * 100);
  const h = Math.floor(cs / 360000), m = Math.floor(cs / 6000) % 60, s = Math.floor(cs / 100) % 60;
  cs %= 100;
  return `${h}:${p2(m)}:${p2(s)}.${p2(cs)}`;
}
const assColor = (hex) => { const h = String(hex).replace('#', '').padEnd(6, 'F').slice(0, 6).toUpperCase(); return '&H00' + h.slice(4, 6) + h.slice(2, 4) + h.slice(0, 2); };

export const defaultStyle = () => ({ font: 'Exo 2', size: 78, sung: '#FDE047', unsung: '#FFFFFF', outline: '#0F172A', title: '', artist: '' });

/** ASS karaoke 2 dòng xen kẽ, chữ đổi màu theo từng chữ (\kf) – giống tKar của app máy tính */
export function saveAss(L, st = defaultStyle()) {
  const out = ['[Script Info]', '; tMediaKit – tKar', 'ScriptType: v4.00+', 'PlayResX: 1920', 'PlayResY: 1080', 'WrapStyle: 2',
    'ScaledBorderAndShadow: yes', '', '[V4+ Styles]',
    'Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding',
    `Style: KaraTop,${st.font},${st.size},${assColor(st.sung)},${assColor(st.unsung)},${assColor(st.outline)},&H80000000,-1,0,0,0,100,100,0,0,1,5,2,1,140,140,250,1`,
    `Style: KaraBot,${st.font},${st.size},${assColor(st.sung)},${assColor(st.unsung)},${assColor(st.outline)},&H80000000,-1,0,0,0,100,100,0,0,1,5,2,3,140,140,120,1`,
    `Style: Title,${st.font},${st.size + 18},&H00FFFFFF,&H00FFFFFF,${assColor(st.outline)},&H80000000,-1,0,0,0,100,100,0,0,1,5,2,5,80,80,80,1`,
    '', '[Events]', 'Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text'];
  const first = L.find((ln) => lineStart(ln) >= 0);
  const firstStart = first ? lineStart(first) : -1;
  if (st.title && firstStart > 3) {
    const txt = st.title + (st.artist ? `\\N{\\fs${st.size}}${st.artist}` : '');
    out.push(`Dialogue: 0,${assTime(0.3)},${assTime(firstStart - 1.5)},Title,,0,0,0,,${txt}`);
  }
  let prevStart = 0;
  L.forEach((ln, i) => {
    const a = lineStart(ln), b = lineEnd(ln);
    if (a < 0 || b <= a) return;
    let show = Math.max(Math.max(0, a - 4), prevStart);
    if (i === 0) show = Math.max(0, a - 3);
    const style = i % 2 ? 'KaraBot' : 'KaraTop';
    // làm tròn cộng dồn theo mốc tuyệt đối – giống tmk_karcore.pas
    const c = (x) => Math.round(x * 100);
    let txt = '', cs = c(a) - c(show), t = a;
    if (cs > 0) txt += `{\\k${cs}}`;
    ln.forEach((w, j) => {
      cs = c(w.t0) - c(t);
      if (cs > 0) txt += `{\\k${cs}}`;
      cs = Math.max(1, c(w.t1) - c(w.t0));
      txt += `{\\kf${cs}}` + w.text + (j < ln.length - 1 ? ' ' : '');
      t = w.t1;
    });
    out.push(`Dialogue: 0,${assTime(show)},${assTime(b + 0.4)},${style},,0,0,0,,${txt}`);
    prevStart = a;
  });
  return out.join('\r\n') + '\r\n';
}

// từ xăng-ti-giây: 59,996 s → 01:00.00 (không ra "00:60.00") – giống LrcTime trong tmk_karcore.pas
const lrcTime = (t) => { const cs = Math.round(Math.max(0, t) * 100), m = Math.floor(cs / 6000), r = cs % 6000; return `${p2(m)}:${p2(Math.floor(r / 100))}.${p2(r % 100)}`; };

/** LRC nâng cao: [mm:ss.xx]<mm:ss.xx>chữ … */
export function saveLrc(L) {
  const out = ['[re:tMediaKit]'];
  for (const ln of L) {
    if (lineStart(ln) < 0) continue;
    let s = `[${lrcTime(lineStart(ln))}]`;
    for (const w of ln) s += (w.t0 >= 0 ? `<${lrcTime(w.t0)}>` : '') + w.text + ' ';
    if (lineEnd(ln) > 0) s += `<${lrcTime(lineEnd(ln))}>`;
    out.push(s.trimEnd());
  }
  return out.join('\r\n') + '\r\n';
}
