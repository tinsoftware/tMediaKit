// tMediaKit web – tiện ích dùng chung cho các công cụ (chữ giao diện lấy từ <script id="tmk-ui">, do trang dựng sẵn).
export const U = JSON.parse(document.getElementById('tmk-ui')?.textContent || '{}');
export const $ = (id) => document.getElementById(id);
/** "%1 / %2" → thay theo thứ tự */
export const f = (s, ...a) => String(s).replace(/%(\d)/g, (_, i) => a[i - 1] ?? '');
export function say(el, text, err = false) {
  el.textContent = text || '';
  el.className = err ? 'msg err' : 'msg';
}
export function download(blob, name) {
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = name;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(a.href), 30000);
}
export const readText = (file) => file.text();
export const baseName = (n) => String(n || 'tmediakit').replace(/\.[^.]+$/, '');
export const extOf = (n) => (/\.([^.]+)$/.exec(String(n || '')) || [, ''])[1].toLowerCase();
export const tstr = (s) => { s = Math.max(0, s); const m = Math.floor(s / 60); return m + ':' + (s - m * 60).toFixed(1).padStart(4, '0'); };
export const human = (b) => (b >= 1e6 ? (b / 1e6).toFixed(1) + ' MB' : Math.max(1, Math.round(b / 1e3)) + ' KB');
/** AudioBuffer (hoặc { sampleRate, numberOfChannels, length, getChannelData }) → WAV PCM 16-bit */
export function wav(ab) {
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
