// tMediaKit web – kiểm thử: node --test test/*.test.js (không cần mạng: basic.js tắt khi không có env.ASSETS)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import worker from '../src/worker.js';
import { SLUGS, SITE, TOOLS, T, pathOf } from '../src/page.js';
import { ARTICLES, TOPICS, ART_DATE, artPath, topicPath, articleById } from '../src/articles.js';
import * as K from '../public/js/kar-core.js';

const WRANGLER = readFileSync(new URL('../wrangler.jsonc', import.meta.url), 'utf8');
const get = (path) => worker.fetch(new Request('https://tmediakit.tinsoftware.net' + path), {});
const ldOf = (h) => [...h.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) => JSON.parse(m[1]));
const words = (x) => x.split(/\s+/).filter((w) => /[\p{L}\p{N}]/u.test(w)).length;
const ORG_ID = 'https://tinsoftware.net/#org';

test('trang chủ vi / en: canonical, hreflang, liên kết mọi công cụ, nút tải bản máy tính', async () => {
  for (const [path, lang] of [['/', 'vi'], ['/en', 'en']]) {
    const r = await get(path);
    assert.equal(r.status, 200);
    const h = await r.text();
    assert.match(h, new RegExp(`<html lang="${lang}">`));
    assert.ok(h.includes(`<link rel="canonical" href="${SITE}${path === '/' ? '/' : path}">`));
    assert.ok(h.includes('hreflang="en"') && h.includes('hreflang="x-default"'));
    for (const s of SLUGS) assert.ok(h.includes(`href="${pathOf(lang, s)}"`), s);
    assert.ok(h.includes('tMediaKit-releases/releases/latest'));
    assert.ok(h.includes('"@type":"FAQPage"'));
    // một Organization (@id), SoftwareApplication cùng @id với tinsoftware.net, publisher tham chiếu @id
    const g = ldOf(h)[0]['@graph'];
    assert.equal(g.filter((x) => x['@type'] === 'Organization').length, 1);
    assert.ok(g.some((x) => x['@type'] === 'SoftwareApplication' && x['@id'] === 'https://www.tinsoftware.net/app/tmediakit#app' && x.publisher['@id'] === ORG_ID));
    // tiêu đề ≤ 65, mô tả ≤ 160; phông chữ Việt chỉ tải trước ở trang tiếng Việt
    assert.ok(T[lang].title.length <= 65 && T[lang].desc.length <= 160, lang);
    assert.equal(h.includes('exo2-vi.woff2" as="font"'), lang === 'vi');
    assert.ok(r.headers.get('content-security-policy').includes("default-src 'self'"));
  }
});

