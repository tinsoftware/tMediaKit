// tMediaKit web – blog theo chuyên mục (SEO), đường dẫn chung tinsoftware (TS-SKILL mục 5, như tFolderAudit):
// /blog · /blog/<slug> · /blog/cat/<chuyên mục> (vi) · /en/blog · /en/blog/<slug> · /en/blog/cat/<category> (en).
// Đường dẫn cũ /chuyen-muc/ · /category/ và slug của ngôn ngữ kia → 301 (artpage.resolveBlog).
// NỘI DUNG CÔNG KHAI: chỉ mô tả tính năng thật của tMediaKit (đối chiếu docs/huong-dan-su-dung.md và các công cụ web), không ghi
// thông tin nội bộ, không dùng media / tên thật của khách. Nhắc người dùng chỉ dùng nhạc, lời, hình ảnh mình sở hữu hoặc được phép.
// Mỗi bài: id cố định (khoá nội bộ, liên kết `rel`), topic, icon, tool = slug công cụ web làm được ngay ('' = cần bản máy tính),
// date / upd, vi / en: slug riêng từng ngôn ngữ, name (tên ngắn), title (≤ 70 ký tự), desc (≤ 165 ký tự), lead,
// s = các phần [tiêu đề, khối…] – khối: chuỗi = đoạn · mảng = danh sách · { ol } = các bước · { tip } = ghi chú,
// faq = [[hỏi, đáp]] (JSON-LD FAQPage), cta = câu dẫn tới tính năng của app.
// Thêm bài: thêm một mục ARTICLES – test/web.test.js kiểm tra đủ trường, slug không trùng, rel, độ dài title / desc.

export const ART_DATE = '2026-12-20';

/** chuyên mục – thứ tự hiện ở trang Blog; slug: /blog/cat/<vi> · /en/blog/cat/<en> */
export const TOPICS = [
  { id: 'karaoke', slug: { vi: 'karaoke', en: 'karaoke' }, icon: 'mic-vocal',
    vi: ['Karaoke', 'Làm video karaoke, tách giọng, canh lời, mở file KAR / MIDI / KFN, sửa lỗi font lời tiếng Việt.'],
    en: ['Karaoke', 'Make karaoke videos, remove vocals, sync lyrics, open KAR / MIDI / KFN files, fix Vietnamese lyric encodings.'] },
  { id: 'video', slug: { vi: 'dung-video', en: 'video-editing' }, icon: 'film',
    vi: ['Dựng video', 'Cắt ghép, phụ đề tự động, video dọc TikTok, mở project của phần mềm dựng phim khác.'],
    en: ['Video editing', 'Cut and join, automatic subtitles, vertical TikTok videos, opening projects from other editors.'] },
  { id: 'audio', slug: { vi: 'am-thanh', en: 'audio' }, icon: 'audio-waveform',
    vi: ['Âm thanh', 'Cắt nhạc, chuẩn hóa âm lượng, giảm ồn, đổi tông, chuyển định dạng hàng loạt.'],
    en: ['Audio', 'Trim songs, normalize loudness, reduce noise, change pitch, batch-convert formats.'] },
  { id: 'anh', slug: { vi: 'hinh-anh', en: 'images' }, icon: 'image',
    vi: ['Hình ảnh', 'Đổi HEIC sang JPG, giảm dung lượng ảnh, cắt theo tỉ lệ mạng xã hội, chỉnh màu hàng loạt.'],
    en: ['Images', 'Convert HEIC to JPG, shrink photos, crop for social media, batch color edits.'] },
];

/** chữ giao diện của trang blog */
export const ART_UI = {
  vi: {
    hub: 'Blog', hubTitle: 'Blog: hướng dẫn làm karaoke, dựng video, sửa audio, ảnh | tMediaKit',
    hubDesc: 'Hướng dẫn thực tế: làm video karaoke từ MP3, tách giọng, canh lời, phụ đề tự động, video TikTok 9:16, chuẩn hóa âm lượng, đổi HEIC sang JPG.',
    hubH1: 'Blog & hướng dẫn', hubLead: 'Hướng dẫn thực tế về karaoke, dựng video, âm thanh và hình ảnh – kèm cách làm nhanh bằng công cụ online hoặc tMediaKit bản máy tính.',
    toc: 'Trong bài', topicTitle: '{t} – bài viết & hướng dẫn | tMediaKit', others: 'Chuyên mục khác', upd: 'Cập nhật', related: 'Bài liên quan',
    more: 'Bài khác cùng chuyên mục', all: 'Tất cả bài viết', faq: 'Hỏi đáp', doH: 'Làm nhanh với tMediaKit', tryWeb: 'Mở công cụ online',
    desk: 'Tải tMediaKit (Windows)', webOk: 'Làm được ngay trên trình duyệt – không cài, file không rời khỏi máy.',
    deskOnly: 'Cần tMediaKit bản máy tính (Windows 10/11, miễn phí, chạy luôn không cần cài).', homeH: 'Bài viết hướng dẫn', homeAll: 'Xem tất cả bài viết',
    web: 'Online', pc: 'Bản máy tính',
  },
  en: {
    hub: 'Blog', hubTitle: 'Blog: guides on karaoke, video editing, audio and images | tMediaKit',
    hubDesc: 'Practical guides: make a karaoke video from MP3, remove vocals, sync lyrics, auto subtitles, vertical 9:16 videos, normalize loudness, HEIC to JPG.',
    hubH1: 'Blog & guides', hubLead: 'Practical guides on karaoke, video editing, audio and images – with the quick way to do each with an online tool or tMediaKit for desktop.',
    toc: 'In this guide', topicTitle: '{t} – guides & how-tos | tMediaKit', others: 'Other categories', upd: 'Updated', related: 'Related guides',
    more: 'More in this category', all: 'All guides', faq: 'FAQ', doH: 'Do it with tMediaKit', tryWeb: 'Open the online tool',
    desk: 'Get tMediaKit (Windows)', webOk: 'Works right now in your browser – nothing to install, files stay on your computer.',
    deskOnly: 'Needs tMediaKit for desktop (Windows 10/11, free, portable).', homeH: 'Guides', homeAll: 'See all guides',
    web: 'Online', pc: 'Desktop',
  },
};

