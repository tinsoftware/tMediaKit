// tMediaKit web – kiểm thử lõi Đo âm lượng LUFS (lufs-core.js, so với ffmpeg ebur128) và Chỉnh phụ đề (sub-core.js).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import * as LU from '../public/js/lufs-core.js';
import * as SB from '../public/js/sub-core.js';
import { SIGNALS, wavF32, parseEbur128 } from './lufs-signals.js';

const FIX = JSON.parse(readFileSync(new URL('./lufs-fixture.json', import.meta.url), 'utf8'));
const near = (a, b, tol, what) => assert.ok(Math.abs(a - b) <= tol, `${what}: ${a} so với ${b} (±${tol})`);

test('LUFS: hệ số lọc K ở 48 kHz đúng bảng BS.1770-4', () => {
  const c = LU.kCoeffs(48000);
  near(c.b1[0], 1.53512485958697, 1e-9, 'b0'); near(c.b1[1], -2.69169618940638, 1e-9, 'b1'); near(c.b1[2], 1.19839281085285, 1e-9, 'b2');
  near(c.a1[1], -1.69065929318241, 1e-9, 'a1'); near(c.a1[2], 0.73248077421585, 1e-9, 'a2');
  near(c.a2[1], -1.99004745483398, 1e-9, 'RLB a1'); near(c.a2[2], 0.99007225036621, 1e-9, 'RLB a2');
  assert.deepEqual(LU.channelWeights(6), [1, 1, 1, 0, 1.41, 1.41]);
});

test('LUFS: Integrated ±0,2 LU, LRA ±1 LU, True Peak ±0,3 dB so với ffmpeg ebur128 (giá trị lưu sẵn)', () => {
  for (const [k, fn] of Object.entries(SIGNALS)) {
    const s = fn(), r = LU.analyze(s.ch, s.fs), f = FIX[k];
    near(r.integrated, f.I, 0.2, `${k} I`);
    near(r.lra, f.LRA, 1, `${k} LRA`);
    near(r.truePeak, f.TP, 0.3, `${k} TP`);
    if (f.SP != null) near(r.samplePeak, f.SP, 0.05, `${k} SP`);
    assert.ok(r.momentaryMax >= r.shortTermMax - 0.01 && r.truePeak >= r.samplePeak - 1e-9, k);
  }
  // sin 1 kHz −20 dBFS hai kênh = −20 LUFS (định nghĩa của BS.1770)
  const s = SIGNALS.sine1k(), r = LU.analyze(s.ch, s.fs);
  near(r.integrated, -20, 0.05, 'sin 1 kHz');
  near(r.shortTerm[0], -20, 0.05, 'short-term');
  // ngắn hơn 400 ms → không đo được
  assert.equal(LU.analyze([new Float32Array(4800)], 48000).integrated, -Infinity);
  // độ lợi tới đích
  const g = LU.gainTo({ integrated: -20, truePeak: -3 }, -14, -1);
  assert.deepEqual(g, { gain: 6, after: 3, clip: true });
});

test('LUFS: đo lại trực tiếp bằng ffmpeg (bỏ qua nếu máy không có ffmpeg)', (t) => {
  if (spawnSync('ffmpeg', ['-version']).status !== 0) return t.skip('không có ffmpeg');
  const dir = mkdtempSync(join(tmpdir(), 'tmk-lufs-'));
  try {
    for (const [k, fn] of Object.entries(SIGNALS)) {
      const s = fn(), p = join(dir, k + '.wav');
      writeFileSync(p, wavF32(s));
      const ff = parseEbur128(spawnSync('ffmpeg', ['-hide_banner', '-nostats', '-i', p, '-af', 'ebur128=peak=true:framelog=quiet', '-f', 'null', '-'], { encoding: 'utf8' }).stderr || '');
      const r = LU.analyze(s.ch, s.fs);
      near(r.integrated, ff.I, 0.2, `${k} I (ffmpeg)`);
      near(r.lra, ff.LRA, 1, `${k} LRA (ffmpeg)`);
      if (k !== 'interSample') near(r.truePeak, ff.TP, 0.3, `${k} TP (ffmpeg)`);
    }
  } finally { rmSync(dir, { recursive: true, force: true }); }
});

