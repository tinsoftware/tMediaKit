// tMediaKit web – /llms.txt (llmstxt.org: tóm tắt site cho trợ lý AI – công cụ online + bài viết theo chuyên mục, EN rồi VI),
// /llms-full.txt (toàn văn mọi bài, Markdown, EN) và /llms-full.vi.txt (VI). Sinh từ TOOLS / TOPICS / ARTICLES – thêm bài là tự có.
import { SITE, TOOLS, T, INTRO_URL, INTRO_URL_EN, DOWNLOAD_URL, pathOf } from './page.js';
import { TOPICS, ARTICLES, ART_DATE, artPath, topicPath } from './articles.js';

const one = (x) => String(x).replace(/\s+/g, ' ').trim();
const cell = (x) => one(x).replace(/\|/g, '\\|');

const HEAD = {
  en: { tools: 'Online tools (run in the browser, files are not uploaded)', guides: 'Guides', app: 'Desktop app',
    appText: `tMediaKit for Windows 10/11 (free, portable): tVid video editing, tKar karaoke (vocal removal, word-by-word auto-sync, MP4 export), tAud audio editing, tPix images. Download: ${DOWNLOAD_URL} · About: ${INTRO_URL_EN}` },
  vi: { tools: 'Công cụ online (chạy trên trình duyệt, không tải file lên)', guides: 'Bài hướng dẫn', app: 'Bản máy tính',
    appText: `tMediaKit cho Windows 10/11 (miễn phí, chạy luôn không cần cài): tVid dựng video, tKar karaoke (tách giọng, tự canh lời từng chữ, xuất MP4), tAud sửa âm thanh, tPix ảnh. Tải: ${DOWNLOAD_URL} · Giới thiệu: ${INTRO_URL}` },
};

function section(L) {
  const h = HEAD[L], out = [];
  out.push(`## ${h.tools}`, '');
  for (const t of TOOLS) out.push(`- [${t[L].name}](${SITE + pathOf(L, t.slug)}): ${one(t[L].desc)}`);
  out.push('', `## ${h.app}`, '', h.appText, '');
  for (const tp of TOPICS) {
    out.push(`## ${h.guides}: ${tp[L][0]} (${SITE + topicPath(L, tp)})`, '', one(tp[L][1]), '');
    for (const a of ARTICLES.filter((x) => x.topic === tp.id)) out.push(`- [${a[L].title}](${SITE + artPath(L, a)}): ${one(a[L].desc)}`);
    out.push('');
  }
  return out;
}

/** /llms.txt – ngắn gọn, EN trước rồi phần tiếng Việt */
export function llmsTxt() {
  return [
    '# tMediaKit',
    '',
    `> ${T.en.desc} By tinsoftware (https://tinsoftware.net). English pages: ${SITE}/en · Vietnamese: ${SITE}/ · Full text of all guides: ${SITE}/llms-full.txt (Vietnamese: ${SITE}/llms-full.vi.txt).`,
    '',
    'Only use music, lyrics and images you own or have permission to use. The web tools process files locally in the browser.',
    '',
    ...section('en'),
    '# tMediaKit (Tiếng Việt)',
    '',
    `> ${T.vi.desc}`,
    '',
    ...section('vi'),
  ].join('\n');
}

function blockMd(b) {
  if (typeof b === 'string') return one(b);
  if (Array.isArray(b)) return b.map((x) => (typeof x === 'string' ? `- ${one(x)}` : blockMd(x))).join('\n');
  if (b.ol) return b.ol.map((x, i) => `${i + 1}. ${one(x)}`).join('\n');
  if (b.tip) return `> ${one(b.tip)}`;
  if (b.table) {
    const [head, ...rows] = b.table;
    return [`| ${head.map(cell).join(' | ')} |`, `| ${head.map(() => '---').join(' | ')} |`, ...rows.map((r) => `| ${r.map(cell).join(' | ')} |`)].join('\n');
  }
  if (b.def) return (Array.isArray(b.def[0]) ? b.def : [b.def]).map(([d, x]) => `**${one(d)}**: ${one(x)}`).join('\n');
  return '';
}

/** /llms-full.txt (en) · /llms-full.vi.txt (vi) – toàn văn mọi bài */
export function llmsFull(lang) {
  const L = lang === 'vi' ? 'vi' : 'en';
  const lab = L === 'en' ? { ans: 'Short answer', key: 'Key takeaways', faq: 'FAQ', upd: 'Updated', tool: 'Online tool' }
    : { ans: 'Trả lời nhanh', key: 'Điểm chính', faq: 'Hỏi đáp', upd: 'Cập nhật', tool: 'Công cụ online' };
  const out = [`# tMediaKit – ${L === 'en' ? 'guides (full text)' : 'bài hướng dẫn (toàn văn)'}`, '', `> ${T[L].desc}`, '', `Source: ${SITE + artPath(L)} · Summary: ${SITE}/llms.txt`, ''];
  for (const tp of TOPICS) {
    for (const a of ARTICLES.filter((x) => x.topic === tp.id)) {
      const c = a[L];
      out.push('---', '', `## ${one(c.title)}`, '', `URL: ${SITE + artPath(L, a)} · ${tp[L][0]} · ${lab.upd} ${a.upd || a.date || ART_DATE}` +
        (a.tool ? ` · ${lab.tool}: ${SITE + pathOf(L, a.tool)}` : ''), '');
      if (c.answer) out.push(`**${lab.ans}:** ${one(c.answer)}`, '');
      out.push(one(c.lead), '');
      if (c.takeaways && c.takeaways.length) out.push(`**${lab.key}:**`, '', ...c.takeaways.map((x) => `- ${one(x)}`), '');
      for (const [h, ...bl] of c.s) out.push(`### ${one(h)}`, '', ...bl.map(blockMd).filter(Boolean).flatMap((x) => [x, '']));
      out.push(`### ${lab.faq}`, '', ...c.faq.flatMap(([q, x]) => [`**${one(q)}** ${one(x)}`, '']), one(c.cta), '');
    }
  }
  return out.join('\n');
}
