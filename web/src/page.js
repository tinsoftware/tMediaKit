// tMediaKit web – trang HTML dựng sẵn (SEO): trang chủ + trang riêng từng công cụ, tiếng Việt (/) và tiếng Anh (/en).
// Công cụ chạy hoàn toàn trên trình duyệt (public/js/*.js) – file của người dùng không gửi lên máy chủ.
// Khuôn theo web/src/page.js của tVideoAuto (thanh đầu, sáng / tối, phông hệ sinh thái, JSON-LD, Hỏi đáp, khu vực chèn <!--z:…-->).
import { ic } from './icons.js';

export const SITE = 'https://tmediakit.tinsoftware.net';
export const INTRO_URL = 'https://tinsoftware.net/app/tmediakit';
export const INTRO_URL_EN = 'https://tinsoftware.net/en/app/tmediakit';
export const DOWNLOAD_URL = 'https://github.com/tinsoftware/tMediaKit-releases/releases/latest';
/** ngày sửa nội dung trang công cụ gần nhất (lastmod trong sitemap) – sửa TOOLS / public/js thì đổi */
export const TOOLS_UPD = '2026-12-30';

/** Một thực thể Organization cho mọi trang (cùng @id với tinsoftware.net); publisher / author tham chiếu bằng @id.
 *  sameAs: chỉ các trang thật đã có trong mã (GitHub tinsoftware) – không thêm mạng xã hội khi chưa có. */
export const ORG = { '@type': 'Organization', '@id': 'https://tinsoftware.net/#org', name: 'tinsoftware', url: 'https://tinsoftware.net',
  logo: { '@type': 'ImageObject', url: SITE + '/icon-512.png', width: 512, height: 512 }, sameAs: ['https://github.com/tinsoftware'] };
