// tMediaKit web – Web Worker của Đo âm lượng LUFS: đo trong luồng riêng để trang không đơ với file dài; báo tiến độ 0..1.
import { analyze } from './lufs-core.js';

self.onmessage = (e) => {
  const { ch, fs } = e.data;
  let last = -1;
  const r = analyze(ch, fs, { onProgress: (p) => { const q = Math.floor(p * 100); if (q !== last) { last = q; self.postMessage({ p }); } } });
  self.postMessage({ r }, [r.shortTerm.buffer]);
};
