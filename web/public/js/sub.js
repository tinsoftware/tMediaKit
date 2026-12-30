// tMediaKit web – Chỉnh phụ đề: mở / dán SRT, VTT, ASS; dời giờ, đồng bộ 2 điểm, đổi fps; kiểm tra (CPS, dòng dài, thời lượng,
// khoảng nghỉ, chồng lấn) và tự sửa; tải SRT / VTT / ASS. Lõi ở sub-core.js. Không gửi gì đi đâu.
import { U, $, f, say, download, baseName, extOf } from './ui.js';
import * as SB from './sub-core.js';

const src = $('si'), list = $('sl'), msg = $('sm'), out = $('sr'), fmtOut = $('so'), dl = $('sd'), undoBtn = $('su'), issuesEl = $('sis');
let name = 'subtitles', cues = [], head = '', srcFmt = 'srt', enc = 'UTF-8', hist = [], bad = new Set(), timer = 0;

const opts = () => ({ maxCps: +$('sq').value || 20 });
const FMT = { srt: 'SRT', vtt: 'WebVTT', ass: 'ASS' };

function render() {
  const n = cues.length;
  list.innerHTML = cues.map((c, i) => `<li data-i="${i}"${bad.has(i) ? ' class="bad"' : ''}><span class="t">${SB.srtTime(c.start)}</span>${esc(SB.plain(c.text).replace(/\n/g, ' / '))}</li>`).join('');
  out.value = n ? SB.serialize(cues, fmtOut.value, fmtOut.value === 'ass' ? head : '') : '';
  dl.disabled = !n;
  undoBtn.disabled = !hist.length;
  for (const id of ['sfr', 'sca', 'scb']) $(id).max = Math.max(1, n);
}
const esc = (x) => String(x).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

/** đọc lại từ ô nguồn (mở file / dán / sửa tay) – xoá lịch sử hoàn tác */
function load(text, warnBad = false) {
  const p = SB.parse(text);
  cues = p.cues; head = p.assHead || ''; srcFmt = p.fmt; hist = []; bad = new Set();
  issuesEl.innerHTML = '';
  if (!text.trim()) { say(msg, ''); render(); return; }
  if (!cues.length) { say(msg, U.sbNone, true); render(); return; }
  if (warnBad) say(msg, U.sbBad, true); else say(msg, f(U.sbInfo, cues.length, FMT[srcFmt], enc));
  fmtOut.value = srcFmt;
  $('scb').value = cues.length;
  fillTime('sca', 'sta'); fillTime('scb', 'stb');
  render();
}

function apply(next, done = true) {
  if (!next) { say(msg, U.sbBadIn, true); return; }
  hist.push(cues);
  if (hist.length > 50) hist.shift();
  cues = next;
  bad = new Set();
  issuesEl.innerHTML = '';
  if (done) say(msg, f(U.sbDone, cues.length));
  render();
}

const cueIdx = (id) => { const v = Math.round(+$(id).value) - 1; return v >= 0 && v < cues.length ? v : -1; };
function fillTime(cueId, timeId) { const i = cueIdx(cueId); if (i >= 0) $(timeId).value = SB.srtTime(cues[i].start); }

$('sf').onchange = async (e) => {
  const file = e.target.files[0];
  if (!file) return;
  name = baseName(file.name);
  const d = SB.decodeBytes(new Uint8Array(await file.arrayBuffer()));
  enc = d.bom || (d.bad ? '?' : 'UTF-8');
  src.value = d.text;
  $('sn').textContent = `${file.name} · ${enc}`;
  load(d.text, d.bad);
  if (['srt', 'vtt', 'ass', 'ssa'].includes(extOf(file.name)) && !cues.length) say(msg, U.sbNone, true);
  e.target.value = '';
};
src.addEventListener('input', () => { clearTimeout(timer); timer = setTimeout(() => { enc = 'UTF-8'; load(src.value); }, 350); });

$('ssh').onclick = () => {
  const ms = Math.round(+$('sms').value || 0), from = cueIdx('sfr');
  if (!cues.length || from < 0) return say(msg, U.sbBadIn, true);
  apply(SB.shift(cues, ms, from));
};
$('ssy').onclick = () => {
  const i = cueIdx('sca'), j = cueIdx('scb');
  apply(i < 0 || j < 0 ? null : SB.twoPoint(cues, i, SB.parseClock($('sta').value), j, SB.parseClock($('stb').value)));
};
$('sca').onchange = () => fillTime('sca', 'sta');
$('scb').onchange = () => fillTime('scb', 'stb');
$('sfp').onclick = () => {
  const a = +$('sp1').value, b = +$('sp2').value;
  if (!cues.length || !a || !b) return;
  // 23.976 / 29.97 là 24000/1001, 30000/1001
  const exact = (x) => (x === 23.976 ? 24000 / 1001 : x === 29.97 ? 30000 / 1001 : x);
  apply(SB.changeFps(cues, exact(a), exact(b)));
};

function check() {
  const iss = SB.check(cues, opts());
  bad = new Set(iss.map((x) => x.i));
  if (!iss.length) { issuesEl.innerHTML = ''; say(msg, U.sbOkQc); render(); return; }
  say(msg, f(U.sbIssues, iss.length, bad.size), true);
  issuesEl.innerHTML = iss.map((x) => `<li data-i="${x.i}">#${x.n} – ${esc(f(U.sbQ[x.code] || x.code, typeof x.val === 'number' ? x.val.toLocaleString(document.documentElement.lang || 'vi') : x.val))}</li>`).join('');
  render();
}
$('sk').onclick = () => { if (cues.length) check(); };
$('sx').onclick = () => {
  if (!cues.length) return;
  const r = SB.autoFix(cues, opts());
  apply(r.cues, false);
  check();
  say(msg, f(U.sbFixed, r.changed) + (bad.size ? ' ' + f(U.sbIssues, issuesEl.children.length, bad.size) : ''), false);
};
undoBtn.onclick = () => { if (hist.length) { cues = hist.pop(); bad = new Set(); issuesEl.innerHTML = ''; render(); } };

// bấm câu trong danh sách / dòng lỗi: đặt làm "Từ câu số" và cuộn tới câu
const pick = (e) => {
  const li = e.target.closest('li[data-i]');
  if (!li) return;
  const i = +li.dataset.i;
  $('sfr').value = i + 1;
  const el = list.children[i];
  if (el) { el.scrollIntoView({ block: 'nearest' }); for (const x of list.querySelectorAll('.cur')) x.classList.remove('cur'); el.classList.add('cur'); }
};
list.addEventListener('click', pick);
issuesEl.addEventListener('click', pick);
fmtOut.onchange = render;
dl.onclick = () => {
  const ext = fmtOut.value, type = ext === 'vtt' ? 'text/vtt' : 'text/plain';
  download(new Blob([out.value], { type: type + ';charset=utf-8' }), `${name}.${ext}`);
};
// kéo thả file vào khung công cụ
const box = $('tool');
box.addEventListener('dragover', (e) => { e.preventDefault(); box.classList.add('drop'); });
box.addEventListener('dragleave', () => box.classList.remove('drop'));
box.addEventListener('drop', (e) => {
  e.preventDefault(); box.classList.remove('drop');
  const file = e.dataTransfer.files[0];
  if (file) { const dt = new DataTransfer(); dt.items.add(file); $('sf').files = dt.files; $('sf').dispatchEvent(new Event('change')); }
});
render();