/** tMediaKit bản máy tính – @id giữ đúng như trang sản phẩm bên repo tinsoftware.net (tmkLd) để là một thực thể; url không www (AppPageUrl) */
export const APP_ID = 'https://www.tinsoftware.net/app/tmediakit#app';
export const APP = { '@type': 'SoftwareApplication', '@id': APP_ID, name: 'tMediaKit', url: INTRO_URL, sameAs: [SITE],
  publisher: { '@id': ORG['@id'] }, operatingSystem: 'Windows 10, Windows 11, Linux', applicationCategory: 'MultimediaApplication',
  downloadUrl: DOWNLOAD_URL, offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' } };

/** công cụ: slug (tiếng Việt: /<slug>) · slugEn (/en/<slugEn> – /en/<slug> cũ → 301), topic (chuyên mục blog – bài liên quan),
 *  biểu tượng, file JS, nội dung từng ngôn ngữ (title ≤ 65, desc ≤ 160 ký tự – test kiểm tra) */
export const TOOLS = [
  {
    slug: 'lam-karaoke', slugEn: 'karaoke-maker', topic: 'karaoke', icon: 'mic-vocal', js: 'kar',
    vi: {
      name: 'Làm karaoke',
      title: 'Làm karaoke online: canh lời theo nhạc, xuất ASS, LRC | tMediaKit',
      desc: 'Làm file karaoke trên trình duyệt: mở nhạc, dán lời, gõ Space theo từng câu, xem chữ chạy đổi màu, tải ASS hoặc LRC. Miễn phí, không tải nhạc lên.',
      h1: 'Làm karaoke online, canh lời theo nhạc',
      lead: 'Mở bài hát, dán lời (mỗi câu một dòng), bấm Bắt đầu canh rồi gõ Space đúng lúc bắt đầu hát từng câu. Xem chữ chạy đổi màu ngay, rồi tải ASS hoặc LRC.',
      steps: ['Bấm Chọn nhạc (MP3, M4A, FLAC, WAV hoặc video).', 'Dán lời vào ô bên trái – mỗi câu một dòng; hoặc Mở lời có sẵn (.lrc, .ass, .srt, .txt).', 'Bấm Bắt đầu canh, nghe nhạc và gõ Space khi bắt đầu hát mỗi câu. Esc để dừng.', 'Nghe lại phần xem trước; lệch đều thì bấm −0,1 s / +0,1 s.', 'Tải ASS (mở bằng Aegisub, ghép video) hoặc LRC nâng cao.'],
      faq: [
        ['File ASS karaoke dùng để làm gì?', 'ASS là định dạng phụ đề của Aegisub, có thẻ \\kf để chữ đổi màu theo từng chữ. Ghép ASS với nhạc và nền thành video MP4 karaoke bằng tMediaKit bản máy tính, ffmpeg hoặc phần mềm dựng video có hỗ trợ ASS.'],
        ['Nhạc của tôi có bị tải lên mạng không?', 'Không. Trang này chạy hoàn toàn trên trình duyệt của bạn; nhạc và lời không rời khỏi máy.'],
        ['Có tự canh lời được không?', 'Bản web canh bằng phím Space theo từng câu (chữ trong câu chia theo độ dài). tMediaKit bản máy tính có Tự canh lời từng chữ bằng nhận dạng giọng hát chạy ngay trên máy và xuất thẳng video MP4 karaoke.'],
        ['Canh bị lệch đều cả bài thì sao?', 'Bấm −0,1 s hoặc +0,1 s vài lần để dời toàn bộ lời sớm / muộn hơn.'],
      ],
      cta: 'Bản máy tính tKar: tách giọng, tự canh lời từng chữ, đổi tông, xuất MP4 karaoke 2 dòng.',
    },
    en: {
      name: 'Karaoke maker',
      title: 'Online karaoke maker: sync lyrics, export ASS / LRC | tMediaKit',
      desc: 'Make karaoke files in your browser: open a song, paste lyrics, tap Space on each line, preview the color fill, download ASS or LRC. Free, no upload.',
      h1: 'Online karaoke maker: sync lyrics to music',
      lead: 'Open a song, paste the lyrics (one line each), press Start syncing and tap Space as each line starts. Watch the color-fill preview, then download ASS or LRC.',
      steps: ['Click Choose music (MP3, M4A, FLAC, WAV or a video).', 'Paste lyrics on the left – one sung line per line; or Open existing lyrics (.lrc, .ass, .srt, .txt).', 'Click Start syncing, listen and press Space as each line starts. Esc stops.', 'Check the preview; if everything is early or late, use −0.1 s / +0.1 s.', 'Download ASS (Aegisub, video) or enhanced LRC.'],
      faq: [
        ['What is a karaoke ASS file for?', 'ASS is the Aegisub subtitle format; its \\kf tags fill the color word by word. Combine it with music and a background into an MP4 with tMediaKit for desktop, ffmpeg or any editor that reads ASS.'],
        ['Is my music uploaded?', 'No. This page runs entirely in your browser; music and lyrics never leave your computer.'],
        ['Can it sync automatically?', 'The web version syncs line by line with the Space key. tMediaKit for desktop auto-syncs each word with on-device speech recognition and exports a karaoke MP4.'],
        ['Everything is a bit early or late?', 'Click −0.1 s or +0.1 s a few times to shift all lyrics.'],
      ],
      cta: 'tKar for desktop: vocal removal, word-by-word auto-sync, key change, two-line karaoke MP4 export.',
    },
  },
  {
    slug: 'lrc-sang-ass', slugEn: 'lrc-to-ass', topic: 'karaoke', icon: 'replace', js: 'conv',
    vi: {
      name: 'Đổi LRC sang ASS',
      title: 'Đổi LRC sang ASS karaoke, ASS sang LRC online | tMediaKit',
      desc: 'Chuyển lời bài hát LRC (cả LRC nâng cao từng chữ), SRT, ASS Aegisub sang ASS karaoke 2 dòng chữ đổi màu hoặc LRC nâng cao. Miễn phí, chạy trên trình duyệt.',
      h1: 'Đổi LRC sang ASS karaoke (và ngược lại)',
      lead: 'Dán hoặc mở file lời có thời gian (LRC, LRC nâng cao, SRT, ASS) – nhận ngay ASS karaoke 2 dòng xen kẽ, chữ đổi màu theo từng chữ, hoặc LRC nâng cao.',
      steps: ['Mở file lời hoặc dán nội dung vào ô Nguồn.', 'Chọn định dạng nguồn (tự nhận theo đuôi file) và kết quả.', 'Bấm Chuyển đổi, xem kết quả rồi tải về.'],
      faq: [
        ['LRC nâng cao là gì?', 'LRC thường chỉ có mốc thời gian cho từng dòng; LRC nâng cao có thêm mốc <mm:ss.xx> trước từng chữ. Nếu chỉ có mốc dòng, công cụ chia thời gian cho từng chữ theo độ dài chữ.'],
        ['ASS tạo ra mở bằng gì?', 'Aegisub (sửa tiếp), VLC / MPC-HC (xem kèm nhạc), ffmpeg hoặc tMediaKit để ghép thành video.'],
        ['Có giữ được thời gian từng chữ từ Aegisub không?', 'Có. Thẻ \\k, \\kf, \\ko của Aegisub được đọc thành thời gian từng chữ.'],
      ],
      cta: 'Bản máy tính đọc thêm file karaoke KaraFun, Sayatoo và dựng video MP4 karaoke hoàn chỉnh.',
    },
    en: {
      name: 'LRC to ASS',
      title: 'Convert LRC to karaoke ASS, ASS to LRC online | tMediaKit',
      desc: 'Convert LRC (including word-timed enhanced LRC), SRT and Aegisub ASS lyrics to a two-line color-fill karaoke ASS or enhanced LRC. Free, runs in your browser.',
      h1: 'Convert LRC to karaoke ASS (and back)',
      lead: 'Paste or open timed lyrics (LRC, enhanced LRC, SRT, ASS) and get a two-line karaoke ASS with word-by-word color fill, or an enhanced LRC.',
      steps: ['Open a lyrics file or paste it into Source.', 'Pick the source format (detected from the file name) and the output.', 'Click Convert, check the result and download it.'],
      faq: [
        ['What is enhanced LRC?', 'Plain LRC has one timestamp per line; enhanced LRC adds a <mm:ss.xx> mark before each word. With line times only, word timing is split by word length.'],
        ['What opens the ASS output?', 'Aegisub (to edit), VLC / MPC-HC (to watch with the music), ffmpeg or tMediaKit to render a video.'],
        ['Is Aegisub word timing kept?', 'Yes. Aegisub \\k, \\kf and \\ko tags become word timing.'],
      ],
      cta: 'The desktop app also reads KaraFun and Sayatoo karaoke files and renders full karaoke MP4 videos.',
    },
  },
  {
    slug: 'cat-nhac', slugEn: 'audio-cutter', topic: 'audio', icon: 'scissors', js: 'cut',
    vi: {
      name: 'Cắt nhạc',
      title: 'Cắt nhạc online, cắt MP3 làm nhạc chuông, fade | tMediaKit',
      desc: 'Cắt MP3, M4A, WAV, FLAC trên trình duyệt: kéo chọn đoạn trên dạng sóng, nghe thử, thêm fade, tăng âm lượng rồi tải về. Không tải file lên.',
      h1: 'Cắt nhạc online, cắt MP3 làm nhạc chuông',
      lead: 'Mở file nhạc, kéo chuột trên dạng sóng để chọn đoạn, nghe thử, thêm fade rồi tải đoạn đã cắt (WAV).',
      steps: ['Bấm Chọn file nhạc (MP3, M4A, WAV, FLAC, OGG hoặc video).', 'Kéo chuột trên dạng sóng để chọn đoạn; ô Bắt đầu / Kết thúc để chỉnh chính xác.', 'Nghe thử đoạn chọn, chọn số giây fade vào / ra.', 'Bấm Tải đoạn đã cắt.'],
      faq: [
        ['Sao kết quả là WAV mà không phải MP3?', 'Trình duyệt mã hóa WAV nhanh và không mất chất lượng. Cần MP3, M4A, FLAC, OGG hay chuẩn hóa âm lượng, giảm ồn, cắt hàng loạt: dùng tAud trong tMediaKit bản máy tính.'],
        ['Làm nhạc chuông iPhone?', 'Dùng công cụ Làm nhạc chuông iPhone: chọn đoạn tối đa 30 giây, fade rồi tải thẳng file .m4r.'],
        ['File có bị tải lên mạng không?', 'Không, mọi xử lý chạy trên trình duyệt của bạn.'],
      ],
      cta: 'tAud bản máy tính: cắt / ghép, chuẩn hóa -16 LUFS, giảm ồn, đổi tốc độ / tông, lưu MP3 / M4A / FLAC, chuyển hàng loạt.',
    },
    en: {
      name: 'Audio cutter',
      title: 'Cut audio online: trim MP3 for ringtones, add fades | tMediaKit',
      desc: 'Trim MP3, M4A, WAV and FLAC in your browser: drag on the waveform, preview, add fade in / out, boost volume and download. Nothing is uploaded.',
      h1: 'Cut audio online, trim MP3 for ringtones',
      lead: 'Open an audio file, drag on the waveform to select, preview, add fades and download the cut (WAV).',
      steps: ['Click Choose audio file (MP3, M4A, WAV, FLAC, OGG or a video).', 'Drag on the waveform to select; fine-tune Start / End.', 'Preview the selection and choose fade-in / fade-out seconds.', 'Click Download cut.'],
      faq: [
        ['Why WAV and not MP3?', 'Browsers encode WAV quickly and losslessly. For MP3, M4A, FLAC, OGG, loudness normalization, noise reduction or batch work use tAud in tMediaKit for desktop.'],
        ['iPhone ringtone?', 'Use the iPhone ringtone maker: pick up to 30 seconds, add fades and download an .m4r directly.'],
        ['Is my file uploaded?', 'No, everything runs in your browser.'],
      ],
      cta: 'tAud for desktop: cut / join, -16 LUFS normalization, noise reduction, speed / pitch, MP3 / M4A / FLAC export, batch conversion.',
    },
  },
  {
    slug: 'doi-dinh-dang-anh', slugEn: 'image-converter', topic: 'anh', icon: 'image', js: 'img',
    vi: {
      name: 'Đổi định dạng ảnh',
      title: 'Đổi định dạng ảnh JPG, PNG, WebP, thu nhỏ, xoay | tMediaKit',
      desc: 'Chuyển ảnh sang JPG, PNG, WebP, thu nhỏ, nén dung lượng, xoay ảnh – nhiều ảnh một lúc, ngay trên trình duyệt, không tải ảnh lên máy chủ.',
      h1: 'Đổi định dạng & kích thước ảnh online',
      lead: 'Chọn một hoặc nhiều ảnh, chọn định dạng (JPG, PNG, WebP), chất lượng, cạnh dài tối đa và hướng xoay – tải về từng ảnh hoặc tất cả.',
      steps: ['Bấm Chọn ảnh (chọn được nhiều ảnh).', 'Chọn định dạng, chất lượng, kích thước và xoay.', 'Bấm Xử lý, xem dung lượng trước / sau rồi tải về.'],
      faq: [
        ['Có đổi được ảnh HEIC của iPhone không?', 'Trình duyệt Safari đọc được HEIC; Chrome / Edge thì chưa. tPix trong tMediaKit bản máy tính đọc HEIC, AVIF, RAW máy ảnh trên mọi máy.'],
        ['WebP có nhẹ hơn JPG không?', 'Thường nhẹ hơn 25–35% với cùng chất lượng; hầu hết trình duyệt và mạng xã hội đã hỗ trợ WebP.'],
        ['Ảnh có bị tải lên mạng không?', 'Không, ảnh được xử lý ngay trên máy bạn.'],
      ],
      cta: 'tPix bản máy tính: xem ảnh tức thì, cắt theo tỉ lệ, chỉnh màu, HEIC / RAW / AVIF, xử lý cả thư mục.',
    },
    en: {
      name: 'Image converter',
      title: 'Convert images to JPG, PNG, WebP, resize, rotate | tMediaKit',
      desc: 'Convert images to JPG, PNG or WebP, resize, compress and rotate – many at once, in your browser, without uploading.',
      h1: 'Convert & resize images online',
      lead: 'Pick one or more images, choose a format (JPG, PNG, WebP), quality, maximum long edge and rotation – download each image or all of them.',
      steps: ['Click Choose images (multi-select).', 'Pick format, quality, size and rotation.', 'Click Process, compare sizes and download.'],
      faq: [
        ['Can it convert iPhone HEIC?', 'Safari can read HEIC; Chrome / Edge cannot yet. tPix in tMediaKit for desktop reads HEIC, AVIF and camera RAW on any computer.'],
        ['Is WebP smaller than JPG?', 'Usually 25–35% smaller at the same quality; most browsers and social networks support it.'],
        ['Are my images uploaded?', 'No, they are processed on your computer.'],
      ],
      cta: 'tPix for desktop: instant viewing, crop to ratio, color edits, HEIC / RAW / AVIF, whole-folder batches.',
    },
  },
  // ---- Đổi tông + dò tông / BPM (key.js, key-core.js, key-worker.js) ----
  {
    slug: 'doi-tone-bai-hat', slugEn: 'change-song-key', topic: 'karaoke', icon: 'sliders-horizontal', js: 'key',
    vi: {
      name: 'Đổi tông bài hát',
      title: 'Đổi tông bài hát online, dò tông & BPM, giữ tốc độ | tMediaKit',
      desc: 'Dò tông (C, Am…) và BPM bài hát, đổi tông ±6 nửa cung mà giữ tốc độ, chỉnh nhịp 0,8–1,2×, nghe thử, tải WAV. Chạy trên trình duyệt, không tải nhạc lên.',
      h1: 'Đổi tông bài hát online, dò tông và BPM',
      lead: 'Mở bài hát để biết tông (VD La thứ · Am) và nhịp BPM, rồi nâng / hạ tông theo nửa cung mà tốc độ giữ nguyên. Mỗi nửa cung là một phím đàn; nữ hát bài tone nam thường +5, nam hát bài tone nữ thường −5.',
      steps: ['Bấm Chọn bài hát (MP3, M4A, WAV, FLAC, OGG hoặc video).', 'Chờ vài giây: tông gốc và BPM hiện ở ô kết quả.', 'Kéo thanh Tông từ −6 tới +6 nửa cung (hoặc bấm Nữ hát bài nam +5 / Nam hát bài nữ −5); muốn chậm / nhanh hơn thì chọn Tốc độ.', 'Bấm Nghe thử – xem Tông mới; chưa vừa giọng thì đổi tiếp.', 'Bấm Tải WAV để lưu bản đã đổi tông.'],
      faq: [
        ['Nửa cung là gì, đổi bao nhiêu là vừa?', 'Nửa cung (semitone) là khoảng cách giữa hai phím đàn liền nhau, 12 nửa cung là một quãng tám. Đổi 1–3 nửa cung gần như không nhận ra; tới 5–6 nửa cung giọng ca sĩ gốc nghe rõ đã đổi. Hát thử điệp khúc: phải gào là cao quá, hạ dần từng nửa cung.'],
        ['Tone nam và tone nữ chênh nhau bao nhiêu?', 'Giọng nữ thường cao hơn giọng nam khoảng 4–7 nửa cung, nên khi đổi bài giữa hai giọng hay thử ±5 trước (nữ hát bài nam +5, nam hát bài nữ −5) rồi chỉnh thêm 1–2 nửa cung.'],
        ['Đổi tông có làm bài nhanh hay chậm đi không?', 'Không. Công cụ dùng phase vocoder giãn thời gian rồi đọc lại, nên cao độ đổi còn thời lượng giữ nguyên. Ô Tốc độ (0,8–1,2×) làm ngược lại: đổi nhịp mà giữ tông, tiện tập bài khó.'],
        ['Dò tông và BPM có chính xác không?', 'Tông được ước lượng bằng cách so phổ 12 cao độ của cả bài với hồ sơ trưởng / thứ Krumhansl–Kessler – đúng với đa số bài, nhưng bài chuyển giọng có thể nhầm sang giọng song song (C ↔ Am). BPM có thể ra một nửa hoặc gấp đôi nhịp thật; khi đó công cụ ghi thêm "hoặc …".'],
        ['Nhạc có bị tải lên mạng không?', 'Không. Giải mã, dò tông và đổi tông chạy ngay trên trình duyệt (Web Worker); file không rời khỏi máy.'],
        ['Muốn đổi tông bản beat không lời thì sao?', 'Công cụ đổi tông cả bài, gồm cả giọng ca sĩ. Cần beat: dùng tKar trong tMediaKit bản máy tính để tách giọng AI, đổi tông rồi xuất beat hoặc video karaoke MP4.'],
      ],
      cta: 'tKar bản máy tính: chọn Tông ±6 ngay khi soạn karaoke, tách giọng AI lấy beat, xuất beat đúng tông hoặc video karaoke MP4.',
    },
    en: {
      name: 'Change song key',
      title: 'Change song key online, detect key & BPM, keep tempo | tMediaKit',
      desc: 'Detect a song\'s key (C, Am…) and BPM, transpose ±6 semitones without changing speed, adjust tempo 0.8–1.2×, preview and download WAV. Runs in your browser.',
      h1: 'Change a song\'s key online, detect key and BPM',
      lead: 'Open a song to see its key (e.g. A minor · Am) and tempo in BPM, then shift the pitch by semitones while the speed stays the same. One semitone is one piano key; a female singer on a male-key song usually needs +5, a male singer on a female-key song −5.',
      steps: ['Click Choose song (MP3, M4A, WAV, FLAC, OGG or a video).', 'Wait a few seconds: the original key and BPM appear in the result boxes.', 'Drag Key from −6 to +6 semitones (or click Female singer +5 / Male singer −5); pick a Speed to slow down or speed up.', 'Click Preview and check the New key; adjust until it fits your voice.', 'Click Download WAV to save the transposed song.'],
      faq: [
        ['What is a semitone and how much should I shift?', 'A semitone is the step between two neighboring piano keys; 12 semitones make an octave. Shifts of 1–3 semitones are barely noticeable; at 5–6 the original singer clearly sounds different. Sing the chorus: if you have to shout, lower one semitone at a time.'],
        ['How far apart are male and female keys?', 'Female voices are usually 4–7 semitones higher than male voices, so when swapping a song between voices start with ±5 (female singer on a male song +5, male singer on a female song −5) and fine-tune by 1–2.'],
        ['Does changing the key change the speed?', 'No. The tool time-stretches with a phase vocoder and resamples, so the pitch changes while the duration stays the same. Speed (0.8–1.2×) does the opposite: it changes tempo and keeps the key – handy for practicing.'],
        ['How accurate are key and BPM detection?', 'The key is estimated by matching the song\'s 12-pitch-class profile against the Krumhansl–Kessler major / minor profiles – right for most songs, but songs that modulate may be read as the relative key (C ↔ Am). BPM may come out at half or double the real tempo; the tool then shows "or …".'],
        ['Is my music uploaded?', 'No. Decoding, key detection and pitch shifting run in your browser (Web Worker); the file never leaves your computer.'],
        ['Can I transpose an instrumental (no vocals)?', 'This tool shifts the whole song, vocals included. For a backing track use tKar in tMediaKit for desktop: AI vocal removal, key change and backing-track or karaoke MP4 export.'],
      ],
      cta: 'tKar for desktop: set Key ±6 while making karaoke, remove vocals with AI, export a backing track in your key or a karaoke MP4.',
    },
  },
  // ---- Làm nhạc chuông iPhone .m4r (ring.js, m4r-core.js) ----
  {
    slug: 'tao-nhac-chuong-iphone', slugEn: 'iphone-ringtone-maker', topic: 'audio', icon: 'smartphone', js: 'ring',
    vi: {
      name: 'Làm nhạc chuông iPhone',
      title: 'Tạo nhạc chuông iPhone M4R online từ MP3, miễn phí | tMediaKit',
      desc: 'Chọn đoạn tối đa 30 giây từ MP3, M4A, WAV, thêm fade, chuẩn hóa âm lượng rồi tải nhạc chuông .m4r cho iPhone ngay trên trình duyệt. Không tải file lên.',
      h1: 'Tạo nhạc chuông iPhone (M4R) online',
      lead: 'Nhạc chuông iPhone là file AAC đuôi .m4r, dài tối đa 30 giây (âm báo 40 giây). Mở bài hát, công cụ tự gợi ý đoạn sôi động nhất; chỉnh đoạn, thêm fade rồi tải .m4r và chép vào iPhone.',
      steps: ['Bấm Chọn bài hát (MP3, M4A, WAV, FLAC, OGG hoặc video).', 'Công cụ tự chọn 30 giây sôi động nhất; kéo trên dạng sóng hoặc sửa ô Bắt đầu / Kết thúc để chọn lại.', 'Chọn fade vào / ra, bật Chuẩn hóa âm lượng, nghe thử đoạn chọn.', 'Bấm Tải nhạc chuông .m4r.', 'Chép vào iPhone: Finder (Mac) hoặc Apple Devices / iTunes (Windows), kéo file vào thiết bị; hoặc lưu vào Tệp rồi nhập bằng GarageBand › Chia sẻ › Nhạc chuông.'],
      faq: [
        ['Nhạc chuông iPhone dài tối đa bao lâu?', 'Nhạc chuông tối đa 30 giây, âm báo (tin nhắn, lời nhắc) tối đa 40 giây. Dài hơn, iPhone không hiện file trong danh sách – nên ô Độ dài tối đa mặc định là 30 giây.'],
        ['Cách đưa file .m4r vào iPhone?', 'Mac: cắm iPhone, mở Finder, kéo file .m4r vào iPhone ở thanh bên. Windows: mở Apple Devices (hoặc iTunes), kéo file vào thiết bị. Không có máy tính: lưu .m4r vào ứng dụng Tệp, mở GarageBand, nhập file vào một bản thu, rồi Chia sẻ › Nhạc chuông. Sau đó vào Cài đặt › Âm thanh & cảm ứng › Nhạc chuông để chọn.'],
        ['Sao trình duyệt của tôi chỉ tải được WAV?', 'Tạo .m4r cần trình duyệt mã hóa AAC qua WebCodecs (Chrome, Edge, Opera, Safari bản mới). Firefox hiện chưa có bộ mã hóa AAC: tải WAV rồi đổi sang M4R bằng tAud của tMediaKit bản máy tính, hoặc mở trang này bằng Chrome / Edge.'],
        ['File .m4r có khác .m4a không?', 'Cùng định dạng: âm thanh AAC trong vỏ MP4. Đuôi .m4r chỉ để iPhone / iTunes nhận là nhạc chuông – đổi tên .m4a ngắn dưới 30 giây thành .m4r cũng dùng được.'],
        ['Nhạc có bị tải lên mạng không?', 'Không. Cắt, fade, mã hóa AAC và ghép file đều chạy ngay trên trình duyệt; file không rời khỏi máy.'],
      ],
      cta: 'tAud bản máy tính: cắt chính xác trên dạng sóng, chuẩn hóa -16 LUFS, giảm ồn, lưu M4A / M4R / MP3 / FLAC, làm nhạc chuông hàng loạt.',
    },
    en: {
      name: 'iPhone ringtone maker',
      title: 'iPhone ringtone maker: MP3 to M4R online, free | tMediaKit',
      desc: 'Pick up to 30 seconds of an MP3, M4A or WAV, add fades, normalize the volume and download an .m4r iPhone ringtone right in your browser. Nothing is uploaded.',
      h1: 'Make an iPhone ringtone (M4R) online',
      lead: 'An iPhone ringtone is an AAC file with the .m4r extension, at most 30 seconds long (40 seconds for alert tones). Open a song, the tool suggests its most energetic part; adjust it, add fades, download the .m4r and copy it to your iPhone.',
      steps: ['Click Choose song (MP3, M4A, WAV, FLAC, OGG or a video).', 'The tool selects the most energetic 30 seconds; drag on the waveform or edit Start / End to change it.', 'Set fade in / out, keep Normalize volume on and preview the selection.', 'Click Download ringtone .m4r.', 'Copy it to your iPhone: Finder (Mac) or Apple Devices / iTunes (Windows) – drag the file onto the device; or save it to Files and import it with GarageBand › Share › Ringtone.'],
      faq: [
        ['How long can an iPhone ringtone be?', 'Ringtones can be up to 30 seconds and alert tones (messages, reminders) up to 40 seconds. Longer files do not show up on the iPhone, so Max length defaults to 30 seconds.'],
        ['How do I put the .m4r file on my iPhone?', 'Mac: connect the iPhone, open Finder and drag the .m4r onto the iPhone in the sidebar. Windows: open Apple Devices (or iTunes) and drag the file onto the device. Without a computer: save the .m4r to Files, open GarageBand, import it into a project, then Share › Ringtone. Pick it in Settings › Sounds & Haptics › Ringtone.'],
        ['Why can my browser only download WAV?', 'Making .m4r needs AAC encoding through WebCodecs (Chrome, Edge, Opera, recent Safari). Firefox has no AAC encoder yet: download the WAV and convert it to M4R with tAud in tMediaKit for desktop, or open this page in Chrome / Edge.'],
        ['Is .m4r different from .m4a?', 'Same format: AAC audio in an MP4 container. The .m4r extension just tells the iPhone / iTunes it is a ringtone – renaming a short .m4a (under 30 s) to .m4r also works.'],
        ['Is my music uploaded?', 'No. Cutting, fades, AAC encoding and muxing all run in your browser; the file never leaves your computer.'],
      ],
      cta: 'tAud for desktop: precise waveform cutting, -16 LUFS normalization, noise reduction, M4A / M4R / MP3 / FLAC export, batch ringtones.',
    },
  },
  // ---- Đo âm lượng LUFS + Chỉnh phụ đề (answer: trả lời nhanh dưới H1 · s: mục nội dung như bài viết – toolSec) ----
  {
    slug: 'do-am-luong-lufs', slugEn: 'lufs-meter', topic: 'audio', icon: 'gauge', js: 'lufs',
    vi: {
      name: 'Đo âm lượng LUFS',
      title: 'Đo LUFS online: Integrated, True Peak, LRA – EBU R128 | tMediaKit',
      desc: 'Đo LUFS, True Peak, LRA theo ITU-R BS.1770 / EBU R128 trên trình duyệt, so với mức của Spotify, YouTube, Apple Music, podcast, TV. Không tải file lên.',
      h1: 'Đo âm lượng LUFS, True Peak và LRA online',
      answer: 'LUFS là đơn vị đo độ lớn cảm nhận theo chuẩn ITU-R BS.1770. Spotify, YouTube, TikTok đưa nhạc về khoảng −14 LUFS, Apple Music và podcast −16, truyền hình châu Âu −23. Thả file vào đây để biết Integrated, True Peak, LRA và cần tăng hay giảm bao nhiêu dB cho từng nơi đăng.',
      lead: 'Chọn file nhạc, podcast hoặc video – công cụ đo Integrated LUFS, Short-term, Momentary, LRA, True Peak và so với mức đích của từng nền tảng. File không rời khỏi máy.',
      steps: ['Bấm Chọn file âm thanh / video (MP3, M4A, WAV, FLAC, OGG, MP4…) hoặc kéo thả file vào khung.', 'Chờ đo xong (file dài vài phút chỉ mất vài giây, trình duyệt không bị đơ).', 'Xem Integrated, True Peak, LRA và biểu đồ âm lượng theo thời gian.', 'Đọc bảng nền tảng: cột Cần chỉnh cho biết phải tăng / giảm bao nhiêu dB; đỏ là cần limiter để đỉnh không vượt trần.'],
      s: [
        ['LUFS, True Peak, LRA là gì?', { def: [
          ['Integrated (LUFS)', 'Độ lớn trung bình cả bài theo ITU-R BS.1770-4: lọc K mô phỏng tai người, khối 400 ms, bỏ đoạn lặng (cổng −70 LUFS và −10 LU). Đây là con số các nền tảng dùng để chuẩn hóa.'],
          ['Short-term / Momentary', 'Độ lớn trong cửa sổ 3 giây / 0,4 giây – cho biết đoạn to nhất của bài.'],
          ['LRA (LU)', 'Dải âm lượng theo EBU Tech 3342: khoảng cách giữa phân vị 10% và 95% của độ lớn short-term. Nhạc pop nén mạnh 3–6 LU, nhạc cổ điển, phim 10–20 LU.'],
          ['True Peak (dBTP)', 'Đỉnh thật giữa các mẫu, đo bằng nội suy 4 lần. Trên −1 dBTP thì khi nền tảng nén sang AAC / Opus dễ bị méo (clipping).'],
        ] }],
        ['Mức âm lượng đích của từng nền tảng', { table: [
          ['Nơi đăng', 'Mức đích', 'Đỉnh tối đa', 'Ghi chú'],
          ['Spotify, YouTube, TikTok', '−14 LUFS', '−1 dBTP', 'To hơn thì bị giảm; nhỏ hơn thường giữ nguyên'],
          ['Amazon Music', '−14 LUFS', '−2 dBTP', ''],
          ['Apple Music', '−16 LUFS', '−1 dBTP', 'Sound Check'],
          ['Podcast', '−16 LUFS', '−1 dBTP', 'Mono có thể −19 LUFS'],
          ['Truyền hình châu Âu (EBU R128)', '−23 LUFS', '−1 dBTP', 'Dung sai ±0,5 LU (±1 LU với chương trình trực tiếp)'],
          ['Truyền hình Mỹ (ATSC A/85)', '−24 LKFS', '−2 dBTP', 'LKFS = LUFS'],
        ] }, { tip: 'Đừng cố đẩy thật to: nền tảng sẽ tự giảm bài to hơn mức đích, chỉ còn lại méo do nén quá tay.' }],
        ['Kết quả đo có chuẩn không?', 'Công cụ tính đúng theo ITU-R BS.1770-4 và EBU R128 (trọng số kênh vòm 1,41, bỏ kênh LFE của 5.1). Đã kiểm thử với ffmpeg ebur128 trên tín hiệu mẫu: Integrated lệch không quá 0,2 LU, LRA không quá 1 LU. Trình duyệt có thể đổi tần số lấy mẫu khi giải mã nên True Peak có thể lệch vài phần mười dB.'],
      ],
      faq: [
        ['Nhạc của tôi nên ở mức bao nhiêu LUFS?', 'Đăng Spotify, YouTube, TikTok: khoảng −14 LUFS, True Peak không quá −1 dBTP. Apple Music và podcast: −16 LUFS. Video cho truyền hình: −23 LUFS (EBU R128) hoặc −24 LKFS (Mỹ).'],
        ['LUFS khác dB, dBFS thế nào?', 'dBFS đo biên độ tín hiệu so với mức tối đa (đỉnh); LUFS đo độ lớn cảm nhận, có lọc theo tai người và lấy trung bình theo thời gian. Hai bài cùng đỉnh 0 dBFS có thể chênh nhau 10 LUFS.'],
        ['Đo xong làm sao chỉnh cho đúng mức?', 'Cột Cần chỉnh cho biết số dB phải tăng / giảm. tAud trong tMediaKit bản máy tính có Chuẩn hóa âm lượng theo nơi đăng: đo 2 lượt rồi chỉnh tuyến tính, giữ đỉnh dưới −1 dBTP, chạy hàng loạt.'],
        ['File có bị tải lên mạng không?', 'Không. File được giải mã và đo ngay trên trình duyệt của bạn (Web Worker), không gửi đi đâu.'],
        ['Vì sao Integrated là −∞?', 'File ngắn hơn 0,4 giây hoặc gần như im lặng (dưới −70 LUFS) thì không có khối nào qua cổng đo.'],
      ],
      cta: 'tAud bản máy tính: Chuẩn hóa âm lượng theo nơi đăng (YouTube / Spotify −14, Apple Music / Podcast −16, EBU R128 −23 LUFS, đỉnh −1 dBTP), giảm ồn, xuất MP3 / M4A / FLAC hàng loạt.',
    },
    en: {
      name: 'LUFS loudness meter',
      title: 'LUFS meter online: Integrated, True Peak, LRA | tMediaKit',
      desc: 'Measure integrated LUFS, True Peak and LRA per ITU-R BS.1770 / EBU R128 in your browser and compare with Spotify, YouTube, Apple Music, podcast and TV targets.',
      h1: 'Online LUFS meter: loudness, True Peak and LRA',
      answer: 'LUFS is the unit of perceived loudness defined by ITU-R BS.1770. Spotify, YouTube and TikTok normalize to about −14 LUFS, Apple Music and podcasts to −16, European TV to −23. Drop a file here to see Integrated loudness, True Peak, LRA and the gain each platform needs.',
      lead: 'Choose a song, podcast or video – the meter reports Integrated LUFS, Short-term, Momentary, LRA and True Peak, and compares them with each platform target. Your file never leaves your computer.',
      steps: ['Click Choose audio / video file (MP3, M4A, WAV, FLAC, OGG, MP4…) or drop a file on the box.', 'Wait for the measurement (a few seconds for a song; the page stays responsive).', 'Read Integrated, True Peak, LRA and the loudness-over-time chart.', 'Check the platform table: Gain tells you how many dB to add or remove; red means you need a limiter to stay under the ceiling.'],
      s: [
        ['What are LUFS, True Peak and LRA?', { def: [
          ['Integrated (LUFS)', 'Average loudness of the whole programme per ITU-R BS.1770-4: K-weighting that models the ear, 400 ms blocks, silence gated out (−70 LUFS absolute, −10 LU relative). Platforms normalize on this number.'],
          ['Short-term / Momentary', 'Loudness over a 3 s / 0.4 s window – shows the loudest passages.'],
          ['LRA (LU)', 'Loudness range per EBU Tech 3342: distance between the 10th and 95th percentile of short-term loudness. Heavily compressed pop 3–6 LU, classical and film 10–20 LU.'],
          ['True Peak (dBTP)', 'The real inter-sample peak, measured with 4× oversampling. Above −1 dBTP, AAC / Opus encoding on the platform can clip.'],
        ] }],
        ['Loudness targets by platform', { table: [
          ['Platform', 'Target', 'Peak ceiling', 'Notes'],
          ['Spotify, YouTube, TikTok', '−14 LUFS', '−1 dBTP', 'Louder tracks are turned down; quieter ones are usually left alone'],
          ['Amazon Music', '−14 LUFS', '−2 dBTP', ''],
          ['Apple Music', '−16 LUFS', '−1 dBTP', 'Sound Check'],
          ['Podcasts', '−16 LUFS', '−1 dBTP', 'Mono may use −19 LUFS'],
          ['European TV (EBU R128)', '−23 LUFS', '−1 dBTP', '±0.5 LU tolerance (±1 LU for live)'],
          ['US TV (ATSC A/85)', '−24 LKFS', '−2 dBTP', 'LKFS = LUFS'],
        ] }, { tip: 'Do not chase extra loudness: platforms turn loud masters down, and only the over-compression remains.' }],
        ['How accurate is it?', 'The meter implements ITU-R BS.1770-4 and EBU R128 (surround channels weighted 1.41, the 5.1 LFE excluded). It is tested against ffmpeg ebur128 on reference signals: Integrated within 0.2 LU, LRA within 1 LU. Browsers may resample while decoding, so True Peak can differ by a few tenths of a dB.'],
      ],
      faq: [
        ['What LUFS should my music be?', 'Spotify, YouTube, TikTok: around −14 LUFS with True Peak at or below −1 dBTP. Apple Music and podcasts: −16 LUFS. Broadcast: −23 LUFS (EBU R128) or −24 LKFS (US).'],
        ['How is LUFS different from dB or dBFS?', 'dBFS measures signal amplitude against full scale (peaks); LUFS measures perceived loudness, weighted like the ear and averaged over time. Two tracks peaking at 0 dBFS can be 10 LUFS apart.'],
        ['How do I fix the loudness after measuring?', 'The Gain column tells you how many dB to change. tAud in tMediaKit for desktop has Normalize loudness for a platform: two-pass, linear gain, peaks kept under −1 dBTP, batch processing.'],
        ['Is my file uploaded?', 'No. It is decoded and measured in your browser (Web Worker) and never sent anywhere.'],
        ['Why is Integrated −∞?', 'The file is shorter than 0.4 s or nearly silent (below −70 LUFS), so no block passes the gate.'],
      ],
      cta: 'tAud for desktop: normalize loudness for a platform (YouTube / Spotify −14, Apple Music / podcast −16, EBU R128 −23 LUFS, −1 dBTP peak), noise reduction, batch MP3 / M4A / FLAC export.',
    },
  },
  {
    slug: 'chinh-phu-de-srt', slugEn: 'subtitle-shift-converter', topic: 'video', icon: 'captions', js: 'sub',
    vi: {
      name: 'Chỉnh phụ đề SRT',
      title: 'Chỉnh giờ phụ đề SRT, đổi SRT sang VTT, ASS online | tMediaKit',
      desc: 'Dời giờ phụ đề lệch tiếng, đồng bộ 2 điểm, đổi 23,976 ↔ 25 fps, chuyển SRT, VTT, ASS và kiểm tra CPS, độ dài dòng, chồng lấn – ngay trên trình duyệt.',
      h1: 'Chỉnh giờ phụ đề SRT, VTT, ASS online',
      answer: 'Phụ đề lệch đều thì dời cả file thêm hoặc bớt vài trăm mili giây; càng về sau càng lệch thì đồng bộ 2 điểm (câu đầu và câu cuối) hoặc đổi fps 23,976 ↔ 25. Công cụ còn chuyển SRT, VTT, ASS và kiểm tra tốc độ đọc, độ dài dòng, chồng lấn rồi tự sửa.',
      lead: 'Mở hoặc dán phụ đề SRT, WebVTT, ASS / SSA: dời giờ, đồng bộ 2 điểm, đổi fps, kiểm tra lỗi theo chuẩn phụ đề phổ biến, tự sửa rồi tải về định dạng cần.',
      steps: ['Bấm Mở phụ đề (.srt, .vtt, .ass, .ssa) hoặc dán nội dung vào ô bên trái.', 'Lệch đều: nhập số mili giây ở Dời giờ (âm = hiện sớm hơn) rồi Áp dụng; chỉ lệch từ một đoạn thì đặt Từ câu số.', 'Càng về sau càng lệch: ở Đồng bộ 2 điểm nhập giờ đúng của một câu đầu và một câu cuối, hoặc chọn đổi fps.', 'Bấm Kiểm tra để xem lỗi (CPS, dòng dài, quá ngắn, chồng lấn…), Tự sửa nếu cần.', 'Chọn SRT, VTT hoặc ASS rồi Tải phụ đề.'],
      s: [
        ['Phụ đề lệch: chọn cách sửa nào?', { table: [
          ['Hiện tượng', 'Cách sửa'],
          ['Cả phim sớm / muộn như nhau', 'Dời giờ: ± mili giây cho mọi câu'],
          ['Đúng ở đầu, lệch từ một đoạn (bản cắt quảng cáo)', 'Dời giờ từ câu số đó trở đi'],
          ['Lệch tăng dần theo thời gian', 'Đồng bộ 2 điểm, hoặc đổi fps 23,976 ↔ 25 (bản PAL nhanh hơn 4%)'],
        ] }],
        ['Tiêu chí kiểm tra chất lượng phụ đề', [
          'Tốc độ đọc: không quá 20 ký tự / giây với người lớn, 17 với trẻ em hoặc nội dung khó (đếm cả khoảng trắng).',
          'Mỗi dòng tối đa 42 ký tự, mỗi câu tối đa 2 dòng.',
          'Thời lượng mỗi câu từ 0,833 giây (5/6 giây) đến 7 giây.',
          'Giữa hai câu cách ít nhất 2 khung hình (80 ms ở 25 fps); không câu nào chồng lên câu sau.',
          { tip: 'Tự sửa chỉ kéo dài câu khi còn chỗ trước câu sau, cắt phần chồng lấn, gộp câu trùng chữ và ngắt dòng dài ở khoảng trắng gần giữa nhất – nên xem lại trước khi dùng.' },
        ]],
        ['Định dạng phụ đề', { def: [
          ['SRT', 'Phổ biến nhất: số thứ tự, giờ 00:00:01,000 --> 00:00:03,000, chữ. Hầu hết trình phát, YouTube, Facebook đọc được.'],
          ['WebVTT (.vtt)', 'Chuẩn phụ đề của web (thẻ <track> HTML5), giờ dùng dấu chấm, có thể đặt vị trí câu.'],
          ['ASS / SSA', 'Của Aegisub: kiểu chữ, màu, vị trí, hiệu ứng. Khi đổi sang SRT / VTT chỉ giữ nghiêng / đậm / gạch chân.'],
        ] }],
      ],
      faq: [
        ['Phụ đề càng về cuối càng lệch thì làm sao?', 'Do phụ đề làm cho bản có tốc độ khung hình khác (23,976 với 25 fps). Chọn đổi fps, hoặc dùng Đồng bộ 2 điểm: nhập giờ đúng của một câu gần đầu và một câu gần cuối, công cụ co giãn đều mọi câu ở giữa.'],
        ['Phụ đề tiếng Việt bị lỗi font?', 'Bản web chỉ đọc UTF-8 (có hoặc không BOM) và UTF-16. File lưu bằng bảng mã cũ (Windows-1258, TCVN3, VNI) sẽ báo cảnh báo – mở bằng tMediaKit bản máy tính để đổi bảng mã, hoặc lưu lại dạng UTF-8 trong Notepad.'],
        ['CPS là gì, nên để 17 hay 20?', 'CPS là số ký tự mỗi giây người xem phải đọc. 20 CPS hợp với phim cho người lớn, 17 CPS cho trẻ em hoặc nội dung nhiều thuật ngữ.'],
        ['Phụ đề có bị tải lên máy chủ không?', 'Không. Mọi xử lý chạy trên trình duyệt của bạn.'],
      ],
      cta: 'tVid bản máy tính: tạo phụ đề tự động bằng nhận dạng giọng nói ngay trên máy, phụ đề song ngữ, sửa trên dòng thời gian, chèn cứng vào MP4.',
    },
    en: {
      name: 'Subtitle shifter & converter',
      title: 'Shift & sync subtitles, convert SRT to VTT, ASS | tMediaKit',
      desc: 'Shift out-of-sync subtitles, two-point sync, 23.976 ↔ 25 fps, convert SRT, VTT and ASS, and check CPS, line length and overlaps – right in your browser.',
      h1: 'Shift, sync and convert subtitles online',
      answer: 'If subtitles are off by a constant amount, shift every cue by a few hundred milliseconds; if the drift grows over time, use two-point sync (an early and a late cue) or convert 23.976 ↔ 25 fps. The tool also converts SRT, VTT and ASS and checks reading speed, line length and overlaps, with auto-fix.',
      lead: 'Open or paste SRT, WebVTT or ASS / SSA subtitles: shift, two-point sync, change fps, check against common subtitle guidelines, auto-fix, then download in the format you need.',
      steps: ['Click Open subtitles (.srt, .vtt, .ass, .ssa) or paste them on the left.', 'Constant offset: enter milliseconds in Shift (negative = earlier) and Apply; to shift only from some point, set From cue.', 'Drift that grows: in Two-point sync enter the correct time of an early and a late cue, or convert fps.', 'Click Check to list issues (CPS, long lines, too short, overlaps…), then Auto-fix if needed.', 'Choose SRT, VTT or ASS and click Download subtitles.'],
      s: [
        ['Out of sync: which fix?', { table: [
          ['Symptom', 'Fix'],
          ['Everything early / late by the same amount', 'Shift: ± milliseconds for every cue'],
          ['Correct at first, off from some point (cut version)', 'Shift from that cue onward'],
          ['Drift grows over time', 'Two-point sync, or 23.976 ↔ 25 fps (PAL runs 4% faster)'],
        ] }],
        ['Subtitle quality checks', [
          'Reading speed: at most 20 characters per second for adults, 17 for children or dense content (spaces count).',
          'At most 42 characters per line and 2 lines per cue.',
          'Each cue lasts between 0.833 s (5/6 s) and 7 s.',
          'At least 2 frames between cues (80 ms at 25 fps); no cue overlaps the next.',
          { tip: 'Auto-fix only extends cues when there is room before the next one, trims overlaps, merges duplicate cues and wraps long lines at the space nearest the middle – review before publishing.' },
        ]],
        ['Subtitle formats', { def: [
          ['SRT', 'The most common: index, 00:00:01,000 --> 00:00:03,000, text. Read by almost every player, YouTube and Facebook.'],
          ['WebVTT (.vtt)', 'The web subtitle standard (HTML5 <track>), dot before milliseconds, optional cue positioning.'],
          ['ASS / SSA', 'Aegisub format: styles, colors, positions, effects. Converting to SRT / VTT keeps only italic / bold / underline.'],
        ] }],
      ],
      faq: [
        ['Subtitles drift more and more toward the end?', 'They were timed for a different frame rate (23.976 vs 25 fps). Convert fps, or use Two-point sync: enter the right time of a cue near the start and one near the end, and every cue in between is stretched evenly.'],
        ['Accented characters look broken?', 'The web tool reads UTF-8 (with or without BOM) and UTF-16. Files in legacy code pages show a warning – re-save as UTF-8, or use tMediaKit for desktop, which converts Vietnamese legacy encodings.'],
        ['What is CPS – 17 or 20?', 'Characters per second the viewer must read. 20 CPS suits adult programmes, 17 CPS children or technical content.'],
        ['Are my subtitles uploaded?', 'No. Everything runs in your browser.'],
      ],
      cta: 'tVid for desktop: automatic on-device speech-to-text subtitles, bilingual subtitles, timeline editing, burn-in to MP4.',
    },
  },
];
export const SLUGS = TOOLS.map((x) => x.slug);

export const T = {
  vi: {
    lang: 'vi', sub: 'Video · Karaoke · Audio · Ảnh',
    title: 'tMediaKit – Làm karaoke, cắt nhạc, đổi ảnh online, dựng video',
    desc: 'Làm karaoke, đổi LRC sang ASS, cắt nhạc, đổi ảnh trên trình duyệt – miễn phí, không tải file lên. Bản Windows: dựng video, karaoke, audio, ảnh.',
    h1: 'Công cụ video, karaoke, audio, ảnh', lead: 'Các công cụ chạy ngay trên trình duyệt, miễn phí, file của bạn không rời khỏi máy. Cần làm nhiều hơn? Tải tMediaKit bản máy tính.',
    toolsH: 'Công cụ online', open: 'Mở công cụ', howH: 'Cách dùng', faqH: 'Câu hỏi thường gặp',
    deskH: 'tMediaKit bản máy tính (Windows)', deskBtn: 'Tải tMediaKit miễn phí', deskNote: 'Windows 10/11 64-bit, chạy luôn không cần cài.', about: 'Giới thiệu tMediaKit',
    desk: ['tVid – dựng video: cắt ghép, chữ, phụ đề tự động, nhạc nền, khung TikTok 9:16, nhập EDL từ Premiere / DaVinci / Vegas.', 'tKar – karaoke: tách giọng, tự canh lời từng chữ, đổi tông, xuất MP4 karaoke.', 'tAud – audio: sửa trên dạng sóng, chuẩn hóa âm lượng, giảm ồn, đổi tốc độ / tông, chuyển hàng loạt.', 'tPix – ảnh: xem tức thì, cắt, xoay, chỉnh màu, HEIC / RAW, xử lý hàng loạt.'],
    rights: 'Chỉ dùng nhạc, lời, hình ảnh bạn sở hữu hoặc được phép sử dụng.', local: 'Xử lý ngay trên trình duyệt – không tải file lên máy chủ.',
    theme: 'Giao diện sáng / tối', langBtn: 'English', blog: 'Blog – hướng dẫn', privacy: 'Quyền riêng tư', terms: 'Điều khoản', home: 'Tất cả công cụ',
    ogAlt: 'tMediaKit – công cụ video, karaoke, audio, ảnh của tinsoftware', nfH: 'Không tìm thấy trang', nfLead: 'Đường dẫn này không có hoặc đã đổi. Mở một công cụ bên dưới hoặc xem Blog – hướng dẫn.',
    faq: [
      ['tMediaKit web có miễn phí không?', 'Có. Các công cụ trên trang này miễn phí, không cần tài khoản.'],
      ['File của tôi có bị tải lên máy chủ không?', 'Không. Nhạc, lời, ảnh được xử lý ngay trên trình duyệt của bạn.'],
      ['Bản web khác gì bản máy tính?', 'Bản web gồm các công cụ nhanh. Bản máy tính tMediaKit dựng video nhiều track, tự canh lời karaoke bằng AI, xuất video MP4, sửa audio nâng cao và xử lý ảnh hàng loạt.'],
    ],
  },
  en: {
    lang: 'en', sub: 'Video · Karaoke · Audio · Images',
    title: 'tMediaKit – Online karaoke maker, audio cutter & video editor',
    desc: 'Make karaoke, convert LRC to ASS, cut audio, convert images in your browser – free, no upload. Windows app: video editing, karaoke, audio, images.',
    h1: 'Video, karaoke, audio & image tools', lead: 'These tools run in your browser, free, and your files never leave your computer. Need more? Get tMediaKit for desktop.',
    toolsH: 'Online tools', open: 'Open tool', howH: 'How to use', faqH: 'FAQ',
    deskH: 'tMediaKit for desktop (Windows)', deskBtn: 'Download tMediaKit free', deskNote: 'Windows 10/11 64-bit, portable – no installer.', about: 'About tMediaKit',
    desk: ['tVid – video: cut, text, auto subtitles, music, 9:16 TikTok frames, EDL import from Premiere / DaVinci / Vegas.', 'tKar – karaoke: vocal removal, word-by-word auto-sync, key change, karaoke MP4 export.', 'tAud – audio: waveform editing, loudness normalization, noise reduction, speed / pitch, batch conversion.', 'tPix – images: instant viewer, crop, rotate, color, HEIC / RAW, batch processing.'],
    rights: 'Only use music, lyrics and images you own or have permission to use.', local: 'Runs in your browser – nothing is uploaded.',
    theme: 'Light / dark', langBtn: 'Tiếng Việt', blog: 'Blog – guides', privacy: 'Privacy', terms: 'Terms', home: 'All tools',
    ogAlt: 'tMediaKit – video, karaoke, audio and image tools by tinsoftware', nfH: 'Page not found', nfLead: 'This link does not exist or has moved. Open one of the tools below or browse the guides.',
    faq: [
      ['Is tMediaKit web free?', 'Yes. The tools on this site are free and need no account.'],
      ['Are my files uploaded?', 'No. Music, lyrics and images are processed in your browser.'],
      ['Web vs desktop?', 'The web has quick tools. tMediaKit for desktop adds multi-track video editing, AI karaoke auto-sync, MP4 export, advanced audio editing and batch image processing.'],
    ],
  },
};

/** chữ giao diện của từng công cụ (gửi cho JS trên trình duyệt qua <script type="application/json">) */
export const UI = {
  vi: {
    music: 'Chọn nhạc', lyrics: 'Mở lời', pasteLyrics: 'Dán lời bài hát – mỗi câu một dòng', start: 'Bắt đầu canh (Space)', stop: 'Dừng canh (Esc)',
    title: 'Tên bài', artist: 'Ca sĩ', dlAss: 'Tải ASS', dlLrc: 'Tải LRC', earlier: '−0,1 s', later: '+0,1 s',
    needMusic: 'Chọn nhạc trước.', needLyrics: 'Dán lời trước (mỗi câu một dòng).', tapping: 'Gõ Space khi bắt đầu hát câu %1 / %2. Esc để dừng.',
    synced: '%1 / %2 câu đã canh.', noTime: 'Lời chưa có thời gian – bấm Bắt đầu canh.',
    source: 'Nguồn', result: 'Kết quả', openFile: 'Mở file', convert: 'Chuyển đổi', download: 'Tải về', srcFmt: 'Định dạng nguồn', outFmt: 'Kết quả', auto: 'Tự nhận', plain: 'Lời thường',
    lines: '%1 dòng, %2 dòng có thời gian.', empty: 'Chưa có nội dung.',
    audio: 'Chọn file nhạc', play: 'Nghe đoạn chọn', pause: 'Dừng', from: 'Bắt đầu (giây)', to: 'Kết thúc (giây)', fadeIn: 'Fade vào (giây)', fadeOut: 'Fade ra (giây)', norm: 'Tăng âm lượng tối đa',
    cut: 'Tải đoạn đã cắt (WAV)', decoding: 'Đang đọc file…', badAudio: 'Trình duyệt không đọc được file này.', dragHint: 'Kéo chuột trên dạng sóng để chọn đoạn.',
    images: 'Chọn ảnh', format: 'Định dạng', quality: 'Chất lượng', size: 'Cạnh dài tối đa', keep: 'Giữ nguyên', rotate: 'Xoay', process: 'Xử lý', dlAll: 'Tải tất cả', badImg: 'Không đọc được ảnh (HEIC cần Safari hoặc bản máy tính).',
    // Đổi tông bài hát (key.js)
    keyOpen: 'Chọn bài hát', keyKey: 'Tông gốc', keyNewKey: 'Tông mới', keyBpm: 'Nhịp (BPM)', keyNewBpm: 'Nhịp mới', keySemi: 'Tông (nửa cung)', keyTempo: 'Tốc độ',
    keyUp: 'Nữ hát bài nam +5', keyDown: 'Nam hát bài nữ −5', keyReset: 'Về gốc', keyProcess: 'Đổi tông', keyPlay: 'Nghe thử', keyDl: 'Tải WAV',
    keyNotes: 'Đô|Đô thăng|Rê|Mi giáng|Mi|Fa|Fa thăng|Sol|La giáng|La|Si giáng|Si', keyMaj: 'trưởng', keyMin: 'thứ', keyOr: 'hoặc', keyLocale: 'vi',
    keyConf: 'độ khớp %1%', keyUnsure: 'chưa chắc – có thể là giọng song song', keyAnalyzing: 'Đang dò tông và nhịp…', keyReady: 'Chọn số nửa cung rồi bấm Nghe thử hoặc Tải WAV.',
    keyWorking: 'Đang đổi tông… %1%', keyDone: 'Xong sau %1 giây.', keyNeed: 'Chọn bài hát trước.',
    // Làm nhạc chuông iPhone (ring.js)
    ringOpen: 'Chọn bài hát', ringSuggest: 'Gợi ý đoạn sôi động', ringMax: 'Độ dài tối đa', ringTone: 'Nhạc chuông – 30 giây', ringAlert: 'Âm báo – 40 giây', ringBitrate: 'Chất lượng AAC',
    ringNorm: 'Chuẩn hóa âm lượng', ringDl: 'Tải nhạc chuông .m4r', ringDlWav: 'Tải WAV', ringOver30: 'quá 30 giây chỉ dùng được làm âm báo',
    ringEncoding: 'Đang mã hóa AAC…', ringDone: 'Đã tạo nhạc chuông %1 giây (%2 KB).', ringFail: 'Không mã hóa được AAC:',
    ringNoAac: 'Trình duyệt này chưa mã hóa được AAC (VD Firefox) nên chưa tạo được .m4r. Tải WAV rồi đổi sang M4R bằng tAud của tMediaKit bản máy tính, hoặc mở trang bằng Chrome / Edge / Safari mới.',
    // Đo âm lượng LUFS (lu…) · Chỉnh phụ đề (sb…)
    luFile: 'Chọn file âm thanh / video', luWork: 'Đang đo… %1%', luDone: 'Đo xong trong %1 giây.', luShort: 'File quá ngắn (dưới 0,4 giây) hoặc im lặng – không đủ để đo Integrated.',
    luI: 'Integrated (cả bài)', luTP: 'True Peak', luLRA: 'LRA (dải âm lượng)', luS: 'Short-term lớn nhất', luM: 'Momentary lớn nhất', luSP: 'Sample peak',
    luPlat: 'Nơi đăng', luTarget: 'Mức đích', luGain: 'Cần chỉnh', luAfter: 'Đỉnh sau khi chỉnh', luOk: 'Đạt', luLimit: 'vượt trần %1 dBTP – cần limiter',
    luTpWarn: 'True Peak %1 dBTP vượt −1 dBTP: dễ méo khi nền tảng nén sang AAC / Opus. Hạ âm lượng hoặc dùng limiter.', luChart: 'Âm lượng theo thời gian (short-term 3 giây)', luDrop: 'Kéo thả file vào đây',
    sbOpen: 'Mở phụ đề', sbPaste: 'Dán phụ đề SRT, VTT hoặc ASS', sbList: 'Danh sách câu', sbOut: 'Kết quả', sbShiftH: 'Dời giờ', sbMs: 'Dời (ms, âm = sớm hơn)', sbFrom: 'Từ câu số', sbApply: 'Áp dụng',
    sbSyncH: 'Đồng bộ 2 điểm', sbCue: 'Câu số', sbNewTime: 'Giờ đúng (hh:mm:ss,ms)', sbSync: 'Co giãn', sbFpsH: 'Đổi fps', sbFpsFrom: 'Phụ đề canh cho', sbFpsTo: 'Video thật', sbFps: 'Đổi fps',
    sbQcH: 'Kiểm tra', sbCps: 'CPS tối đa', sbCheck: 'Kiểm tra', sbFix: 'Tự sửa', sbUndo: 'Hoàn tác', sbFormat: 'Định dạng', sbDl: 'Tải phụ đề',
    sbInfo: '%1 câu · %2 · %3', sbBad: 'File không phải UTF-8 (có thể là bảng mã cũ) – chữ có dấu có thể lỗi. Lưu lại dạng UTF-8 hoặc mở bằng tMediaKit bản máy tính.',
    sbNone: 'Không đọc được câu phụ đề nào.', sbOkQc: 'Không có lỗi theo tiêu chí đã chọn.', sbIssues: '%1 lỗi ở %2 câu – bấm một dòng để xem câu.', sbFixed: 'Đã sửa %1 câu.', sbBadIn: 'Số câu hoặc giờ không hợp lệ.', sbDone: 'Đã áp dụng cho %1 câu.',
    sbQ: { empty: 'trống', order: 'sai thứ tự giờ', overlap: 'chồng câu sau %1 ms', gap: 'cách câu sau %1 ms (dưới 2 khung)', short: 'ngắn %1 ms', long: 'dài %1 ms', cps: '%1 ký tự / giây', len: 'dòng %1 ký tự', lines: '%1 dòng' },
  },
  en: {
    music: 'Choose music', lyrics: 'Open lyrics', pasteLyrics: 'Paste lyrics – one sung line per line', start: 'Start syncing (Space)', stop: 'Stop syncing (Esc)',
    title: 'Title', artist: 'Artist', dlAss: 'Download ASS', dlLrc: 'Download LRC', earlier: '−0.1 s', later: '+0.1 s',
    needMusic: 'Choose music first.', needLyrics: 'Paste lyrics first (one line each).', tapping: 'Press Space as line %1 / %2 starts. Esc to stop.',
    synced: '%1 / %2 lines synced.', noTime: 'Lyrics are not synced yet – click Start syncing.',
    source: 'Source', result: 'Result', openFile: 'Open file', convert: 'Convert', download: 'Download', srcFmt: 'Source format', outFmt: 'Output', auto: 'Auto-detect', plain: 'Plain lyrics',
    lines: '%1 lines, %2 timed.', empty: 'Nothing to convert.',
    audio: 'Choose audio file', play: 'Play selection', pause: 'Stop', from: 'Start (s)', to: 'End (s)', fadeIn: 'Fade in (s)', fadeOut: 'Fade out (s)', norm: 'Maximize volume',
    cut: 'Download cut (WAV)', decoding: 'Reading file…', badAudio: 'The browser cannot read this file.', dragHint: 'Drag on the waveform to select.',
    images: 'Choose images', format: 'Format', quality: 'Quality', size: 'Max long edge', keep: 'Original', rotate: 'Rotate', process: 'Process', dlAll: 'Download all', badImg: 'Cannot read this image (HEIC needs Safari or the desktop app).',
    // Change song key (key.js)
    keyOpen: 'Choose song', keyKey: 'Original key', keyNewKey: 'New key', keyBpm: 'Tempo (BPM)', keyNewBpm: 'New tempo', keySemi: 'Key (semitones)', keyTempo: 'Speed',
    keyUp: 'Female singer +5', keyDown: 'Male singer −5', keyReset: 'Reset', keyProcess: 'Change key', keyPlay: 'Preview', keyDl: 'Download WAV',
    keyNotes: 'C|C♯|D|E♭|E|F|F♯|G|A♭|A|B♭|B', keyMaj: 'major', keyMin: 'minor', keyOr: 'or', keyLocale: 'en',
    keyConf: '%1% match', keyUnsure: 'unsure – may be the relative key', keyAnalyzing: 'Detecting key and tempo…', keyReady: 'Pick the semitones, then Preview or Download WAV.',
    keyWorking: 'Changing key… %1%', keyDone: 'Done in %1 s.', keyNeed: 'Choose a song first.',
    // iPhone ringtone maker (ring.js)
    ringOpen: 'Choose song', ringSuggest: 'Suggest the catchiest part', ringMax: 'Max length', ringTone: 'Ringtone – 30 s', ringAlert: 'Alert tone – 40 s', ringBitrate: 'AAC quality',
    ringNorm: 'Normalize volume', ringDl: 'Download ringtone .m4r', ringDlWav: 'Download WAV', ringOver30: 'over 30 s works only as an alert tone',
    ringEncoding: 'Encoding AAC…', ringDone: 'Ringtone created: %1 s (%2 KB).', ringFail: 'Could not encode AAC:',
    ringNoAac: 'This browser cannot encode AAC yet (e.g. Firefox), so it cannot make .m4r. Download WAV and convert it to M4R with tAud in tMediaKit for desktop, or open this page in Chrome / Edge / recent Safari.',
    // LUFS meter (lu…) · Subtitle tool (sb…)
    luFile: 'Choose audio / video file', luWork: 'Measuring… %1%', luDone: 'Measured in %1 s.', luShort: 'The file is too short (under 0.4 s) or silent – no Integrated value.',
    luI: 'Integrated', luTP: 'True Peak', luLRA: 'LRA (loudness range)', luS: 'Max short-term', luM: 'Max momentary', luSP: 'Sample peak',
    luPlat: 'Platform', luTarget: 'Target', luGain: 'Gain', luAfter: 'Peak after gain', luOk: 'OK', luLimit: 'over %1 dBTP – needs a limiter',
    luTpWarn: 'True Peak %1 dBTP is above −1 dBTP: platform AAC / Opus encoding may clip. Lower the level or use a limiter.', luChart: 'Loudness over time (3 s short-term)', luDrop: 'Drop a file here',
    sbOpen: 'Open subtitles', sbPaste: 'Paste SRT, VTT or ASS subtitles', sbList: 'Cues', sbOut: 'Result', sbShiftH: 'Shift', sbMs: 'Shift (ms, negative = earlier)', sbFrom: 'From cue', sbApply: 'Apply',
    sbSyncH: 'Two-point sync', sbCue: 'Cue', sbNewTime: 'Correct time (hh:mm:ss,ms)', sbSync: 'Stretch', sbFpsH: 'Change fps', sbFpsFrom: 'Subtitles timed for', sbFpsTo: 'Actual video', sbFps: 'Convert fps',
    sbQcH: 'Check', sbCps: 'Max CPS', sbCheck: 'Check', sbFix: 'Auto-fix', sbUndo: 'Undo', sbFormat: 'Format', sbDl: 'Download subtitles',
    sbInfo: '%1 cues · %2 · %3', sbBad: 'This file is not UTF-8 (probably a legacy code page) – accented letters may break. Re-save as UTF-8 or use tMediaKit for desktop.',
    sbNone: 'No subtitle cues found.', sbOkQc: 'No issues for the selected guidelines.', sbIssues: '%1 issues in %2 cues – click a line to see the cue.', sbFixed: 'Fixed %1 cues.', sbBadIn: 'Invalid cue number or time.', sbDone: 'Applied to %1 cues.',
    sbQ: { empty: 'empty', order: 'out of order', overlap: 'overlaps next by %1 ms', gap: '%1 ms before next (under 2 frames)', short: 'short %1 ms', long: 'long %1 ms', cps: '%1 chars / s', len: 'line of %1 chars', lines: '%1 lines' },
  },
};

export const esc = (x) => String(x).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const EN_SLUG = Object.fromEntries(TOOLS.map((x) => [x.slug, x.slugEn]));
/** slug công cụ theo ngôn ngữ: vi = slug, en = slugEn (tham số luôn là slug tiếng Việt – khoá của công cụ, a.tool của bài viết) */
export const toolSlug = (lang, slug) => (lang === 'en' ? EN_SLUG[slug] || slug : slug);
/** công cụ theo slug trên đường dẫn của ngôn ngữ đó (/<slug> · /en/<slugEn>) */
export const toolByPath = (lang, x) => TOOLS.find((t) => (lang === 'en' ? t.slugEn : t.slug) === x) || null;
export const pathOf = (lang, slug) => (lang === 'en' ? '/en' : '') + (slug ? '/' + toolSlug(lang, slug) : '') || '/';
export const abs = (lang, slug) => SITE + pathOf(lang, slug);
export const ldj = (o) => JSON.stringify(o).replace(/</g, '\\u003c');

const CSS = `:root{--c:#2563eb;--bg:#f6f8fb;--card:#fff;--ink:#0f172a;--muted:#5b6474;--line:#dfe5ee;--ok:#3E8C66;--err:#c81e1e;--t:#F87171;--brand:#3d9bff;--sung:#d97706;color-scheme:light}
:root[data-theme=dark]{--c:#60a5fa;--bg:#0b1220;--card:#121a2b;--ink:#e6ecf5;--muted:#9aa6b8;--line:#243049;--ok:#5fbf8f;--err:#f87171;--t:#FDE047;--sung:#FDE047;color-scheme:dark}
*{box-sizing:border-box}html{-webkit-text-size-adjust:100%}body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 "Exo 2",system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}
h1,h2,h3,.brand,.btn{font-family:"Chakra Petch","Exo 2",system-ui,sans-serif}a{color:var(--c)}
.ic{width:1.15em;height:1.15em;vertical-align:-.2em;flex:none}
header{display:flex;align-items:center;justify-content:space-between;gap:12px;max-width:1040px;margin:0 auto;padding:14px 18px}
.brand{display:flex;align-items:center;gap:10px;text-decoration:none;color:var(--ink)}.brand b{color:var(--t);font-size:22px}.brand i{font-style:normal;color:var(--brand);font-size:22px;font-weight:700}.brand small{display:block;color:var(--muted);font:12px "Exo 2",sans-serif}
.eco-ics{display:flex;gap:6px}.eco-ic{display:inline-flex;align-items:center;justify-content:center;width:38px;height:38px;border-radius:10px;border:1px solid var(--line);background:var(--card);color:var(--ink);cursor:pointer}
main{max-width:1040px;margin:0 auto;padding:0 18px 30px}h1{font-size:clamp(24px,4vw,34px);line-height:1.2;margin:10px 0 8px}h1 .app b{color:var(--t)}h1 .app{color:var(--brand)}
.lead{color:var(--muted);margin:0 0 18px;max-width:780px}.crumb{font-size:14px;color:var(--muted);margin-top:4px}.crumb a{text-decoration:none}
.box{background:var(--card);border:1px solid var(--line);border-radius:16px;padding:18px;margin:16px 0}.box h2{display:flex;gap:8px;align-items:center;font-size:20px;margin:0 0 12px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:14px}.card{display:block;text-decoration:none;color:var(--ink);border:1px solid var(--line);border-radius:14px;padding:16px;background:var(--card)}.card:hover{border-color:var(--c)}.card h3{display:flex;gap:8px;align-items:center;margin:0 0 6px;font-size:18px}.card p{margin:0;color:var(--muted);font-size:14px}
.btn{display:inline-flex;align-items:center;gap:8px;border:1px solid var(--line);background:var(--card);color:var(--ink);border-radius:10px;padding:9px 14px;font-size:15px;font-weight:600;cursor:pointer;text-decoration:none}
.btn.pri{background:var(--c);border-color:var(--c);color:#fff}.btn.ok{background:var(--ok);border-color:var(--ok);color:#fff}.btn:disabled{opacity:.5;cursor:default}
.row{display:flex;flex-wrap:wrap;gap:10px;align-items:center;margin:10px 0}.row label.f{display:flex;flex-direction:column;gap:4px;font-size:13px;color:var(--muted)}
input[type=text],input[type=number],select,textarea{font:inherit;color:var(--ink);background:var(--bg);border:1px solid var(--line);border-radius:10px;padding:8px 10px}input[type=number]{width:110px}
textarea{width:100%;min-height:260px;resize:vertical;font-size:15px}.two{display:grid;grid-template-columns:1fr 1fr;gap:14px}@media(max-width:760px){.two{grid-template-columns:1fr}}
.lines{margin:0;padding:0 0 0 34px;max-height:300px;overflow:auto;border:1px solid var(--line);border-radius:10px;font-size:15px}.lines li{padding:3px 6px;cursor:pointer}.lines li.cur{background:color-mix(in srgb,var(--c) 15%,transparent)}.lines .t{color:var(--muted);font-variant-numeric:tabular-nums;margin-right:8px}
.kview{background:#0f172a;border-radius:14px;padding:22px 18px;min-height:130px;text-align:center;font:700 clamp(18px,3.2vw,30px) "Exo 2",sans-serif;color:#fff}.kview p{margin:6px 0}.kview .s{color:#FDE047}
audio{width:100%;margin:8px 0}.msg{min-height:1.4em;color:var(--muted);margin:6px 0}.msg.err{color:var(--err)}
canvas.wave{width:100%;height:160px;border:1px solid var(--line);border-radius:10px;background:var(--bg);cursor:crosshair;touch-action:none}
.imgs{list-style:none;padding:0;margin:10px 0;display:grid;grid-template-columns:repeat(auto-fill,minmax(170px,1fr));gap:12px}.imgs li{border:1px solid var(--line);border-radius:12px;padding:8px;font-size:13px;color:var(--muted)}.imgs img{width:100%;height:120px;object-fit:contain;background:var(--bg);border-radius:8px}
.steps{padding-left:22px}.steps li{margin:4px 0}details{border-top:1px solid var(--line);padding:10px 0}summary{cursor:pointer;font-weight:600;list-style:none;display:flex;justify-content:space-between;gap:10px}details p{color:var(--muted);margin:8px 0 0}
.desk ul{padding-left:20px}.note{color:var(--muted);font-size:14px}.rights{color:var(--muted);font-size:14px;display:flex;gap:8px;align-items:center}
footer{max-width:1040px;margin:0 auto;padding:20px 18px 40px;color:var(--muted);font-size:14px}footer a{color:var(--muted)}.zone{margin:16px 0}
.tchips{display:flex;flex-wrap:wrap;gap:8px;margin:8px 0 18px}.tchips a{display:inline-flex;gap:6px;align-items:center;padding:7px 12px;border:1px solid var(--line);border-radius:999px;background:var(--card);color:var(--ink);text-decoration:none;font-size:14px}.tchips a[aria-current]{border-color:var(--c);color:var(--c)}
.atopic{margin:26px 0}.atopic h2{display:flex;gap:8px;align-items:center;font-size:22px;margin:0 0 4px}.atopic h2 a{color:var(--ink);text-decoration:none}.acard h3{font-size:17px}
article h1{max-width:820px}.ameta{display:flex;flex-wrap:wrap;gap:10px;align-items:center;color:var(--muted);font-size:14px}.tag{border-radius:999px;padding:2px 10px;font-size:12px;font-weight:600;border:1px solid var(--line)}.tag.web{color:var(--ok);border-color:var(--ok)}.tag.pc{color:var(--c);border-color:var(--c)}
.toc ol{margin:6px 0 0;padding-left:22px}.toc li{margin:3px 0}.asec{max-width:820px;margin:22px 0}.asec h2{font-size:22px;margin:0 0 8px}.asec ul{padding-left:22px}.asec li{margin:4px 0}
.tip{display:flex;gap:8px;align-items:flex-start;background:color-mix(in srgb,var(--c) 8%,transparent);border-left:3px solid var(--c);padding:10px 12px;border-radius:8px}.cta{border-color:var(--c)}.arel ul{padding-left:22px}
.answer{max-width:820px;margin:6px 0 14px;padding:12px 14px;border-radius:12px;background:color-mix(in srgb,var(--ok) 10%,var(--card));border:1px solid color-mix(in srgb,var(--ok) 40%,var(--line));font-size:17px}.answer b{color:var(--ok)}
.tldr{max-width:820px}.tldr ul{margin:0;padding-left:22px}.tldr li{margin:4px 0}
.tbl{overflow-x:auto;-webkit-overflow-scrolling:touch;margin:10px 0;border:1px solid var(--line);border-radius:12px;background:var(--card)}.tbl table{border-collapse:collapse;width:100%;min-width:480px;font-size:15px}.tbl th,.tbl td{padding:8px 12px;text-align:left;vertical-align:top;border-bottom:1px solid var(--line)}.tbl thead th{background:color-mix(in srgb,var(--c) 8%,var(--card));font-weight:700}.tbl tbody th{font-weight:600}.tbl tr:last-child>*{border-bottom:0}
.def{margin:10px 0;padding:10px 14px;border-left:3px solid var(--brand);background:color-mix(in srgb,var(--brand) 6%,transparent);border-radius:8px}.def dt{font-weight:700}.def dd{margin:2px 0 8px;color:var(--muted)}.def dd:last-child{margin-bottom:0}
.gcols{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:6px 22px}.gtopic h3{display:flex;gap:8px;align-items:center;font-size:17px;margin:6px 0}.gtopic h3 a{color:var(--ink);text-decoration:none}.gtopic ul{margin:0 0 8px;padding-left:20px}.gtopic li{margin:3px 0;font-size:15px}
.kstats{display:grid;grid-template-columns:repeat(auto-fit,minmax(140px,1fr));gap:10px;margin:12px 0}.kstats>div{border:1px solid var(--line);border-radius:12px;padding:10px 12px;display:flex;flex-direction:column;gap:2px}.kstats small{color:var(--muted);font-size:13px}.kstats b{font:700 20px "Chakra Petch","Exo 2",sans-serif}.kstats .new{border-color:var(--c)}.kstats .new b{color:var(--c)}
input[type=range]{width:220px;accent-color:var(--c)}output{font-weight:700;min-width:2.2em;display:inline-block;text-align:center}[hidden]{display:none!important}`;

/** CSS thêm cho Đo âm lượng LUFS (.stats, canvas.chart) và Chỉnh phụ đề (.grp, .issues, .cues) */
const CSS_X = `.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:10px;margin:10px 0}.stat{border:1px solid var(--line);border-radius:12px;padding:10px 12px;background:var(--bg)}.stat small{display:block;color:var(--muted);font-size:13px}.stat b{font:700 26px "Chakra Petch","Exo 2",sans-serif;font-variant-numeric:tabular-nums}.stat.hot b{color:var(--err)}
progress{width:100%;height:10px;accent-color:var(--c)}canvas.chart{width:100%;height:220px;border:1px solid var(--line);border-radius:10px;background:var(--bg);margin-top:10px}.tbl td.bad{color:var(--err)}.tbl td.good{color:var(--ok)}.tool.drop{outline:2px dashed var(--c);outline-offset:-6px}
.grp{display:inline-flex;gap:6px;align-items:center;min-width:150px}.issues{margin:6px 0;padding-left:22px;max-height:220px;overflow:auto;font-size:14px}.issues li{cursor:pointer;margin:2px 0}.issues li:hover{color:var(--c)}.cues li.bad{color:var(--err)}#sr{min-height:180px;font:14px ui-monospace,Consolas,monospace}`;

/** mục nội dung của trang công cụ (tt.s – cùng khối như bài viết: chữ, danh sách, { table }, { def }, { tip }) */
function toolSec([h, ...bl]) {
  const b = (x) => {
    if (typeof x === 'string') return `<p>${esc(x)}</p>`;
    if (Array.isArray(x)) return `<ul>${x.filter((y) => typeof y === 'string').map((y) => `<li>${esc(y)}</li>`).join('')}</ul>` + x.filter((y) => y && y.tip).map(b).join('');
    if (x.tip) return `<p class="tip">${ic('info')}<span>${esc(x.tip)}</span></p>`;
    if (x.table) {
      const [hd, ...rows] = x.table;
      return `<div class="tbl"><table><thead><tr>${hd.map((y) => `<th scope="col">${esc(y)}</th>`).join('')}</tr></thead><tbody>${rows.map((r) => `<tr>${r.map((y, i) => (i ? `<td>${esc(y)}</td>` : `<th scope="row">${esc(y)}</th>`)).join('')}</tr>`).join('')}</tbody></table></div>`;
    }
    if (x.def) return `<dl class="def">${x.def.map(([d, y]) => `<dt>${esc(d)}</dt><dd>${esc(y)}</dd>`).join('')}</dl>`;
    return '';
  };
  return `<section class="box tsec"><h2>${esc(h)}</h2>${bl.map(b).join('')}</section>`;
}

/** khung công cụ: các ô có id cố định – public/js/<tool>.js gắn xử lý */
function toolBox(tool, u) {
  switch (tool.js) {
    case 'kar':
      return `<div class="row"><label class="btn pri">${ic('music')}<span>${esc(u.music)}</span><input type="file" id="ka" accept="audio/*,video/*" hidden></label>
<label class="btn">${ic('file-text')}<span>${esc(u.lyrics)}</span><input type="file" id="kl" accept=".lrc,.ass,.ssa,.srt,.txt" hidden></label>
<input type="text" id="kti" placeholder="${esc(u.title)}" aria-label="${esc(u.title)}"><input type="text" id="kar" placeholder="${esc(u.artist)}" aria-label="${esc(u.artist)}"></div>
<audio id="au" controls preload="auto"></audio>
<div class="kview" id="kv" aria-live="off"><p id="kv1">&nbsp;</p><p id="kv2">&nbsp;</p></div>
<div class="row"><button class="btn pri" id="ks" type="button">${ic('keyboard')}<span>${esc(u.start)}</span></button><button class="btn" id="kmn" type="button">${esc(u.earlier)}</button><button class="btn" id="kpl" type="button">${esc(u.later)}</button>
<button class="btn ok" id="kxa" type="button">${ic('download')}<span>${esc(u.dlAss)}</span></button><button class="btn" id="kxl" type="button">${ic('download')}<span>${esc(u.dlLrc)}</span></button></div>
<p class="msg" id="km" role="status"></p>
<div class="two"><textarea id="kt" placeholder="${esc(u.pasteLyrics)}" aria-label="${esc(u.pasteLyrics)}"></textarea><ol class="lines" id="kli"></ol></div>`;
    case 'conv':
      return `<div class="row"><label class="btn">${ic('file-text')}<span>${esc(u.openFile)}</span><input type="file" id="cf" accept=".lrc,.ass,.ssa,.srt,.txt" hidden></label>
<label class="f">${esc(u.srcFmt)}<select id="cs"><option value="">${esc(u.auto)}</option><option value="lrc">LRC</option><option value="ass">ASS / SSA</option><option value="srt">SRT</option><option value="txt">${esc(u.plain)}</option></select></label>
<label class="f">${esc(u.outFmt)}<select id="co"><option value="ass">ASS karaoke</option><option value="lrc">LRC</option></select></label>
<button class="btn pri" id="cg" type="button">${ic('replace')}<span>${esc(u.convert)}</span></button><button class="btn ok" id="cd" type="button" disabled>${ic('download')}<span>${esc(u.download)}</span></button></div>
<p class="msg" id="cm" role="status"></p>
<div class="two"><textarea id="ci" placeholder="${esc(u.source)}" aria-label="${esc(u.source)}"></textarea><textarea id="cr" placeholder="${esc(u.result)}" aria-label="${esc(u.result)}" readonly></textarea></div>`;
    case 'cut':
      return `<div class="row"><label class="btn pri">${ic('music')}<span>${esc(u.audio)}</span><input type="file" id="xf" accept="audio/*,video/*" hidden></label><span class="note" id="xn"></span></div>
<canvas class="wave" id="xw" width="1000" height="160"></canvas>
<div class="row"><label class="f">${esc(u.from)}<input type="number" id="xa" min="0" step="0.1" value="0"></label><label class="f">${esc(u.to)}<input type="number" id="xb" min="0" step="0.1" value="0"></label>
<label class="f">${esc(u.fadeIn)}<input type="number" id="xi" min="0" max="20" step="0.5" value="0"></label><label class="f">${esc(u.fadeOut)}<input type="number" id="xo" min="0" max="20" step="0.5" value="2"></label>
<label class="f"><span><input type="checkbox" id="xm"> ${esc(u.norm)}</span></label></div>
<div class="row"><button class="btn" id="xp" type="button">${ic('play')}<span>${esc(u.play)}</span></button><button class="btn ok" id="xd" type="button" disabled>${ic('download')}<span>${esc(u.cut)}</span></button></div>
<p class="msg" id="xmsg" role="status">${esc(u.dragHint)}</p>`;
    case 'img':
      return `<div class="row"><label class="btn pri">${ic('image')}<span>${esc(u.images)}</span><input type="file" id="if" accept="image/*" multiple hidden></label>
<label class="f">${esc(u.format)}<select id="ifm"><option value="image/jpeg">JPG</option><option value="image/png">PNG</option><option value="image/webp">WebP</option></select></label>
<label class="f">${esc(u.quality)}<input type="number" id="iq" min="40" max="100" step="5" value="85"></label>
<label class="f">${esc(u.size)}<select id="isz"><option value="0">${esc(u.keep)}</option><option>3840</option><option>2560</option><option selected>1920</option><option>1280</option><option>1080</option><option>800</option></select></label>
<label class="f">${esc(u.rotate)}<select id="irt"><option value="0">0°</option><option value="90">90°</option><option value="180">180°</option><option value="270">270°</option></select></label>
<button class="btn ok" id="ig" type="button" disabled>${ic('wand-sparkles')}<span>${esc(u.process)}</span></button><button class="btn" id="ia" type="button" disabled>${ic('download')}<span>${esc(u.dlAll)}</span></button></div>
<p class="msg" id="im" role="status"></p><ul class="imgs" id="il"></ul>`;
    case 'key':
      return `<div class="row"><label class="btn pri">${ic('music')}<span>${esc(u.keyOpen)}</span><input type="file" id="tkf" accept="audio/*,video/*" hidden></label><span class="note" id="tkn"></span></div>
<div class="kstats"><div><small>${esc(u.keyKey)}</small><b id="tkk">–</b><small id="tkkc"></small></div><div class="new"><small>${esc(u.keyNewKey)}</small><b id="tkx">–</b></div>
<div><small>${esc(u.keyBpm)}</small><b id="tkb">–</b><small id="tkbc"></small></div><div class="new"><small>${esc(u.keyNewBpm)}</small><b id="tkbn">–</b></div></div>
<div class="row"><label class="f">${esc(u.keySemi)}<span class="row" style="margin:0"><input type="range" id="tks" min="-6" max="6" step="1" value="0" aria-label="${esc(u.keySemi)}"><output id="tksv" for="tks">0</output></span></label>
<label class="f">${esc(u.keyTempo)}<select id="tkt">${[0.8, 0.85, 0.9, 0.95, 1, 1.05, 1.1, 1.15, 1.2].map((v) => `<option value="${v}"${v === 1 ? ' selected' : ''}>×${u.keyLocale === 'vi' ? String(v).replace('.', ',') : v}</option>`).join('')}</select></label>
<button class="btn" id="tkup" type="button">${ic('plus')}<span>${esc(u.keyUp)}</span></button><button class="btn" id="tkdown" type="button">${ic('minus')}<span>${esc(u.keyDown)}</span></button><button class="btn" id="tkzero" type="button">${ic('rotate-ccw')}<span>${esc(u.keyReset)}</span></button></div>
<div class="row"><button class="btn pri" id="tkp" type="button">${ic('play')}<span>${esc(u.keyPlay)}</span></button><button class="btn" id="tkg" type="button" disabled>${ic('wand-sparkles')}<span>${esc(u.keyProcess)}</span></button><button class="btn ok" id="tkd" type="button" disabled>${ic('download')}<span>${esc(u.keyDl)}</span></button></div>
<p class="msg" id="tkm" role="status"></p>`;
    case 'ring':
      return `<div class="row"><label class="btn pri">${ic('music')}<span>${esc(u.ringOpen)}</span><input type="file" id="rf" accept="audio/*,video/*" hidden></label><span class="note" id="rn"></span></div>
<p class="tip" id="rno" hidden>${ic('triangle-alert')}<span>${esc(u.ringNoAac)}</span></p>
<canvas class="wave" id="rw" width="1000" height="160"></canvas>
<div class="row"><label class="f">${esc(u.from)}<input type="number" id="ra" min="0" step="0.1" value="0"></label><label class="f">${esc(u.to)}<input type="number" id="rb" min="0" step="0.1" value="0"></label>
<label class="f">${esc(u.ringMax)}<select id="rmax"><option value="30" selected>${esc(u.ringTone)}</option><option value="40">${esc(u.ringAlert)}</option></select></label>
<label class="f">${esc(u.fadeIn)}<input type="number" id="ri" min="0" max="10" step="0.5" value="0.5"></label><label class="f">${esc(u.fadeOut)}<input type="number" id="ro" min="0" max="10" step="0.5" value="2"></label>
<label class="f">${esc(u.ringBitrate)}<select id="rbr"><option value="128000">128 kbps</option><option value="160000" selected>160 kbps</option><option value="192000">192 kbps</option></select></label>
<label class="f"><span><input type="checkbox" id="rm" checked> ${esc(u.ringNorm)}</span></label></div>
<div class="row"><button class="btn" id="rs" type="button">${ic('wand-sparkles')}<span>${esc(u.ringSuggest)}</span></button><button class="btn" id="rp" type="button">${ic('play')}<span>${esc(u.play)}</span></button>
<button class="btn ok" id="rd" type="button" disabled>${ic('download')}<span>${esc(u.ringDl)}</span></button><button class="btn" id="rdw" type="button" disabled>${ic('file-audio')}<span>${esc(u.ringDlWav)}</span></button></div>
<p class="msg" id="rmsg" role="status">${esc(u.dragHint)}</p>`;
    case 'lufs':
      return `<div class="row"><label class="btn pri">${ic('file-audio')}<span>${esc(u.luFile)}</span><input type="file" id="lf" accept="audio/*,video/*" hidden></label><span class="note" id="ln">${esc(u.luDrop)}</span></div>
<progress id="lp" max="1" value="0" hidden></progress><p class="msg" id="lm" role="status"></p>
<div class="stats" id="ls"></div><p class="msg err" id="lw" hidden></p><div class="tbl" id="lt" hidden></div>
<canvas class="chart" id="lc" width="1000" height="220" role="img" aria-label="${esc(u.luChart)}" hidden></canvas>`;
    case 'sub': {
      const fps = ['23.976', '24', '25', '29.97', '30'].map((x) => `<option${x === '25' ? ' selected' : ''}>${x}</option>`).join('');
      return `<div class="row"><label class="btn pri">${ic('file-text')}<span>${esc(u.sbOpen)}</span><input type="file" id="sf" accept=".srt,.vtt,.ass,.ssa" hidden></label><span class="note" id="sn"></span></div>
<div class="two"><textarea id="si" placeholder="${esc(u.sbPaste)}" aria-label="${esc(u.sbPaste)}"></textarea><ol class="lines cues" id="sl" aria-label="${esc(u.sbList)}"></ol></div>
<p class="msg" id="sm" role="status"></p>
<div class="row"><b class="grp">${ic('timer')}${esc(u.sbShiftH)}</b><label class="f">${esc(u.sbMs)}<input type="number" id="sms" step="100" value="0"></label><label class="f">${esc(u.sbFrom)}<input type="number" id="sfr" min="1" value="1"></label><button class="btn" id="ssh" type="button">${esc(u.sbApply)}</button></div>
<div class="row"><b class="grp">${ic('sliders-horizontal')}${esc(u.sbSyncH)}</b><label class="f">${esc(u.sbCue)}<input type="number" id="sca" min="1" value="1"></label><label class="f">${esc(u.sbNewTime)}<input type="text" id="sta" inputmode="decimal" placeholder="00:00:01,000"></label>
<label class="f">${esc(u.sbCue)}<input type="number" id="scb" min="1" value="1"></label><label class="f">${esc(u.sbNewTime)}<input type="text" id="stb" inputmode="decimal" placeholder="01:30:00,000"></label><button class="btn" id="ssy" type="button">${esc(u.sbSync)}</button></div>
<div class="row"><b class="grp">${ic('film')}${esc(u.sbFpsH)}</b><label class="f">${esc(u.sbFpsFrom)}<select id="sp1">${fps.replace(' selected', '').replace('<option>23.976', '<option selected>23.976')}</select></label><label class="f">${esc(u.sbFpsTo)}<select id="sp2">${fps}</select></label><button class="btn" id="sfp" type="button">${esc(u.sbFps)}</button></div>
<div class="row"><b class="grp">${ic('list-checks')}${esc(u.sbQcH)}</b><label class="f">${esc(u.sbCps)}<select id="sq"><option>17</option><option selected>20</option></select></label><button class="btn" id="sk" type="button">${ic('list-checks')}<span>${esc(u.sbCheck)}</span></button><button class="btn" id="sx" type="button">${ic('wand-sparkles')}<span>${esc(u.sbFix)}</span></button><button class="btn" id="su" type="button" disabled>${ic('rotate-ccw')}<span>${esc(u.sbUndo)}</span></button></div>
<ul class="issues" id="sis"></ul>
<div class="row"><label class="f">${esc(u.sbFormat)}<select id="so"><option value="srt">SRT</option><option value="vtt">WebVTT</option><option value="ass">ASS</option></select></label><button class="btn ok" id="sd" type="button" disabled>${ic('download')}<span>${esc(u.sbDl)}</span></button></div>
<textarea id="sr" readonly placeholder="${esc(u.sbOut)}" aria-label="${esc(u.sbOut)}"></textarea>`;
    }
  }
  return '';
}

/** lang: vi | en · slug: '' (trang chủ) hoặc một TOOLS[].slug · extra: HTML chèn trước Hỏi đáp (bài viết liên quan – artpage.articlesBox) */
export function renderPage(lang, slug = '', extra = '') {
  const t = T[lang] || T.vi;
  const tool = TOOLS.find((x) => x.slug === slug) || null;
  const tt = tool ? tool[t.lang] : null;
  const intro = t.lang === 'en' ? INTRO_URL_EN : INTRO_URL;
  const canon = abs(t.lang, slug);
  const home = pathOf(t.lang, '');
  const other = pathOf(t.lang === 'en' ? 'vi' : 'en', slug);
  const title = tt ? tt.title : t.title;
  const desc = tt ? tt.desc : t.desc;
  // Hỏi đáp chung chỉ ở trang chủ; trang công cụ chỉ Hỏi đáp riêng của công cụ (không lặp nội dung giữa các trang)
  const faq = tt ? tt.faq : t.faq;
  const g = [
    ORG,
    { '@type': 'WebApplication', '@id': canon + '#webapp', name: tt ? `tMediaKit – ${tt.name}` : 'tMediaKit Web', url: canon, description: desc,
      applicationCategory: 'MultimediaApplication', operatingSystem: 'Any', inLanguage: t.lang, isAccessibleForFree: true, browserRequirements: 'Requires JavaScript',
      offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' }, publisher: { '@id': ORG['@id'] }, isRelatedTo: { '@id': APP_ID } },
    { '@type': 'FAQPage', '@id': canon + '#faq', mainEntity: faq.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })) },
  ];
  if (tt) {
    g.push({ '@type': 'HowTo', '@id': canon + '#howto', name: tt.h1, step: tt.steps.map((s, i) => ({ '@type': 'HowToStep', position: i + 1, text: s })) });
    g.push({ '@type': 'BreadcrumbList', itemListElement: [
      { '@type': 'ListItem', position: 1, name: 'tMediaKit', item: abs(t.lang, '') }, { '@type': 'ListItem', position: 2, name: tt.name, item: canon }] });
  } else {
    // cùng @id với trang sản phẩm trên tinsoftware.net (tmkLd bên repo tinsoftware.net) → một thực thể
    g.push(APP, { '@type': 'WebSite', '@id': SITE + '/#website', url: SITE + '/', name: 'tMediaKit', inLanguage: ['vi', 'en'], publisher: { '@id': ORG['@id'] }, about: { '@id': APP_ID } });
  }
  const ld = { '@context': 'https://schema.org', '@graph': g };
  const cards = TOOLS.map((x) => `<a class="card" href="${pathOf(t.lang, x.slug)}"${x.slug === slug ? ' aria-current="page"' : ''}><h3>${ic(x.icon)}${esc(x[t.lang].name)}</h3><p>${esc(x[t.lang].lead)}</p></a>`).join('');
  const u = UI[t.lang];
  const body = tt
    ? `<nav class="crumb"><a href="${home}">tMediaKit</a> › <span>${esc(tt.name)}</span></nav><h1>${esc(tt.h1)}</h1>${tt.answer ? `<p class="answer">${esc(tt.answer)}</p>` : ''}<p class="lead">${esc(tt.lead)}</p><!--z:top-->
<section class="box tool" id="tool">${toolBox(tool, u)}</section>
<p class="rights">${ic('shield-check')}<span>${esc(t.local)} ${esc(t.rights)}</span></p>
<section class="box"><h2>${ic('circle-help')}${esc(t.howH)}</h2><ol class="steps">${tt.steps.map((s) => `<li>${esc(s)}</li>`).join('')}</ol></section>${(tt.s || []).map(toolSec).join('')}<!--z:mid-->`
    : `<h1><span class="app"><b>t</b>MediaKit</span> • ${esc(t.h1)}</h1><p class="lead">${esc(t.lead)}</p><!--z:top-->
<section class="box"><h2>${ic('layout-grid')}${esc(t.toolsH)}</h2><div class="grid">${cards}</div></section><!--z:mid-->`;
  const cta = tt ? tt.cta : '';
  const main = `${body}
${tt ? `<section class="box"><h2>${ic('layout-grid')}${esc(t.toolsH)}</h2><div class="grid">${cards}</div></section>` : ''}
${extra}
<section class="box faq" id="faq"><h2>${ic('circle-help')}${esc(t.faqH)}</h2>${faq.map(([q, a], i) => `<details${i === 0 && tt ? ' open' : ''}><summary><span>${esc(q)}</span>${ic('chevron-down')}</summary><p>${esc(a)}</p></details>`).join('')}</section>
${deskBox(t, cta)}<!--z:foot-->`;
  return layout({ lang: t.lang, title, desc, canon, alt: { vi: abs('vi', slug), en: abs('en', slug) }, other, ld, main,
    tail: tool ? `<script type="application/json" id="tmk-ui">${ldj(u)}</script><script type="module" src="/js/${tool.js}.js"></script>` : '' });
}

