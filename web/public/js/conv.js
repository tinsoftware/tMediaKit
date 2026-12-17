// tMediaKit web – Đổi lời karaoke: LRC (cả nâng cao) / SRT / ASS / lời thường → ASS karaoke 2 dòng hoặc LRC nâng cao.
import { U, $, f, say, download, baseName, extOf } from './ui.js';
import * as K from './kar-core.js';

const src = $('ci'), out = $('cr'), msg = $('cm'), fmtIn = $('cs'), fmtOut = $('co'), dl = $('cd');
let name = 'karaoke';

$('cf').onchange = async (e) => {
  const file = e.target.files[0];
  if (!file) return;
  src.value = await file.text();
  name = baseName(file.name);
  const ext = extOf(file.name);
  fmtIn.value = ext === 'ssa' ? 'ass' : ['lrc', 'ass', 'srt', 'txt'].includes(ext) ? ext : '';
  fmtOut.value = ext === 'lrc' || ext === 'srt' || ext === 'txt' ? 'ass' : 'lrc';
  convert();
};

/** đoán định dạng khi chọn Tự nhận */
function guess(text) {
  if (/^\s*\[Script Info\]|^Dialogue:/m.test(text)) return 'ass';
  if (/-->/.test(text)) return 'srt';
  if (/^\s*\[\d{1,2}:\d{2}/m.test(text)) return 'lrc';
  return 'txt';
}

function convert() {
  const text = src.value;
  if (!text.trim()) { say(msg, U.empty, true); dl.disabled = true; return; }
  const L = K.load(text, fmtIn.value || guess(text));
  K.fillTimes(L, 0);
  out.value = fmtOut.value === 'lrc' ? K.saveLrc(L) : K.saveAss(L);
  say(msg, f(U.lines, L.length, K.timedCount(L)));
  dl.disabled = false;
}

$('cg').onclick = convert;
dl.onclick = () => download(new Blob([out.value], { type: 'text/plain;charset=utf-8' }), name + (fmtOut.value === 'lrc' ? '.lrc' : '.ass'));
