// tMediaKit web – kiểm thử: node --test test/*.test.js (không cần mạng: basic.js tắt khi không có env.ASSETS)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/worker.js';
import { SLUGS, SITE } from '../src/page.js';
import * as K from '../public/js/kar-core.js';

const get = (path) => worker.fetch(new Request('https://tmediakit.tinsoftware.net' + path), {});

test('trang chủ vi / en: canonical, hreflang, liên kết mọi công cụ, nút tải bản máy tính', async () => {
  for (const [path, lang] of [['/', 'vi'], ['/en', 'en']]) {
    const r = await get(path);
    assert.equal(r.status, 200);
    const h = await r.text();
    assert.match(h, new RegExp(`<html lang="${lang}">`));
    assert.ok(h.includes(`<link rel="canonical" href="${SITE}${path === '/' ? '/' : path}">`));
    assert.ok(h.includes('hreflang="en"') && h.includes('hreflang="x-default"'));
    for (const s of SLUGS) assert.ok(h.includes(`href="${lang === 'en' ? '/en' : ''}/${s}"`), s);
    assert.ok(h.includes('tMediaKit-releases/releases/latest'));
    assert.ok(h.includes('"@type":"FAQPage"'));
    assert.ok(r.headers.get('content-security-policy').includes("default-src 'self'"));
  }
});

test('trang công cụ: tiêu đề riêng, HowTo, nạp đúng file JS, chữ giao diện', async () => {
  const js = { 'lam-karaoke': 'kar', 'lrc-sang-ass': 'conv', 'cat-nhac': 'cut', 'doi-dinh-dang-anh': 'img' };
  for (const s of SLUGS) {
    for (const pre of ['', '/en']) {
      const r = await get(`${pre}/${s}`);
      assert.equal(r.status, 200, s);
      const h = await r.text();
      assert.ok(h.includes(`<script type="module" src="/js/${js[s]}.js">`), s);
      assert.ok(h.includes('id="tmk-ui"'), s);
      assert.ok(h.includes('"@type":"HowTo"'), s);
      assert.ok(h.includes(`<link rel="canonical" href="${SITE}${pre}/${s}">`), s);
    }
  }
  const vi = await (await get('/lam-karaoke')).text();
  assert.match(vi, /<title>Làm karaoke online/);
  const en = await (await get('/en/lam-karaoke')).text();
  assert.match(en, /<title>Online karaoke maker/);
});

test('sitemap, robots, chính sách, đường dẫn lạ', async () => {
  const sm = await (await get('/sitemap.xml')).text();
  assert.equal((sm.match(/<url>/g) || []).length, (SLUGS.length + 1) * 2);
  assert.match(await (await get('/robots.txt')).text(), /Sitemap: https:\/\/tmediakit\.tinsoftware\.net\/sitemap\.xml/);
  const pv = await get('/privacy');
  assert.equal(pv.status, 302);
  assert.equal(pv.headers.get('location'), 'https://tinsoftware.net/app/tmediakit/privacy');
  assert.equal((await get('/khong-co')).status, 404);
  assert.equal((await get('/en/khong-co')).status, 301);
  const st = await (await get('/api/v1/status')).json();
  assert.equal(st.ok, true);
});

test('lõi karaoke JS cho kết quả giống tMediaKit-cli --kar-convert', () => {
  const lrc = '[ti:Thử]\n[00:05.00]<00:05.00>Một <00:05.60>con <00:06.10>vịt <00:06.80>xòe\n[00:08.00]Hai cái cánh\n';
  const L = K.load(lrc, 'lrc');
  K.fillTimes(L, 0);
  const ass = K.saveAss(L);
  assert.ok(ass.includes('Dialogue: 0,0:00:02.00,0:00:08.30,KaraTop,,0,0,0,,{\\k300}{\\kf60}Một {\\kf50}con {\\kf70}vịt {\\kf110}xòe'));
  assert.ok(ass.includes('Hai'));
  const L2 = K.load(ass, 'ass');
  K.fillTimes(L2, 0);
  const back = K.saveLrc(L2);
  assert.ok(back.includes('[00:05.00]<00:05.00>Một <00:05.60>con <00:06.10>vịt <00:06.80>xòe'));
  // SRT + lời thường
  const S = K.load('1\n00:00:01,000 --> 00:00:03,000\nXin chào\n', 'srt');
  assert.equal(K.lineStart(S[0]), 1);
  assert.equal(K.fromText('a b\n\nc').length, 2);
});