test('trang công cụ: tiêu đề riêng, HowTo, nạp đúng file JS, chữ giao diện', async () => {
  for (const tl of TOOLS) {
    const s = tl.slug;
    assert.match(tl.slugEn, /^[a-z0-9]+(-[a-z0-9]+)*$/);
    assert.ok(existsSync(new URL(`../public/js/${tl.js}.js`, import.meta.url)), tl.js);
    assert.ok(WRANGLER.includes(`"/${s}"`), `run_worker_first thiếu /${s}`);
    for (const L of ['vi', 'en']) {
      const path = L === 'en' ? `/en/${tl.slugEn}` : `/${s}`;
      assert.equal(pathOf(L, s), path);
      const r = await get(path);
      assert.equal(r.status, 200, s);
      const h = await r.text();
      assert.ok(h.includes(`<script type="module" src="/js/${tl.js}.js">`), s);
      assert.ok(h.includes('id="tmk-ui"'), s);
      assert.ok(h.includes('"@type":"HowTo"'), s);
      assert.ok(h.includes(`<link rel="canonical" href="${SITE}${path}">`), s);
      assert.ok(h.includes(`hreflang="en" href="${SITE}/en/${tl.slugEn}"`) && h.includes(`hreflang="vi" href="${SITE}/${s}"`), s);
      assert.ok(tl[L].title.length <= 65, `${s} ${L} title ${tl[L].title.length}`);
      assert.ok(tl[L].desc.length <= 160, `${s} ${L} desc ${tl[L].desc.length}`);
      // Hỏi đáp chung của trang chủ không lặp ở trang công cụ
      assert.ok(!h.includes(esc(T[L].faq[0][0])), s);
      // bài liên quan: ít nhất 2 bài (theo công cụ, thiếu thì cùng chuyên mục)
      assert.ok((h.match(/class="card acard"/g) || []).length >= 2, s);
      for (const x of ldOf(h)) for (const n of x['@graph']) if (n.publisher) assert.equal(n.publisher['@id'], ORG_ID, s);
    }
    // slug tiếng Việt dưới /en (cũ) → 301 về slug tiếng Anh; slug tiếng Anh ở bản Việt → 301 về slug Việt
    const r1 = await get(`/en/${s}`);
    assert.equal(r1.status, 301, s);
    assert.equal(r1.headers.get('location'), `${SITE}/en/${tl.slugEn}`);
    const r2 = await get(`/${tl.slugEn}`);
    assert.equal(r2.status, 301, s);
    assert.equal(r2.headers.get('location'), `${SITE}/${s}`);
  }
  const vi = await (await get('/lam-karaoke')).text();
  assert.match(vi, /<title>Làm karaoke online/);
  const en = await (await get('/en/karaoke-maker')).text();
  assert.match(en, /<title>Online karaoke maker/);
});
const esc = (x) => String(x).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

test('sitemap, robots, chính sách, đường dẫn lạ', async () => {
  const sm = await (await get('/sitemap.xml')).text();
  assert.equal((sm.match(/<url>/g) || []).length, (SLUGS.length + 1 + 1 + TOPICS.length + ARTICLES.length) * 2);
  assert.ok(sm.includes(`${SITE}/blog/cat/`) && sm.includes(`${SITE}/en/blog/cat/`));
  assert.ok(sm.includes(`<loc>${SITE}/en/karaoke-maker</loc><lastmod>`) && sm.includes(`<loc>${SITE}/</loc><lastmod>`) && sm.includes(`<loc>${SITE}/blog</loc><lastmod>`));
  assert.ok(!sm.includes(`${SITE}/en/lam-karaoke<`));
  const rb = await (await get('/robots.txt')).text();
  assert.match(rb, /Sitemap: https:\/\/tmediakit\.tinsoftware\.net\/sitemap\.xml/);
  assert.ok(rb.includes('/llms.txt'));
  for (const bot of ['*', 'GPTBot', 'OAI-SearchBot', 'ClaudeBot', 'Claude-SearchBot', 'PerplexityBot', 'Google-Extended', 'Applebot-Extended', 'Bingbot', 'CCBot'])
    assert.ok(rb.includes(`User-agent: ${bot}\nAllow: /\nDisallow: /api/\n`), bot);
  const pv = await get('/privacy');
  assert.equal(pv.status, 302);
  assert.equal(pv.headers.get('location'), 'https://tinsoftware.net/app/tmediakit/privacy');
  // 404 có khung (noindex, dẫn về công cụ + blog); /en/<lạ> cũng 404 thật
  for (const [u, L] of [['/khong-co', 'vi'], ['/en/khong-co', 'en'], ['/a/b/c', 'vi'], ['/blog/khong-co-bai-nay', 'vi']]) {
    const r = await get(u);
    assert.equal(r.status, 404, u);
    const h = await r.text();
    assert.ok(h.includes(`<html lang="${L}">`) && h.includes('content="noindex,follow"') && !h.includes('rel="canonical"'), u);
    assert.ok(h.includes(`href="${pathOf(L, 'lam-karaoke')}"`) && h.includes(`href="${L === 'en' ? '/en/blog' : '/blog'}"`), u);
  }
  // dấu / cuối → 301
  for (const [u, to] of [['/lam-karaoke/', '/lam-karaoke'], ['/blog/', '/blog'], ['/en/', '/en'], ['/en/blog/cat/audio/?x=1', '/en/blog/cat/audio?x=1']]) {
    const r = await get(u);
    assert.equal(r.status, 301, u);
    assert.equal(r.headers.get('location'), SITE + to, u);
  }
  assert.equal((await get('/')).status, 200);
  const st = await (await get('/api/v1/status')).json();
  assert.equal(st.ok, true);
});

