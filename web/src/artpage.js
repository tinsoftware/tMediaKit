// tMediaKit web – trang Blog (/blog, /en/blog), chuyên mục (/blog/cat/<chủ đề>, /en/blog/cat/<topic>) và từng bài
// (/blog/<slug>, /en/blog/<slug>) – đường dẫn chung tinsoftware (TS-SKILL mục 5), cùng kiểu tFolderAudit. Nội dung ở articles.js; khung (head, thanh đầu, chân trang) là layout() của page.js.
import { ic } from './icons.js';
import { T, SITE, TOOLS, ORG, APP, APP_ID, esc, layout, pathOf, deskBox, DOWNLOAD_URL } from './page.js';
import { TOPICS, ARTICLES, ART_UI, ART_DATE, articleById, artPath, topicPath, topicById, topicBySlug, articleBySlug } from './articles.js';

const graph = (g) => ({ '@context': 'https://schema.org', '@graph': g });
const fmtDate = (d, L) => { const [y, m, dd] = d.split('-'); return L === 'en' ? `${y}-${m}-${dd}` : `${dd}/${m}/${y}`; };
const toolName = (slug, L) => { const t = TOOLS.find((x) => x.slug === slug); return t ? t[L].name : ''; };

/** ngày sửa mới nhất của một nhóm bài (lastmod sitemap của trang Blog / chuyên mục / trang chủ) */
export const artMod = (a) => a.upd || a.date || ART_DATE;
export const newest = (list = ARTICLES) => list.reduce((m, a) => (artMod(a) > m ? artMod(a) : m), ART_DATE);

/** một khối nội dung: chuỗi = đoạn · mảng = danh sách · { ol } = các bước · { tip } = ghi chú ·
 *  { table: [[tiêu đề cột…], [ô…]…] } = bảng (cuộn ngang trên điện thoại) · { def: [thuật ngữ, giải thích] } (hoặc nhiều cặp) = định nghĩa */
function block(b) {
  if (typeof b === 'string') return `<p>${esc(b)}</p>`;
  if (Array.isArray(b)) {
    const li = b.filter((x) => typeof x === 'string').map((x) => `<li>${esc(x)}</li>`).join('');
    const tips = b.filter((x) => x && x.tip).map(block).join('');
    return (li ? `<ul>${li}</ul>` : '') + tips;
  }
  if (b.ol) return `<ol class="steps">${b.ol.map((x) => `<li>${esc(x)}</li>`).join('')}</ol>`;
  if (b.tip) return `<p class="tip">${ic('info')}<span>${esc(b.tip)}</span></p>`;
  if (b.table) {
    const [head, ...rows] = b.table;
    return `<div class="tbl"><table><thead><tr>${head.map((x) => `<th scope="col">${esc(x)}</th>`).join('')}</tr></thead><tbody>${rows.map((r) => `<tr>${r.map((x, i) => (i ? `<td>${esc(x)}</td>` : `<th scope="row">${esc(x)}</th>`)).join('')}</tr>`).join('')}</tbody></table></div>`;
  }
  if (b.def) return `<dl class="def">${(Array.isArray(b.def[0]) ? b.def : [b.def]).map(([d, x]) => `<dt>${esc(d)}</dt><dd>${esc(x)}</dd>`).join('')}</dl>`;
  return '';
}
/** chữ thuần của một khối (đếm từ, llms-full.txt) */
export function blockText(b) {
  if (typeof b === 'string') return b;
  if (Array.isArray(b)) return b.map(blockText).join(' ');
  if (b.ol) return b.ol.join(' ');
  if (b.tip) return b.tip;
  if (b.table) return b.table.map((r) => r.join(' ')).join(' ');
  if (b.def) return (Array.isArray(b.def[0]) ? b.def : [b.def]).flat().join(' ');
  return '';
}
/** số từ của một bài (một ngôn ngữ) – JSON-LD wordCount */
export const wordCount = (c) => [c.title, c.lead, c.answer || '', ...(c.takeaways || []), ...c.s.flatMap(([h, ...bl]) => [h, ...bl.map(blockText)]),
  ...c.faq.flat()].join(' ').split(/\s+/).filter((w) => /[\p{L}\p{N}]/u.test(w)).length;