/** ô giới thiệu bản máy tính (cuối mọi trang) */
export function deskBox(t, cta = '') {
  const intro = t.lang === 'en' ? INTRO_URL_EN : INTRO_URL;
  return `<section class="box desk"><h2>${ic('laptop')}${esc(t.deskH)}</h2>${cta ? `<p>${esc(cta)}</p>` : ''}<ul>${t.desk.map((x) => '<li>' + esc(x) + '</li>').join('')}</ul>
<div class="row"><a class="btn pri" href="${DOWNLOAD_URL}" rel="noopener">${ic('download')}<span>${esc(t.deskBtn)}</span></a><a class="btn" href="${intro}">${ic('info')}<span>${esc(t.about)}</span></a><span class="note">${esc(t.deskNote)}</span></div></section>`;
}

/** khung chung mọi trang HTML: head (SEO, hreflang, OG, JSON-LD), thanh đầu, chân trang, nút sáng / tối.
 *  alt = { vi, en } URL tuyệt đối từng ngôn ngữ (x-default = vi) · other = đường dẫn bản ngôn ngữ kia · ld = JSON-LD (@graph)
 *  canon = null (trang 404): không canonical / hreflang / og:url · robots: thẻ robots · meta: thẻ thêm trong head (bài viết: article:*) */