const SRT = '\uFEFF1\r\n00:00:01,000 --> 00:00:03,500\r\nXin chào <i>các bạn</i>\r\n\r\n2\r\n00:00:04,000 --> 00:00:06,000\r\nDòng một\r\nDòng hai & ba\r\n\r\n';

test('phụ đề: đọc / ghi SRT, VTT, ASS giữ nguyên thời gian và chữ', () => {
  const p = SB.parse(SRT);
  assert.equal(p.fmt, 'srt');
  assert.equal(p.cues.length, 2);
  assert.deepEqual([p.cues[0].start, p.cues[0].end, p.cues[1].text], [1000, 3500, 'Dòng một\nDòng hai & ba']);
  // SRT → SRT y nguyên (bỏ BOM, CRLF)
  assert.equal(SB.toSrt(p.cues), SRT.replace('\uFEFF', '').replace(/\r\n/g, '\n').replace(/\n\n$/, '\n'));
  // → VTT → đọc lại
  const vtt = SB.toVtt(p.cues);
  assert.ok(vtt.startsWith('WEBVTT\n\n00:00:01.000 --> 00:00:03.500\nXin chào <i>các bạn</i>\n'));
  assert.ok(vtt.includes('Dòng hai &amp; ba'));
  const v = SB.parse(vtt);
  assert.equal(v.fmt, 'vtt');
  assert.deepEqual(v.cues.map((c) => [c.start, c.end, c.text]), p.cues.map((c) => [c.start, c.end, c.text]));
  // → ASS → đọc lại: <i> ↔ {\i1}, xuống dòng ↔ \N
  const ass = SB.toAss(p.cues);
  assert.ok(ass.includes('Dialogue: 0,0:00:01.00,0:00:03.50,Default,,0,0,0,,Xin chào {\\i1}các bạn{\\i0}'));
  assert.ok(ass.includes('Dòng một\\NDòng hai & ba'));
  const a = SB.parse(ass);
  assert.equal(a.fmt, 'ass');
  assert.equal(SB.toSrt(a.cues), SB.toSrt(p.cues));
  // ASS gốc: giữ phần đầu (kiểu chữ), kiểu, khối điều khiển khác; sang SRT bỏ khối lạ, giữ {\an8}
  const src = '[Script Info]\nTitle: x\n\n[V4+ Styles]\nFormat: Name, Fontname\nStyle: Top,Arial\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\nDialogue: 1,0:00:02.50,0:00:04.00,Top,Ann,0,0,0,,{\\an8\\fs40}Hello, world\\N{\\b1}bold{\\b0}\nComment: 0,0:00:05.00,0:00:06.00,Top,,0,0,0,,note\n';
  const q = SB.parse(src);
  assert.equal(q.cues.length, 1);
  assert.equal(q.cues[0].text, '{\\an8\\fs40}Hello, world\n{\\b1}bold{\\b0}');
  assert.ok(q.assHead.includes('Style: Top,Arial'));
  const back = SB.toAss(q.cues, q.assHead);
  assert.ok(back.includes('Dialogue: 1,0:00:02.50,0:00:04.00,Top,Ann,0,0,0,,{\\an8\\fs40}Hello, world\\N{\\b1}bold{\\b0}'));
  assert.ok(back.startsWith('[Script Info]\nTitle: x'));
  assert.equal(SB.toSrt(q.cues), '1\n00:00:02,500 --> 00:00:04,000\n{\\an8}Hello, world\n<b>bold</b>\n');
  assert.ok(SB.toVtt(q.cues).includes('\nHello, world\n<b>bold</b>\n'));
  // VTT: id, cài đặt câu, NOTE / STYLE bỏ qua, giờ mm:ss.ttt
  const w = SB.parse('WEBVTT - x\n\nNOTE hi\n\nSTYLE\n::cue{}\n\nintro\n00:05.000 --> 00:07.250 line:0 align:start\n&lt;3 <v Bob>hey</v>\n');
  assert.deepEqual(w.cues.map((c) => [c.id, c.start, c.end, c.settings, c.text]), [['intro', 5000, 7250, 'line:0 align:start', '<3 <v Bob>hey</v>']]);
  assert.equal(SB.toSrt(w.cues), '1\n00:00:05,000 --> 00:00:07,250\n<3 hey\n');
  assert.ok(SB.toVtt(w.cues).includes('intro\n00:00:05.000 --> 00:00:07.250 line:0 align:start\n&lt;3 <v Bob>hey</v>'));
  // BOM / UTF-16 / không phải UTF-8
  assert.deepEqual(SB.decodeBytes(new Uint8Array([0xef, 0xbb, 0xbf, 0x41])), { text: 'A', bom: 'UTF-8 BOM', bad: false });
  assert.equal(SB.decodeBytes(new Uint8Array([0xff, 0xfe, 0x41, 0])).text, 'A');
  assert.equal(SB.decodeBytes(new Uint8Array([0x41, 0xe0, 0x41])).bad, true);
});

