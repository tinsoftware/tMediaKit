// tMediaKit web – Đổi định dạng ảnh: nhiều ảnh một lúc, JPG / PNG / WebP, chất lượng, cạnh dài tối đa, xoay; xử lý bằng canvas.
import { U, $, say, download, baseName, human } from './ui.js';

const list = $('il'), msg = $('im'), go = $('ig'), all = $('ia');
let files = [], results = [];
const EXT = { 'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp' };

$('if').onchange = (e) => {
  files = [...e.target.files];
  results = [];
  list.innerHTML = '';
  all.disabled = true;
  go.disabled = !files.length;
  say(msg, files.length ? `${files.length} · ${human(files.reduce((s, x) => s + x.size, 0))}` : '');
};

async function one(file, type, q, max, rot) {
  const bmp = await createImageBitmap(file, { imageOrientation: 'from-image' });
  let w = bmp.width, h = bmp.height;
  const k = max > 0 ? Math.min(1, max / Math.max(w, h)) : 1;
  w = Math.round(w * k);
  h = Math.round(h * k);
  const side = rot === 90 || rot === 270;
  const c = document.createElement('canvas');
  c.width = side ? h : w;
  c.height = side ? w : h;
  const g = c.getContext('2d');
  if (type === 'image/jpeg') { g.fillStyle = '#fff'; g.fillRect(0, 0, c.width, c.height); }   // JPG không có nền trong suốt
  g.translate(c.width / 2, c.height / 2);
  g.rotate((rot * Math.PI) / 180);
  g.drawImage(bmp, -w / 2, -h / 2, w, h);
  bmp.close?.();
  return new Promise((res) => c.toBlob(res, type, q));
}

go.onclick = async () => {
  const type = $('ifm').value, q = Math.min(1, Math.max(0.4, (+$('iq').value || 85) / 100)), max = +$('isz').value || 0, rot = +$('irt').value || 0;
  // giải phóng ảnh xem trước của lần trước (object URL giữ bộ nhớ tới khi revoke)
  for (const im of list.querySelectorAll('img')) URL.revokeObjectURL(im.src);
  list.innerHTML = '';
  results = [];
  go.disabled = true;
  let before = 0, after = 0, bad = 0;
  for (const file of files) {
    const item = document.createElement('li');
    list.appendChild(item);
    try {
      const blob = await one(file, type, q, max, rot);
      if (!blob) throw new Error('encode');
      // đuôi theo định dạng thật trình duyệt trả về (Safari có thể trả PNG khi xin WebP)
      const name = `${baseName(file.name)}.${EXT[blob.type] || EXT[type]}`;
      results.push([blob, name]);
      before += file.size;
      after += blob.size;
      const img = document.createElement('img');
      img.src = URL.createObjectURL(blob);
      img.alt = name;
      const a = document.createElement('a');
      a.href = img.src;
      a.download = name;
      a.textContent = name;
      item.append(img, a, document.createElement('br'), `${human(file.size)} → ${human(blob.size)}`);
    } catch (e) {
      bad++;
      item.textContent = `${file.name}: ${U.badImg}`;
    }
  }
  go.disabled = false;
  all.disabled = !results.length;
  say(msg, `${results.length} · ${human(before)} → ${human(after)}${bad ? ` · ${bad} ✗` : ''}`, bad > 0 && !results.length);
};

all.onclick = async () => {
  for (const [blob, name] of results) {
    download(blob, name);
    await new Promise((r) => setTimeout(r, 350));   // trình duyệt chặn nhiều lượt tải cùng lúc
  }
};