export function layout({ lang, title, desc, canon, alt, other, ld, main, ogType = 'website', tail = '', robots = 'index,follow,max-image-preview:large', meta = '' }) {
  const t = T[lang] || T.vi;
  const intro = t.lang === 'en' ? INTRO_URL_EN : INTRO_URL;
  const home = pathOf(t.lang, '');
  // phông: chỉ tải trước phần chữ Việt ở trang tiếng Việt; eco.css nạp không chặn hiển thị (font-display: swap)
  const pre = (f) => `<link rel="preload" href="/fonts/${f}.woff2" as="font" type="font/woff2" crossorigin>`;
  const fonts = pre('exo2-lat') + (t.lang === 'vi' ? pre('exo2-vi') : '') +
    '<link rel="preload" href="/fonts/eco.css" as="style" onload="this.onload=null;this.rel=\'stylesheet\'"><noscript><link rel="stylesheet" href="/fonts/eco.css"></noscript>';
  const links = canon ? `<link rel="canonical" href="${canon}"><link rel="alternate" hreflang="vi" href="${alt.vi}"><link rel="alternate" hreflang="en" href="${alt.en}"><link rel="alternate" hreflang="x-default" href="${alt.vi}">\n` : '';
  return `<!doctype html>
<html lang="${t.lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(title)}</title><meta name="description" content="${esc(desc)}"><meta name="robots" content="${robots}">
${links}<meta property="og:type" content="${ogType}"><meta property="og:site_name" content="tMediaKit"><meta property="og:locale" content="${t.lang === 'en' ? 'en_US' : 'vi_VN'}">
<meta property="og:title" content="${esc(title)}"><meta property="og:description" content="${esc(desc)}">${canon ? `<meta property="og:url" content="${canon}">` : ''}<meta property="og:image" content="${SITE}/og.png"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630"><meta property="og:image:alt" content="${esc(t.ogAlt)}">${meta}
<meta name="twitter:card" content="summary_large_image"><meta name="theme-color" content="#2563eb">
<link rel="icon" href="/favicon.svg" type="image/svg+xml"><link rel="icon" href="/icon-192.png" sizes="192x192" type="image/png">${fonts}
${ld ? `<script type="application/ld+json">${ldj(ld)}</script>` : ''}
<script>try{var m=localStorage.getItem('tmk-theme')||(matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light');document.documentElement.dataset.theme=m}catch(e){}</script>
<style>${CSS}${CSS_X}</style></head><body>
<header><a class="brand" href="${home}"><img src="/favicon.svg" alt="" width="38" height="38"><span><b>t</b><i>MediaKit</i><small>${esc(t.sub)}</small></span></a>
<nav class="eco-ics"><a class="eco-ic" href="${blogPath(t.lang)}" title="${esc(t.blog)}" aria-label="${esc(t.blog)}">${ic('book-open')}</a><a class="eco-ic" href="${other}" hreflang="${t.lang === 'en' ? 'vi' : 'en'}" title="${esc(t.langBtn)}" aria-label="${esc(t.langBtn)}">${ic('languages')}</a><button class="eco-ic" id="th" type="button" title="${esc(t.theme)}" aria-label="${esc(t.theme)}">${ic('sun')}</button><a class="eco-ic" href="${intro}" title="${esc(t.about)}" aria-label="${esc(t.about)}">${ic('info')}</a></nav></header>
<main>${main}</main>
<footer><a href="https://tinsoftware.net">tinsoftware</a> · <a href="${home}">${esc(t.home)}</a> · <a href="${blogPath(t.lang)}">${esc(t.blog)}</a> · <a href="/privacy">${esc(t.privacy)}</a> · <a href="/terms">${esc(t.terms)}</a></footer>
<script>(()=>{const th=document.getElementById('th'),S=${JSON.stringify(ic('sun'))},M=${JSON.stringify(ic('moon'))},set=()=>{th.innerHTML=document.documentElement.dataset.theme==='dark'?M:S};set();th.onclick=()=>{const d=document.documentElement,n=d.dataset.theme==='dark'?'light':'dark';d.dataset.theme=n;try{localStorage.setItem('tmk-theme',n)}catch(e){}set()}})()</script>
${tail}
</body></html>`;
}