test('phụ đề: dời giờ, đồng bộ 2 điểm, đổi fps', () => {
  const { cues } = SB.parse(SRT);
  assert.deepEqual(SB.shift(cues, 1500).map((c) => [c.start, c.end]), [[2500, 5000], [5500, 7500]]);
  assert.deepEqual(SB.shift(cues, -2000, 1).map((c) => [c.start, c.end]), [[1000, 3500], [2000, 4000]]);
  assert.deepEqual(SB.shift(cues, -5000).map((c) => c.start), [0, 0]);
  assert.equal(cues[0].start, 1000, 'không sửa mảng gốc');
  const s = SB.twoPoint(cues, 0, 2000, 1, 8000);   // 1 s → 2 s, 4 s → 8 s: k = 2, d = 0
  assert.deepEqual(s.map((c) => [c.start, c.end]), [[2000, 7000], [8000, 12000]]);
  assert.equal(SB.twoPoint(cues, 0, 1000, 0, 2000), null);
  const f = SB.changeFps([{ start: 25000, end: 50000, text: 'x' }], 25, 24000 / 1001);
  assert.deepEqual([f[0].start, f[0].end], [26068, 52135]);
  assert.equal(SB.parseClock('1:02:03,5'), 3723500);
  assert.equal(SB.parseClock('02:03.250'), 123250);
  assert.equal(SB.parseClock('75.2'), 75200);
  assert.equal(SB.parseClock('abc'), -1);
});

test('phụ đề: kiểm tra chất lượng và tự sửa', () => {
  const cues = [
    { start: 0, end: 500, text: 'Ngắn' },                                                     // quá ngắn
    { start: 1000, end: 2000, text: 'Câu này nói rất nhanh trong đúng một giây thôi' },        // CPS > 20
    { start: 1900, end: 4000, text: 'Chồng lấn' },                                            // chồng câu trước
    { start: 4020, end: 6000, text: 'Sát quá' },                                              // khoảng nghỉ 20 ms < 2 khung
    { start: 7000, end: 16000, text: 'Dài quá lâu' },                                         // > 7 s
    { start: 17000, end: 20000, text: 'Một dòng rất dài vượt quá bốn mươi hai ký tự cho phép trên màn hình' },
    { start: 21000, end: 24000, text: 'a\nb\nc' },
    { start: 25000, end: 26000, text: 'Trùng' }, { start: 25500, end: 27000, text: 'Trùng' },
  ];
  const codes = SB.check(cues).map((x) => `${x.n}:${x.code}`);
  for (const c of ['1:short', '2:cps', '2:overlap', '3:gap', '5:long', '6:len', '7:lines', '8:overlap']) assert.ok(codes.includes(c), c + ' ' + codes);
  assert.ok(!codes.includes('4:short'));
  assert.ok(SB.check(cues, { maxCps: 17 }).length >= SB.check(cues).length);
  const { cues: F, changed } = SB.autoFix(cues);
  assert.ok(changed >= 5);
  assert.equal(F.length, 8, 'gộp 2 câu Trùng');
  const left = SB.check(F).map((x) => x.code);
  for (const c of ['overlap', 'gap', 'len', 'lines']) assert.ok(!left.includes(c), c + ' ' + left);
  assert.equal(F[0].end, 833, 'kéo dài câu quá ngắn');
  assert.equal(F[1].end, 1900 - 80, 'cắt chồng lấn, chừa 2 khung');
  assert.ok(F[5].text.split('\n').every((l) => l.length <= 42) && F[5].text.split('\n').length === 2);
  assert.equal(F[6].text, 'a b c');
  assert.equal(SB.rewrap('xin chào các bạn', 10), 'xin chào\ncác bạn');
  assert.equal(SB.rewrap('<font color="red">một hai</font> ba bốn', 9), '<font color="red">một hai</font>\nba bốn');
});

