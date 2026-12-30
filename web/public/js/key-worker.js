// tMediaKit web – Web Worker của Đổi tông: dò tông / BPM và đổi tông / tốc độ một kênh, không chặn giao diện.
// Nhận { id, cmd: 'analyze', x, sr } | { id, cmd: 'shift', x, sr, semis, tempo } – trả { id, progress } rồi { id, result } / { id, error }.
import { analyze, shift } from './key-core.js';

self.onmessage = (e) => {
  const { id, cmd, x, sr } = e.data;
  try {
    if (cmd === 'analyze') { self.postMessage({ id, result: analyze(x, sr) }); return; }
    if (cmd === 'shift') {
      let last = 0;
      const y = shift(x, sr, e.data.semis, e.data.tempo, (p) => { if (p - last >= 0.02 || p >= 1) { last = p; self.postMessage({ id, progress: p }); } });
      self.postMessage({ id, result: y }, [y.buffer]);
      return;
    }
    throw new Error('bad cmd');
  } catch (err) {
    self.postMessage({ id, error: String(err && err.message || err) });
  }
};
