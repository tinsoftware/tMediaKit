// tMediaKit – bản web (Cloudflare Worker): tmediakit.tinsoftware.net
//  - Trang HTML dựng sẵn cho SEO: / · /en · /<công cụ> · /en/<công cụ> (page.js); công cụ chạy trên trình duyệt (public/js).
//  - Blog (TS-SKILL mục 5, như tFolderAudit): /blog · /blog/<slug> · /blog/cat/<chuyên mục> · /en/blog · /en/blog/<slug> ·
//    /en/blog/cat/<category> (articles.js + artpage.js); /chuyen-muc/, /category/ cũ và slug ngôn ngữ kia → 301; không có → 404.
//  - Quản trị từ tVietCalendar › Quản trị › tMediaKit › Thiết lập (basic.js): SEO trang chủ, robots, sitemap, ads.txt, mã chèn, khu vực chèn.
//  - /privacy, /terms → trang chính sách của tMediaKit trên tinsoftware.net.
//  - Không nhận file của người dùng, không lưu gì.
import { renderPage, sitemap, SLUGS, SITE, INTRO_URL } from './page.js';
import { renderHub, renderTopic, renderArticle, resolveBlog, articlesBox, blogUrls } from './artpage.js';
import { getBasic, getZones, zonesWith, cspWith, htmlWith, robotsTxt, sitemapWith } from './basic.js';

export const VERSION = '0.1.0';

const CSP = "default-src 'self'; img-src 'self' data: blob: https:; media-src 'self' blob:; style-src 'self' 'unsafe-inline'; font-src 'self'; " +
  "script-src 'self' 'unsafe-inline'; connect-src 'self'; worker-src 'self' blob:; frame-ancestors 'none'; base-uri 'none'; form-action 'self'";
const SEC = { 'X-Content-Type-Options': 'nosniff', 'Referrer-Policy': 'strict-origin-when-cross-origin', 'Permissions-Policy': 'camera=(), geolocation=(), microphone=()' };

const json = (obj, status = 200) => new Response(JSON.stringify(obj), { status, headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' } });

export default {
  async fetch(req, env = {}) {
    const url = new URL(req.url);
    const p = url.pathname.replace(/\/+$/, '') || '/';
    if (p === '/api/v1/status') return json({ ok: true, app: 'tMediaKit', version: VERSION, tools: SLUGS });
    if (p.startsWith('/api/')) return json({ ok: false, code: 'notfound' }, 404);
    if (p === '/privacy' || p === '/terms') return Response.redirect(INTRO_URL + p, 302);
    if (p === '/sitemap.xml') return new Response(sitemapWith(sitemap(blogUrls()), await getBasic(env), SITE), { headers: { 'Content-Type': 'application/xml; charset=utf-8', 'Cache-Control': 'public, max-age=3600' } });
    if (p === '/robots.txt') return new Response(robotsTxt(await getBasic(env), SITE), { headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'public, max-age=300' } });
    if (p === '/ads.txt') {
      const ads = String((await getBasic(env)).adsTxt || '').trim();
      return ads ? new Response(ads + '\n', { headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'public, max-age=300' } }) : new Response('Not found', { status: 404 });
    }
    const html = async (h, home = false) => {
      if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Method not allowed', { status: 405 });
      const b = await getBasic(env), z = await getZones(env);
      return new Response(zonesWith(htmlWith(h, b, home), z), {
        headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'public, max-age=300', 'Content-Security-Policy': cspWith(CSP, b, z), ...SEC },
      });
    };
    const bl = resolveBlog(p);
    if (bl && bl.redirect) return Response.redirect(url.origin + bl.redirect, 301);
    if (bl && bl.notFound) return new Response('Not found', { status: 404, headers: { 'Content-Type': 'text/plain; charset=utf-8', ...SEC } });
    if (bl) return html(bl.kind === 'hub' ? renderHub(bl.lang) : bl.kind === 'topic' ? renderTopic(bl.lang, bl.item) : renderArticle(bl.lang, bl.item));
    const m = /^(?:\/(en))?(?:\/([a-z0-9-]+))?$/.exec(p === '/' ? '' : p);
    if (m && (!m[2] || SLUGS.includes(m[2]))) {
      const L = m[1] ? 'en' : 'vi';
      return html(renderPage(L, m[2] || '', articlesBox(L, m[2] || '')), !m[1] && !m[2]);
    }
    // đường dẫn lạ dưới /en → trang chủ tiếng Anh; còn lại: file tĩnh (js, phông, ảnh) hoặc 404
    if (p.startsWith('/en/') && !p.startsWith('/en/fonts')) return Response.redirect(url.origin + '/en', 301);
    if (env.ASSETS) return env.ASSETS.fetch(req);
    return new Response('Not found', { status: 404 });
  },
};