test('trang Đo LUFS / Chỉnh phụ đề: trả lời nhanh, mục nội dung, chữ giao diện đủ hai ngôn ngữ', async () => {
  const { default: worker } = await import('../src/worker.js');
  const { UI, TOOLS } = await import('../src/page.js');
  const keys = (o) => Object.keys(o).filter((k) => /^(lu|sb)/.test(k)).sort();
  assert.deepEqual(keys(UI.vi), keys(UI.en));
  assert.deepEqual(Object.keys(UI.vi.sbQ).sort(), Object.keys(UI.en.sbQ).sort());
  for (const [vi, en, js, ids] of [['/do-am-luong-lufs', '/en/lufs-meter', 'lufs', ['lf', 'lp', 'lm', 'ls', 'lw', 'lt', 'lc']],
    ['/chinh-phu-de-srt', '/en/subtitle-shift-converter', 'sub', ['sf', 'si', 'sl', 'sm', 'sms', 'sfr', 'ssh', 'sca', 'sta', 'scb', 'stb', 'ssy', 'sp1', 'sp2', 'sfp', 'sq', 'sk', 'sx', 'su', 'sis', 'so', 'sd', 'sr']]]) {
    const t = TOOLS.find((x) => x.js === js);
    for (const [path, L] of [[vi, 'vi'], [en, 'en']]) {
      const r = await worker.fetch(new Request('https://tmediakit.tinsoftware.net' + path), {});
      assert.equal(r.status, 200, path);
      const h = await r.text();
      assert.ok(h.includes('<p class="answer">') && (h.match(/class="box tsec"/g) || []).length === t[L].s.length, path);
      assert.ok(h.includes('<div class="tbl"><table>'), path);
      for (const id of ids) assert.ok(h.includes(`id="${id}"`), `${path} #${id}`);
      const n = t[L].answer.split(/\s+/).length;
      assert.ok(n >= 25 && n <= 70, `${path} answer ${n}`);
    }
  }
  const llms = await (await worker.fetch(new Request('https://tmediakit.tinsoftware.net/llms.txt'), {})).text();
  assert.ok(llms.includes('/en/lufs-meter)') && llms.includes('/chinh-phu-de-srt)'));
});

test('LUFS: đọc tần số lấy mẫu gốc từ phần đầu file', () => {
  const s = SIGNALS.pinkSteps();
  assert.equal(LU.sniffRate(wavF32({ fs: s.fs, ch: [s.ch[0].subarray(0, 100)] })), 44100);
  const b = (...x) => Uint8Array.from(x.flatMap((v) => (typeof v === 'string' ? [...v].map((c) => c.charCodeAt(0)) : v)));
  // FLAC STREAMINFO 48 kHz: 'fLaC' + khối (4) + min/max block (4) + min/max frame (6) → byte 18..20 = 0x0BB80 << 4
  assert.equal(LU.sniffRate(b('fLaC', [0, 0, 0, 34], [16, 0, 16, 0], [0, 0, 0, 0, 0, 0], [0x0b, 0xb8, 0x00, 0, 0])), 48000);
  // MP3 MPEG-1 Layer III 44,1 kHz sau thẻ ID3 rỗng; MPEG-2 24 kHz
  assert.equal(LU.sniffRate(b('ID3', [3, 0, 0, 0, 0, 0, 0], [0xff, 0xfb, 0x90, 0x64, 0, 0])), 44100);
  assert.equal(LU.sniffRate(b([0xff, 0xf3, 0x94, 0x64, 0, 0])), 24000);
  // ADTS AAC 48 kHz (chỉ số 3)
  assert.equal(LU.sniffRate(b([0xff, 0xf1, 0x4c, 0x80, 0, 0])), 48000);
  // M4A: mp4a, tần số 16.16 ở byte 28
  const mp4 = new Uint8Array(80); mp4.set(b('....ftypM4A '), 0); mp4.set(b('mp4a'), 40); mp4[68] = 0xac; mp4[69] = 0x44;
  assert.equal(LU.sniffRate(mp4), 44100);
  assert.equal(LU.sniffRate(b('OggS', new Array(24).fill(0), 'OpusHead', [1, 2, 0, 0, 0, 0, 0, 0, 0, 0])), 48000);
  assert.equal(LU.sniffRate(b('hello world')), 0);
});