test('llms.txt, llms-full.txt: công cụ, mọi bài, toàn văn', async () => {
  const r = await get('/llms.txt');
  assert.equal(r.status, 200);
  assert.match(r.headers.get('content-type'), /text\/plain/);
  const x = await r.text();
  assert.ok(x.startsWith('# tMediaKit\n\n> '));
  for (const tl of TOOLS) assert.ok(x.includes(`(${SITE}/en/${tl.slugEn})`) && x.includes(`(${SITE}/${tl.slug})`), tl.slug);
  for (const a of ARTICLES) assert.ok(x.includes(`(${SITE}${artPath('en', a)})`) && x.includes(`(${SITE}${artPath('vi', a)})`), a.id);
  for (const tp of TOPICS) assert.ok(x.includes(SITE + topicPath('en', tp)), tp.id);
  const full = await (await get('/llms-full.txt')).text();
  const fv = await (await get('/llms-full.vi.txt')).text();
  for (const a of ARTICLES) {
    assert.ok(full.includes(`## ${a.en.title}`) && full.includes(a.en.faq[0][0]), a.id);
    assert.ok(fv.includes(`## ${a.vi.title}`), a.id);
  }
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
      // trả lời nhanh (AIO / đoạn trích): bắt buộc, 25–70 từ; điểm chính 3–4 ý
      assert.ok(typeof c.answer === 'string', `${a.id} ${L} answer`);
      const n = words(c.answer);
      assert.ok(n >= 25 && n <= 70, `${a.id} ${L} answer ${n} từ`);
      if (c.takeaways) assert.ok(Array.isArray(c.takeaways) && c.takeaways.length >= 3 && c.takeaways.length <= 4 && c.takeaways.every((t) => typeof t === 'string' && t), `${a.id} ${L} takeaways`);
      // bảng: mọi hàng cùng số cột; định nghĩa: [thuật ngữ, giải thích]
      for (const [, ...bl] of c.s) for (const b of bl) {
        if (b && b.table) { assert.ok(b.table.length >= 2, `${a.id} ${L} table`); for (const row of b.table) assert.equal(row.length, b.table[0].length, `${a.id} ${L} table cột`); }
        if (b && b.def) assert.ok((Array.isArray(b.def[0]) ? b.def : [b.def]).every((d) => d.length === 2 && d[0] && d[1]), `${a.id} ${L} def`);
      }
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
      assert.ok(x.includes('"TechArticle"') && x.includes('"BlogPosting"') && x.includes('"FAQPage"') && x.includes('"BreadcrumbList"'), a.id);
      if (a.tool) assert.ok(x.includes(`href="${pathOf(L, a.tool)}"`), a.id);
      const g = ldOf(x)[0]['@graph'], art = g.find((n) => n['@id'] === `${SITE}${artPath(L, a)}#article`);
      assert.ok(art && art.wordCount > 100 && art.abstract === a[L].answer && art.about['@id'] === 'https://www.tinsoftware.net/app/tmediakit#app' && art.publisher['@id'] === ORG_ID, a.id);
      assert.ok(x.includes(`<meta property="article:published_time" content="${a.date || ART_DATE}">`) && x.includes('article:modified_time') && x.includes('og:image:alt'), a.id);
      assert.ok(x.includes('class="answer"') && x.includes('tinsoftware · '), a.id);
      if (a[L].takeaways) assert.ok(x.includes('class="box tldr"'), a.id);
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