/** đường dẫn blog (như tFolderAudit): /blog · /blog/<slug> · /en/blog · /en/blog/<slug> */
export const blogPath = (lang, slug = '') => (lang === 'en' ? '/en/blog' : '/blog') + (slug ? '/' + slug : '');

/** trang 404 có khung của site (noindex) – dẫn về công cụ và blog */
export function renderNotFound(lang) {
  const t = T[lang] || T.vi;
  const cards = TOOLS.map((x) => `<a class="card" href="${pathOf(t.lang, x.slug)}"><h3>${ic(x.icon)}${esc(x[t.lang].name)}</h3><p>${esc(x[t.lang].lead)}</p></a>`).join('');
  const main = `<h1>${esc(t.nfH)}</h1><p class="lead">${esc(t.nfLead)}</p>
<div class="row"><a class="btn pri" href="${pathOf(t.lang, '')}">${ic('layout-grid')}<span>${esc(t.home)}</span></a><a class="btn" href="${blogPath(t.lang)}">${ic('book-open')}<span>${esc(t.blog)}</span></a></div>
<section class="box"><h2>${ic('layout-grid')}${esc(t.toolsH)}</h2><div class="grid">${cards}</div></section>`;
  return layout({ lang: t.lang, title: `${t.nfH} | tMediaKit`, desc: t.nfLead, canon: null, other: pathOf(t.lang === 'en' ? 'vi' : 'en', ''), ld: null, main, robots: 'noindex,follow' });
}

