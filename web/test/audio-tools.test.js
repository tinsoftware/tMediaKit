// tMediaKit web – kiểm thử lõi Đổi tông (key-core.js) và Làm nhạc chuông iPhone (m4r-core.js).
// Muxer M4R thử bằng AAC thật do ffmpeg tạo (bỏ qua khi máy không có ffmpeg / ffprobe).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import * as K from '../public/js/key-core.js';
import * as M from '../public/js/m4r-core.js';
import worker from '../src/worker.js';
import { SITE } from '../src/page.js';

const SR = 44100;
const midiHz = (m) => 440 * Math.pow(2, (m - 69) / 12);

/** hợp âm có 4 họa âm, mỗi hợp âm dur giây */
function chords(list, dur = 1) {
  const per = Math.round(dur * SR), x = new Float32Array(per * list.length);
  list.forEach((ch, k) => {
    for (const m of ch) for (let h = 1; h <= 4; h++) {
      const fr = midiHz(m) * h, o = k * per;
      for (let i = 0; i < per; i++) x[o + i] += (0.15 / h) * Math.sin(2 * Math.PI * fr * i / SR) * Math.min(1, i / 400, (per - i) / 400);
    }
  });
  return x;
}

/** máy đếm nhịp: tiếng "tick" 1 kHz mỗi phách, phách đầu ô nhịp mạnh hơn */
function clicks(bpm, secs = 20) {
  const n = SR * secs, x = new Float32Array(n), per = 60 / bpm * SR;
  for (let b = 0; b * per < n - 2000; b++) {
    const s0 = Math.round(b * per);
    for (let i = 0; i < 1000; i++) x[s0 + i] += Math.sin(2 * Math.PI * 1000 * i / SR) * Math.exp(-i / 150) * (b % 4 ? 0.6 : 1);
  }
  return x;
}

/** tần số trội (FFT 64k, nội suy parabol) ở giữa tín hiệu */
function dominant(y, sr = SR) {
  const N = 65536, re = new Float64Array(N), im = new Float64Array(N), w = K.hann(N), o = Math.floor((y.length - N) / 2);
  for (let i = 0; i < N; i++) re[i] = y[o + i] * w[i];
  K.fft(re, im);
  let b = 1, m = 0;
  for (let i = 1; i < N / 2; i++) { const v = Math.hypot(re[i], im[i]); if (v > m) { m = v; b = i; } }
  const a = Math.hypot(re[b - 1], im[b - 1]), c = Math.hypot(re[b + 1], im[b + 1]);
  return (b + 0.5 * (a - c) / (a - 2 * m + c)) * sr / N;
}

test('dò tông: C trưởng (C–F–G–C, Am…) và La thứ (Am–Dm–E–Am)', () => {
  const C = K.detectKey(chords([[60, 64, 67], [65, 69, 72], [67, 71, 74], [60, 64, 67], [57, 60, 64], [65, 69, 72], [67, 71, 74], [60, 64, 67]]), SR);
  assert.equal(K.chordOf(C.tonic, C.minor), 'C');
  assert.ok(C.corr > 0.8, String(C.corr));
  const A = K.detectKey(chords([[57, 60, 64], [62, 65, 69], [64, 68, 71], [57, 60, 64], [53, 57, 60], [62, 65, 69], [64, 68, 71], [57, 60, 64]]), SR);
  assert.equal(K.chordOf(A.tonic, A.minor), 'Am');
  // gam Rê trưởng đi lên rồi xuống (nốt đơn)
  const D = [62, 64, 66, 67, 69, 71, 73, 74, 73, 71, 69, 67, 66, 64, 62, 69, 62];
  const Dk = K.detectKey(chords(D.map((m) => [m]), 0.5), SR);
  assert.equal(K.chordOf(Dk.tonic, Dk.minor), 'D');
  assert.equal(K.chordOf(K.transpose(9, -5), true), 'Em');
});

test('dò BPM: máy đếm nhịp 90 / 120 / 128 BPM (±1)', () => {
  for (const bpm of [90, 120, 128]) {
    const r = K.detectBpm(clicks(bpm), SR);
    assert.ok(r && Math.abs(r.bpm - bpm) <= 1, `${bpm} → ${r && r.bpm}`);
    assert.ok(r.conf > 0.5, `${bpm} conf ${r.conf}`);
  }
  assert.equal(K.detectBpm(new Float32Array(SR), SR), null);   // 1 giây lặng → không đoán
});

test('đổi tông: sin 440 Hz +3 nửa cung → 523,25 Hz ±1 %, thời lượng giữ ±1 %; tốc độ đổi mà giữ tông', () => {
  const n = SR * 5, s = new Float32Array(n);
  for (let i = 0; i < n; i++) s[i] = 0.5 * Math.sin(2 * Math.PI * 440 * i / SR);
  const y = K.shift(s, SR, 3, 1);
  assert.ok(Math.abs(y.length - n) <= n * 0.01, `len ${y.length}`);
  const f = dominant(y);
  assert.ok(Math.abs(f - 523.25) <= 5.23, `f ${f}`);
  // biên độ giữ gần như cũ (RMS sin 0,5 = 0,354)
  let e = 0;
  for (let i = SR; i < 2 * SR; i++) e += y[i] * y[i];
  assert.ok(Math.abs(Math.sqrt(e / SR) - 0.354) < 0.05, 'rms');
  for (const [st, tp] of [[-5, 1], [0, 0.8], [2, 1.2]]) {
    const z = K.shift(s, SR, st, tp), want = 440 * Math.pow(2, st / 12);
    assert.ok(Math.abs(z.length - n / tp) <= n * 0.01, `${st} ${tp} len`);
    assert.ok(Math.abs(dominant(z) - want) <= want * 0.01, `${st} ${tp} f`);
  }
});