const sectionHtml = ([h, ...blocks], i) => `<section class="asec" id="m${i + 1}"><h2>${esc(h)}</h2>${blocks.map(block).join('')}</section>`;
const card = (a, L) => `<a class="card acard" href="${artPath(L, a)}"><h3>${ic(a.icon)}<span>${esc(a[L].name)}</span></h3><p>${esc(a[L].desc)}</p></a>`;
const topicName = (id, L) => (topicById(id) || TOPICS[0])[L][0];
const chips = (L, cur = null) => `<nav class="tchips">${TOPICS.map((tp) => `<a href="${topicPath(L, tp)}"${tp === cur ? ' aria-current="page"' : ''}>${ic(tp.icon)}<span>${esc(tp[L][0])}</span></a>`).join('')}</nav>`;
const crumbs = (L, items) => `<nav class="crumb"><a href="${pathOf(L, '')}">tMediaKit</a>${items.map(([n, h]) => ` › ${h ? `<a href="${h}">${esc(n)}</a>` : `<span>${esc(n)}</span>`}`).join('')}</nav>`;
const bcLd = (L, items) => ({ '@type': 'BreadcrumbList', itemListElement: [['tMediaKit', SITE + pathOf(L, '')], ...items].map(([n, u], i) => ({ '@type': 'ListItem', position: i + 1, name: n, item: u })) });

/** khối "Bài viết hướng dẫn": trang chủ – mọi bài theo chuyên mục (liên kết nội bộ cho SEO); trang công cụ – thẻ các bài dùng công cụ đó */
export function articlesBox(lang, tool = '') {
  const L = lang === 'en' ? 'en' : 'vi', u = ART_UI[L];
  const all = `<p><a class="btn" href="${artPath(L)}">${ic('book-open')}<span>${esc(u.homeAll)}</span></a></p>`;
  if (!tool) {
    const col = (tp) => `<div class="gtopic"><h3>${ic(tp.icon)}<a href="${topicPath(L, tp)}">${esc(tp[L][0])}</a></h3><ul>${ARTICLES.filter((a) => a.topic === tp.id)
      .map((a) => `<li><a href="${artPath(L, a)}">${esc(a[L].name)}</a></li>`).join('')}</ul></div>`;
    return `<section class="box"><h2>${ic('book-open')}${esc(u.homeH)}</h2><div class="gcols">${TOPICS.map(col).join('')}</div>${all}</section>`;
  }
  // bài làm được bằng chính công cụ này; ít hơn 4 thì thêm bài mới nhất cùng chuyên mục (liên kết nội bộ)
  const list = ARTICLES.filter((a) => a.tool === tool);
  const tp = (TOOLS.find((x) => x.slug === tool) || {}).topic;
  if (list.length < 4 && tp) list.push(...ARTICLES.filter((a) => a.topic === tp && !list.includes(a)).sort((x, y) => artMod(y).localeCompare(artMod(x))).slice(0, 6 - list.length));
  if (!list.length) return '';
  return `<section class="box"><h2>${ic('book-open')}${esc(u.homeH)}</h2><div class="grid">${list.map((a) => card(a, L)).join('')}</div>${all}</section>`;
}

/** trang Blog: các chuyên mục, mỗi chuyên mục lưới thẻ bài */
export function renderHub(lang) {
  const L = lang === 'en' ? 'en' : 'vi', t = T[L], u = ART_UI[L];
  const canon = SITE + artPath(L);
  const ld = graph([
    ORG,
    { '@type': 'CollectionPage', '@id': canon + '#page', url: canon, name: u.hubTitle, description: u.hubDesc, inLanguage: L, publisher: { '@id': ORG['@id'] },
      mainEntity: { '@type': 'ItemList', itemListElement: ARTICLES.map((a, i) => ({ '@type': 'ListItem', position: i + 1, url: SITE + artPath(L, a), name: a[L].title })) } },
    bcLd(L, [[u.hub, canon]]),
  ]);
  const topics = TOPICS.map((tp) => `<section class="atopic" id="${tp.id}"><h2>${ic(tp.icon)}<a href="${topicPath(L, tp)}">${esc(tp[L][0])}</a></h2><p class="lead">${esc(tp[L][1])}</p>
<div class="grid">${ARTICLES.filter((a) => a.topic === tp.id).map((a) => card(a, L)).join('')}</div></section>`).join('');
  const main = `${crumbs(L, [[u.hub]])}<h1>${esc(u.hubH1)}</h1><p class="lead">${esc(u.hubLead)}</p>
${chips(L)}<!--z:top-->
${topics}<!--z:mid-->
${deskBox(t)}<!--z:foot-->`;
  return layout({ lang: L, title: u.hubTitle, desc: u.hubDesc, canon, alt: { vi: SITE + artPath('vi'), en: SITE + artPath('en') },
    other: artPath(L === 'en' ? 'vi' : 'en'), ld, main });
}