/** extra = [[đường dẫn vi, đường dẫn en, lastmod?]] thêm vào (blog – artpage.blogUrls) · homeMod = lastmod trang chủ (bài mới nhất / công cụ) */
export function sitemap(extra = [], homeMod = TOOLS_UPD) {
  const pair = (vi, en, pri, mod) => {
    const alt = `<xhtml:link rel="alternate" hreflang="vi" href="${SITE + vi}"/><xhtml:link rel="alternate" hreflang="en" href="${SITE + en}"/><xhtml:link rel="alternate" hreflang="x-default" href="${SITE + vi}"/>`;
    const lm = mod ? `<lastmod>${mod}</lastmod>` : '';
    return [vi, en].map((x) => `<url><loc>${SITE + x}</loc>${lm}${alt}<changefreq>weekly</changefreq><priority>${pri}</priority></url>`).join('');
  };
  const xs = ['', ...SLUGS].map((s) => pair(pathOf('vi', s), pathOf('en', s), s ? '0.8' : '1.0', s ? TOOLS_UPD : (homeMod > TOOLS_UPD ? homeMod : TOOLS_UPD)))
    .concat(extra.map(([vi, en, mod]) => pair(vi, en, '0.7', mod)));
  return `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">${xs.join('')}</urlset>\n`;
}
