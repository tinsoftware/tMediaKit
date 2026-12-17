// tMediaKit web – Làm karaoke: nhạc + lời → canh bằng phím Space theo từng câu (audio.currentTime – chính xác theo nhạc) →
// xem trước chữ đổi màu → tải ASS (karaoke 2 dòng, \kf từng chữ – giống tKar bản máy tính) hoặc LRC nâng cao.
import { U, $, f, say, download, baseName, extOf, tstr } from './ui.js';
import * as K from './kar-core.js';

const au = $('au'), kt = $('kt'), li = $('kli'), msg = $('km'), btn = $('ks'), v1 = $('kv1'), v2 = $('kv2');
const LATENCY = 0.12;   // bù phản xạ khi gõ phím
let L = [], synced = '', song = 'karaoke', tapping = false, idx = 0, sel = -1;

/** ô lời đổi → dựng lại dòng; dòng giữ nguyên số chữ thì giữ thời gian */
function sync() {
  if (kt.value === synced) return;
  const nl = K.fromText(kt.value);
  nl.forEach((ln, i) => { if (L[i] && L[i].length === ln.length) ln.forEach((w, j) => { w.t0 = L[i][j].t0; w.t1 = L[i][j].t1; }); });
  L = nl;
  synced = kt.value;
}

function list() {
  sync();
  li.innerHTML = '';
  L.forEach((ln, i) => {
    const el = document.createElement('li');
    const t = document.createElement('span');
    t.className = 't';
    t.textContent = K.lineStart(ln) >= 0 ? tstr(K.lineStart(ln)) : '–';
    el.append(t, ln.map((w) => w.text).join(' '));
    if (i === sel) el.className = 'cur';
    el.onclick = () => { sel = i; list(); if (au.src && K.lineStart(ln) >= 0) { au.currentTime = Math.max(0, K.lineStart(ln) - 0.5); au.play(); } };
    li.appendChild(el);
  });
  say(msg, L.length ? f(U.synced, K.timedCount(L), L.length) : '');
}

/** xem trước: 2 dòng xen kẽ như video, chữ đã hát tô màu */
function paint() {
  const t = au.currentTime;
  let cur = -1;
  for (let i = 0; i < L.length; i++) if (K.lineStart(L[i]) >= 0 && K.lineStart(L[i]) <= t + 0.5) cur = i;
  const show = (el, i) => {
    el.innerHTML = '';
    if (i < 0 || i >= L.length) { el.innerHTML = '&nbsp;'; return; }
    L[i].forEach((w, j) => {
      const s = document.createElement('span');
      if (w.t0 >= 0 && t >= w.t1) s.className = 's';
      else if (w.t0 >= 0 && t > w.t0) s.style.background = `linear-gradient(90deg,#FDE047 ${((t - w.t0) / (w.t1 - w.t0)) * 100}%,#fff 0)`, s.style.webkitBackgroundClip = 'text', s.style.color = 'transparent';
      s.textContent = w.text + (j < L[i].length - 1 ? ' ' : '');
      el.appendChild(s);
    });
  };
  const top = cur < 0 ? 0 : cur % 2 === 0 ? cur : cur + 1, bot = cur < 0 ? 1 : cur % 2 === 1 ? cur : cur + 1;
  show(v1, top);
  show(v2, bot);
  if (!au.paused) requestAnimationFrame(paint);
}

function startTap() {
  sync();
  if (!au.src) return say(msg, U.needMusic, true);
  if (!L.length) return say(msg, U.needLyrics, true);
  idx = sel >= 0 ? sel : 0;
  const prev = idx > 0 ? K.lineStart(L[idx - 1]) : -1;
  au.currentTime = prev >= 0 ? prev : 0;
  au.play();
  tapping = true;
  btn.lastChild.textContent = U.stop;
  btn.focus();
  say(msg, f(U.tapping, idx + 1, L.length));
}

function stopTap() {
  tapping = false;
  btn.lastChild.textContent = U.start;
  au.pause();
  K.fillTimes(L, au.duration || 0);
  list();
}

function tap() {
  if (idx >= L.length) return stopTap();
  const ln = L[idx];
  ln.forEach((w) => { w.t0 = -1; w.t1 = -1; });
  ln[0].t0 = Math.max(0, au.currentTime - LATENCY);
  idx++;
  sel = idx < L.length ? idx : -1;
  // câu trước chưa có mốc kết thúc → điền ngay để xem trước đúng
  K.fillTimes(L, au.duration || 0);
  list();
  if (idx >= L.length) return stopTap();
  say(msg, f(U.tapping, idx + 1, L.length));
}

btn.onclick = () => (tapping ? stopTap() : startTap());
document.addEventListener('keydown', (e) => {
  if (!tapping) return;
  if (e.code === 'Space') { e.preventDefault(); tap(); }
  else if (e.key === 'Escape') { e.preventDefault(); stopTap(); }
});
au.addEventListener('play', () => requestAnimationFrame(paint));
au.addEventListener('seeked', paint);
au.addEventListener('ended', () => { if (tapping) stopTap(); });
kt.addEventListener('input', () => { if (!tapping) list(); });

$('ka').onchange = (e) => {
  const file = e.target.files[0];
  if (!file) return;
  au.src = URL.createObjectURL(file);
  song = baseName(file.name);
  if (!$('kti').value) $('kti').value = song;
};
$('kl').onchange = async (e) => {
  const file = e.target.files[0];
  if (!file) return;
  L = K.load(await file.text(), extOf(file.name));
  K.fillTimes(L, au.duration || 0);
  kt.value = K.toText(L).trimEnd();
  synced = kt.value;
  list();
  paint();
};
const nudge = (d) => { sync(); K.shift(L, d); list(); paint(); };
$('kmn').onclick = () => nudge(-0.1);
$('kpl').onclick = () => nudge(0.1);

function ready() {
  sync();
  K.fillTimes(L, au.duration || 0);
  if (!K.timedCount(L)) { say(msg, U.noTime, true); return false; }
  return true;
}
$('kxa').onclick = () => {
  if (!ready()) return;
  const st = { ...K.defaultStyle(), title: $('kti').value.trim(), artist: $('kar').value.trim() };
  download(new Blob([K.saveAss(L, st)], { type: 'text/plain;charset=utf-8' }), song + '.ass');
};
$('kxl').onclick = () => {
  if (!ready()) return;
  download(new Blob([K.saveLrc(L)], { type: 'text/plain;charset=utf-8' }), song + '.lrc');
};
list();