/** trang chuyên mục */
export function renderTopic(lang, tp) {
  const L = lang === 'en' ? 'en' : 'vi', t = T[L], u = ART_UI[L];
  const canon = SITE + topicPath(L, tp);
  const list = ARTICLES.filter((a) => a.topic === tp.id);
  const title = u.topicTitle.replace('{t}', tp[L][0]);
  let desc = `${tp[L][1]} ${list.map((a) => a[L].name).join(' · ')}`;
  if (desc.length > 165) desc = desc.slice(0, 162).replace(/\s+\S*$/, '') + '…';
  const ld = graph([
    ORG,
    { '@type': 'CollectionPage', '@id': canon + '#page', url: canon, name: title, description: desc, inLanguage: L, publisher: { '@id': ORG['@id'] },
      mainEntity: { '@type': 'ItemList', itemListElement: list.map((a, i) => ({ '@type': 'ListItem', position: i + 1, url: SITE + artPath(L, a), name: a[L].title })) } },
    bcLd(L, [[u.hub, SITE + artPath(L)], [tp[L][0], canon]]),
  ]);
  const main = `${crumbs(L, [[u.hub, artPath(L)], [tp[L][0]]])}<h1>${ic(tp.icon)} ${esc(tp[L][0])}</h1><p class="lead">${esc(tp[L][1])}</p><!--z:top-->
<div class="grid">${list.map((a) => card(a, L)).join('')}</div><!--z:mid-->
<section class="arel"><h2>${esc(u.others)}</h2>${chips(L, tp)}</section>
${deskBox(t)}<!--z:foot-->`;
  return layout({ lang: L, title, desc, canon, alt: { vi: SITE + topicPath('vi', tp), en: SITE + topicPath('en', tp) },
    other: topicPath(L === 'en' ? 'vi' : 'en', tp), ld, main });
}

/** trang một bài */
export function renderArticle(lang, a) {
  const L = lang === 'en' ? 'en' : 'vi', u = ART_UI[L], c = a[L];
  const canon = SITE + artPath(L, a);
  const date = a.date || ART_DATE, upd = a.upd || date;
  const tp = topicById(a.topic);
  const ld = graph([
    ORG, APP,
    { '@type': ['BlogPosting', 'TechArticle'], '@id': canon + '#article', headline: c.title, name: c.name, description: c.desc, ...(c.answer ? { abstract: c.answer } : {}),
      inLanguage: L, url: canon, image: { '@type': 'ImageObject', url: SITE + '/og.png', width: 1200, height: 630 },
      datePublished: date, dateModified: upd, author: { '@id': ORG['@id'] }, publisher: { '@id': ORG['@id'] }, mainEntityOfPage: { '@type': 'WebPage', '@id': canon },
      articleSection: topicName(a.topic, L), wordCount: wordCount(c), isAccessibleForFree: true, about: { '@id': APP_ID },
      ...(a.tool ? { mentions: { '@id': SITE + pathOf(L, a.tool) + '#webapp' } } : {}) },
    { '@type': 'FAQPage', '@id': canon + '#faq', mainEntity: c.faq.map(([q, x]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: x } })) },
    { '@type': 'HowTo', '@id': canon + '#howto', name: c.title, step: c.s.flatMap(([, ...bl]) => bl.filter((b) => b && b.ol)).flatMap((b) => b.ol).map((x, i) => ({ '@type': 'HowToStep', position: i + 1, text: x })) },
    bcLd(L, [[u.hub, SITE + artPath(L)], [tp[L][0], SITE + topicPath(L, tp)], [c.name, canon]]),
  ].filter((x) => x['@type'] !== 'HowTo' || x.step.length));
  const rel = (a.rel || []).map(articleById).filter(Boolean);
  const more = ARTICLES.filter((x) => x.topic === a.topic && x !== a && !rel.includes(x));
  const btns = `${a.tool ? `<a class="btn pri" href="${pathOf(L, a.tool)}">${ic('wand-sparkles')}<span>${esc(u.tryWeb)}: ${esc(toolName(a.tool, L))}</span></a>` : ''}<a class="btn${a.tool ? '' : ' pri'}" href="${DOWNLOAD_URL}" rel="noopener">${ic('download')}<span>${esc(u.desk)}</span></a>`;
  const main = `${crumbs(L, [[u.hub, artPath(L)], [tp[L][0], topicPath(L, tp)]])}
<article><h1>${esc(c.title)}</h1>${c.answer ? `<p class="answer"><b>${esc(u.answer)}</b> ${esc(c.answer)}</p>` : ''}<p class="lead">${esc(c.lead)}</p>
<p class="ameta">${ic('calendar')}<span>tinsoftware · ${esc(u.upd)} <time datetime="${upd}">${fmtDate(upd, L)}</time></span><span class="tag ${a.tool ? 'web' : 'pc'}">${esc(a.tool ? u.web : u.pc)}</span></p>
${c.takeaways && c.takeaways.length ? `<aside class="box tldr"><h2>${ic('list-checks')}${esc(u.key)}</h2><ul>${c.takeaways.map((x) => `<li>${esc(x)}</li>`).join('')}</ul></aside>` : ''}<!--z:top-->
<nav class="box toc"><b>${esc(u.toc)}</b><ol>${c.s.map(([h], i) => `<li><a href="#m${i + 1}">${esc(h)}</a></li>`).join('')}<li><a href="#hoi-dap">${esc(u.faq)}</a></li></ol></nav>
${c.s.map(sectionHtml).join('')}
<aside class="box cta"><h2>${ic('laptop')}${esc(u.doH)}</h2><p>${esc(c.cta)}</p><p class="note">${esc(a.tool ? u.webOk : u.deskOnly)}</p><div class="row">${btns}</div></aside><!--z:mid-->
<section class="box faq" id="hoi-dap"><h2>${ic('circle-help')}${esc(u.faq)}</h2>${c.faq.map(([q, x]) => `<details open><summary><span>${esc(q)}</span>${ic('chevron-down')}</summary><p>${esc(x)}</p></details>`).join('')}</section></article>
${rel.length ? `<section class="arel"><h2>${esc(u.related)}</h2><div class="grid">${rel.map((x) => card(x, L)).join('')}</div></section>` : ''}
${more.length ? `<section class="arel"><h2>${esc(u.more)}</h2><ul>${more.map((x) => `<li><a href="${artPath(L, x)}">${esc(x[L].name)}</a></li>`).join('')}</ul></section>` : ''}
<p><a class="btn" href="${artPath(L)}">${ic('book-open')}<span>${esc(u.all)}</span></a></p><!--z:foot-->`;
  const meta = `<meta property="article:published_time" content="${date}"><meta property="article:modified_time" content="${upd}"><meta property="article:section" content="${esc(tp[L][0])}"><meta property="article:author" content="tinsoftware">`;
  return layout({ lang: L, title: c.title.length <= 58 ? `${c.title} | tMediaKit` : c.title, desc: c.desc, canon, ogType: 'article', meta,
    alt: { vi: SITE + artPath('vi', a), en: SITE + artPath('en', a) }, other: artPath(L === 'en' ? 'vi' : 'en', a), ld, main });
}

