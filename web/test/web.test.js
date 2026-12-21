// tMediaKit web – kiểm thử: node --test test/*.test.js (không cần mạng: basic.js tắt khi không có env.ASSETS)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/worker.js';
import { SLUGS, SITE } from '../src/page.js';
import { ARTICLES, TOPICS, artPath, topicPath, articleById } from '../src/articles.js';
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
  assert.equal((sm.match(/<url>/g) || []).length, (SLUGS.length + 1 + 1 + TOPICS.length + ARTICLES.length) * 2);
  assert.ok(sm.includes(`${SITE}/blog/cat/`) && sm.includes(`${SITE}/en/blog/cat/`));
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

test('blog: dữ liệu bài viết đủ trường, slug không trùng, rel đúng, độ dài title / desc', () => {
  const seen = new Set();
  for (const a of ARTICLES) {
    assert.ok(a.id && a.topic && a.icon && Array.isArray(a.rel), a.id);
    assert.ok(TOPICS.some((t) => t.id === a.topic), a.id);
    assert.ok(a.tool === '' || SLUGS.includes(a.tool), a.id);
    for (const r of a.rel) assert.ok(articleById(r) && r !== a.id, `${a.id} → ${r}`);
    for (const L of ['vi', 'en']) {
      const c = a[L];
      for (const k of ['slug', 'name', 'title', 'desc', 'lead', 'cta']) assert.ok(c[k], `${a.id} ${L} ${k}`);
      assert.ok(c.s.length >= 2 && c.faq.length >= 2, `${a.id} ${L}`);
      assert.ok(c.title.length <= 70, `${a.id} ${L} title ${c.title.length}`);
      assert.ok(c.desc.length <= 165, `${a.id} ${L} desc ${c.desc.length}`);
      assert.match(c.slug, /^[a-z0-9]+(-[a-z0-9]+)*$/);
      assert.ok(!['chuyen-muc', 'category'].includes(c.slug));
      const key = L + ':' + c.slug;
      assert.ok(!seen.has(key), key);
      seen.add(key);
    }
  }
});

test('blog: trang Blog, chuyên mục, bài viết (vi / en) – canonical, hreflang, JSON-LD, liên kết', async () => {
  for (const L of ['vi', 'en']) {
    const hub = await get(artPath(L));
    assert.equal(hub.status, 200);
    const h = await hub.text();
    assert.ok(h.includes(`<link rel="canonical" href="${SITE}${artPath(L)}">`));
    assert.ok(h.includes('"CollectionPage"'));
    for (const a of ARTICLES) assert.ok(h.includes(`href="${artPath(L, a)}"`), a.id);
    for (const tp of TOPICS) {
      const r = await get(topicPath(L, tp));
      assert.equal(r.status, 200, tp.id);
      assert.ok((await r.text()).includes(`<link rel="canonical" href="${SITE}${topicPath(L, tp)}">`));
    }
    for (const a of ARTICLES) {
      const r = await get(artPath(L, a));
      assert.equal(r.status, 200, a.id);
      const x = await r.text();
      assert.match(x, new RegExp(`<html lang="${L}">`));
      assert.ok(x.includes(`<link rel="canonical" href="${SITE}${artPath(L, a)}">`), a.id);
      assert.ok(x.includes(`hreflang="${L === 'vi' ? 'en' : 'vi'}" href="${SITE}${artPath(L === 'vi' ? 'en' : 'vi', a)}"`), a.id);
      assert.ok(x.includes('"TechArticle"') && x.includes('"FAQPage"') && x.includes('"BreadcrumbList"'), a.id);
      if (a.tool) assert.ok(x.includes(`href="${L === 'en' ? '/en' : ''}/${a.tool}"`), a.id);
    }
  }
  // TS-SKILL mục 5: /cat/; đường dẫn cũ + slug ngôn ngữ kia → 301 về đúng trang; không có → 404
  const O = SITE, a = ARTICLES[0], tp = TOPICS[1];
  const loc = async (u) => { const r = await get(u); assert.equal(r.status, 301, u); return r.headers.get('location'); };
  assert.equal(topicPath('vi', tp), '/blog/cat/' + tp.slug.vi);
  assert.equal(topicPath('en', tp), '/en/blog/cat/' + tp.slug.en);
  assert.equal(await loc('/blog/chuyen-muc/' + tp.slug.vi), O + topicPath('vi', tp));
  assert.equal(await loc('/en/blog/category/' + tp.slug.en), O + topicPath('en', tp));
  assert.equal(await loc('/blog/cat/' + tp.slug.en), O + topicPath('vi', tp));
  assert.equal(await loc('/en/blog/cat/' + tp.slug.vi), O + topicPath('en', tp));
  assert.equal(await loc('/blog/' + a.en.slug), O + artPath('vi', a));
  assert.equal(await loc('/en/blog/' + a.vi.slug), O + artPath('en', a));
  assert.equal(await loc('/blog/cat'), O + '/blog');
  assert.equal((await get('/blog/cat/khong-co')).status, 404);
  assert.equal((await get('/blog/khong-co-bai-nay')).status, 404);
  assert.equal((await get('/en/blog/nope')).status, 404);
  assert.equal((await get('/blog/chuyen-muc/khong-co')).status, 404);
  // trang chủ và trang công cụ dẫn sang bài viết
  const home = await (await get('/')).text();
  assert.ok(home.includes('href="/blog"'));
  for (const a2 of ARTICLES) assert.ok(home.includes(`href="${artPath('vi', a2)}"`), 'trang chủ liên kết ' + a2.id);
  const tool = await (await get('/lam-karaoke')).text();
  assert.ok(ARTICLES.filter((a) => a.tool === 'lam-karaoke').every((a) => tool.includes(`href="${artPath('vi', a)}"`)));
});