const has = (cmd) => spawnSync(cmd, ['-version'], { stdio: 'ignore' }).status === 0;

test('M4R: khung AAC (ADTS do ffmpeg tạo) → MP4 – ffprobe đọc aac, đúng thời lượng, giải mã không lỗi', { skip: !(has('ffmpeg') && has('ffprobe')) && 'không có ffmpeg' }, () => {
  const dir = mkdtempSync(join(tmpdir(), 'tmk-m4r-'));
  try {
    for (const [sr, ch, secs] of [[44100, 2, 12], [48000, 1, 30]]) {
      const aac = join(dir, `in${sr}.aac`), out = join(dir, `out${sr}.m4r`);
      const g = spawnSync('ffmpeg', ['-v', 'error', '-y', '-f', 'lavfi', '-i', `sine=frequency=440:duration=${secs}`, '-ac', String(ch), '-ar', String(sr), '-c:a', 'aac', '-b:a', '160k', '-f', 'adts', aac]);
      assert.equal(g.status, 0, String(g.stderr));
      const a = M.parseAdts(new Uint8Array(readFileSync(aac)));
      assert.equal(a.sampleRate, sr);
      assert.equal(a.channels, ch);
      assert.deepEqual(M.ascInfo(a.asc), { objectType: 2, sampleRate: sr, channels: ch });
      const file = M.muxM4a(a);
      assert.equal(new TextDecoder().decode(file.subarray(4, 12)), 'ftypM4A ');
      writeFileSync(out, file);
      const p = spawnSync('ffprobe', ['-v', 'error', '-show_entries', 'stream=codec_name,profile,sample_rate,channels,duration', '-of', 'json', out], { encoding: 'utf8' });
      assert.equal(p.status, 0, p.stderr);
      const st = JSON.parse(p.stdout).streams[0];
      assert.equal(st.codec_name, 'aac');
      assert.equal(st.profile, 'LC');
      assert.equal(+st.sample_rate, sr);
      assert.equal(st.channels, ch);
      assert.ok(Math.abs(+st.duration - secs) < 0.1, `duration ${st.duration}`);
      assert.ok(Math.abs(+st.duration - a.frames.length * 1024 / sr) < 1e-5, 'stts');
      const d = spawnSync('ffmpeg', ['-v', 'error', '-i', out, '-f', 'null', '-'], { encoding: 'utf8' });
      assert.equal(d.status, 0);
      assert.equal(d.stderr.trim(), '', d.stderr);
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('M4R: AudioSpecificConfig, gợi ý đoạn sôi động nhất', () => {
  assert.deepEqual([...M.ascFrom(2, 44100, 2)], [0x12, 0x10]);
  assert.deepEqual([...M.ascFrom(2, 48000, 1)], [0x11, 0x88]);
  assert.throws(() => M.ascFrom(2, 44000, 2));
  assert.throws(() => M.muxM4a({ frames: [], asc: M.ascFrom(2, 44100, 2) }));
  // 60 s: lặng nhỏ, 25–45 s to → gợi ý bắt đầu khoảng 25 s cho đoạn 20 s
  const sr = 8000, x = new Float32Array(sr * 60);
  for (let i = 0; i < x.length; i++) x[i] = (i >= 25 * sr && i < 45 * sr ? 0.8 : 0.05) * Math.sin(i / 3);
  assert.ok(Math.abs(M.loudestWindow(x, sr, 20) - 25) <= 0.5);
  assert.equal(M.loudestWindow(x, sr, 90), 0);
});

test('trang Đổi tông / Nhạc chuông iPhone: khung công cụ, llms.txt', async () => {
  const get = (p) => worker.fetch(new Request(SITE + p), {});
  const k = await (await get('/doi-tone-bai-hat')).text();
  for (const id of ['tkf', 'tks', 'tkt', 'tkp', 'tkd', 'tkk', 'tkx', 'tkb']) assert.ok(k.includes(`id="${id}"`), id);
  assert.ok(k.includes('"keyNotes":"Đô|Đô thăng'));
  const r = await (await get('/en/iphone-ringtone-maker')).text();
  for (const id of ['rf', 'rw', 'ra', 'rb', 'rmax', 'rd', 'rdw', 'rno']) assert.ok(r.includes(`id="${id}"`), id);
  assert.ok(r.includes('<script type="module" src="/js/ring.js">'));
  const ll = await (await get('/llms.txt')).text();
  assert.ok(ll.includes(`(${SITE}/en/change-song-key)`) && ll.includes(`(${SITE}/tao-nhac-chuong-iphone)`));
});