/** /blog… → null (không phải blog) · { redirect } (301) · { notFound } · { kind: 'hub' | 'topic' | 'article', lang, item }.
 *  TS-SKILL mục 5: chuyên mục /cat/; đường dẫn cũ /chuyen-muc/, /category/ và slug của ngôn ngữ kia → 301 về đúng trang. */
export function resolveBlog(p) {
  const m = /^(\/en)?\/blog(?:\/(cat|chuyen-muc|category))?(?:\/([a-z0-9-]+))?$/.exec(p);
  if (!m) return /^(\/en)?\/blog\//.test(p) ? { notFound: true } : null;
  const L = m[1] ? 'en' : 'vi', O = L === 'en' ? 'vi' : 'en';
  if (!m[2] && !m[3]) return { kind: 'hub', lang: L };
  if (m[2]) {
    if (!m[3]) return { redirect: artPath(L) };
    const tp = topicBySlug(L, m[3]) || topicBySlug(O, m[3]);
    if (!tp) return { notFound: true };
    if (m[2] !== 'cat' || tp.slug[L] !== m[3]) return { redirect: topicPath(L, tp) };
    return { kind: 'topic', lang: L, item: tp };
  }
  const a = articleBySlug(L, m[3]);
  if (a) return { kind: 'article', lang: L, item: a };
  const o = articleBySlug(O, m[3]);
  return o ? { redirect: artPath(L, o) } : { notFound: true };
}

/** các đường dẫn blog cho sitemap: [vi, en, lastmod] */
export function blogUrls() {
  // phần tử thứ 3 = ngày cập nhật (lastmod – máy tìm kiếm biết trang nào mới / vừa sửa): bài = upd / date; Blog, chuyên mục = bài mới nhất trong đó
  return [[artPath('vi'), artPath('en'), newest()], ...TOPICS.map((tp) => [topicPath('vi', tp), topicPath('en', tp), newest(ARTICLES.filter((a) => a.topic === tp.id))]),
    ...ARTICLES.map((a) => [artPath('vi', a), artPath('en', a), artMod(a)])];
}