export const ARTICLES = [
  /* ───── Karaoke ───── */
  {
    id: 'k-video', topic: 'karaoke', icon: 'film', tool: 'lam-karaoke', rel: ['k-sync', 'k-vocal', 'k-lrc'],
    vi: {
      slug: 'cach-lam-video-karaoke-tu-mp3', name: 'Làm video karaoke từ file MP3',
      title: 'Cách làm video karaoke từ file MP3, chữ chạy đổi màu theo nhạc',
      desc: 'Từ một file MP3 và lời bài hát, làm video karaoke MP4 có chữ đổi màu từng chữ: khử giọng, canh lời, chọn nền, xuất video – hoặc làm file ASS ngay trên trình duyệt.',
      lead: 'Một video karaoke gồm ba phần: nhạc (thường đã bỏ giọng ca), lời có mốc thời gian từng chữ, và hình nền. Bài này đi qua từng bước, từ file MP3 tới video MP4 hai dòng chữ đổi màu.',
      s: [
        ['Cần chuẩn bị gì', ['File nhạc: MP3, M4A, FLAC, WAV hoặc cả video (app lấy phần tiếng).', 'Lời bài hát dạng chữ, mỗi câu hát một dòng.', 'Ảnh hoặc video làm nền (không bắt buộc – mặc định nền màu tối).', { tip: 'Chỉ dùng bài hát, lời và hình ảnh bạn sở hữu hoặc được phép sử dụng.' }]],
        ['Làm nhanh trên trình duyệt (file ASS / LRC)', { ol: ['Mở công cụ Làm karaoke online, bấm Chọn nhạc.', 'Dán lời vào ô bên trái, mỗi câu một dòng.', 'Bấm Bắt đầu canh, nghe nhạc và gõ phím Space đúng lúc bắt đầu hát mỗi câu.', 'Xem chữ chạy đổi màu ở khung xem thử; lệch đều thì bấm −0,1 s / +0,1 s.', 'Tải ASS (dùng tiếp trong Aegisub, trình phát hỗ trợ ASS) hoặc LRC.'] }],
        ['Làm video MP4 hoàn chỉnh bằng tMediaKit (tKar)', { ol: ['Mở tMediaKit › tKar › Mở nhạc.', 'Dán lời hoặc Mở lời (.txt, .lrc, .ass, .srt, .kar, .kfn…).', 'Canh lời: Tự canh lời (nhận dạng giọng hát ngay trên máy) hoặc Canh bằng phím Space; sửa từng chữ bằng cách kéo mép khối chữ.', 'Chọn Giọng ca: Khử giọng (lọc) hoặc Tách giọng AI; chỉnh Tông, Tốc độ nếu cần.', 'Kiểu chữ & nền: cỡ chữ, màu chữ đã hát, ảnh / video nền.', 'Xem thử 20 giây rồi Xuất MP4 (1920 × 1080, chữ 2 dòng xen kẽ).'] }],
        ['Mẹo cho video đẹp', ['Để nguyên Đếm nhịp: 3 chấm đếm ngược trước câu đầu và sau đoạn nhạc dạo dài giúp người hát vào đúng nhịp.', 'Nền ảnh tối, ít chi tiết giúp chữ dễ đọc.', 'Song ca: đặt [Nam], [Nữ], [Song ca] ở đầu câu – mỗi vai một màu chữ.']],
      ],
      faq: [['Làm video karaoke có cần phần mềm trả phí không?', 'Không. Công cụ online tạo file ASS / LRC miễn phí; tMediaKit bản máy tính miễn phí dựng video MP4 karaoke có nhạc, nền và chữ đổi màu.'], ['Video karaoke xuất ra độ phân giải bao nhiêu?', 'tKar xuất MP4 1920 × 1080 (Full HD), chữ hai dòng xen kẽ, đổi màu theo từng chữ.']],
      cta: 'tKar trong tMediaKit làm trọn gói: khử / tách giọng, tự canh lời từng chữ, đổi tông, xuất MP4 karaoke và beat.',
    },
    en: {
      slug: 'how-to-make-karaoke-video-from-mp3', name: 'Karaoke video from an MP3',
      title: 'How to make a karaoke video from an MP3 with color-filling lyrics',
      desc: 'Turn an MP3 and its lyrics into a karaoke MP4 with word-by-word color fill: remove vocals, sync, pick a background – or make an ASS file in your browser.',
      lead: 'A karaoke video has three parts: the music (usually without the lead vocal), lyrics timed word by word, and a background. This guide walks from an MP3 to a two-line, color-filling MP4.',
      s: [
        ['What you need', ['A music file: MP3, M4A, FLAC, WAV or even a video (the audio is used).', 'The lyrics as text, one sung line per line.', 'An image or video background (optional – a dark color is the default).', { tip: 'Only use songs, lyrics and images you own or have permission to use.' }]],
        ['Quick way in the browser (ASS / LRC file)', { ol: ['Open the online Karaoke maker and click Choose music.', 'Paste the lyrics on the left, one line each.', 'Click Start syncing and tap Space as each line starts.', 'Watch the color-fill preview; if everything is early or late, use −0.1 s / +0.1 s.', 'Download ASS (for Aegisub or ASS-capable players) or LRC.'] }],
        ['Full MP4 video with tMediaKit (tKar)', { ol: ['Open tMediaKit › tKar › Open music.', 'Paste lyrics or Open lyrics (.txt, .lrc, .ass, .srt, .kar, .kfn…).', 'Sync: Auto-sync lyrics (on-device singing recognition) or Sync with Space; fix single words by dragging word block edges.', 'Choose Vocals: Remove vocals (filter) or AI vocal separation; adjust Key and Speed if needed.', 'Text style & background: size, sung-text color, image / video background.', 'Preview 20 seconds, then Export MP4 (1920 × 1080, two alternating lines).'] }],
        ['Tips for a good-looking video', ['Keep Countdown on: three dots before the first line and after long intros help singers come in on time.', 'A dark, calm background keeps the text readable.', 'Duets: start lines with [Male], [Female] or [Duet] – each role gets its own color.']],
      ],
      faq: [['Do I need paid software to make a karaoke video?', 'No. The online tool makes ASS / LRC files for free, and tMediaKit for desktop is free and renders karaoke MP4s with music, background and color-filling text.'], ['What resolution is the karaoke video?', 'tKar exports a 1920 × 1080 (Full HD) MP4 with two alternating lines and word-by-word color fill.']],
      cta: 'tKar in tMediaKit does it all: vocal removal / separation, word-level auto-sync, key change, karaoke MP4 and backing-track export.',
    },
  },
  {
    id: 'k-sync', topic: 'karaoke', icon: 'keyboard', tool: 'lam-karaoke', rel: ['k-video', 'k-lrc'],
    vi: {
      slug: 'canh-loi-karaoke-theo-nhac', name: 'Canh lời karaoke theo nhạc',
      title: 'Canh lời karaoke theo nhạc: bằng phím Space hay tự động từng chữ',
      desc: 'Hai cách gắn thời gian cho lời karaoke: gõ phím Space theo từng câu (làm được online) và tự canh từng chữ bằng nhận dạng giọng hát trên máy. Kèm cách sửa lệch.',
      lead: 'Canh lời (sync / timing) là gắn mốc thời gian cho từng câu, từng chữ để chữ đổi màu đúng lúc hát. Có thể làm bằng tay với phím Space, hoặc để máy nghe bài hát và tự khớp.',
      s: [
        ['Canh bằng phím Space', ['Bấm Bắt đầu canh, nhạc phát; mỗi lần bắt đầu hát một câu thì gõ Space. Các chữ trong câu được chia thời gian theo độ dài.', 'Muốn chính xác từng chữ: bật Canh bằng Space từng chữ (bản máy tính) và gõ Space cho mỗi chữ.', 'Ưu điểm: làm được với mọi bài, kể cả giọng hát khó nghe; nhược điểm: tốn công với bài dài.']],
        ['Tự canh lời từng chữ (bản máy tính)', ['tKar › Tự canh lời: app nhận dạng giọng hát bằng whisper.cpp chạy ngay trên máy (không gửi nhạc lên mạng), rồi khớp từng chữ với lời bạn đã dán – kể cả khi nhận dạng sai vài chữ.', 'Bài 4 phút thường mất vài phút; lần đầu app tải mô hình nhận dạng một lần.', 'Bản nhạc có nhạc đệm to: nên tách giọng trước để nhận dạng chính xác hơn.']],
        ['Sửa lệch sau khi canh', { ol: ['Bấm một câu trong danh sách – khung dưới hiện dạng sóng và mỗi chữ một khối.', 'Kéo mép khối để chỉnh lúc bắt đầu / kết thúc chữ; bấm đúp vào chữ để nghe từ đó.', 'Dùng Nghe câu, Nghe chậm ×0,75, Nghe lặp để soát kỹ.', 'Cả bài lệch đều: Sớm hơn / Muộn hơn 0,1 s.'] }],
      ],
      faq: [['Tự canh lời có đúng 100% không?', 'Không có công cụ nào đúng tuyệt đối. Tự canh lời cho kết quả gần đúng rất nhanh; bạn soát lại và kéo chỉnh vài chữ lệch trong khung sửa từng chữ.'], ['Có canh lời trên điện thoại được không?', 'Công cụ Làm karaoke online chạy trên trình duyệt điện thoại có bàn phím; trên màn hình cảm ứng nên dùng máy tính để gõ Space chính xác.']],
      cta: 'tKar: tự canh lời từng chữ trên máy, khung sửa từng chữ có dạng sóng, nghe chậm và nghe lặp.',
    },
    en: {
      slug: 'sync-karaoke-lyrics-to-music', name: 'Sync karaoke lyrics to music',
      title: 'Sync karaoke lyrics to music: tap Space or auto-sync every word',
      desc: 'Two ways to time karaoke lyrics: tap Space on each line (quick, works online) or auto-sync every word with on-device singing recognition. Plus how to fix offsets.',
      lead: 'Syncing (timing) attaches a time to every line and word so the text changes color exactly when it is sung. You can do it by hand with the Space key, or let the app listen and match the words.',
      s: [
        ['Sync with the Space key', ['Click Start syncing; the music plays and you tap Space whenever a line starts. Words in a line share the time by length.', 'For word accuracy: turn on Sync each word with Space (desktop) and tap once per word.', 'Pros: works with any song, even hard-to-hear vocals; cons: takes time on long songs.']],
        ['Auto-sync every word (desktop)', ['tKar › Auto-sync lyrics: the app recognizes the singing with whisper.cpp on your computer (nothing is uploaded) and matches each word to your lyrics – even when a few words are misheard.', 'A 4-minute song usually takes a few minutes; the recognition model is downloaded once.', 'Loud backing music: separate the vocals first for better recognition.']],
        ['Fixing offsets after syncing', { ol: ['Click a line in the list – the editor shows the waveform and one block per word.', 'Drag block edges to change when a word starts / ends; double-click a word to listen from there.', 'Use Play line, Play slow ×0.75 and Loop line to check.', 'Whole song early or late: 0.1 s earlier / later.'] }],
      ],
      faq: [['Is auto-sync 100% accurate?', 'No tool is perfect. Auto-sync gets very close very fast; then review and drag the few off words in the word editor.'], ['Can I sync on a phone?', 'The online Karaoke maker runs in mobile browsers with a keyboard; on a touch screen a computer is better for precise Space taps.']],
      cta: 'tKar: on-device word-level auto-sync, a waveform word editor, slow and loop playback.',
    },
  },
  {
    id: 'k-vocal', topic: 'karaoke', icon: 'mic-vocal', tool: '', rel: ['k-video', 'k-key'],
    vi: {
      slug: 'tach-giong-hat-lam-beat-karaoke', name: 'Tách giọng hát, làm beat karaoke',
      title: 'Cách tách giọng hát khỏi bài hát để làm beat karaoke',
      desc: 'Hai cách bỏ giọng ca: khử giọng bằng bộ lọc (nhanh, hợp bản stereo) và tách giọng bằng AI Demucs (sạch hơn). Xuất beat MP3 hoặc dùng luôn cho video karaoke.',
      lead: 'Beat (nhạc nền không lời) là phần quan trọng nhất của karaoke. Nếu không có sẵn bản beat, có thể tự bỏ giọng ca từ bài hát gốc – mỗi cách có ưu nhược riêng.',
      s: [
        ['Khử giọng bằng bộ lọc', ['Giọng ca thường nằm giữa hai kênh trái – phải; bộ lọc trừ phần giống nhau giữa hai kênh để làm nhỏ giọng.', 'Nhanh, không cần tải gì; hợp với bản thu stereo kiểu cũ.', 'Hạn chế: còn tiếng vang của giọng, các nhạc cụ đặt giữa (trống bass, bass) cũng nhỏ đi.']],
        ['Tách giọng bằng AI (Demucs)', ['Mô hình AI Demucs tách bài hát thành giọng và nhạc đệm, sạch hơn nhiều so với bộ lọc.', 'Cần cài Demucs trên máy (pip install demucs); tách một bài mất vài phút tùy máy.', 'tKar dùng bản nhạc đệm đã tách làm nhạc cho video karaoke và Xuất beat.']],
        ['Làm trong tMediaKit', { ol: ['tKar › Mở nhạc.', 'Giọng ca: chọn Khử giọng (lọc) hoặc Tách giọng AI (Demucs).', 'Đổi Tông / Tốc độ nếu muốn.', 'Bấm Xuất beat ra MP3, M4A, WAV hoặc FLAC – hoặc xuất thẳng video karaoke.'] }, { tip: 'tAud cũng có Hiệu ứng khác › Bỏ giọng ca (bản stereo) để làm nhanh trên dạng sóng.' }],
      ],
      faq: [['Tách giọng có hợp pháp không?', 'Công cụ chỉ là công cụ: hãy dùng với bài hát bạn sở hữu hoặc được phép sử dụng, đặc biệt khi đăng lên mạng.'], ['Vì sao khử giọng vẫn còn nghe tiếng hát?', 'Bộ lọc chỉ bỏ được phần giọng nằm chính giữa; tiếng vang, bè phụ lệch hai bên vẫn còn. Dùng Tách giọng AI để sạch hơn.']],
      cta: 'tKar: khử giọng bằng bộ lọc hoặc tách giọng AI, đổi tông, xuất beat và video karaoke.',
    },
    en: {
      slug: 'remove-vocals-make-karaoke-backing-track', name: 'Remove vocals, make a backing track',
      title: 'How to remove vocals from a song to make a karaoke backing track',
      desc: 'Two ways to drop the lead vocal: a center-channel filter (fast) and AI separation with Demucs (much cleaner). Export the backing track or use it for karaoke.',
      lead: 'The backing track is the heart of karaoke. Without an instrumental version you can remove the lead vocal from the original song – each method has trade-offs.',
      s: [
        ['Filter-based vocal removal', ['Lead vocals usually sit in the middle of the stereo image; the filter subtracts what both channels share.', 'Fast, nothing to download; suits classic stereo mixes.', 'Limits: vocal reverb remains, and centered instruments (kick, bass) get quieter too.']],
        ['AI separation (Demucs)', ['The Demucs AI model splits a song into vocals and accompaniment – far cleaner than the filter.', 'Needs Demucs installed (pip install demucs); a song takes a few minutes depending on the computer.', 'tKar uses the separated accompaniment as karaoke music and for Export backing track.']],
        ['In tMediaKit', { ol: ['tKar › Open music.', 'Vocals: choose Remove vocals (filter) or AI vocal separation (Demucs).', 'Change Key / Speed if you like.', 'Export backing track to MP3, M4A, WAV or FLAC – or export the karaoke video directly.'] }, { tip: 'tAud also has More effects › Remove vocals (stereo) for a quick edit on the waveform.' }],
      ],
      faq: [['Is removing vocals legal?', 'The app is just a tool: use it with songs you own or are allowed to use, especially when publishing.'], ['Why can I still hear the singer after filtering?', 'The filter only removes the centered part; reverb and off-center backing vocals remain. AI separation is much cleaner.']],
      cta: 'tKar: filter or AI vocal removal, key change, backing-track and karaoke video export.',
    },
  },
  {
    id: 'k-lrc', topic: 'karaoke', icon: 'file-text', tool: 'lrc-sang-ass', rel: ['k-sync', 'k-files'],
    vi: {
      slug: 'lrc-ass-srt-la-gi-doi-lrc-sang-ass', name: 'LRC, ASS, SRT là gì?',
      title: 'LRC, ASS, SRT là gì? Cách đổi lời LRC sang ASS karaoke',
      desc: 'So sánh LRC (lời bài hát), ASS (karaoke đổi màu từng chữ) và SRT (phụ đề). Cách đổi LRC sang ASS và ngược lại miễn phí, ngay trên trình duyệt.',
      lead: 'Lời bài hát có thời gian thường ở một trong ba dạng: LRC, ASS hoặc SRT. Hiểu khác biệt giúp bạn chọn đúng định dạng cho trình phát nhạc, video karaoke hay phụ đề.',
      s: [
        ['Ba định dạng khác nhau thế nào', ['LRC: mốc thời gian theo từng dòng [phút:giây]; bản LRC nâng cao có thêm mốc từng chữ <…>. Trình phát nhạc, điện thoại hiện lời chạy theo.', 'ASS (Aegisub): phụ đề nâng cao có phông, màu, vị trí; thẻ \\kf làm chữ đổi màu từng chữ – chuẩn của video karaoke.', 'SRT: phụ đề đơn giản theo đoạn, không có hiệu ứng từng chữ – dùng cho phim, YouTube.']],
        ['Đổi LRC sang ASS (và ngược lại) online', { ol: ['Mở công cụ LRC ↔ ASS, bấm Mở file hoặc dán nội dung.', 'Định dạng nguồn: Tự nhận (hoặc chọn LRC / ASS / SRT / lời thường).', 'Chọn Kết quả: ASS karaoke hoặc LRC, bấm Chuyển đổi.', 'Tải về – file ASS có sẵn kiểu chữ karaoke 2 dòng.'] }],
        ['Khi nào cần bản máy tính', ['Lời ở file KAR / MIDI, KaraFun (.kfn), Karaoke Builder (.kbp), Sayatoo (.ksc): mở bằng tKar rồi Lưu lời ra ASS / LRC.', 'Lời tiếng Việt gõ bằng phông cũ VNI / TCVN3 bị lỗi chữ: tKar tự nhận và đổi sang Unicode.']],
      ],
      faq: [['File LRC không có thời gian từng chữ thì đổi sang ASS được không?', 'Được: chữ trong mỗi dòng được chia thời gian theo độ dài. Muốn chính xác từng chữ, canh lại bằng công cụ Làm karaoke hoặc tKar.'], ['ASS mở bằng gì?', 'Aegisub, VLC, MPC-HC, mpv và hầu hết trình phát trên máy tính; tMediaKit ghép ASS với nhạc thành video MP4.']],
      cta: 'tKar đọc LRC, ASS, SRT, KAR / MIDI, KFN, KBP, KSC, UltraStar và lưu ra ASS / LRC nâng cao.',
    },
    en: {
      slug: 'lrc-vs-ass-vs-srt-convert-lrc-to-ass', name: 'LRC vs ASS vs SRT',
      title: 'LRC vs ASS vs SRT: what they are and how to convert LRC to ASS',
      desc: 'LRC (song lyrics), ASS (word-by-word karaoke) and SRT (subtitles) compared, plus how to convert LRC to ASS and back for free in your browser.',
      lead: 'Timed lyrics usually come as LRC, ASS or SRT. Knowing the difference helps you pick the right one for a music player, a karaoke video or subtitles.',
      s: [
        ['How they differ', ['LRC: a [mm:ss] time per line; enhanced LRC adds <…> times per word. Music players and phones scroll the lyrics.', 'ASS (Aegisub): advanced subtitles with fonts, colors and positions; \\kf tags fill the color word by word – the karaoke standard.', 'SRT: simple block subtitles with no word effects – for films and YouTube.']],
        ['Convert LRC to ASS (and back) online', { ol: ['Open the LRC ↔ ASS tool, click Open file or paste the content.', 'Source format: Auto-detect (or pick LRC / ASS / SRT / plain lyrics).', 'Choose Output: ASS karaoke or LRC, click Convert.', 'Download – the ASS file includes a two-line karaoke style.'] }],
        ['When you need the desktop app', ['Lyrics inside KAR / MIDI, KaraFun (.kfn), Karaoke Builder (.kbp) or Sayatoo (.ksc): open them in tKar and Save lyrics as ASS / LRC.', 'Vietnamese lyrics typed with legacy VNI / TCVN3 fonts look garbled: tKar detects and converts them to Unicode.']],
      ],
      faq: [['Can an LRC without word times become ASS?', 'Yes: words in each line share the time by length. For word accuracy, re-sync with the Karaoke maker or tKar.'], ['What opens ASS files?', 'Aegisub, VLC, MPC-HC, mpv and most desktop players; tMediaKit combines ASS with music into an MP4.']],
      cta: 'tKar reads LRC, ASS, SRT, KAR / MIDI, KFN, KBP, KSC, UltraStar and saves ASS / enhanced LRC.',
    },
  },
  {
    id: 'k-files', topic: 'karaoke', icon: 'disc-3', tool: '', rel: ['k-font', 'k-lrc'],
    vi: {
      slug: 'mo-file-karaoke-kar-midi-kfn-cdg', name: 'Mở file karaoke KAR, MIDI, KFN, CD+G',
      title: 'Cách mở file karaoke KAR, MIDI, KaraFun KFN, CD+G (MP3+G)',
      desc: 'Đọc lời có thời gian từ KAR / MIDI, KaraFun .kfn, Karaoke Builder .kbp, Sayatoo .ksc; chuyển CD+G / MP3+G sang MP4. Lưu ra ASS, LRC hoặc xuất video karaoke.',
      lead: 'Kho karaoke cũ thường nằm trong nhiều định dạng: KAR / MIDI, KaraFun, CD+G… tMediaKit đọc được phần lớn, lấy lời đúng nhịp để làm lại video hoặc lưu sang định dạng mới.',
      s: [
        ['Các định dạng tKar đọc được', ['KAR / MIDI (.kar, .mid): lời nằm trong file nhạc MIDI; app đọc cả file bọc RIFF và lời ghi từng chữ cái. MIDI chưa có tiếng thì app phát ra âm thanh bằng FluidSynth.', 'KaraFun (.kfn): lời + mốc từng âm tiết, nhạc và ảnh nền trong gói. File KFN mã hóa thì không mở (app không bẻ khóa).', 'Karaoke Builder Studio (.kbp), Sayatoo (.ksc), UltraStar (.txt), ASS, LRC, SRT.']],
        ['CD+G và MP3+G', ['CD+G là karaoke dạng hình dựng sẵn (không có lời dạng chữ để sửa). tKar chuyển thẳng .cdg + nhạc cùng tên (hoặc gói .zip MP3+G) thành video MP4 1920 × 1080.']],
        ['Các bước', { ol: ['Kéo thả file vào cửa sổ tMediaKit – app tự mở tKar.', 'Kiểm tra lời và mốc ở danh sách bên phải.', 'Lưu lời ra ASS / LRC, hoặc chọn nền, khử giọng rồi Xuất MP4.'] }],
      ],
      faq: [['Vì sao file KFN của tôi không mở được?', 'File đó được KaraFun mã hóa. tMediaKit chỉ đọc file không mã hóa – nếu là bài của bạn, lưu lại trong KaraFun Studio mà không bật mã hóa, hoặc xuất lời ra LRC / ASS.'], ['File KAR mở ra lời bị lỗi chữ tiếng Việt?', 'tMediaKit tự nhận bảng mã VNI, TCVN3, Windows-1258 và đổi sang Unicode. Xem bài Sửa lỗi font lời karaoke tiếng Việt.']],
      cta: 'tKar mở KAR / MIDI, KFN, KBP, KSC, UltraStar, CD+G – kéo thả là tự nhận.',
    },
    en: {
      slug: 'open-karaoke-files-kar-midi-kfn-cdg', name: 'Open KAR, MIDI, KFN, CD+G files',
      title: 'How to open karaoke files: KAR, MIDI, KaraFun KFN, CD+G (MP3+G)',
      desc: 'Read timed lyrics from KAR / MIDI, KaraFun .kfn, Karaoke Builder .kbp and Sayatoo .ksc; convert CD+G / MP3+G to MP4. Save ASS / LRC or render karaoke video.',
      lead: 'Old karaoke libraries come in many formats: KAR / MIDI, KaraFun, CD+G… tMediaKit reads most of them and keeps the timing, so you can re-render videos or save to a modern format.',
      s: [
        ['Formats tKar reads', ['KAR / MIDI (.kar, .mid): lyrics inside a MIDI file, including RIFF-wrapped files and one-letter-per-event lyrics. MIDI without audio is rendered with FluidSynth.', 'KaraFun (.kfn): lyrics with syllable timing, music and background from the package. Encrypted KFN files are not opened (no copy-protection breaking).', 'Karaoke Builder Studio (.kbp), Sayatoo (.ksc), UltraStar (.txt), ASS, LRC, SRT.']],
        ['CD+G and MP3+G', ['CD+G is pre-rendered karaoke graphics (no editable text lyrics). tKar converts .cdg + same-name audio (or an MP3+G .zip) straight to a 1920 × 1080 MP4.']],
        ['Steps', { ol: ['Drop the file on the tMediaKit window – tKar opens automatically.', 'Check the lyrics and times in the list on the right.', 'Save lyrics as ASS / LRC, or choose a background, remove vocals and Export MP4.'] }],
      ],
      faq: [['Why won\'t my KFN file open?', 'KaraFun encrypted it. tMediaKit only reads unencrypted files – if it is your own song, re-save it in KaraFun Studio without encryption or export the lyrics to LRC / ASS.'], ['Vietnamese lyrics in a KAR look garbled?', 'tMediaKit detects the VNI, TCVN3 and Windows-1258 encodings and converts them to Unicode.']],
      cta: 'tKar opens KAR / MIDI, KFN, KBP, KSC, UltraStar and CD+G – just drop the file.',
    },
  },
  {
    id: 'k-font', topic: 'karaoke', icon: 'type', tool: '', rel: ['k-files', 'k-lrc'],
    vi: {
      slug: 'sua-loi-font-loi-karaoke-vni-tcvn3', name: 'Sửa lỗi font lời karaoke tiếng Việt',
      title: 'Sửa lỗi font lời karaoke tiếng Việt (VNI, TCVN3, Windows-1258)',
      desc: 'Lời karaoke hiện "Haøng gheá ñaù" hay "Haèngghờỡðaỡ"? Đó là lời gõ bằng bảng mã cũ VNI, TCVN3 hoặc Windows-1258. Cách nhận ra và đổi sang Unicode tự động.',
      lead: 'Rất nhiều file karaoke tiếng Việt cũ (KAR, MIDI, KaraFun, KSC) được gõ bằng phông VNI-Times, .VnTime hoặc bảng mã Windows-1258. Mở bằng phần mềm mới, chữ có dấu biến thành ký tự lạ.',
      s: [
        ['Nhận ra bảng mã qua chữ lỗi', ['VNI: dấu thành ký tự rời sau nguyên âm – "Hàng ghế đá" thành "Haøng gheá ñaù".', 'TCVN3 (ABC): mỗi chữ có dấu là một ký tự Latin lạ – thường thấy "ờ", "ỡ", "ð"… ở sai chỗ.', 'Windows-1258: dấu thanh tách rời (a + dấu huyền); nhiều file KAR còn ghi mỗi chữ cái một sự kiện nên dễ dính chữ.']],
        ['tMediaKit tự đổi sang Unicode', ['Khi mở lời (KAR, MIDI, KFN, KSC, LRC, ASS, SRT, txt), tKar đoán bảng mã trên toàn bộ lời rồi đổi sang Unicode – kể cả file KaraFun đã lưu lời VNI dưới dạng Unicode.', 'Lời tiếng Anh, Tây Ban Nha, Pháp vẫn giữ nguyên dấu (app chỉ đổi khi mật độ chữ có dấu đúng kiểu tiếng Việt).', 'Sau đó Lưu lời ra ASS / LRC Unicode, dùng được ở mọi phần mềm mới.']],
        ['Các bước', { ol: ['Kéo thả file karaoke vào tMediaKit (tKar).', 'Kiểm tra lời ở ô bên trái – chữ đã đúng dấu.', 'Lưu lời (ASS / LRC) hoặc Lưu project .tmkk để làm tiếp.'] }],
      ],
      faq: [['Có cần cài phông VNI hay .VnTime không?', 'Không. Lời được đổi sang Unicode nên hiển thị đúng với mọi phông hiện đại.'], ['Đổi sai thì sao?', 'Hiếm gặp với bài đủ dài; nếu lời quá ngắn, hãy gửi file mẫu cho tinsoftware để cải thiện bộ nhận.']],
      cta: 'tKar tự nhận VNI, TCVN3, Windows-1258 khi mở lời karaoke và lưu ra Unicode.',
    },
    en: {
      slug: 'fix-vietnamese-karaoke-lyrics-encoding', name: 'Fix garbled Vietnamese karaoke lyrics',
      title: 'Fix garbled Vietnamese karaoke lyrics (VNI, TCVN3, Windows-1258)',
      desc: 'Lyrics showing "Haøng gheá ñaù"? They were typed in the legacy VNI, TCVN3 or Windows-1258 encodings. How to spot them and convert to Unicode automatically.',
      lead: 'Many older Vietnamese karaoke files (KAR, MIDI, KaraFun, KSC) were typed with VNI-Times or .VnTime fonts or the Windows-1258 code page. Open them in modern software and the accents turn into odd characters.',
      s: [
        ['Spot the encoding from the garbage', ['VNI: tone marks become separate characters after vowels – "Hàng ghế đá" shows as "Haøng gheá ñaù".', 'TCVN3 (ABC): each accented letter is one odd Latin character such as "ờ", "ỡ", "ð" in the wrong places.', 'Windows-1258: combining tone marks (a + grave); many KAR files also store one letter per event, so words run together.']],
        ['tMediaKit converts to Unicode automatically', ['When lyrics are opened (KAR, MIDI, KFN, KSC, LRC, ASS, SRT, txt), tKar guesses the encoding over all the lyrics and converts to Unicode – even KaraFun files that stored VNI text as Unicode.', 'English, Spanish or French lyrics keep their accents (conversion only happens when the accent density looks Vietnamese).', 'Then Save lyrics as Unicode ASS / LRC that works everywhere.']],
        ['Steps', { ol: ['Drop the karaoke file on tMediaKit (tKar).', 'Check the lyrics on the left – the accents are right.', 'Save lyrics (ASS / LRC) or Save project .tmkk to continue later.'] }],
      ],
      faq: [['Do I need the VNI or .VnTime fonts?', 'No. The lyrics become Unicode, so any modern font shows them correctly.'], ['What if detection is wrong?', 'Rare for full songs; for very short lyrics, send a sample file to tinsoftware to improve detection.']],
      cta: 'tKar detects VNI, TCVN3 and Windows-1258 when opening karaoke lyrics and saves Unicode.',
    },
  },
  {
    id: 'k-key', topic: 'karaoke', icon: 'sliders-horizontal', tool: '', rel: ['k-vocal', 'a-loud'],
    vi: {
      slug: 'doi-tong-bai-hat-cho-hop-giong', name: 'Đổi tông bài hát cho hợp giọng',
      title: 'Cách đổi tông bài hát cho hợp giọng mà không đổi tốc độ',
      desc: 'Hạ tông cho giọng nữ hát bài giọng nam (hoặc ngược lại) mà không làm nhạc nhanh / chậm đi: đổi tông ±6 nửa cung trong tKar, hoặc đổi tông, tốc độ riêng trong tAud.',
      lead: 'Bài hát quá cao hay quá thấp so với giọng mình là chuyện thường gặp khi hát karaoke. Đổi tông (transpose) nâng hoặc hạ cao độ cả bài mà vẫn giữ nguyên nhịp.',
      s: [
        ['Đổi bao nhiêu nửa cung?', ['Mỗi nửa cung là một phím đàn. Giọng nữ hát bài giọng nam thường cần tăng 3–5 nửa cung; giọng nam hát bài giọng nữ thì hạ 3–5.', 'Đổi quá 5–6 nửa cung, tiếng nhạc bắt đầu méo – nên chọn bản phối khác nếu cần đổi nhiều.']],
        ['Trong tKar (video karaoke, beat)', { ol: ['tKar › Mở nhạc, chọn Tông từ −6 tới +6.', 'Tốc độ ×0,8 – ×1,2 nếu muốn chậm / nhanh hơn (lời tự khớp theo).', 'Xem thử, rồi Xuất MP4 hoặc Xuất beat.'] }],
        ['Trong tAud (sửa file nhạc)', ['Đổi tông… (± nửa cung, giữ tốc độ) và Tốc độ… (giữ tông) áp cho cả file; Hoàn tác (Ctrl+Z) nếu chưa ưng.', 'Lưu thành MP3, M4A, FLAC, WAV, OGG, OPUS.']],
      ],
      faq: [['Đổi tông có làm chậm bài hát không?', 'Không – tMediaKit đổi cao độ và giữ nguyên tốc độ (và ngược lại khi đổi tốc độ).'], ['Lời karaoke có lệch khi đổi tốc độ không?', 'Không. tKar nhân mọi mốc lời theo tốc độ mới nên chữ vẫn khớp nhạc.']],
      cta: 'tKar đổi tông ±6 và tốc độ cho video karaoke; tAud đổi tông, tốc độ cho file nhạc.',
    },
    en: {
      slug: 'change-song-key-to-fit-your-voice', name: 'Change a song\'s key',
      title: 'How to change a song\'s key to fit your voice without changing tempo',
      desc: 'Lower a male-key song for a female voice (or the reverse) without speeding it up: transpose ±6 semitones in tKar, or change pitch and speed separately in tAud.',
      lead: 'A song that sits too high or too low for your voice is a common karaoke problem. Transposing raises or lowers the pitch of the whole song while keeping the tempo.',
      s: [
        ['How many semitones?', ['One semitone is one piano key. A female voice singing a male song often needs +3 to +5; a male voice singing a female song −3 to −5.', 'Beyond 5–6 semitones the music starts to sound processed – look for another arrangement if you need more.']],
        ['In tKar (karaoke video, backing track)', { ol: ['tKar › Open music, set Key from −6 to +6.', 'Speed ×0.8 – ×1.2 to go slower / faster (lyrics follow).', 'Preview, then Export MP4 or Export backing track.'] }],
        ['In tAud (editing a music file)', ['Change pitch… (± semitones, tempo kept) and Speed… (pitch kept) apply to the whole file; Undo (Ctrl+Z) if you don\'t like it.', 'Save as MP3, M4A, FLAC, WAV, OGG, OPUS.']],
      ],
      faq: [['Does changing key slow the song down?', 'No – tMediaKit changes pitch and keeps tempo (and the reverse when changing speed).'], ['Do karaoke lyrics drift when I change speed?', 'No. tKar rescales every lyric time to the new speed, so the text stays in sync.']],
      cta: 'tKar transposes ±6 and changes speed for karaoke videos; tAud changes pitch and speed of music files.',
    },
  },

  /* ───── Dựng video ───── */
  {
    id: 'v-cut', topic: 'video', icon: 'scissors', tool: '', rel: ['v-vertical', 'v-subs', 'v-gif'],
    vi: {
      slug: 'cat-ghep-video-tren-may-tinh', name: 'Cắt ghép video trên máy tính',
      title: 'Cách cắt ghép video trên máy tính nhanh, nhẹ, không cần cấu hình mạnh',
      desc: 'Cắt bỏ đoạn thừa, ghép nhiều clip, thêm chuyển cảnh, chữ, nhạc nền rồi xuất MP4 1080p – 4K. Hướng dẫn với tVid trong tMediaKit, chạy tốt trên máy văn phòng.',
      lead: 'Không phải ai cũng cần phần mềm dựng phim chuyên nghiệp nặng nề. Với các việc thường ngày – cắt đoạn thừa, ghép clip, thêm chữ và nhạc – một công cụ gọn là đủ.',
      s: [
        ['Cắt và ghép', { ol: ['tVid › Thêm clip (chọn nhiều file) hoặc kéo thả video, ảnh vào cửa sổ.', 'Bấm trên timeline để đặt đầu đọc; Tách (S) để cắt đôi clip, Xóa (Delete) đoạn thừa.', 'Kéo mép clip để cắt đầu / đuôi; Đưa clip sang trái / phải để đổi thứ tự.', 'Hoàn tác / Làm lại (Ctrl+Z / Ctrl+Y) mọi thao tác; Nhân đôi clip (Ctrl+D).'] }],
        ['Thêm chuyển cảnh, chữ, nhạc', ['Chọn clip › chuyển cảnh vào: mờ dần, hòa tan, qua màu đen / trắng, trượt, quét, mở tròn…', 'Chữ: đặt đầu đọc › Chữ, nhập nội dung; chọn vị trí, cỡ, màu, nền chữ, hiệu ứng.', 'Nhạc nền: lặp nếu ngắn hơn video, Fade nhạc, Nhỏ nhạc khi có tiếng nói.']],
        ['Xuất video', ['Chất lượng 720p, 1080p, 2K, 4K; 24 – 60 khung hình / giây.', 'Xuất bằng GPU (NVIDIA) cho nhanh hơn; không được thì app đề nghị xuất bằng CPU.', 'Lưu project .tmkv để sửa tiếp sau.']],
      ],
      faq: [['Máy yếu có dùng được không?', 'Được – tVid dùng ffmpeg để dựng, không cần card đồ họa mạnh; xuất 1080p trên máy văn phòng chỉ chậm hơn chút.'], ['Có logo / watermark trên video xuất ra không?', 'Không. tMediaKit không chèn logo vào video của bạn.']],
      cta: 'tVid: timeline 5 hàng (clip, lớp phủ, chữ, phụ đề, âm thanh), chuyển cảnh, xuất MP4 tới 4K.',
    },
    en: {
      slug: 'cut-and-join-videos-on-pc', name: 'Cut and join videos on a PC',
      title: 'How to cut and join videos on a PC – fast, light, no powerful hardware',
      desc: 'Trim unwanted parts, join clips, add transitions, text and music, then export MP4 at 1080p to 4K. A guide with tVid in tMediaKit that runs well on office PCs.',
      lead: 'Not everyone needs a heavy professional editor. For everyday jobs – trimming, joining clips, adding text and music – a lean tool is enough.',
      s: [
        ['Cut and join', { ol: ['tVid › Add clip (multi-select) or drop videos and images on the window.', 'Click the timeline to move the playhead; Split (S) to cut a clip, Delete to remove a part.', 'Drag clip edges to trim; Move clip left / right to reorder.', 'Undo / Redo (Ctrl+Z / Ctrl+Y) any edit; Duplicate clip (Ctrl+D).'] }],
        ['Transitions, text, music', ['Select a clip › transition in: fade, dissolve, through black / white, slide, wipe, circle…', 'Text: move the playhead › Text, type the words; choose position, size, color, background, animation.', 'Background music: loops if shorter than the video, Fade music, Duck music under speech.']],
        ['Export', ['Quality 720p, 1080p, 2K, 4K; 24 – 60 frames per second.', 'Export with GPU (NVIDIA) for speed; if it fails the app offers CPU export.', 'Save the .tmkv project to edit later.']],
      ],
      faq: [['Does it work on a slow computer?', 'Yes – tVid renders with ffmpeg and needs no powerful graphics card; 1080p on an office PC is just a little slower.'], ['Is there a watermark on exported videos?', 'No. tMediaKit adds no logo to your videos.']],
      cta: 'tVid: a 5-row timeline (clips, overlays, text, subtitles, audio), transitions, MP4 export up to 4K.',
    },
  },
  {
    id: 'v-subs', topic: 'video', icon: 'captions', tool: '', rel: ['v-cut', 'k-sync'],
    vi: {
      slug: 'tao-phu-de-tu-dong-cho-video', name: 'Phụ đề tự động cho video',
      title: 'Cách tạo phụ đề tự động cho video tiếng Việt ngay trên máy tính',
      desc: 'Nhận dạng giọng nói thành phụ đề có thời gian bằng whisper.cpp chạy trên máy – không tải video lên mạng. Sửa từng dòng, thêm SRT, xuất video có phụ đề.',
      lead: 'Phụ đề giúp người xem hiểu video khi tắt tiếng – rất quan trọng với video mạng xã hội. Gõ tay từng câu mất thời gian; nhận dạng giọng nói làm việc đó trong vài phút.',
      s: [
        ['Tạo phụ đề tự động', { ol: ['Thêm video vào tVid.', 'Bấm Phụ đề tự động – lần đầu app tải mô hình nhận dạng (một lần).', 'App nghe cả video và tạo hàng phụ đề trên timeline.', 'Bấm đúp vào từng dòng để sửa chữ sai; kéo để chỉnh thời gian.', 'Xuất – phụ đề được ghi thẳng vào hình.'] }],
        ['Riêng tư và chính xác', ['Nhận dạng chạy hoàn toàn trên máy bằng whisper.cpp – video không rời khỏi máy.', 'Tiếng ồn, nhạc nền to làm giảm độ chính xác: dùng tAud › Giảm ồn hoặc Lọc giọng nói trước nếu cần.']],
        ['Dùng file phụ đề có sẵn', ['Kéo thả file .srt vào tVid để thêm vào hàng phụ đề.', 'Cần làm karaoke thay vì phụ đề: dùng tKar để chữ đổi màu từng chữ.']],
      ],
      faq: [['Phụ đề tự động có hỗ trợ tiếng Việt không?', 'Có. Mô hình nhận dạng đa ngôn ngữ nhận được tiếng Việt, tiếng Anh và nhiều ngôn ngữ khác.'], ['Có cần mạng không?', 'Chỉ lần đầu để tải mô hình; sau đó nhận dạng chạy không cần mạng.']],
      cta: 'tVid: phụ đề tự động trên máy, sửa từng dòng, thêm SRT, xuất video có phụ đề.',
    },
    en: {
      slug: 'auto-generate-subtitles-for-video', name: 'Automatic subtitles for video',
      title: 'How to auto-generate subtitles for a video on your own computer',
      desc: 'Turn speech into timed subtitles with whisper.cpp running locally – nothing is uploaded. Edit each line, add an existing SRT and export with subtitles.',
      lead: 'Subtitles let people follow a video with the sound off – essential for social media. Typing every line takes ages; speech recognition does it in minutes.',
      s: [
        ['Generate subtitles', { ol: ['Add the video to tVid.', 'Click Auto subtitles – the first time, the recognition model is downloaded once.', 'The app listens to the whole video and fills the subtitle row on the timeline.', 'Double-click a line to fix wrong words; drag to adjust timing.', 'Export – the subtitles are burned into the picture.'] }],
        ['Private and accurate', ['Recognition runs entirely on your computer with whisper.cpp – the video never leaves it.', 'Noise and loud music reduce accuracy: clean the audio first with tAud › Reduce noise or Voice filter if needed.']],
        ['Using an existing subtitle file', ['Drop an .srt file on tVid to add it to the subtitle row.', 'Want karaoke instead of subtitles? Use tKar for word-by-word color fill.']],
      ],
      faq: [['Does it support languages other than English?', 'Yes. The multilingual model recognizes Vietnamese, English and many other languages.'], ['Do I need internet?', 'Only once to download the model; recognition then works offline.']],
      cta: 'tVid: on-device auto subtitles, line editing, SRT import, export with burned-in subtitles.',
    },
  },
  {
    id: 'v-vertical', topic: 'video', icon: 'smartphone', tool: '', rel: ['v-cut', 'i-crop'],
    vi: {
      slug: 'chuyen-video-ngang-sang-doc-9-16-tiktok', name: 'Video ngang sang dọc 9:16 cho TikTok',
      title: 'Chuyển video ngang sang dọc 9:16 cho TikTok, Reels, Shorts',
      desc: 'Đổi khung video 16:9 sang 9:16 (hoặc 1:1, 4:5) mà không bị méo: nền mờ lấp chỗ trống, thêm chữ, phụ đề, nhạc rồi xuất MP4 đúng chuẩn TikTok, Reels, YouTube Shorts.',
      lead: 'Video quay ngang đăng lên TikTok, Reels hay Shorts sẽ có hai dải đen lớn. Cách phổ biến là đặt video vào khung dọc 9:16 với nền mờ phía sau – trông chuyên nghiệp hơn nhiều.',
      s: [
        ['Các bước trong tVid', { ol: ['Thêm video vào tVid.', 'Hàng tùy chọn trên: Khung 9:16 (hoặc 1:1, 4:5 cho Instagram).', 'Bật Nền mờ: phần trống được lấp bằng chính video phóng to, làm mờ.', 'Thêm Chữ tiêu đề, Phụ đề tự động, Nhạc nền.', 'Xuất 1080p (1080 × 1920).'] }],
        ['Mẹo cho video dọc', ['Đặt chữ ở giữa khung trên / dưới, tránh mép dưới nơi ứng dụng che bởi nút và mô tả.', 'Video dưới 60 giây giữ người xem tốt hơn; tách đoạn hay nhất bằng Tách (S).', 'Phụ đề lớn, dễ đọc vì đa số người xem tắt tiếng.']],
      ],
      faq: [['Có cắt mất hai bên video không?', 'Không. Video giữ nguyên khung hình, nằm giữa khung dọc; Nền mờ chỉ lấp chỗ trống.'], ['Kích thước chuẩn TikTok là bao nhiêu?', '1080 × 1920 (9:16). tVid xuất đúng kích thước này khi chọn Khung 9:16 và chất lượng 1080p.']],
      cta: 'tVid: khung 9:16 / 1:1 / 4:5, nền mờ, chữ, phụ đề tự động, nhạc nền.',
    },
    en: {
      slug: 'convert-landscape-video-to-vertical-9-16', name: 'Landscape video to vertical 9:16',
      title: 'Convert a landscape video to vertical 9:16 for TikTok, Reels, Shorts',
      desc: 'Reframe a 16:9 video to 9:16 (or 1:1, 4:5) without distortion: blurred fill, text, subtitles and music, then export an MP4 ready for TikTok, Reels, Shorts.',
      lead: 'A landscape video posted to TikTok, Reels or Shorts gets two big black bars. The popular fix is placing it inside a 9:16 frame with a blurred copy behind – it looks far more polished.',
      s: [
        ['Steps in tVid', { ol: ['Add the video to tVid.', 'Top option row: Frame 9:16 (or 1:1, 4:5 for Instagram).', 'Turn on Blurred fill: the empty area is filled with the video itself, enlarged and blurred.', 'Add a title Text, Auto subtitles, Music.', 'Export at 1080p (1080 × 1920).'] }],
        ['Tips for vertical videos', ['Keep text in the upper / lower middle, away from the bottom edge covered by app buttons and captions.', 'Under 60 seconds keeps viewers better; cut the best part with Split (S).', 'Large, readable subtitles – most people watch muted.']],
      ],
      faq: [['Are the sides of the video cropped?', 'No. The video keeps its full frame in the middle; Blurred fill only fills the empty space.'], ['What size does TikTok want?', '1080 × 1920 (9:16). tVid exports exactly that with Frame 9:16 and 1080p quality.']],
      cta: 'tVid: 9:16 / 1:1 / 4:5 frames, blurred fill, text, auto subtitles, music.',
    },
  },
  {
    id: 'v-import', topic: 'video', icon: 'layers', tool: '', rel: ['v-cut'],
    vi: {
      slug: 'mo-project-premiere-davinci-capcut-vegas', name: 'Mở project Premiere, DaVinci, CapCut, Vegas',
      title: 'Mở project Premiere, DaVinci, Final Cut, CapCut, Vegas để dựng tiếp',
      desc: 'Chuyển project sang tVid qua FCP 7 XML, FCPXML, OpenTimelineIO, EDL hoặc draft CapCut: giữ clip, tốc độ, chuyển cảnh, lớp phủ, âm thanh, chữ.',
      lead: 'Đang dựng dở trên máy khác, phần mềm khác? Phần lớn phần mềm dựng phim xuất được timeline ra định dạng mở. tVid đọc các định dạng đó để bạn làm tiếp mà không phải dựng lại từ đầu.',
      s: [
        ['Xuất từ phần mềm gốc', ['Premiere Pro, DaVinci Resolve: File › Export › Final Cut Pro XML (FCP 7 XML).', 'Final Cut Pro, DaVinci: FCPXML (.fcpxml / gói .fcpxmld).', 'DaVinci, Kdenlive, Shotcut: OpenTimelineIO (.otio).', 'Vegas Pro: File › Export › Final Cut Pro 7 / DaVinci Resolve (*.xml) – file .veg là định dạng nhị phân riêng.', 'CapCut: file draft_content.json trong thư mục project (bản chưa mã hóa).', 'EDL (.edl): đoạn cắt của track hình – hầu như phần mềm nào cũng xuất được.']],
        ['Nhập vào tVid', { ol: ['tVid › Nhập project, chọn file .xml / .fcpxml / .otio / .edl / draft_content.json.', 'Đặt file video gốc cạnh file project nếu đường dẫn khác máy.', 'Kiểm tra timeline, sửa tiếp và Xuất.'] }],
        ['Những gì không chuyển sang', ['Hiệu ứng màu, keyframe, mặt nạ (mask), plugin riêng của phần mềm gốc.', 'Project CapCut bản mới đã mã hóa – tMediaKit không bẻ mã hóa; hãy xuất XML thay vào đó.']],
      ],
      faq: [['Mở thẳng file .prproj được không?', '.prproj là định dạng riêng của Premiere, đổi theo phiên bản. Hãy xuất Final Cut Pro XML từ Premiere rồi nhập file .xml.'], ['Clip bị báo không tìm thấy?', 'Đường dẫn trong project là của máy cũ. Đặt các file video cạnh file project rồi nhập lại.']],
      cta: 'tVid nhập FCP 7 XML, FCPXML, OTIO, EDL, CapCut – giữ clip, tốc độ, chuyển cảnh, lớp phủ, âm thanh, chữ.',
    },
    en: {
      slug: 'open-premiere-davinci-capcut-vegas-projects', name: 'Open Premiere, DaVinci, CapCut, Vegas projects',
      title: 'Open Premiere, DaVinci, Final Cut, CapCut and Vegas projects',
      desc: 'Move a project into tVid via FCP 7 XML, FCPXML, OpenTimelineIO, EDL or a CapCut draft: clips, speed, transitions, overlays, audio and text come across.',
      lead: 'Halfway through an edit on another computer or editor? Most editors export the timeline to an open format, and tVid reads those so you can continue without starting over.',
      s: [
        ['Export from the original editor', ['Premiere Pro, DaVinci Resolve: File › Export › Final Cut Pro XML (FCP 7 XML).', 'Final Cut Pro, DaVinci: FCPXML (.fcpxml / .fcpxmld bundle).', 'DaVinci, Kdenlive, Shotcut: OpenTimelineIO (.otio).', 'Vegas Pro: File › Export › Final Cut Pro 7 / DaVinci Resolve (*.xml) – .veg is a private binary format.', 'CapCut: draft_content.json in the project folder (unencrypted versions).', 'EDL (.edl): video-track cuts – almost every editor exports it.']],
        ['Import into tVid', { ol: ['tVid › Import project, choose the .xml / .fcpxml / .otio / .edl / draft_content.json file.', 'Put the source media next to the project file if paths differ.', 'Check the timeline, keep editing and Export.'] }],
        ['What does not come across', ['Color effects, keyframes, masks and editor-specific plugins.', 'Newer CapCut projects are encrypted – tMediaKit does not break encryption; export XML instead.']],
      ],
      faq: [['Can I open a .prproj directly?', '.prproj is Premiere\'s private format that changes between versions. Export Final Cut Pro XML from Premiere and import the .xml.'], ['Clips reported missing?', 'The project paths point to the old computer. Put the media next to the project file and import again.']],
      cta: 'tVid imports FCP 7 XML, FCPXML, OTIO, EDL and CapCut – clips, speed, transitions, overlays, audio and text.',
    },
  },
  {
    id: 'v-gif', topic: 'video', icon: 'video', tool: '', rel: ['v-cut', 'a-batch'],
    vi: {
      slug: 'chuyen-video-sang-gif-va-mp3', name: 'Video sang GIF, tách nhạc MP3',
      title: 'Cách chuyển video sang ảnh GIF và tách nhạc MP3 từ video',
      desc: 'Cắt đoạn video ngắn thành ảnh động GIF để gửi chat, chèn web; hoặc tách tiếng của video ra MP3 – bằng tVid, tAud, không tải video lên trang web lạ.',
      lead: 'Hai việc nhỏ hay gặp: biến một đoạn video thành GIF để gửi qua chat, và lấy riêng phần âm thanh của video thành file MP3. Cả hai làm trên máy, không phải tải video lên trang web lạ.',
      s: [
        ['Video sang GIF', { ol: ['tVid › Thêm clip, cắt còn đoạn ngắn (vài giây) bằng Tách và kéo mép clip.', 'Chọn Khung, thêm chữ nếu muốn.', 'Xuất, chọn đuôi .gif – ảnh động không có tiếng.'] }, { tip: 'GIF dài, kích thước lớn sẽ rất nặng: giữ dưới 10 giây và chọn chất lượng 720p.' }],
        ['Tách nhạc MP3 từ video', ['Cách 1: tVid › Xuất, chọn đuôi .mp3 – chỉ lấy tiếng của cả timeline.', 'Cách 2: tAud › Mở video – app lấy phần tiếng; cắt, chuẩn hóa âm lượng rồi Lưu thành MP3, M4A, FLAC…']],
      ],
      faq: [['GIF có tiếng không?', 'Không – định dạng GIF không chứa âm thanh. Muốn có tiếng hãy xuất MP4.'], ['Video tải lên trang web khác có an toàn không?', 'Mọi xử lý trong tMediaKit chạy trên máy bạn; video không được gửi đi đâu.']],
      cta: 'tVid xuất MP4, GIF, MP3; tAud mở video lấy tiếng và lưu nhiều định dạng.',
    },
    en: {
      slug: 'convert-video-to-gif-and-mp3', name: 'Video to GIF, extract MP3',
      title: 'How to convert a video to a GIF and extract the audio as MP3',
      desc: 'Turn a short clip into an animated GIF for chats and web pages, or pull the audio out as MP3 – with tVid and tAud, no uploading to converter sites.',
      lead: 'Two small but common jobs: turning a video clip into a GIF for chat, and saving only the audio of a video as an MP3. Both happen on your computer – no uploading videos to unknown sites.',
      s: [
        ['Video to GIF', { ol: ['tVid › Add clip, trim it to a short part (a few seconds) with Split and clip edges.', 'Choose the Frame, add text if you like.', 'Export and choose the .gif extension – an animated image without sound.'] }, { tip: 'Long, large GIFs get heavy: keep it under 10 seconds and use 720p quality.' }],
        ['Extract MP3 from a video', ['Option 1: tVid › Export with the .mp3 extension – the audio of the whole timeline.', 'Option 2: tAud › Open the video – the audio is loaded; trim, normalize and Save as MP3, M4A, FLAC…']],
      ],
      faq: [['Does a GIF have sound?', 'No – GIF has no audio. Export MP4 if you need sound.'], ['Is uploading videos to converter sites safe?', 'tMediaKit processes everything on your computer; your video is not sent anywhere.']],
      cta: 'tVid exports MP4, GIF and MP3; tAud opens videos for their audio and saves many formats.',
    },
  },

  /* ───── Âm thanh ───── */
  {
    id: 'a-cut', topic: 'audio', icon: 'scissors', tool: 'cat-nhac', rel: ['a-loud', 'a-batch'],
    vi: {
      slug: 'cat-nhac-chuong-cat-doan-bai-hat', name: 'Cắt nhạc chuông, cắt đoạn bài hát',
      title: 'Cắt nhạc chuông, cắt đoạn bài hát online miễn phí (có fade)',
      desc: 'Chọn đoạn trên dạng sóng, thêm fade vào / fade ra, tăng âm lượng tối đa rồi tải WAV – ngay trên trình duyệt, nhạc không tải lên mạng. Cần MP3 / M4A thì dùng tAud.',
      lead: 'Cắt điệp khúc làm nhạc chuông, lấy một đoạn nhạc cho video, bỏ phần nói đầu bản ghi… chỉ cần chọn đúng đoạn trên dạng sóng.',
      s: [
        ['Cắt online', { ol: ['Mở công cụ Cắt nhạc, Chọn file nhạc (hoặc video).', 'Kéo chuột trên dạng sóng để chọn đoạn, hoặc nhập giây Bắt đầu / Kết thúc.', 'Đặt Fade vào / Fade ra cho mượt; tích Tăng âm lượng tối đa nếu nhạc nhỏ.', 'Nghe đoạn chọn rồi Tải đoạn đã cắt (WAV).'] }],
        ['Cắt bằng tAud (nhiều định dạng hơn)', ['Kéo chọn đoạn › Giữ đoạn chọn (bỏ phần còn lại) hoặc Cắt bỏ (Delete) đoạn thừa.', 'Fade vào / Fade ra, Âm lượng… cho đoạn chọn; Hoàn tác / Làm lại.', 'Lưu thành MP3, M4A (nhạc chuông iPhone dùng M4A), FLAC, WAV, OGG, OPUS.']],
      ],
      faq: [['Nhạc chuông nên dài bao nhiêu?', 'Thường 20–30 giây; iPhone giới hạn nhạc chuông khoảng 30 giây.'], ['Có tải nhạc lên máy chủ không?', 'Không. Công cụ Cắt nhạc chạy hoàn toàn trên trình duyệt.']],
      cta: 'tAud: sửa trên dạng sóng, hoàn tác / làm lại, lưu MP3, M4A, FLAC, WAV, OGG, OPUS.',
    },
    en: {
      slug: 'cut-ringtone-trim-song-online', name: 'Cut a ringtone, trim a song',
      title: 'Cut a ringtone or trim part of a song online for free (with fades)',
      desc: 'Select a part on the waveform, add fade in / out, maximize the volume and download WAV – in your browser, nothing uploaded. Need MP3 / M4A? Use tAud.',
      lead: 'Cutting a chorus for a ringtone, a music bed for a video, or the chatter at the start of a recording – just select the right part on the waveform.',
      s: [
        ['Trim online', { ol: ['Open the Audio cutter, Choose audio file (or a video).', 'Drag on the waveform to select, or type the Start / End seconds.', 'Set Fade in / Fade out for smooth edges; tick Maximize volume if it is quiet.', 'Play the selection, then Download cut (WAV).'] }],
        ['Trim with tAud (more formats)', ['Drag to select › Keep selection (drop the rest) or Cut (Delete) the unwanted part.', 'Fade in / Fade out, Volume… on the selection; Undo / Redo.', 'Save as MP3, M4A (iPhone ringtones use M4A), FLAC, WAV, OGG, OPUS.']],
      ],
      faq: [['How long should a ringtone be?', 'Usually 20–30 seconds; iPhone ringtones are limited to about 30 seconds.'], ['Is my music uploaded?', 'No. The Audio cutter runs entirely in your browser.']],
      cta: 'tAud: waveform editing, undo / redo, save MP3, M4A, FLAC, WAV, OGG, OPUS.',
    },
  },
  {
    id: 'a-loud', topic: 'audio', icon: 'volume-2', tool: '', rel: ['a-noise', 'a-batch'],
    vi: {
      slug: 'chuan-hoa-am-luong-lufs-youtube-podcast', name: 'Chuẩn hóa âm lượng (LUFS)',
      title: 'Chuẩn hóa âm lượng -16 LUFS cho YouTube, podcast, video mạng xã hội',
      desc: 'Bản thu lúc to lúc nhỏ, bài này lớn hơn bài kia? Chuẩn hóa âm lượng theo LUFS cho đều tai nghe. Cách làm một file hoặc cả thư mục bằng tAud trong tMediaKit.',
      lead: 'Âm lượng "nghe được" không đo bằng đỉnh sóng mà bằng độ to cảm nhận (LUFS). Chuẩn hóa về một mức chung giúp các bài, các tập podcast nghe đều nhau và không bị nền tảng hạ âm lượng.',
      s: [
        ['LUFS là gì, chọn mức nào', ['LUFS đo độ to trung bình mà tai người cảm nhận, khác với đỉnh (peak).', '-16 LUFS: mức thường dùng cho podcast và video trên điện thoại; YouTube, Spotify tự hạ các bản to hơn khoảng -14 LUFS.', 'Giữ đỉnh thật (true peak) dưới -1,5 dB để không bị rè sau khi nén MP3.']],
        ['Chuẩn hóa một file', { ol: ['tAud › Mở file.', 'Bấm Chuẩn hóa âm lượng (-16 LUFS).', 'Nghe thử, Hoàn tác nếu chưa ưng, Lưu thành MP3 / M4A…'] }],
        ['Chuẩn hóa cả thư mục', ['tAud › Hàng loạt… › chọn thư mục, định dạng đích, tích chuẩn hóa âm lượng – mọi file ra cùng một độ to.']],
      ],
      faq: [['Chuẩn hóa khác gì tăng âm lượng?', 'Tăng âm lượng nhân cả file lên một mức cố định; chuẩn hóa LUFS đo độ to thật rồi đưa về mức đích, có giới hạn đỉnh nên không bị rè.'], ['Có làm giảm chất lượng không?', 'Không đáng kể; tAud xử lý trên bản WAV làm việc, chỉ nén khi bạn Lưu thành MP3 / M4A.']],
      cta: 'tAud: chuẩn hóa -16 LUFS, nén dải động, hàng loạt cả thư mục.',
    },
    en: {
      slug: 'normalize-loudness-lufs-youtube-podcast', name: 'Normalize loudness (LUFS)',
      title: 'Normalize loudness to -16 LUFS for YouTube, podcasts and social video',
      desc: 'Recordings jumping between loud and quiet, songs louder than each other? Normalize to a LUFS target so they sound even – one file or a whole folder.',
      lead: 'Perceived volume is measured not by the waveform peak but by loudness (LUFS). Normalizing to one target makes songs and podcast episodes sound even and avoids platforms turning you down.',
      s: [
        ['What LUFS is and which target', ['LUFS measures the average loudness the ear perceives, unlike peak level.', '-16 LUFS: common for podcasts and mobile video; YouTube and Spotify turn down anything louder than about -14 LUFS.', 'Keep true peak below -1.5 dB to avoid distortion after MP3 encoding.']],
        ['Normalize one file', { ol: ['tAud › Open the file.', 'Click Normalize loudness (-16 LUFS).', 'Listen, Undo if needed, Save as MP3 / M4A…'] }],
        ['Normalize a whole folder', ['tAud › Batch… › choose the folder, target format, tick normalize loudness – every file comes out at the same loudness.']],
      ],
      faq: [['How is normalizing different from raising volume?', 'Raising volume multiplies by a fixed amount; LUFS normalization measures real loudness and brings it to a target with a peak limit, so it does not distort.'], ['Does it reduce quality?', 'Not noticeably; tAud works on a WAV working copy and only compresses when you Save as MP3 / M4A.']],
      cta: 'tAud: -16 LUFS normalization, compressor, whole-folder batch.',
    },
  },
  {
    id: 'a-noise', topic: 'audio', icon: 'eraser', tool: '', rel: ['a-loud', 'v-subs'],
    vi: {
      slug: 'giam-on-loc-giong-noi-ban-thu-am', name: 'Giảm ồn, lọc giọng nói bản thu',
      title: 'Cách giảm ồn, lọc giọng nói cho bản thu âm, video quay điện thoại',
      desc: 'Bỏ tiếng xì nền, tiếng ù điện, làm giọng nói rõ và đều hơn: Giảm ồn, Lọc giọng nói, Nén dải động trong tAud. Áp cho cả file hoặc riêng đoạn chọn, hoàn tác được.',
      lead: 'Bản thu bằng điện thoại, micro rẻ thường có tiếng xì, tiếng ù hoặc giọng lúc to lúc nhỏ. Vài bước xử lý cơ bản đủ làm bản thu nghe sạch hơn rõ rệt.',
      s: [
        ['Các bước nên làm theo thứ tự', { ol: ['tAud › Mở file (cả video – app lấy tiếng).', 'Giảm ồn: bớt tiếng xì nền và tiếng ù tần số thấp.', 'Hiệu ứng khác › Lọc giọng nói: cắt dải quá trầm và quá cao không thuộc giọng nói.', 'Hiệu ứng khác › Nén dải động: giọng đều hơn, đoạn nói nhỏ nghe rõ hơn.', 'Chuẩn hóa âm lượng, rồi Lưu thành.'] }],
        ['Mẹo', ['Có đoạn chọn thì hiệu ứng chỉ áp cho đoạn đó – tiện xử lý riêng đoạn ồn.', 'Cắt khoảng lặng đầu và cuối để bản thu gọn hơn.', 'Ctrl+Z / Ctrl+Y để so trước – sau.']],
      ],
      faq: [['Giảm ồn có làm méo giọng không?', 'Giảm ồn quá mạnh có thể làm giọng "kim loại". tAud dùng mức vừa phải; nếu thấy méo, Hoàn tác và chỉ áp cho đoạn ồn.'], ['Có xử lý tiếng nhạc nền to được không?', 'Giảm ồn không bỏ được nhạc. Muốn tách giọng khỏi nhạc hãy dùng tách giọng AI trong tKar.']],
      cta: 'tAud: Giảm ồn, Lọc giọng nói, Nén dải động, áp cho đoạn chọn, hoàn tác / làm lại.',
    },
    en: {
      slug: 'reduce-noise-clean-up-voice-recording', name: 'Reduce noise, clean up a voice recording',
      title: 'How to reduce noise and clean up a voice recording or phone video',
      desc: 'Remove hiss and hum, make speech clearer and more even: Reduce noise, Voice filter and Compressor in tAud – whole file or just a selection, with undo.',
      lead: 'Phone and budget-mic recordings often have hiss, hum or a voice that jumps in level. A few basic steps make them sound much cleaner.',
      s: [
        ['Steps, in this order', { ol: ['tAud › Open the file (videos too – the audio is used).', 'Reduce noise: less background hiss and low-frequency hum.', 'More effects › Voice filter: cut the very low and very high bands outside speech.', 'More effects › Compressor: a more even voice, quiet parts easier to hear.', 'Normalize loudness, then Save as.'] }],
        ['Tips', ['With a selection, an effect only changes that part – handy for one noisy passage.', 'Trim silence at start and end for a tighter recording.', 'Ctrl+Z / Ctrl+Y to compare before and after.']],
      ],
      faq: [['Does noise reduction distort the voice?', 'Too much can sound "metallic". tAud uses a moderate setting; if you hear artifacts, Undo and apply it only to the noisy part.'], ['Can it remove loud background music?', 'Noise reduction does not remove music. To separate a voice from music, use AI vocal separation in tKar.']],
      cta: 'tAud: Reduce noise, Voice filter, Compressor, selection-only effects, undo / redo.',
    },
  },
  {
    id: 'a-batch', topic: 'audio', icon: 'file-audio', tool: '', rel: ['a-loud', 'a-cut'],
    vi: {
      slug: 'chuyen-dinh-dang-am-thanh-hang-loat', name: 'Chuyển định dạng âm thanh hàng loạt',
      title: 'Chuyển định dạng âm thanh hàng loạt: WAV, FLAC sang MP3, M4A',
      desc: 'Đổi cả thư mục nhạc WAV, FLAC, WMA, OGG sang MP3, M4A, FLAC, OPUS trong một lần, kèm chuẩn hóa âm lượng nếu muốn. Chạy trên máy, không giới hạn số file.',
      lead: 'Thư viện nhạc lẫn lộn nhiều định dạng, file WAV quá nặng, xe hơi chỉ đọc MP3… Chuyển hàng loạt giải quyết trong một lần thay vì mở từng file.',
      s: [
        ['Các bước', { ol: ['tAud › Hàng loạt…', 'Chọn thư mục chứa nhạc.', 'Chọn định dạng đích: MP3, M4A (AAC), FLAC, WAV, OGG, OPUS.', 'Tích chuẩn hóa âm lượng nếu muốn mọi bài to đều nhau.', 'Kết quả nằm trong thư mục con, file gốc giữ nguyên.'] }],
        ['Chọn định dạng nào', ['MP3: chạy ở mọi thiết bị, xe hơi, loa cũ.', 'M4A (AAC): nhỏ hơn MP3 ở cùng chất lượng, hợp iPhone.', 'FLAC: không mất chất lượng, để lưu trữ.', 'OPUS: rất nhỏ, hợp giọng nói, podcast.']],
      ],
      faq: [['Đổi MP3 sang FLAC có làm nhạc hay hơn không?', 'Không. FLAC chỉ giữ nguyên chất lượng của nguồn; MP3 đã mất chi tiết thì không lấy lại được.'], ['Có giới hạn số file không?', 'Không. tAud xử lý trên máy, từng file một, không giới hạn.']],
      cta: 'tAud: chuyển hàng loạt cả thư mục, kèm chuẩn hóa âm lượng.',
    },
    en: {
      slug: 'batch-convert-audio-wav-flac-to-mp3', name: 'Batch-convert audio formats',
      title: 'Batch-convert audio: WAV and FLAC to MP3 or M4A in one go',
      desc: 'Convert a whole folder of WAV, FLAC, WMA or OGG to MP3, M4A, FLAC or OPUS at once, with optional loudness normalization. Runs locally with no file limit.',
      lead: 'A library of mixed formats, WAV files that are too big, a car stereo that only plays MP3… Batch conversion fixes it in one pass instead of opening files one by one.',
      s: [
        ['Steps', { ol: ['tAud › Batch…', 'Choose the folder with your music.', 'Choose the target: MP3, M4A (AAC), FLAC, WAV, OGG, OPUS.', 'Tick loudness normalization if every song should be equally loud.', 'Results go to a subfolder; originals are untouched.'] }],
        ['Which format', ['MP3: plays everywhere – cars, old speakers.', 'M4A (AAC): smaller than MP3 at the same quality, good for iPhone.', 'FLAC: lossless, for archiving.', 'OPUS: very small, great for speech and podcasts.']],
      ],
      faq: [['Does converting MP3 to FLAC improve quality?', 'No. FLAC only preserves the source quality; detail already lost in MP3 cannot come back.'], ['Is there a file limit?', 'No. tAud works locally, one file after another, with no limit.']],
      cta: 'tAud: whole-folder batch conversion with loudness normalization.',
    },
  },

  /* ───── Hình ảnh ───── */
  {
    id: 'i-heic', topic: 'anh', icon: 'smartphone', tool: 'doi-dinh-dang-anh', rel: ['i-resize', 'i-crop'],
    vi: {
      slug: 'doi-anh-heic-sang-jpg', name: 'Đổi ảnh HEIC iPhone sang JPG',
      title: 'Cách đổi ảnh HEIC của iPhone sang JPG trên máy tính Windows',
      desc: 'Ảnh iPhone đuôi .heic không mở được trên Windows? Đổi HEIC sang JPG, PNG, WebP hàng loạt bằng tPix, hoặc trên Safari với công cụ online.',
      lead: 'iPhone lưu ảnh dạng HEIC để tiết kiệm dung lượng, nhưng nhiều phần mềm Windows, trang web và máy in chưa đọc được. Đổi sang JPG là cách chắc chắn nhất để chia sẻ.',
      s: [
        ['Đổi bằng tPix (Windows)', { ol: ['tPix › Mở ảnh HEIC (kéo thả cả thư mục cũng được).', 'Xem tức thì, chỉnh xoay / cắt / màu nếu muốn.', 'Một ảnh: Lưu bản sao, chọn JPG. Nhiều ảnh: Hàng loạt… › chọn thư mục › JPG.', 'Kết quả ở thư mục con tMediaKit, ảnh gốc giữ nguyên.'] }],
        ['Đổi online', ['Công cụ Đổi định dạng ảnh chạy trên trình duyệt: JPG, PNG, WebP, chỉnh chất lượng, kích thước, xoay.', 'Trình duyệt chỉ đọc được HEIC trên Safari (iPhone, Mac); trên Windows hãy dùng tPix.']],
        ['Nên chọn chất lượng bao nhiêu', ['JPG chất lượng 85–90 gần như không khác bản gốc, dung lượng nhỏ.', 'Cần nền trong suốt: PNG. Đăng web: WebP nhỏ hơn JPG.']],
      ],
      faq: [['Đổi HEIC sang JPG có mất chất lượng không?', 'Rất ít ở chất lượng 85–90; mắt thường khó thấy khác biệt.'], ['Có cài thêm codec HEIC của Microsoft không?', 'Không cần – tPix đọc HEIC qua ffmpeg (app tự tải một lần, chạy như chương trình riêng).']],
      cta: 'tPix: xem và đổi HEIC, WebP, AVIF, TIFF sang JPG / PNG hàng loạt.',
    },
    en: {
      slug: 'convert-heic-to-jpg', name: 'Convert iPhone HEIC to JPG',
      title: 'How to convert iPhone HEIC photos to JPG on a Windows PC',
      desc: 'iPhone .heic photos won\'t open on Windows or when shared? Batch-convert HEIC to JPG, PNG or WebP with tPix, or in Safari with the online tool.',
      lead: 'iPhones save photos as HEIC to save space, but many Windows apps, websites and printers can\'t read it. Converting to JPG is the safest way to share.',
      s: [
        ['Convert with tPix (Windows)', { ol: ['tPix › Open the HEIC image (or drop a whole folder).', 'View instantly; rotate / crop / adjust color if you like.', 'One photo: Save a copy as JPG. Many: Batch… › choose the folder › JPG.', 'Results go to a tMediaKit subfolder; originals are untouched.'] }],
        ['Convert online', ['The Image converter runs in your browser: JPG, PNG, WebP, quality, size, rotation.', 'Browsers only decode HEIC in Safari (iPhone, Mac); on Windows use tPix.']],
        ['Which quality', ['JPG at quality 85–90 is almost identical to the original and much smaller.', 'Need transparency: PNG. For the web: WebP is smaller than JPG.']],
      ],
      faq: [['Does HEIC to JPG lose quality?', 'Very little at quality 85–90; hard to see with the naked eye.'], ['Do I need Microsoft\'s HEIC codec?', 'No – tPix reads HEIC through ffmpeg (downloaded once by the app, runs as a separate program).']],
      cta: 'tPix: view and batch-convert HEIC, WebP, AVIF and TIFF to JPG / PNG.',
    },
  },
  {
    id: 'i-resize', topic: 'anh', icon: 'image', tool: 'doi-dinh-dang-anh', rel: ['i-heic', 'i-crop'],
    vi: {
      slug: 'giam-dung-luong-anh-hang-loat', name: 'Giảm dung lượng, đổi kích thước ảnh',
      title: 'Giảm dung lượng ảnh, đổi kích thước ảnh hàng loạt miễn phí',
      desc: 'Ảnh điện thoại 5–10 MB quá nặng để gửi email, đăng web? Thu cạnh dài về 1920 hoặc 1280 px, chọn chất lượng, đổi sang WebP – online hoặc cả thư mục bằng tPix.',
      lead: 'Ảnh chụp bằng điện thoại thường lớn gấp nhiều lần mức cần cho màn hình, email hay trang web. Thu nhỏ kích thước và chọn định dạng phù hợp giảm dung lượng tới 80–90%.',
      s: [
        ['Online, ngay trên trình duyệt', { ol: ['Mở công cụ Đổi định dạng ảnh, Chọn ảnh (chọn nhiều được).', 'Cạnh dài tối đa: 1920 (xem trên máy tính) hoặc 1280 / 1080 (mạng xã hội, email).', 'Định dạng JPG hoặc WebP, chất lượng 80–85.', 'Xử lý rồi Tải tất cả.'] }],
        ['Cả thư mục bằng tPix', ['tPix › chỉnh Kích thước (cạnh dài) và các chỉnh sửa khác trên một ảnh mẫu.', 'Hàng loạt… › chọn thư mục › định dạng: mọi ảnh được áp cùng chỉnh sửa, kết quả ở thư mục con.']],
        ['Kích thước gợi ý', ['Đăng web: 1920 px, WebP / JPG 80.', 'Email, chat: 1280 px.', 'Ảnh đại diện, sản phẩm vuông: cắt 1:1 rồi 1080 px.']],
      ],
      faq: [['Ảnh có bị tải lên máy chủ không?', 'Không. Công cụ online xử lý trên trình duyệt; tPix xử lý trên máy.'], ['Giảm kích thước có làm mờ ảnh không?', 'Ở 1920 px ảnh vẫn nét trên màn hình máy tính; chỉ in khổ lớn mới cần ảnh gốc.']],
      cta: 'tPix: chỉnh một lần, áp cho cả thư mục ảnh – kích thước, định dạng, màu, cắt, xoay.',
    },
    en: {
      slug: 'resize-and-compress-images-in-bulk', name: 'Resize and compress images',
      title: 'Resize and compress images in bulk for free',
      desc: '5–10 MB phone photos too heavy for email or the web? Shrink the long edge to 1920 or 1280 px, pick a quality, switch to WebP – online or a whole folder with tPix.',
      lead: 'Phone photos are many times larger than a screen, email or web page needs. Resizing and choosing the right format cuts file size by 80–90%.',
      s: [
        ['Online, in your browser', { ol: ['Open the Image converter, Choose images (several at once).', 'Max long edge: 1920 (desktop viewing) or 1280 / 1080 (social, email).', 'Format JPG or WebP, quality 80–85.', 'Process, then Download all.'] }],
        ['A whole folder with tPix', ['tPix › set Size (long edge) and any other edits on a sample image.', 'Batch… › choose the folder › format: every image gets the same edits, output in a subfolder.']],
        ['Suggested sizes', ['Web: 1920 px, WebP / JPG 80.', 'Email, chat: 1280 px.', 'Avatars, square product shots: crop 1:1 then 1080 px.']],
      ],
      faq: [['Are my photos uploaded?', 'No. The online tool runs in your browser; tPix runs on your computer.'], ['Does resizing blur photos?', 'At 1920 px photos stay sharp on screens; only large prints need the original.']],
      cta: 'tPix: edit once, apply to a whole folder – size, format, color, crop, rotation.',
    },
  },
  {
    id: 'i-crop', topic: 'anh', icon: 'crop', tool: '', rel: ['i-resize', 'v-vertical'],
    vi: {
      slug: 'cat-anh-theo-ti-le-mang-xa-hoi', name: 'Cắt ảnh theo tỉ lệ mạng xã hội',
      title: 'Cắt ảnh theo tỉ lệ 1:1, 4:5, 9:16 và chỉnh màu cho mạng xã hội',
      desc: 'Cắt ảnh đúng tỉ lệ Facebook, Instagram, TikTok (1:1, 4:5, 16:9, 9:16), chỉnh sáng, tương phản, nhiệt độ màu, bộ lọc, viền trắng – một ảnh hay cả thư mục bằng tPix.',
      lead: 'Mỗi mạng xã hội ưu tiên một tỉ lệ khung: vuông 1:1, dọc 4:5, dọc dài 9:16. Cắt đúng tỉ lệ trước khi đăng giúp ảnh không bị ứng dụng tự cắt mất chi tiết.',
      s: [
        ['Tỉ lệ cho từng nơi', ['Instagram bài đăng: 1:1 hoặc 4:5 (dọc, chiếm nhiều màn hình hơn).', 'Story, Reels, TikTok: 9:16.', 'Facebook, YouTube thumbnail: 16:9.']],
        ['Cắt và chỉnh trong tPix', { ol: ['tPix › Mở ảnh.', 'Cắt theo tỉ lệ: chọn 1:1, 4:3, 3:2, 16:9, 9:16, 4:5 – lấy phần giữa ảnh.', 'Chỉnh Độ sáng, Tương phản, Bão hòa màu, Nhiệt độ màu (lạnh – ấm), Độ nét.', 'Bộ lọc màu (đen trắng, hoài cổ, phim màu…), Tối góc ảnh, Viền trắng.', 'Lưu bản sao, hoặc Hàng loạt… để áp cho cả thư mục.'] }],
      ],
      faq: [['Cắt có giữ được phần mình muốn không?', 'tPix lấy phần giữa ảnh. Nếu chủ thể lệch mép, hãy chụp chừa khoảng trống hoặc cắt thủ công trước.'], ['Chỉnh sửa có làm hỏng ảnh gốc không?', 'Không, cho tới khi bạn chọn Lưu đè; mặc định là Lưu bản sao.']],
      cta: 'tPix: cắt theo tỉ lệ, chỉnh màu, 7 bộ lọc, tối góc, viền trắng, xử lý hàng loạt.',
    },
    en: {
      slug: 'crop-photos-for-social-media', name: 'Crop photos for social media',
      title: 'Crop photos to 1:1, 4:5, 9:16 and adjust color for social media',
      desc: 'Crop to the right ratio for Facebook, Instagram and TikTok (1:1, 4:5, 16:9, 9:16), adjust color, add filters and a border – one photo or a whole folder.',
      lead: 'Each social network prefers a frame: square 1:1, portrait 4:5, tall 9:16. Cropping before posting stops the app from cutting off details on its own.',
      s: [
        ['Ratios by platform', ['Instagram posts: 1:1 or 4:5 (portrait fills more of the screen).', 'Stories, Reels, TikTok: 9:16.', 'Facebook, YouTube thumbnails: 16:9.']],
        ['Crop and adjust in tPix', { ol: ['tPix › Open image.', 'Crop to ratio: 1:1, 4:3, 3:2, 16:9, 9:16, 4:5 – centered.', 'Adjust Brightness, Contrast, Saturation, Color temperature (cool – warm), Sharpness.', 'Color filter (black & white, vintage, cross process…), Vignette, White border.', 'Save a copy, or Batch… to apply to a whole folder.'] }],
      ],
      faq: [['Will the crop keep my subject?', 'tPix crops from the center. If the subject is near an edge, leave space when shooting or crop manually first.'], ['Does editing change the original?', 'No, unless you choose Overwrite; Save a copy is the default.']],
      cta: 'tPix: ratio crop, color adjustments, 7 filters, vignette, white border, batch processing.',
    },
  },
  /* ───── Dựng video (thêm 21/12/2026) ───── */
  {
    id: 'v-text', topic: 'video', icon: 'type', tool: '', date: '2026-12-21', rel: ['v-subs', 'v-overlay', 'v-vertical'],
    vi: {
      slug: 'chen-chu-tieu-de-vao-video', name: 'Chèn chữ, tiêu đề vào video',
      title: 'Cách chèn chữ, tiêu đề vào video: vị trí, màu, nền chữ, hiệu ứng',
      desc: 'Thêm tiêu đề, chú thích, tên người nói vào video: vị trí trên / giữa / dưới, cỡ, màu, nền chữ, hiệu ứng mờ dần, bật lên – kéo trên timeline để đổi thời gian.',
      lead: 'Chữ trên video giúp người xem nắm ý chính ngay cả khi tắt tiếng: tiêu đề mở đầu, tên người nói, giá sản phẩm, lời kêu gọi cuối video… Trong tVid, mỗi dòng chữ là một khối trên hàng Chữ của timeline.',
      s: [
        ['Thêm chữ', { ol: ['Bấm trên timeline để đặt đầu đọc tại lúc chữ cần hiện.', 'Bấm Chữ, nhập nội dung và số giây hiển thị.', 'Khối chữ xuất hiện ở hàng Chữ; kéo khối để dời, kéo mép để đổi độ dài.', 'Bấm đúp vào khối để sửa nội dung.'] }],
        ['Định dạng chữ', ['Vị trí: dưới, giữa hoặc trên khung hình.', 'Cỡ chữ và Màu chữ: trắng, vàng, đỏ, xanh lá, xanh dương, đen.', 'Nền chữ: dải nền mờ phía sau giúp chữ đọc rõ trên hình sáng.', 'Hiệu ứng: mờ dần hoặc bật lên khi chữ xuất hiện.']],
        ['Mẹo', ['Mỗi khối chữ ngắn gọn, đủ thời gian đọc (khoảng 1 giây cho 3–4 chữ).', 'Video dọc 9:16: đặt chữ ở giữa hoặc trên để không bị nút của ứng dụng che.', 'Cần cả đoạn hội thoại thì dùng Phụ đề tự động thay vì gõ từng khối chữ.']],
      ],
      faq: [['Chữ có dấu tiếng Việt hiển thị đúng không?', 'Có. Chữ được dựng bằng phông Unicode đi kèm, hiển thị đúng dấu tiếng Việt khi xuất video.'], ['Sửa chữ sau khi lưu project được không?', 'Được. Lưu project .tmkv, mở lại và bấm đúp vào khối chữ để sửa.']],
      cta: 'tVid: hàng Chữ riêng trên timeline, vị trí, cỡ, màu, nền chữ, hiệu ứng mờ dần / bật lên.',
    },
    en: {
      slug: 'add-text-and-titles-to-video', name: 'Add text and titles to a video',
      title: 'How to add text and titles to a video: position, color, background',
      desc: 'Add titles, captions or speaker names: top / middle / bottom, size, color, a text background, fade or pop animation – drag on the timeline to retime.',
      lead: 'On-screen text tells viewers the key point even with the sound off: an opening title, a speaker name, a price, a call to action… In tVid every text is a block on the Text row of the timeline.',
      s: [
        ['Add text', { ol: ['Click the timeline to put the playhead where the text should appear.', 'Click Text, type the words and how many seconds to show them.', 'The block appears on the Text row; drag it to move, drag its edges to change the duration.', 'Double-click the block to edit the words.'] }],
        ['Style the text', ['Position: bottom, middle or top of the frame.', 'Size and Text color: white, yellow, red, green, blue, black.', 'Text background: a translucent band behind the text keeps it readable on bright shots.', 'Animation: fade or pop when the text appears.']],
        ['Tips', ['Keep each block short and on screen long enough (about 1 second per 3–4 words).', 'Vertical 9:16: keep text in the middle or top so app buttons don\'t cover it.', 'For whole conversations use Auto subtitles instead of typing blocks.']],
      ],
      faq: [['Do accented characters display correctly?', 'Yes. Text is rendered with a bundled Unicode font, so Vietnamese and other accents export correctly.'], ['Can I edit text after saving?', 'Yes. Save the .tmkv project, reopen it and double-click the text block.']],
      cta: 'tVid: a dedicated Text row, position, size, color, text background, fade / pop animation.',
    },
  },
  {
    id: 'v-overlay', topic: 'video', icon: 'layers', tool: '', date: '2026-12-21', rel: ['v-text', 'v-cut'],
    vi: {
      slug: 'chen-logo-watermark-video-trong-video', name: 'Chèn logo, video trong video',
      title: 'Chèn logo, watermark và video trong video (picture-in-picture)',
      desc: 'Đóng dấu logo ở góc video, hoặc đặt video nhỏ đè lên video chính (hình trong hình): chọn góc, cỡ 10 – 100 %, thời gian hiện – bằng hàng Lớp phủ của tVid.',
      lead: 'Logo ở góc giúp video không bị lấy mất nguồn khi chia sẻ; video nhỏ trong video (picture-in-picture) hợp cho video hướng dẫn, phản ứng, so sánh trước – sau.',
      s: [
        ['Chèn logo / ảnh', { ol: ['Chuẩn bị logo dạng PNG nền trong suốt.', 'tVid › Lớp phủ, chọn file logo – mặc định đặt góc trên phải, hiện tới hết video.', 'Chọn Vị trí (4 góc hoặc giữa) và Cỡ (10 – 100 % chiều rộng khung).', 'Kéo khối trên hàng Lớp phủ để đổi lúc bắt đầu, kéo mép để đổi thời gian hiện.'] }],
        ['Video trong video', ['Lớp phủ là một video: mặc định đặt góc dưới phải, cỡ nhỏ – kiểu khung camera người nói.', 'Âm lượng của video phủ chỉnh riêng.', 'Có thể thêm nhiều lớp phủ ở các thời điểm khác nhau.']],
      ],
      faq: [['Logo có bị mờ khi xuất video không?', 'Không, nếu logo đủ lớn (rộng ít nhất bằng kích thước hiển thị trên khung 1080p). Dùng PNG để giữ nền trong suốt.'], ['tMediaKit có tự chèn logo của nó không?', 'Không. Video xuất ra không có logo hay watermark của tMediaKit.']],
      cta: 'tVid: hàng Lớp phủ cho logo, ảnh, video nhỏ – 4 góc hoặc giữa, cỡ 10 – 100 %.',
    },
    en: {
      slug: 'add-logo-watermark-picture-in-picture', name: 'Add a logo or picture-in-picture',
      title: 'Add a logo, watermark and picture-in-picture video',
      desc: 'Stamp your logo in a corner or put a small video on top of the main one (picture-in-picture): pick a corner, 10 – 100 % size and timing in tVid.',
      lead: 'A corner logo keeps credit when a video is reshared; a small video inside the main one (picture-in-picture) suits tutorials, reactions and before / after comparisons.',
      s: [
        ['Add a logo / image', { ol: ['Prepare the logo as a PNG with a transparent background.', 'tVid › Overlay, choose the logo – by default it sits top right until the end.', 'Choose Position (four corners or center) and Size (10 – 100 % of the frame width).', 'Drag the block on the Overlay row to change when it starts; drag its edges to change how long it shows.'] }],
        ['Picture-in-picture', ['An overlay can be a video: by default it goes bottom right at a small size – like a presenter camera.', 'The overlay video has its own volume.', 'Add several overlays at different times.']],
      ],
      faq: [['Will the logo look blurry?', 'Not if the image is large enough (at least as wide as it appears in a 1080p frame). Use PNG to keep transparency.'], ['Does tMediaKit add its own watermark?', 'No. Exported videos carry no tMediaKit logo or watermark.']],
      cta: 'tVid: an Overlay row for logos, images and small videos – four corners or center, 10 – 100 % size.',
    },
  },
  {
    id: 'v-music', topic: 'video', icon: 'music', tool: '', date: '2026-12-21', rel: ['a-loud', 'v-cut'],
    vi: {
      slug: 'ghep-nhac-nen-vao-video-tu-nho-khi-noi', name: 'Ghép nhạc nền vào video',
      title: 'Ghép nhạc nền vào video, tự nhỏ nhạc khi có tiếng nói',
      desc: 'Thêm nhạc nền cho video: tự lặp khi nhạc ngắn, fade đầu cuối, mức nhạc 10 – 100 %, tự giảm nhạc khi có người nói (ducking), kèm lồng tiếng, hiệu ứng.',
      lead: 'Nhạc nền làm video sống động hơn, nhưng nhạc to át tiếng nói là lỗi rất hay gặp. tVid tự hạ nhạc khi clip hoặc lồng tiếng có tiếng nói và đưa lên lại khi im lặng.',
      s: [
        ['Thêm nhạc nền', { ol: ['tVid › Nhạc nền, chọn file nhạc (MP3, M4A, WAV…).', 'Nhạc ngắn hơn video sẽ tự lặp.', 'Hàng tùy chọn trên: mức Nhạc nền (10 – 100 %), Fade nhạc ở đầu và cuối.', 'Bật Nhỏ nhạc khi có tiếng để nhạc tự lùi khi có người nói.'] }],
        ['Lồng tiếng, hiệu ứng âm thanh', ['Âm thanh: đặt file lồng tiếng hoặc hiệu ứng tại đầu đọc; kéo thả file nhạc vào tVid cũng thêm vào hàng âm thanh.', 'Mỗi đoạn có âm lượng riêng và fade vào / ra.', 'Âm lượng từng clip chỉnh riêng (0 – 200 %), tắt tiếng clip gốc khi chỉ cần nhạc.']],
        ['Nhắc về bản quyền', [{ tip: 'Chỉ dùng nhạc bạn sở hữu hoặc được phép sử dụng – nền tảng video có thể tắt tiếng hoặc gỡ video dùng nhạc có bản quyền.' }]],
      ],
      faq: [['Nhạc có bị cắt ngang khi hết video không?', 'Không đột ngột nếu bật Fade nhạc – nhạc nhỏ dần ở cuối video.'], ['Nhỏ nhạc khi có tiếng hoạt động thế nào?', 'tVid nghe tiếng của clip và lồng tiếng; khi có âm thanh lớn (người nói), nhạc nền được hạ xuống, im lặng thì lên lại.']],
      cta: 'tVid: nhạc nền lặp, fade, nhỏ nhạc khi có tiếng nói, lồng tiếng và hiệu ứng ở hàng Âm thanh.',
    },
    en: {
      slug: 'add-background-music-to-video-ducking', name: 'Add background music to a video',
      title: 'Add background music to a video that ducks under speech',
      desc: 'Add music to a video: auto-loop if short, fade in and out, 10 – 100 % level, automatic ducking when someone speaks – plus voice-overs and sound effects.',
      lead: 'Music brings a video to life, but music drowning out the voice is a very common mistake. tVid lowers the music when a clip or voice-over has speech and brings it back up in the gaps.',
      s: [
        ['Add music', { ol: ['tVid › Music, choose a file (MP3, M4A, WAV…).', 'Music shorter than the video loops automatically.', 'Top option row: Music level (10 – 100 %), Fade music at start and end.', 'Turn on Duck music under speech so it steps back when someone talks.'] }],
        ['Voice-over and sound effects', ['Audio: place a voice-over or effect at the playhead; dropping music on tVid also adds it to the Audio row.', 'Each piece has its own volume and fade in / out.', 'Each clip has its own volume (0 – 200 %); mute the original when you only want music.']],
        ['A note on rights', [{ tip: 'Only use music you own or are allowed to use – video platforms may mute or remove videos with copyrighted music.' }]],
      ],
      faq: [['Does the music stop abruptly at the end?', 'Not with Fade music on – it fades out at the end of the video.'], ['How does ducking work?', 'tVid listens to clip audio and voice-overs; when there is loud sound (speech) the music is lowered, and raised again in silence.']],
      cta: 'tVid: looping music, fades, ducking under speech, voice-overs and effects on the Audio row.',
    },
  },
  {
    id: 'v-photos', topic: 'video', icon: 'image', tool: '', date: '2026-12-21', rel: ['v-music', 'v-trans'],
    vi: {
      slug: 'lam-video-tu-anh-va-nhac', name: 'Làm video từ ảnh và nhạc',
      title: 'Cách làm video từ ảnh và nhạc (slideshow có zoom chậm, chuyển cảnh)',
      desc: 'Ghép nhiều ảnh thành video kỷ niệm, giới thiệu sản phẩm: mỗi ảnh 4 giây, zoom chậm kiểu phim tài liệu, chuyển cảnh, chữ, nhạc nền – xuất MP4.',
      lead: 'Video từ ảnh (slideshow) là cách nhanh để làm video kỷ niệm, album cưới, giới thiệu sản phẩm. Thêm chuyển động nhẹ và nhạc nền là đủ để ảnh tĩnh trông như một đoạn phim.',
      s: [
        ['Các bước', { ol: ['tVid › Thêm clip, chọn nhiều ảnh cùng lúc (hoặc kéo thả cả thư mục ảnh).', 'Mỗi ảnh dài 4 giây; kéo mép để đổi thời gian từng ảnh.', 'Chọn ảnh › bật Zoom chậm để ảnh từ từ phóng to (kiểu Ken Burns).', 'Đặt Chuyển cảnh vào: hòa tan, mờ dần, trượt…', 'Thêm Nhạc nền, Chữ tiêu đề rồi Xuất.'] }],
        ['Mẹo', ['Khung 16:9 cho YouTube, 9:16 cho TikTok; bật Nền mờ để ảnh dọc không có viền đen.', 'Ảnh điện thoại HEIC đổi sang JPG trước nếu không mở được (xem bài Đổi HEIC sang JPG).', 'Khớp số ảnh với độ dài bài nhạc: 3 phút nhạc ≈ 45 ảnh × 4 giây.']],
      ],
      faq: [['Có giới hạn số ảnh không?', 'Không giới hạn cứng; vài trăm ảnh vẫn dựng được, chỉ xuất lâu hơn.'], ['Ảnh dọc và ảnh ngang lẫn lộn thì sao?', 'Mỗi ảnh được đặt vừa khung; bật Nền mờ để phần trống được lấp bằng chính ảnh làm mờ.']],
      cta: 'tVid: ảnh 4 giây, zoom chậm, chuyển cảnh, nền mờ, nhạc nền, chữ.',
    },
    en: {
      slug: 'make-video-from-photos-and-music', name: 'Make a video from photos and music',
      title: 'How to make a video from photos and music (slideshow with slow zoom)',
      desc: 'Turn photos into a memory or product video: 4 seconds per photo, documentary-style slow zoom, transitions, text and music – exported as MP4.',
      lead: 'A photo video (slideshow) is the quickest way to make a memory video, a wedding album or a product showcase. A little motion and some music make still photos feel like footage.',
      s: [
        ['Steps', { ol: ['tVid › Add clip and pick many photos at once (or drop a whole folder).', 'Each photo lasts 4 seconds; drag edges to change any of them.', 'Select a photo › turn on Slow zoom so it gently zooms in (Ken Burns style).', 'Set a Transition in: dissolve, fade, slide…', 'Add Music and a title Text, then Export.'] }],
        ['Tips', ['16:9 for YouTube, 9:16 for TikTok; turn on Blurred fill so portrait photos have no black bars.', 'iPhone HEIC photos that won\'t open: convert to JPG first (see Convert HEIC to JPG).', 'Match photos to the song: 3 minutes of music ≈ 45 photos × 4 seconds.']],
      ],
      faq: [['Is there a photo limit?', 'No hard limit; hundreds of photos work, export just takes longer.'], ['Mixed portrait and landscape photos?', 'Each photo is fitted to the frame; Blurred fill fills the empty space with a blurred copy.']],
      cta: 'tVid: 4-second photos, slow zoom, transitions, blurred fill, music and text.',
    },
  },
  {
    id: 'v-speed', topic: 'video', icon: 'gauge', tool: '', date: '2026-12-21', rel: ['v-cut', 'a-speed'],
    vi: {
      slug: 'lam-video-quay-cham-tua-nhanh', name: 'Video quay chậm, tua nhanh',
      title: 'Làm video quay chậm (slow motion) hoặc tua nhanh từng đoạn',
      desc: 'Đổi tốc độ từng clip từ ×0,25 (quay chậm) tới ×2 (tua nhanh), tiếng tự khớp tốc độ, timeline cập nhật độ dài – tách clip để chỉ làm chậm khoảnh khắc đẹp nhất.',
      lead: 'Quay chậm nhấn mạnh khoảnh khắc đẹp (cú sút, cú nhảy, giọt nước), tua nhanh rút gọn đoạn dài (nấu ăn, đường đi, dựng đồ). Trong tVid, tốc độ đặt riêng cho từng clip.',
      s: [
        ['Đổi tốc độ một đoạn', { ol: ['Đặt đầu đọc ở đầu khoảnh khắc, bấm Tách (S); đặt ở cuối, Tách lần nữa.', 'Chọn đoạn giữa › Tốc độ: ×0,25, ×0,5, ×0,75 (chậm) hoặc ×1,25, ×1,5, ×2 (nhanh).', 'Độ dài clip trên timeline tự đổi theo; Xem thử 8 giây để kiểm tra.'] }],
        ['Lưu ý', ['Video quay 60 khung hình / giây cho quay chậm mượt hơn video 30 khung hình / giây.', 'Âm thanh đổi tốc độ theo clip; khi tua nhanh có thể tắt tiếng clip (Âm lượng 0) và dùng nhạc nền.']],
      ],
      faq: [['Quay chậm có bị giật không?', 'Ở ×0,5 với video 60 fps thường mượt; ×0,25 với video 30 fps sẽ thấy rõ từng khung hình.'], ['Đổi tốc độ cả video được không?', 'Được – chọn từng clip và đặt cùng tốc độ, hoặc dùng tAud để đổi tốc độ riêng phần tiếng.']],
      cta: 'tVid: tốc độ ×0,25 – ×2 từng clip, tách đoạn bằng phím S, xem thử trước khi xuất.',
    },
    en: {
      slug: 'slow-motion-and-fast-forward-video', name: 'Slow motion and fast-forward',
      title: 'Make slow-motion or fast-forward segments in a video',
      desc: 'Change each clip\'s speed from ×0.25 (slow motion) to ×2 (fast forward); audio follows and the timeline updates – split a clip to slow down just the best moment.',
      lead: 'Slow motion highlights a moment (a shot, a jump, a splash); fast forward shortens long parts (cooking, a drive, assembly). In tVid speed is set per clip.',
      s: [
        ['Change the speed of one part', { ol: ['Put the playhead at the start of the moment, press Split (S); at the end, Split again.', 'Select the middle part › Speed: ×0.25, ×0.5, ×0.75 (slow) or ×1.25, ×1.5, ×2 (fast).', 'The clip length on the timeline updates; Preview 8 seconds to check.'] }],
        ['Notes', ['Footage shot at 60 fps gives smoother slow motion than 30 fps.', 'Audio changes speed with the clip; when fast-forwarding you may mute the clip (Volume 0) and use music.']],
      ],
      faq: [['Will slow motion stutter?', '×0.5 on 60 fps footage is usually smooth; ×0.25 on 30 fps shows individual frames.'], ['Can I change the speed of the whole video?', 'Yes – set the same speed on every clip, or use tAud to change only the audio speed.']],
      cta: 'tVid: ×0.25 – ×2 speed per clip, split with S, preview before export.',
    },
  },
  {
    id: 'v-trans', topic: 'video', icon: 'replace', tool: '', date: '2026-12-21', rel: ['v-cut', 'v-photos'],
    vi: {
      slug: 'hieu-ung-chuyen-canh-video', name: 'Hiệu ứng chuyển cảnh video',
      title: 'Thêm hiệu ứng chuyển cảnh giữa các đoạn video: chọn kiểu nào?',
      desc: 'Mờ dần, hòa tan, qua màu đen / trắng, trượt, quét, mở tròn, ô vuông… Khi nào nên dùng chuyển cảnh nào, độ dài 0,3 – 2 giây, và cách đặt cho từng clip trong tVid.',
      lead: 'Chuyển cảnh nối hai đoạn video cho mượt. Dùng đúng chỗ, video trông chuyên nghiệp hơn; dùng quá nhiều, video trở nên rối mắt. Đa số video hay chỉ dùng cắt thẳng và hòa tan.',
      s: [
        ['Chọn kiểu chuyển cảnh', ['Cắt thẳng (không chuyển cảnh): mặc định, hợp với đa số đoạn nối.', 'Hòa tan, Mờ dần: chuyển nhẹ, đổi bối cảnh hoặc thời gian.', 'Qua màu đen / trắng: mở đầu, kết thúc, chuyển phần lớn.', 'Trượt trái / phải, Quét ngang / lên, Mở tròn, Mở giữa, Ô vuông: vui, nhịp nhanh – dùng ít.']],
        ['Đặt chuyển cảnh trong tVid', { ol: ['Chọn clip phía sau chỗ nối.', 'Chuyển cảnh vào: chọn kiểu.', 'Độ dài 0,3 – 2 giây (0,5 – 0,8 giây là vừa).', 'Xem thử 8 giây quanh chỗ nối.'] }],
      ],
      faq: [['Chuyển cảnh có làm video ngắn đi không?', 'Có, một chút: hai clip chồng lên nhau trong thời gian chuyển cảnh.'], ['Nhạc có bị ngắt ở chỗ chuyển cảnh không?', 'Nhạc nền chạy liên tục; tiếng của hai clip được nối theo chuyển cảnh.']],
      cta: 'tVid: 12 kiểu chuyển cảnh, độ dài 0,3 – 2 giây cho từng clip.',
    },
    en: {
      slug: 'video-transitions-which-to-use', name: 'Video transitions',
      title: 'Add transitions between video clips: which one to use?',
      desc: 'Fade, dissolve, through black / white, slide, wipe, circle, squares… When to use each, 0.3 – 2 second durations, and how to set them per clip in tVid.',
      lead: 'Transitions smooth the join between clips. Used well, a video looks more polished; overused, it gets messy. Most good videos stick to straight cuts and dissolves.',
      s: [
        ['Picking a transition', ['Straight cut (no transition): the default, right for most joins.', 'Dissolve, Fade: gentle, for a change of place or time.', 'Through black / white: openings, endings, big section changes.', 'Slide left / right, Wipe horizontal / up, Circle, Center open, Squares: playful and fast – use sparingly.']],
        ['Setting it in tVid', { ol: ['Select the clip after the join.', 'Transition in: pick a style.', 'Duration 0.3 – 2 seconds (0.5 – 0.8 s is a good default).', 'Preview 8 seconds around the join.'] }],
      ],
      faq: [['Do transitions shorten the video?', 'Slightly: the two clips overlap during the transition.'], ['Does music cut at transitions?', 'Background music plays continuously; clip audio is joined along with the transition.']],
      cta: 'tVid: 12 transition styles, 0.3 – 2 s per clip.',
    },
  },
  {
    id: 'v-export', topic: 'video', icon: 'download', tool: '', date: '2026-12-21', rel: ['v-cut', 'v-gif'],
    vi: {
      slug: 'xuat-video-4k-1080p-bang-gpu-nvidia', name: 'Xuất video 1080p, 4K, dùng GPU',
      title: 'Xuất video 1080p, 2K, 4K và tăng tốc bằng GPU NVIDIA',
      desc: 'Chọn chất lượng 720p – 4K, 24 – 60 khung hình / giây, khung 16:9 / 9:16 / 1:1 / 4:5 và xuất nhanh hơn bằng GPU NVIDIA. Mức nào vừa đẹp vừa nhẹ.',
      lead: 'Xuất video là bước cuối nhưng quyết định chất lượng và dung lượng file. Chọn đúng độ phân giải và số khung hình giúp video đẹp trên nền tảng đích mà không nặng thừa.',
      s: [
        ['Chọn thông số', ['Chất lượng: 720p (nhẹ, gửi chat), 1080p (YouTube, Facebook, TikTok), 2K / 4K (màn hình lớn, lưu trữ).', 'FPS: 24 (kiểu điện ảnh), 25 / 30 (thông thường), 60 (thể thao, game, quay chậm).', 'Khung: 16:9, 9:16, 1:1, 4:5 theo nơi đăng.']],
        ['Xuất nhanh bằng GPU', ['Máy có card NVIDIA: tích Xuất bằng GPU (NVIDIA) để mã hóa H.264 trên card đồ họa – nhanh hơn nhiều so với CPU.', 'Nếu GPU không chạy được (driver cũ, card không hỗ trợ), app đề nghị xuất lại bằng CPU.']],
        ['Định dạng khác', ['Đuôi .gif: ảnh động không tiếng; đuôi .mp3: chỉ lấy tiếng của cả timeline.']],
      ],
      faq: [['Quay 1080p mà xuất 4K có nét hơn không?', 'Không – video chỉ được phóng to. Chọn độ phân giải bằng hoặc thấp hơn video gốc.'], ['Card AMD, Intel có tăng tốc được không?', 'Hiện tMediaKit tăng tốc với NVIDIA (h264_nvenc); máy khác xuất bằng CPU.']],
      cta: 'tVid: xuất MP4 720p – 4K, 24 – 60 fps, tăng tốc NVIDIA, GIF và MP3.',
    },
    en: {
      slug: 'export-video-1080p-4k-nvidia-gpu', name: 'Export 1080p / 4K, GPU encoding',
      title: 'Export video in 1080p, 2K or 4K and speed it up with an NVIDIA GPU',
      desc: 'Pick 720p – 4K, 24 – 60 fps and a 16:9 / 9:16 / 1:1 / 4:5 frame, and export many times faster on an NVIDIA GPU. Which settings look good without wasting space.',
      lead: 'Export is the last step but it decides quality and file size. The right resolution and frame rate make a video look good on its platform without extra weight.',
      s: [
        ['Choosing settings', ['Quality: 720p (light, for chat), 1080p (YouTube, Facebook, TikTok), 2K / 4K (big screens, archiving).', 'FPS: 24 (cinematic), 25 / 30 (standard), 60 (sports, games, slow motion).', 'Frame: 16:9, 9:16, 1:1, 4:5 for where it will be posted.']],
        ['Faster export on a GPU', ['With an NVIDIA card, tick Export with GPU (NVIDIA) to encode H.264 on the graphics card – much faster than the CPU.', 'If the GPU fails (old driver, unsupported card), the app offers to export on the CPU instead.']],
        ['Other formats', ['.gif: an animated image without sound; .mp3: only the audio of the whole timeline.']],
      ],
      faq: [['Is 1080p footage sharper exported at 4K?', 'No – it is only upscaled. Pick a resolution equal to or below your footage.'], ['Do AMD or Intel GPUs speed it up?', 'tMediaKit currently accelerates with NVIDIA (h264_nvenc); other computers export on the CPU.']],
      cta: 'tVid: MP4 export 720p – 4K, 24 – 60 fps, NVIDIA acceleration, GIF and MP3.',
    },
  },

  /* ───── Karaoke (thêm 21/12/2026) ───── */
  {
    id: 'k-duet', topic: 'karaoke', icon: 'mic-vocal', tool: '', date: '2026-12-21', rel: ['k-video', 'k-sync'],
    vi: {
      slug: 'lam-karaoke-song-ca-nam-nu', name: 'Làm karaoke song ca nam nữ',
      title: 'Cách làm karaoke song ca nam nữ, mỗi giọng một màu chữ',
      desc: 'Đánh dấu câu của giọng nam, giọng nữ và đoạn hát chung bằng [Nam], [Nữ], [Song ca] – video karaoke tự tô màu xanh / hồng / vàng để mỗi người biết lượt mình hát.',
      lead: 'Bài song ca cần cho người hát biết câu nào của ai. Cách phổ biến là mỗi giọng một màu chữ: nam xanh, nữ hồng, hát chung vàng. tKar làm việc đó chỉ bằng vài nhãn trong lời bài hát.',
      s: [
        ['Đánh dấu vai trong lời', { ol: ['Dán lời vào tKar, mỗi câu một dòng.', 'Đặt [Nam] ở đầu câu đầu tiên của giọng nam; các câu sau giữ vai đó tới khi đổi.', 'Đặt [Nữ] khi tới lượt giọng nữ, [Song ca] cho đoạn hát chung.', 'Muốn về màu thường: [Chung].'] }],
        ['Canh lời và xuất', ['Canh lời như bài thường (tự động hoặc phím Space).', 'Xuất MP4: chữ đã hát đổi màu theo vai – xanh (nam), hồng (nữ), vàng (song ca).', 'File KAR / KFN song ca đã có lời: mở rồi thêm nhãn vai cho các câu.']],
      ],
      faq: [['Dùng nhãn tiếng Anh được không?', 'Được: [Male], [Female], [Duet] cũng được nhận.'], ['Đổi màu từng vai được không?', 'Màu vai cố định để quen mắt người hát; màu chữ đã hát của lời không chia vai chỉnh ở Kiểu chữ & nền.']],
      cta: 'tKar: vai [Nam] / [Nữ] / [Song ca] mỗi vai một màu, xuất MP4 song ca.',
    },
    en: {
      slug: 'make-duet-karaoke-male-female', name: 'Make a duet karaoke',
      title: 'How to make a male–female duet karaoke with a color per voice',
      desc: 'Mark the male, female and shared lines with [Male], [Female], [Duet] – the karaoke video colors them blue / pink / yellow so each singer knows their turn.',
      lead: 'A duet has to show who sings each line. The common way is one text color per voice: blue for male, pink for female, yellow for both. tKar does it with a few tags in the lyrics.',
      s: [
        ['Mark the roles in the lyrics', { ol: ['Paste the lyrics into tKar, one line each.', 'Put [Male] at the start of the first male line; following lines keep that role until it changes.', 'Put [Female] for the female turn and [Duet] for lines sung together.', 'Back to the normal color: [Chung].'] }],
        ['Sync and export', ['Sync as usual (auto or Space key).', 'Export MP4: sung text fills in the role color – blue (male), pink (female), yellow (duet).', 'Duet KAR / KFN files with lyrics: open them and add role tags to the lines.']],
      ],
      faq: [['Can I use Vietnamese tags?', 'Yes: [Nam], [Nữ], [Song ca] work too.'], ['Can I change the role colors?', 'Role colors are fixed so singers recognize them; the sung color for untagged lyrics is set in Text style & background.']],
      cta: 'tKar: [Male] / [Female] / [Duet] roles, one color each, duet MP4 export.',
    },
  },
  {
    id: 'k-midi', topic: 'karaoke', icon: 'disc-3', tool: '', date: '2026-12-21', rel: ['k-files', 'k-video'],
    vi: {
      slug: 'phat-file-midi-karaoke-thanh-mp3', name: 'Phát file MIDI karaoke ra MP3',
      title: 'Phát file MIDI / KAR karaoke thành nhạc MP3, video karaoke',
      desc: 'File .mid, .kar chỉ có nốt nhạc, không có tiếng thật. tMediaKit phát MIDI ra âm thanh bằng FluidSynth + soundfont, giữ lời đúng nhịp để xuất video karaoke MP4.',
      lead: 'Kho karaoke MIDI (.kar, .mid) rất lớn và có sẵn lời đúng nhịp, nhưng file MIDI chỉ ghi nốt nhạc – cần một bộ tổng hợp âm thanh để biến thành tiếng đàn, trống thật.',
      s: [
        ['Cách làm', { ol: ['Kéo thả file .kar / .mid vào tMediaKit – tKar mở và đọc lời.', 'App hỏi phát MIDI ra âm thanh: đồng ý – lần đầu tải FluidSynth và soundfont GeneralUser GS (khoảng 35 MB, một lần).', 'Nhạc được phát ra file WAV và dùng làm nhạc cho bài.', 'Chọn nền, kiểu chữ, rồi Xuất MP4 hoặc Xuất beat.'] }],
        ['Chất lượng tiếng', ['Tiếng phụ thuộc soundfont: GeneralUser GS cho tiếng đàn tự nhiên, nhẹ.', 'MIDI không có giọng ca nên không cần khử giọng.', 'Muốn đổi tông: chỉnh Tông trong tKar như bài thường.']],
      ],
      faq: [['FluidSynth có đi kèm app không?', 'Không đóng gói sẵn: app tự tải về thư mục công cụ khi cần và chạy như chương trình riêng.'], ['Lời trong file KAR bị lỗi chữ?', 'tMediaKit tự nhận bảng mã VNI, TCVN3, Windows-1258 và đổi sang Unicode.']],
      cta: 'tKar: đọc lời KAR / MIDI, phát MIDI ra nhạc bằng FluidSynth, xuất video karaoke.',
    },
    en: {
      slug: 'render-midi-karaoke-to-mp3', name: 'Render MIDI karaoke to audio',
      title: 'Render MIDI / KAR karaoke files to MP3 audio and karaoke videos',
      desc: '.mid and .kar files only hold notes, not real sound. tMediaKit renders MIDI to audio with FluidSynth and a soundfont, keeping the timed lyrics for a karaoke MP4.',
      lead: 'MIDI karaoke libraries (.kar, .mid) are huge and already have timed lyrics, but MIDI only stores notes – a synthesizer is needed to turn them into instrument sounds.',
      s: [
        ['How', { ol: ['Drop the .kar / .mid file on tMediaKit – tKar opens it and reads the lyrics.', 'The app offers to render the MIDI to audio: accept – the first time FluidSynth and the GeneralUser GS soundfont are downloaded (about 35 MB, once).', 'The music is rendered to WAV and used as the song audio.', 'Choose a background and text style, then Export MP4 or Export backing track.'] }],
        ['Sound quality', ['The sound depends on the soundfont: GeneralUser GS gives natural, lightweight instruments.', 'MIDI has no lead vocal, so no vocal removal is needed.', 'Change the key with Key in tKar as usual.']],
      ],
      faq: [['Is FluidSynth bundled?', 'Not bundled: the app downloads it to its tools folder when needed and runs it as a separate program.'], ['Garbled lyrics in a KAR file?', 'tMediaKit detects VNI, TCVN3 and Windows-1258 and converts to Unicode.']],
      cta: 'tKar: reads KAR / MIDI lyrics, renders MIDI with FluidSynth, exports karaoke videos.',
    },
  },
  {
    id: 'k-batch', topic: 'karaoke', icon: 'layers', tool: '', date: '2026-12-21', rel: ['k-video', 'k-files'],
    vi: {
      slug: 'xuat-hang-loat-video-karaoke', name: 'Xuất hàng loạt video karaoke',
      title: 'Xuất hàng loạt video karaoke cho cả thư mục bài hát',
      desc: 'Làm kênh karaoke, quán karaoke nhiều bài? Lưu mỗi bài thành project .tmkk rồi dựng video cho cả thư mục một lần – hoặc tự động bằng dòng lệnh tMediaKit-cli.',
      lead: 'Khi có hàng chục bài, mở từng bài để xuất video rất mất thời gian. tKar cho lưu mỗi bài thành project rồi dựng hàng loạt, chạy qua đêm.',
      s: [
        ['Chuẩn bị project', { ol: ['Với mỗi bài: mở nhạc, lời, canh lời, chọn nền và kiểu chữ.', 'Lưu project (Ctrl+S) ra file .tmkk trong cùng một thư mục.'] }],
        ['Xuất hàng loạt', ['tKar › Xuất hàng loạt… › chọn thư mục: video MP4 được dựng cho mọi project .tmkk, nằm cạnh từng file project.', 'Dòng lệnh: tMediaKit-cli --kar-render <bài.tmkk> <kết quả.mp4> – dùng trong script để tự động hóa.']],
      ],
      faq: [['Đang xuất có dùng máy được không?', 'Được, nhưng máy sẽ chậm hơn vì ffmpeg dùng nhiều CPU; nên chạy lúc rảnh.'], ['Project có giữ đường dẫn nhạc không?', 'Có. Giữ nhạc, nền đúng chỗ (hoặc cùng thư mục) để dựng lại về sau.']],
      cta: 'tKar: project .tmkk, Xuất hàng loạt cả thư mục, dòng lệnh --kar-render.',
    },
    en: {
      slug: 'batch-export-karaoke-videos', name: 'Batch-export karaoke videos',
      title: 'Batch-export karaoke videos for a whole folder of songs',
      desc: 'Running a karaoke channel or venue? Save each song as a .tmkk project and render videos for the whole folder at once – or automate with tMediaKit-cli.',
      lead: 'With dozens of songs, opening each one to export takes ages. tKar saves every song as a project and renders them in a batch, even overnight.',
      s: [
        ['Prepare projects', { ol: ['For each song: open music and lyrics, sync, choose background and text style.', 'Save project (Ctrl+S) as a .tmkk file in one folder.'] }],
        ['Batch export', ['tKar › Batch export… › choose the folder: an MP4 is rendered for every .tmkk project, next to each project file.', 'Command line: tMediaKit-cli --kar-render <song.tmkk> <out.mp4> – use it in scripts for automation.']],
      ],
      faq: [['Can I use the computer while exporting?', 'Yes, but it will be slower since ffmpeg uses a lot of CPU; run it when idle.'], ['Do projects keep the music path?', 'Yes. Keep music and backgrounds where they are (or in the same folder) to re-render later.']],
      cta: 'tKar: .tmkk projects, folder batch export, --kar-render on the command line.',
    },
  },

  /* ───── Âm thanh (thêm 21/12/2026) ───── */
  {
    id: 'a-mix', topic: 'audio', icon: 'layers', tool: '', date: '2026-12-21', rel: ['a-cut', 'a-loud'],
    vi: {
      slug: 'ghep-noi-tron-nhieu-file-am-thanh', name: 'Ghép nối, trộn nhiều file âm thanh',
      title: 'Ghép nối nhiều file âm thanh, trộn giọng nói với nhạc nền',
      desc: 'Nối file nhạc vào cuối, trộn giọng đọc lên nhạc nền tại đúng vị trí, chèn khoảng lặng giữa các đoạn – trên dạng sóng của tAud, hoàn tác được, lưu MP3 / M4A / WAV.',
      lead: 'Làm podcast, bài giảng, nhạc mở đầu cho video thường cần ghép nhiều đoạn âm thanh: nối tiếp nhau, hoặc đặt giọng nói lên trên nhạc. tAud làm cả hai ngay trên dạng sóng.',
      s: [
        ['Nối file vào cuối', { ol: ['tAud › Mở file đầu tiên.', 'Hiệu ứng khác › Nối thêm file vào cuối…, chọn file tiếp theo.', 'Lặp lại cho các file sau; Chèn im lặng tại vị trí con trỏ nếu cần khoảng nghỉ.'] }],
        ['Trộn giọng lên nhạc (và ngược lại)', ['Bấm lên dạng sóng để đặt con trỏ tại chỗ cần bắt đầu.', 'Hiệu ứng khác › Trộn thêm file tại vị trí con trỏ… – file mới phát chồng lên, độ dài bản chính giữ nguyên.', 'Nhạc to quá: chọn đoạn nhạc › Âm lượng… giảm vài dB trước khi trộn.']],
        ['Hoàn thiện', ['Chuẩn hóa âm lượng để cả bản đều tai.', 'Ctrl+Z / Ctrl+Y để thử lại; Lưu thành MP3, M4A, WAV, FLAC.']],
      ],
      faq: [['Các file khác định dạng, tần số mẫu có nối được không?', 'Được – tAud tự đưa về cùng định dạng làm việc (WAV stereo 44,1 kHz) trước khi nối, trộn.'], ['Có chỉnh vị trí sau khi trộn không?', 'Hoàn tác (Ctrl+Z), đặt lại con trỏ rồi trộn lại.']],
      cta: 'tAud: nối file, trộn tại con trỏ, chèn im lặng, chuẩn hóa – hoàn tác / làm lại.',
    },
    en: {
      slug: 'join-and-mix-audio-files', name: 'Join and mix audio files',
      title: 'Join several audio files and mix a voice over background music',
      desc: 'Append files at the end, mix a voice-over onto music at the exact spot, insert silence between parts – on tAud\'s waveform, with undo, saving MP3 / M4A / WAV.',
      lead: 'Podcasts, lessons and video intros often need several audio parts: one after another, or a voice on top of music. tAud does both right on the waveform.',
      s: [
        ['Append files', { ol: ['tAud › Open the first file.', 'More effects › Append a file at the end…, choose the next file.', 'Repeat for the rest; Insert silence at cursor for pauses.'] }],
        ['Mix a voice over music (or the reverse)', ['Click the waveform to place the cursor where it should start.', 'More effects › Mix in a file at cursor… – the new file plays on top; the main length stays the same.', 'Music too loud? Select it › Volume… lower by a few dB before mixing.']],
        ['Finish', ['Normalize loudness so it sounds even.', 'Ctrl+Z / Ctrl+Y to retry; Save as MP3, M4A, WAV, FLAC.']],
      ],
      faq: [['Can files with different formats or sample rates be joined?', 'Yes – tAud converts everything to its working format (44.1 kHz stereo WAV) before joining or mixing.'], ['Can I move a mixed part afterwards?', 'Undo (Ctrl+Z), move the cursor and mix again.']],
      cta: 'tAud: append, mix at cursor, insert silence, normalize – with undo / redo.',
    },
  },
  {
    id: 'a-fx', topic: 'audio', icon: 'sliders-horizontal', tool: '', date: '2026-12-21', rel: ['a-noise', 'k-vocal'],
    vi: {
      slug: 'them-vang-reverb-tang-bass-giong-hat', name: 'Thêm vang, reverb, tăng bass',
      title: 'Thêm vang, reverb, tăng bass, treble cho giọng hát, bản thu',
      desc: 'Làm giọng hát ấm và có không gian: tăng bass, tăng treble cho trong, vang (echo), phòng hát (reverb nhẹ), nén dải động – áp cho cả bài hoặc chỉ đoạn chọn trong tAud.',
      lead: 'Giọng thu ở nhà thường "khô" và mỏng. Vài hiệu ứng cơ bản – thêm bass, chút vang, nén cho đều – làm bản thu nghe gần với phòng thu hơn nhiều.',
      s: [
        ['Các hiệu ứng trong tAud', ['Tăng bass: giọng, nhạc ấm và dày hơn.', 'Tăng treble: trong, rõ chữ hơn.', 'Vang (echo): tiếng lặp lại rõ – hợp đoạn cao trào.', 'Phòng hát (reverb nhẹ): thêm không gian như hát trong phòng.', 'Nén dải động: chỗ hát nhỏ to lên, chỗ to bớt chói – giọng đều hơn.']],
        ['Cách áp', { ol: ['tAud › Mở bản thu.', 'Kéo chọn đoạn nếu chỉ muốn áp một phần (không chọn thì áp cả bài).', 'Hiệu ứng khác › chọn hiệu ứng.', 'Nghe lại, Ctrl+Z nếu quá tay; Lưu thành.'] }],
      ],
      faq: [['Nên áp theo thứ tự nào?', 'Giảm ồn → Lọc giọng nói → Nén dải động → Bass / Treble → Reverb, cuối cùng Chuẩn hóa âm lượng.'], ['Reverb có làm mất chữ không?', 'Nếu quá nhiều. Phòng hát của tAud là mức nhẹ; vẫn thấy đục thì Hoàn tác và chỉ áp cho đoạn điệp khúc.']],
      cta: 'tAud: bass, treble, vang, reverb, nén dải động – áp cho đoạn chọn, hoàn tác / làm lại.',
    },
    en: {
      slug: 'add-echo-reverb-bass-to-vocals', name: 'Add echo, reverb, bass boost',
      title: 'Add echo, reverb, bass and treble to vocals and recordings',
      desc: 'Give vocals warmth and space: bass boost, treble boost for clarity, echo, a light room reverb and a compressor – on the whole song or just a selection in tAud.',
      lead: 'Home-recorded vocals often sound dry and thin. A few basic effects – some bass, a little reverb, compression – bring them much closer to a studio sound.',
      s: [
        ['Effects in tAud', ['Bass boost: warmer, fuller vocals and music.', 'Treble boost: clearer, crisper words.', 'Echo: a distinct repeat – good for big moments.', 'Room (light reverb): adds space like singing in a room.', 'Compressor: quiet parts come up, loud parts calm down – a more even voice.']],
        ['Applying them', { ol: ['tAud › Open the recording.', 'Drag a selection to affect only part of it (no selection = the whole song).', 'More effects › pick the effect.', 'Listen, Ctrl+Z if it is too much; Save as.'] }],
      ],
      faq: [['In which order?', 'Reduce noise → Voice filter → Compressor → Bass / Treble → Reverb, and finally Normalize loudness.'], ['Does reverb blur the words?', 'Too much can. tAud\'s Room is light; if it still sounds muddy, Undo and apply it only to the chorus.']],
      cta: 'tAud: bass, treble, echo, reverb, compressor – selection-only, with undo / redo.',
    },
  },
  {
    id: 'a-speed', topic: 'audio', icon: 'gauge', tool: '', date: '2026-12-21', rel: ['k-key', 'a-fx'],
    vi: {
      slug: 'doi-toc-do-bai-hat-khong-doi-tong', name: 'Đổi tốc độ bài hát không đổi tông',
      title: 'Đổi tốc độ bài hát không đổi tông – nghe chậm để tập hát, tập đàn',
      desc: 'Làm chậm bài hát ×0,5 – ×0,9 để tập hát, tập đàn, học ngoại ngữ mà giọng không bị trầm đi; hoặc tăng tốc bản thu bài giảng. Cách làm trong tAud và tKar.',
      lead: 'Tập một đoạn nhanh, chép lời bài tiếng Anh, học hợp âm… nghe chậm lại là cách dễ nhất. Đổi tốc độ kiểu cũ làm giọng trầm như băng chạy chậm; tAud đổi tốc độ mà giữ nguyên tông.',
      s: [
        ['Trong tAud', { ol: ['tAud › Mở bài hát.', 'Tốc độ…: nhập hệ số, ví dụ 0.75 (chậm 25 %) hoặc 1.25 (nhanh 25 %).', 'Tông giọng giữ nguyên; muốn đổi tông riêng thì dùng Đổi tông….', 'Lưu thành MP3 để nghe trên điện thoại.'] }],
        ['Trong tKar (karaoke)', ['Tốc độ ×0,8 – ×1,2: lời karaoke tự khớp theo nhạc mới – hợp làm bản tập hát chậm.', 'Khung sửa từng chữ có Nghe chậm ×0,75 để soát lời.']],
      ],
      faq: [['Làm chậm quá nhiều có méo không?', 'Dưới ×0,5 tiếng bắt đầu kém tự nhiên; ×0,7 – ×0,9 là tốt nhất để tập.'], ['Có làm nhanh bài giảng được không?', 'Được: hệ số 1.25 – 1.5 giữ giọng rõ, tiết kiệm thời gian nghe.']],
      cta: 'tAud: đổi tốc độ giữ tông, đổi tông giữ tốc độ; tKar: tốc độ bản karaoke.',
    },
    en: {
      slug: 'change-song-speed-without-pitch', name: 'Change song speed without pitch',
      title: 'Change song speed without changing pitch – slow down to practice',
      desc: 'Slow a song to ×0.5 – ×0.9 to practice singing, an instrument or a language without the pitch dropping; or speed up a lecture. How in tAud and tKar.',
      lead: 'Practicing a fast passage, transcribing English lyrics, learning chords… slowing down is the easiest way. Old-style slowdown lowers the pitch like a slow tape; tAud changes speed and keeps the pitch.',
      s: [
        ['In tAud', { ol: ['tAud › Open the song.', 'Speed…: enter a factor, e.g. 0.75 (25 % slower) or 1.25 (25 % faster).', 'Pitch stays the same; to change pitch on its own use Change pitch….', 'Save as MP3 to listen on your phone.'] }],
        ['In tKar (karaoke)', ['Speed ×0.8 – ×1.2: karaoke lyrics follow the new tempo – great for a slow practice version.', 'The word editor has Play slow ×0.75 for checking lyrics.']],
      ],
      faq: [['Does heavy slowdown distort?', 'Below ×0.5 it starts sounding unnatural; ×0.7 – ×0.9 is best for practice.'], ['Can I speed up a lecture?', 'Yes: 1.25 – 1.5 keeps speech clear and saves listening time.']],
      cta: 'tAud: speed with pitch kept, pitch with speed kept; tKar: karaoke tempo.',
    },
  },

  /* ───── Hình ảnh (thêm 21/12/2026) ───── */
  {
    id: 'i-viewer', topic: 'anh', icon: 'image', tool: '', date: '2026-12-21', rel: ['i-heic', 'i-color'],
    vi: {
      slug: 'phan-mem-xem-anh-nhanh-windows', name: 'Xem ảnh nhanh trên Windows',
      title: 'Xem ảnh nhanh trên Windows: mở tức thì, lướt cả thư mục bằng phím',
      desc: 'Mở ảnh tức thì, chuyển ảnh trong thư mục bằng ← →, xoay bằng phím R, xem cả HEIC, WebP, AVIF, TIFF – rồi cắt, chỉnh màu, lưu bản sao ngay trong một cửa sổ với tPix.',
      lead: 'Lọc ảnh sau chuyến đi, chọn ảnh gửi khách, xem ảnh từ điện thoại… cần một trình xem ảnh mở nhanh và lướt mượt. tPix mở ảnh tức thì và cho sửa nhanh ngay tại chỗ.',
      s: [
        ['Xem nhanh', ['Mở ảnh hoặc kéo thả vào cửa sổ – JPG, PNG, BMP, GIF mở tức thì; WebP, HEIC, AVIF, TIFF mở qua ffmpeg.', '← → (hoặc Page Up / Page Down, Space) chuyển ảnh trong cùng thư mục.', 'R xoay phải, Shift+R xoay trái.']],
        ['Sửa nhanh tại chỗ', ['Cắt theo tỉ lệ, chỉnh sáng / tương phản / màu, bộ lọc – xem kết quả ngay.', 'Lưu bản sao (Ctrl+S) giữ ảnh gốc, hoặc Lưu đè.', 'Mở gần đây ở màn hình chính để quay lại thư mục vừa xem.']],
      ],
      faq: [['tPix có thay được trình xem ảnh của Windows không?', 'Có thể dùng song song: mở tMediaKit bằng file ảnh hoặc kéo thả, app vào thẳng tPix.'], ['Xem ảnh RAW máy ảnh được không?', 'tPix đọc nhiều định dạng qua ffmpeg; với RAW, khả năng đọc tùy loại máy – nếu không mở được, xuất JPG từ phần mềm của máy ảnh.']],
      cta: 'tPix: xem tức thì, lướt thư mục bằng phím, sửa nhanh và lưu bản sao.',
    },
    en: {
      slug: 'fast-image-viewer-windows', name: 'Fast image viewer for Windows',
      title: 'A fast image viewer for Windows: instant open, browse folders by key',
      desc: 'Open images instantly, browse a folder with ← →, rotate with R, view HEIC, WebP, AVIF and TIFF – then crop, adjust color and save a copy with tPix.',
      lead: 'Culling trip photos, picking shots for a client, viewing phone pictures… all need a viewer that opens fast and browses smoothly. tPix opens instantly and lets you fix things on the spot.',
      s: [
        ['Viewing', ['Open an image or drop it on the window – JPG, PNG, BMP, GIF open instantly; WebP, HEIC, AVIF, TIFF open through ffmpeg.', '← → (or Page Up / Page Down, Space) move through the folder.', 'R rotates right, Shift+R left.']],
        ['Quick edits in place', ['Crop to ratio, brightness / contrast / color, filters – see the result immediately.', 'Save a copy (Ctrl+S) keeps the original, or Overwrite.', 'Recent on the home screen gets you back to the folder you viewed.']],
      ],
      faq: [['Can tPix replace the Windows photo viewer?', 'Use it alongside: open tMediaKit with an image or drop one and it goes straight to tPix.'], ['Does it open camera RAW?', 'tPix reads many formats through ffmpeg; RAW support depends on the camera – if one won\'t open, export JPG from the camera software.']],
      cta: 'tPix: instant viewing, keyboard browsing, quick edits, save a copy.',
    },
  },
  {
    id: 'i-color', topic: 'anh', icon: 'sliders-horizontal', tool: '', date: '2026-12-21', rel: ['i-crop', 'i-resize'],
    vi: {
      slug: 'chinh-mau-anh-bo-loc-hang-loat', name: 'Chỉnh màu ảnh, bộ lọc hàng loạt',
      title: 'Chỉnh màu ảnh và áp bộ lọc cho cả thư mục ảnh cùng lúc',
      desc: 'Chỉnh sáng, tương phản, bão hòa, nhiệt độ màu, độ nét trên một ảnh mẫu rồi áp cho cả thư mục; 7 bộ lọc đen trắng, hoài cổ, phim màu… kèm tối góc, viền trắng.',
      lead: 'Bộ ảnh sản phẩm, ảnh sự kiện chụp cùng điều kiện thường cần cùng một kiểu chỉnh màu. Chỉnh một lần trên ảnh mẫu rồi áp cho cả thư mục giúp bộ ảnh đồng đều và tiết kiệm hàng giờ.',
      s: [
        ['Chỉnh trên ảnh mẫu', { ol: ['tPix › Mở một ảnh tiêu biểu.', 'Độ sáng, Tương phản, Bão hòa màu; Nhiệt độ màu kéo sang ấm cho da người, sang lạnh cho trời biển.', 'Độ nét: kéo phải làm nét, kéo trái làm mờ (ảnh nền, ảnh mờ ảo).', 'Bộ lọc màu: đen trắng, nâu cổ điển, hoài cổ, tương phản mạnh, phim màu, sáng nhẹ, âm bản.', 'Tối góc ảnh, Viền trắng mảnh / dày nếu muốn.'] }],
        ['Áp cho cả thư mục', ['Hàng loạt… › chọn thư mục › định dạng: chỉnh sửa đang chọn áp cho mọi ảnh, kết quả ở thư mục con tMediaKit, ảnh gốc giữ nguyên.']],
      ],
      faq: [['Chuyển sang ảnh khác có giữ chỉnh sửa không?', 'Không – chuyển ảnh thì chỉnh sửa được đặt lại. Vì vậy hãy chỉnh trên ảnh mẫu rồi bấm Hàng loạt… ngay để áp cho cả thư mục.'], ['Ảnh chụp khác điều kiện có hợp áp chung không?', 'Nên tách thư mục theo điều kiện ánh sáng và chỉnh mẫu riêng cho từng thư mục.']],
      cta: 'tPix: chỉnh màu, nhiệt độ màu, độ nét, 7 bộ lọc, tối góc, viền – áp cho cả thư mục.',
    },
    en: {
      slug: 'edit-photo-color-filters-in-batch', name: 'Batch color edits and filters',
      title: 'Edit photo color and apply filters to a whole folder at once',
      desc: 'Adjust brightness, contrast, color temperature and sharpness on one sample photo, then apply to a folder; 7 filters plus vignette and border.',
      lead: 'Product shots or event photos taken in the same conditions usually need the same color treatment. Edit one sample and apply it to the folder for a consistent set and hours saved.',
      s: [
        ['Edit a sample photo', { ol: ['tPix › Open a representative photo.', 'Brightness, Contrast, Saturation; Color temperature toward warm for skin, cool for sky and sea.', 'Sharpness: right to sharpen, left to blur (backgrounds, dreamy shots).', 'Color filter: black & white, sepia, vintage, strong contrast, cross process, lighter, negative.', 'Vignette and a thin / thick White border if you like.'] }],
        ['Apply to the folder', ['Batch… › choose the folder › format: the current edits apply to every photo; output goes to a tMediaKit subfolder, originals untouched.']],
      ],
      faq: [['Do edits carry over to the next photo?', 'No – moving to another photo resets the edits. Edit the sample, then run Batch… right away to apply them to the folder.'], ['Photos shot in different light?', 'Split them into folders by lighting and edit a sample for each.']],
      cta: 'tPix: color, temperature, sharpness, 7 filters, vignette, border – applied to whole folders.',
    },
  },
  {
    id: 'i-webp', topic: 'anh', icon: 'file-down', tool: 'doi-dinh-dang-anh', date: '2026-12-21', rel: ['i-resize', 'i-heic'],
    vi: {
      slug: 'chuyen-anh-sang-webp-avif-cho-website', name: 'Chuyển ảnh sang WebP, AVIF cho web',
      title: 'Chuyển ảnh sang WebP, AVIF để website tải nhanh, chuẩn SEO',
      desc: 'Ảnh nặng làm website chậm và tụt điểm Google. Đổi JPG, PNG sang WebP (nhỏ hơn 25–35 %) hoặc AVIF (nhỏ hơn nữa), thu kích thước 1920 px – online hoặc cả thư mục.',
      lead: 'Ảnh thường chiếm phần lớn dung lượng trang web. Định dạng mới WebP và AVIF giữ chất lượng tương đương JPG với dung lượng nhỏ hơn nhiều, giúp trang tải nhanh – một yếu tố Google đánh giá.',
      s: [
        ['Chọn định dạng', ['WebP: mọi trình duyệt hiện đại đều hỗ trợ, nhỏ hơn JPG khoảng 25–35 %, có nền trong suốt.', 'AVIF: nhỏ hơn WebP nữa nhưng mã hóa chậm hơn; hợp ảnh lớn, ảnh banner.', 'Giữ JPG cho nơi cần tương thích tuyệt đối (email, phần mềm cũ).']],
        ['Đổi online', { ol: ['Mở công cụ Đổi định dạng ảnh, chọn ảnh.', 'Định dạng WebP, chất lượng 80, cạnh dài 1920 (hoặc 1280 cho ảnh trong bài).', 'Xử lý rồi Tải tất cả.'] }],
        ['Cả thư mục bằng tPix', ['tPix › Hàng loạt… › chọn thư mục, định dạng WebP hoặc AVIF; đặt Kích thước (cạnh dài) trước trên ảnh mẫu.']],
      ],
      faq: [['WordPress có dùng được WebP không?', 'Có – WordPress hỗ trợ tải lên ảnh WebP từ bản 5.8.'], ['Có nên đổi logo sang WebP?', 'Logo nhỏ, ít màu dùng SVG hoặc PNG; WebP hợp nhất với ảnh chụp.']],
      cta: 'tPix: đổi hàng loạt sang WebP, AVIF, JPG, PNG kèm thu kích thước.',
    },
    en: {
      slug: 'convert-images-to-webp-avif-for-websites', name: 'Convert images to WebP, AVIF',
      title: 'Convert images to WebP or AVIF for faster websites and better SEO',
      desc: 'Heavy images slow sites and hurt Google scores. Convert JPG and PNG to WebP (25–35 % smaller) or AVIF and resize to 1920 px – online or a whole folder.',
      lead: 'Images are usually most of a page\'s weight. WebP and AVIF keep JPG-like quality at a fraction of the size, so pages load faster – something Google measures.',
      s: [
        ['Choosing a format', ['WebP: supported by every modern browser, about 25–35 % smaller than JPG, supports transparency.', 'AVIF: smaller than WebP but slower to encode; good for large photos and banners.', 'Keep JPG where full compatibility matters (email, old software).']],
        ['Convert online', { ol: ['Open the Image converter and choose images.', 'Format WebP, quality 80, long edge 1920 (or 1280 for in-article images).', 'Process, then Download all.'] }],
        ['A whole folder with tPix', ['tPix › Batch… › choose the folder, format WebP or AVIF; set Size (long edge) on a sample first.']],
      ],
      faq: [['Does WordPress accept WebP?', 'Yes – WordPress supports WebP uploads since version 5.8.'], ['Should logos be WebP?', 'Small, flat logos are better as SVG or PNG; WebP suits photos best.']],
      cta: 'tPix: batch-convert to WebP, AVIF, JPG, PNG with resizing.',
    },
  },
  /* ───── thêm 21/12/2026 (đợt 3) ───── */
  {
    id: 'k-tv', topic: 'karaoke', icon: 'smartphone', tool: '', date: '2026-12-21', rel: ['k-video', 'k-batch'],
    vi: {
      slug: 'xuat-video-karaoke-hat-tren-tv-dien-thoai', name: 'Hát karaoke trên TV, điện thoại',
      title: 'Xuất video karaoke MP4 để hát trên Smart TV, điện thoại, máy tính',
      desc: 'Video karaoke MP4 1080p phát được ở mọi nơi: chép USB cắm Smart TV, mở trên điện thoại, máy chiếu. Cách xuất, đặt tên file, chọn tông và tốc độ trước khi hát.',
      lead: 'Không cần đầu karaoke riêng: một file MP4 có chữ chạy đổi màu là đủ để hát trên Smart TV, máy chiếu hay điện thoại. tKar xuất đúng định dạng mà hầu hết thiết bị đều phát được.',
      s: [
        ['Xuất video', { ol: ['Làm bài trong tKar: nhạc, lời, canh lời, khử giọng.', 'Chỉnh Tông, Tốc độ cho hợp người hát (lời tự khớp).', 'Kiểu chữ & nền: chữ lớn hoặc rất lớn khi xem từ xa trên TV.', 'Xuất MP4: 1920 × 1080, H.264 + AAC – định dạng phổ biến nhất.'] }],
        ['Phát trên thiết bị', ['Smart TV: chép file vào USB, cắm TV, mở bằng trình phát video có sẵn.', 'Điện thoại, máy tính bảng: chép vào máy hoặc mở từ dịch vụ lưu trữ đám mây của bạn.', 'Máy chiếu, laptop: mở bằng trình phát video bất kỳ, bật toàn màn hình.', { tip: 'Video karaoke dùng nhạc có bản quyền chỉ nên dùng cho hát riêng, không đăng công khai nếu chưa được phép.' }]],
        ['Đặt tên, sắp xếp', ['Đặt tên file theo "Tên bài – Ca sĩ" để dễ tìm trên TV.', 'Nhiều bài: lưu project .tmkk rồi Xuất hàng loạt cả thư mục.']],
      ],
      faq: [['TV không phát được file thì sao?', 'Đa số TV đời mới phát MP4 H.264 1080p. TV rất cũ có thể chỉ phát 720p – mở project và xuất lại, hoặc phát qua laptop nối HDMI.'], ['Có bật / tắt giọng ca khi hát được không?', 'Video chỉ có một rãnh tiếng. Muốn cả hai, xuất hai bản: một bản khử giọng, một bản giữ giọng (Giọng ca: Giữ nguyên).']],
      cta: 'tKar: xuất MP4 1080p H.264 phát được trên TV, điện thoại; chữ rất lớn cho màn hình xa.',
    },
    en: {
      slug: 'export-karaoke-video-for-tv-and-phone', name: 'Karaoke on TV and phone',
      title: 'Export a karaoke MP4 to sing on a smart TV, phone or computer',
      desc: 'A 1080p karaoke MP4 plays almost anywhere: copy it to USB for a smart TV, open it on a phone or projector. How to export, name files and set key and speed first.',
      lead: 'No karaoke machine needed: one MP4 with color-filling lyrics is enough to sing on a smart TV, a projector or a phone. tKar exports the format most devices play.',
      s: [
        ['Export', { ol: ['Make the song in tKar: music, lyrics, sync, vocal removal.', 'Set Key and Speed for the singer (lyrics follow).', 'Text style & background: large or extra large text for viewing on a TV across the room.', 'Export MP4: 1920 × 1080, H.264 + AAC – the most widely supported format.'] }],
        ['Playing it', ['Smart TV: copy the file to a USB stick, plug it in, open it with the built-in video player.', 'Phone, tablet: copy it over or open it from your own cloud storage.', 'Projector, laptop: any video player in full screen.', { tip: 'Karaoke videos with copyrighted music are for private singing; don\'t publish them without permission.' }]],
        ['Naming and organizing', ['Name files "Song – Artist" so they are easy to find on a TV.', 'Many songs: save .tmkk projects and use Batch export for the folder.']],
      ],
      faq: [['My TV won\'t play the file?', 'Most recent TVs play 1080p H.264 MP4. Very old ones may only handle 720p – play it from a laptop over HDMI instead.'], ['Can singers toggle the guide vocal?', 'A video has one audio track. Export two versions: one with vocals removed and one with Vocals: Keep.']],
      cta: 'tKar: 1080p H.264 MP4 that plays on TVs and phones; extra large text for far screens.',
    },
  },
  {
    id: 'v-rotate', topic: 'video', icon: 'rotate-cw', tool: '', date: '2026-12-21', rel: ['v-cut', 'v-vertical'],
    vi: {
      slug: 'xoay-video-bi-nguoc-lat-chinh-mau', name: 'Xoay video bị ngược, chỉnh màu clip',
      title: 'Xoay video bị ngược, lật video, chỉnh sáng và màu cho từng clip',
      desc: 'Video điện thoại bị nằm ngang, lộn ngược? Xoay 90 / 180 / 270°, lật ngang như gương, tăng sáng, tương phản, màu cho clip tối – từng clip riêng trong tVid.',
      lead: 'Quay bằng điện thoại rất dễ bị xoay nhầm chiều hoặc thiếu sáng. Thay vì quay lại, sửa ngay trong tVid: mỗi clip có xoay, lật và chỉnh màu riêng.',
      s: [
        ['Xoay, lật', { ol: ['Thêm video vào tVid, bấm chọn clip trên timeline.', 'Xoay: 90°, 180° hoặc 270° cho tới khi hình đứng đúng chiều.', 'Lật ngang khi video camera trước bị ngược chữ như gương.', 'Chọn Khung phù hợp (16:9, 9:16…) và bật Nền mờ nếu xoay xong hình không vừa khung.'] }],
        ['Chỉnh màu clip', ['Sáng: tăng cho clip quay thiếu sáng.', 'Tương phản: làm hình đậm, rõ hơn.', 'Màu: tăng độ bão hòa cho hình nhạt, giảm cho hình quá rực.', 'Mỗi clip chỉnh riêng – tách clip (S) nếu chỉ một đoạn bị tối.']],
      ],
      faq: [['Xoay video có làm giảm chất lượng không?', 'Video được dựng lại một lần khi xuất; ở cùng độ phân giải, chất lượng gần như giữ nguyên.'], ['Chỉnh màu có áp cho cả video không?', 'Áp cho clip đang chọn; muốn cả video thì chọn từng clip và đặt cùng thông số.']],
      cta: 'tVid: xoay 90 / 180 / 270°, lật ngang, sáng, tương phản, màu cho từng clip.',
    },
    en: {
      slug: 'rotate-upside-down-video-fix-color', name: 'Rotate, flip and color-fix clips',
      title: 'Rotate an upside-down video, flip it and fix brightness and color',
      desc: 'Phone video sideways or upside down? Rotate 90 / 180 / 270°, mirror it, brighten dark clips and boost contrast and color – per clip in tVid, without reshooting.',
      lead: 'Phone footage is easily recorded at the wrong angle or too dark. Instead of reshooting, fix it in tVid: every clip has its own rotation, flip and color.',
      s: [
        ['Rotate and flip', { ol: ['Add the video to tVid and select the clip on the timeline.', 'Rotate: 90°, 180° or 270° until the picture stands upright.', 'Flip horizontal when front-camera video shows mirrored text.', 'Pick the right Frame (16:9, 9:16…) and turn on Blurred fill if the rotated picture doesn\'t fill it.'] }],
        ['Clip color', ['Brightness: lift underexposed clips.', 'Contrast: a deeper, punchier picture.', 'Color: more saturation for dull footage, less for oversaturated.', 'Each clip is separate – split (S) if only one part is dark.']],
      ],
      faq: [['Does rotating reduce quality?', 'The video is rendered once on export; at the same resolution quality is essentially unchanged.'], ['Does a color fix apply to the whole video?', 'To the selected clip; for the whole video set the same values on every clip.']],
      cta: 'tVid: 90 / 180 / 270° rotation, horizontal flip, brightness, contrast and color per clip.',
    },
  },
  {
    id: 'a-silence', topic: 'audio', icon: 'scissors', tool: '', date: '2026-12-21', rel: ['a-noise', 'a-loud'],
    vi: {
      slug: 'cat-khoang-lang-doan-noi-loi-ban-thu', name: 'Cắt khoảng lặng, đoạn nói lỗi',
      title: 'Cắt khoảng lặng, đoạn nói lỗi, tiếng ho trong bản thu podcast',
      desc: 'Bản thu gọn và chuyên nghiệp hơn: cắt khoảng lặng đầu cuối tự động, xóa đoạn nói vấp, làm im lặng tiếng ho, thêm fade – chọn trên dạng sóng của tAud, hoàn tác được.',
      lead: 'Podcast, bài giảng, lời đọc video luôn có chỗ vấp, khoảng chờ dài, tiếng ho. Biên tập vài phút trên dạng sóng làm bản thu gọn và dễ nghe hơn hẳn.',
      s: [
        ['Dọn đầu và cuối', ['Hiệu ứng khác › Cắt khoảng lặng đầu và cuối: tự bỏ đoạn im lặng trước khi nói và sau khi kết thúc.']],
        ['Biên tập ở giữa', { ol: ['Lăn chuột để phóng to dạng sóng, Space để nghe.', 'Kéo chọn đoạn nói vấp › Cắt bỏ (Delete).', 'Tiếng ho, tiếng ồn ngắn mà không muốn làm lệch thời gian: chọn › Im lặng.', 'Chỗ cắt bị giật: chọn vài trăm mili giây quanh chỗ nối › Fade vào / Fade ra.', 'Cần khoảng nghỉ: đặt con trỏ › Chèn im lặng tại vị trí con trỏ.'] }],
        ['Hoàn thiện', ['Giảm ồn, Chuẩn hóa âm lượng (-16 LUFS) rồi Lưu thành MP3 / M4A.', 'Ctrl+Z / Ctrl+Y bất cứ lúc nào.']],
      ],
      faq: [['Cắt bỏ khác Im lặng thế nào?', 'Cắt bỏ xóa đoạn và rút ngắn bản thu; Im lặng giữ nguyên độ dài, chỉ tắt tiếng đoạn đó – hợp khi âm thanh phải khớp với video.'], ['Có tự bỏ mọi khoảng lặng ở giữa không?', 'tAud tự cắt khoảng lặng đầu và cuối; khoảng lặng ở giữa bạn chọn và cắt để giữ nhịp nói tự nhiên.']],
      cta: 'tAud: cắt khoảng lặng đầu cuối, cắt bỏ, im lặng, fade, chèn im lặng – hoàn tác / làm lại.',
    },
    en: {
      slug: 'remove-silence-mistakes-from-recording', name: 'Remove silence and mistakes',
      title: 'Remove silence, flubbed lines and coughs from a podcast recording',
      desc: 'A tighter recording: trim leading and trailing silence automatically, delete flubbed lines, mute coughs, add fades – on tAud\'s waveform, with undo.',
      lead: 'Podcasts, lectures and voice-overs always have stumbles, long pauses and coughs. A few minutes of editing on the waveform makes the recording much easier to listen to.',
      s: [
        ['Clean the start and end', ['More effects › Trim silence at start and end: drops the silence before you speak and after you finish.']],
        ['Edit the middle', { ol: ['Scroll to zoom the waveform, Space to listen.', 'Drag over a flubbed line › Cut (Delete).', 'A cough or short noise that must not shift timing: select › Silence.', 'A cut that clicks: select a few hundred milliseconds around the join › Fade in / Fade out.', 'Need a pause: place the cursor › Insert silence at cursor.'] }],
        ['Finish', ['Reduce noise, Normalize loudness (-16 LUFS), then Save as MP3 / M4A.', 'Ctrl+Z / Ctrl+Y at any time.']],
      ],
      faq: [['Cut vs Silence?', 'Cut deletes the part and shortens the recording; Silence keeps the length and only mutes it – right when audio must stay in sync with a video.'], ['Does it remove every pause in the middle?', 'tAud trims leading and trailing silence automatically; pauses in the middle you select and cut to keep a natural pace.']],
      cta: 'tAud: trim silence at the ends, cut, silence, fades, insert silence – undo / redo.',
    },
  },
  {
    id: 'i-rotate', topic: 'anh', icon: 'rotate-cw', tool: 'doi-dinh-dang-anh', date: '2026-12-21', rel: ['i-viewer', 'i-resize'],
    vi: {
      slug: 'xoay-lat-anh-hang-loat', name: 'Xoay, lật ảnh hàng loạt',
      title: 'Xoay ảnh bị ngược, lật ảnh hàng loạt cho cả thư mục',
      desc: 'Ảnh bị nằm ngang, lộn ngược, selfie bị ngược chữ? Xoay bằng phím R, lật ngang / dọc, áp cho cả thư mục bằng tPix – hoặc xoay ngay trên trình duyệt.',
      lead: 'Ảnh từ điện thoại, máy quét thường bị sai chiều; ảnh selfie bị lật như gương làm chữ ngược. Sửa từng ảnh bằng phím tắt, hoặc cả thư mục chỉ trong một lần.',
      s: [
        ['Từng ảnh trong tPix', { ol: ['tPix › Mở ảnh; ← → để chuyển ảnh trong thư mục.', 'R xoay phải, Shift+R xoay trái; Lật ngang / Lật dọc ở bảng bên phải.', 'Ctrl+S Lưu bản sao, hoặc Lưu đè ảnh gốc.'] }],
        ['Cả thư mục cùng chiều', ['Các ảnh cần xoay cùng một kiểu (ví dụ cả thư mục scan nằm ngang): xoay trên một ảnh mẫu › Hàng loạt… › chọn thư mục – mọi ảnh được xoay giống nhau, kết quả ở thư mục con.']],
        ['Online', ['Công cụ Đổi định dạng ảnh: chọn nhiều ảnh, Xoay 90 / 180 / 270°, xử lý và tải về – chạy trên trình duyệt, không tải ảnh lên.']],
      ],
      faq: [['Vì sao ảnh hiện đúng trên điện thoại nhưng ngược trên máy tính?', 'Điện thoại ghi hướng xoay vào thông tin ảnh (EXIF) thay vì xoay thật; một số phần mềm bỏ qua thông tin này. Xoay và lưu lại sẽ cố định chiều ảnh.'], ['Xoay JPG nhiều lần có mất chất lượng không?', 'Mỗi lần lưu JPG nén lại một chút; xoay một lần rồi lưu là đủ, hoặc lưu PNG nếu cần giữ nguyên.']],
      cta: 'tPix: xoay bằng phím R, lật ngang / dọc, áp cho cả thư mục.',
    },
    en: {
      slug: 'rotate-and-flip-photos-in-bulk', name: 'Rotate and flip photos in bulk',
      title: 'Rotate upside-down photos and flip images for a whole folder',
      desc: 'Photos sideways or upside down, selfies mirrored? Rotate with R, flip horizontally / vertically and apply to a whole folder with tPix – or in your browser.',
      lead: 'Phone and scanner images are often at the wrong angle; selfies are mirrored so text reads backwards. Fix single photos with a key, or a whole folder in one go.',
      s: [
        ['One photo at a time in tPix', { ol: ['tPix › Open image; ← → to move through the folder.', 'R rotates right, Shift+R left; Flip horizontal / Flip vertical in the right panel.', 'Ctrl+S Save a copy, or Overwrite the original.'] }],
        ['A whole folder the same way', ['Images that all need the same fix (e.g. a folder of sideways scans): rotate a sample › Batch… › choose the folder – every image is rotated the same way, output in a subfolder.']],
        ['Online', ['The Image converter: pick several images, Rotate 90 / 180 / 270°, process and download – in your browser, nothing uploaded.']],
      ],
      faq: [['Why is a photo right on my phone but sideways on the PC?', 'Phones store the orientation in the photo info (EXIF) instead of rotating the pixels; some software ignores it. Rotating and saving fixes it for good.'], ['Does rotating a JPG repeatedly lose quality?', 'Each JPG save recompresses slightly; rotate once and save, or save as PNG to keep it lossless.']],
      cta: 'tPix: rotate with R, flip horizontally / vertically, apply to whole folders.',
    },
  },
];

export const articleById = (id) => ARTICLES.find((a) => a.id === id) || null;
export const topicById = (id) => TOPICS.find((t) => t.id === id) || null;
/** /blog · /blog/<slug> · /en/blog · /en/blog/<slug> */
export const artPath = (L, a = null) => (L === 'en' ? '/en/blog' : '/blog') + (a ? '/' + a[L].slug : '');
/** /blog/cat/<slug> · /en/blog/cat/<slug> (TS-SKILL mục 5 – "cat" chung mọi site tinsoftware) */
export const topicPath = (L, tp) => (L === 'en' ? '/en/blog/cat/' : '/blog/cat/') + tp.slug[L];
export const topicBySlug = (L, s) => TOPICS.find((t) => t.slug[L] === s) || null;
export const articleBySlug = (L, s) => ARTICLES.find((a) => a[L].slug === s) || null;
