# tMediaKit – tóm tắt kế hoạch sản phẩm

Bản PRD đầy đủ (mục tiêu, persona, yêu cầu từng chế độ, ma trận nhập / xuất, rủi ro) do chủ dự án giữ. File này chỉ ghi
các quyết định để phát triển.

## Định vị

Một app máy tính nhẹ, gộp 4 chế độ – **tVid** (dựng video), **tKar** (karaoke), **tAud** (audio), **tPix** (ảnh) – cho người
dùng phổ thông; mở được project của phần mềm quen thuộc để không phải làm lại từ đầu. Không cạnh tranh mảng chuyên nghiệp
(chỉnh màu node, motion graphics), không hứa chuyển 100% hiệu ứng khi nhập project.

## Công nghệ (khuôn tKit thế hệ mới, như tVideoAuto)

- Lazarus / Free Pascal; giao diện tGKIT dựng bằng code; lõi không phụ thuộc LCL dùng chung với `tMediaKit-cli` và MCP.
- Công cụ ngoài, app tự tải về `tools/`: ffmpeg (xử lý), mpv (xem trước nhúng `--wid` + JSON IPC), whisper.cpp (phụ đề,
  canh lời), demucs.cpp (tách giọng), FluidSynth (MIDI), LibRaw (ảnh RAW).
- Vẽ timeline / dạng sóng / ảnh: BGRABitmap.
- Dùng lại từ tVideoAuto: `tva_proc` (chuỗi xử lý ffmpeg), `tva_subs` (whisper.cpp), `tva_hldlg` (thanh đoạn, khung hình),
  `tva_highlight`, `tva_thumb`, `tva_update`, `tva_cli`, `tva_mcp`; chép y nguyên `tkit_*`.
- Bản quyền: dùng thử 30 ngày, mã lẻ tiền tố **TMK**, mã trọn bộ **TKS**.

## Nhập project

| Chế độ | Định dạng | Ghi chú |
|---|---|---|
| tVid | EDL, FCP7 XML, FCPXML, OTIO, Premiere `.prproj` | DaVinci / Vegas qua EDL / XML xuất ra; CapCut chỉ bản draft chưa mã hóa |
| tKar | `.ass` / `.ssa`, `.ksc`, `.kfn`, `.kar` / MIDI, `.lrc`, `.srt` | Kbuilder cần file mẫu; UltraStar, CD+G ở P1 |

## Lộ trình

1. **Nền tảng** – vỏ app, lõi chép từ tKit, bộ file mẫu kiểm thử. Cổng: mở & phát đúng mọi file mẫu.
2. **tPix + tAud** – beta công khai lần 1. Cổng: đạt tiêu chí chấp nhận của hai chế độ.
3. **tKar** – tách giọng, canh lời, xuất MP4. Cổng: canh lời đúng ≥ 90% trên 50 bài Việt.
4. **tVid** – timeline nhiều track, phụ đề tự động, nhập project. Cổng: xem trước 1080p ≥ 25 khung/giây → bản 1.0.

## Đã có (tới 0.4.4)

- 4 chế độ chạy được: tVid (timeline 5 hàng, chuyển cảnh, phụ đề whisper.cpp, nhập EDL / FCP7 XML / FCPXML / OTIO / CapCut),
  tKar (canh lời từng chữ, khử giọng lọc + tách giọng Demucs nếu máy có, KAR / MIDI, KFN không mã hóa, KBP, KSC, CD+G,
  sửa lời VNI / TCVN3 / Windows-1258), tAud, tPix; màn hình chính 4 cột + Mở gần đây; thanh chuyển chế độ.
- Chuẩn tKit 12/2026; tKit Link (ghi danh, cài vào thư mục chọn, Di chuyển…); bản quyền TMK / TKS.
- Máy chủ MCP `tmediakit` (`tmk_mcp`) + nút Thêm vào mọi trợ lý AI (`tmk_mcpclients`); menu chuột phải Explorer
  (`tmk_xmenu`) + lệnh nhanh (`tmk_xtools`); một cửa sổ (`tmk_single` – hộp thư file, chạy cả Windows / Linux).
- **Pro** (dùng thử 30 ngày): xuất 2K / 4K, xử lý / xuất hàng loạt (tKar, tPix, tAud), tách giọng bằng AI. Miễn phí: dựng, sửa,
  xuất tới 1080p, nhập project, phụ đề tự động, MCP, menu chuột phải – không gắn chữ / logo tMediaKit vào video.
- Bản web tmediakit.tinsoftware.net (công cụ trên trình duyệt + blog); trang sản phẩm tinsoftware.net/app/tmediakit.

## Việc còn mở

- **Đã làm sau rà soát 12/2026:** nút Dừng + huỷ được whisper / Demucs / tải công cụ (cờ huỷ trong `RunCapture`); tVid tua ở đầu
  vào từng clip (`-ss -t` trước `-i`) và đệm hình / tiếng đúng độ dài clip; xem thử tKar tua ở đầu vào nhạc; tPix lọc xem trước trên
  bản thu nhỏ 1600 px; tKar hoàn tác 30 bước, dời giờ từ câu đang chọn, sửa ô lời khớp câu theo nội dung.
- **Tối ưu còn lại:**
  - Probe / GrabFrame còn chạy trên luồng giao diện (tVid thêm clip, khung xem trước; tKar mở nhạc; tPix lần giải mã đầu) –
    chuyển sang luồng nền + bộ nhớ đệm theo (đường dẫn, giờ sửa).
  - Xem thử tVid 8 giây: đồ thị lọc vẫn chạy từ 0 tới đầu đọc – dựng project con cho đúng đoạn xem.
  - tAud: Cắt / Im lặng dùng `atrim + concat` cho chính xác từng mẫu; đọc đỉnh sóng trực tiếp từ WAV, đo lại khi phóng to.
  - tKar: canh theo `vocals.wav` của Demucs khi có.
  - Di chuyển… chép thư mục trên luồng giao diện; chuyển nhanh nhiều file mở nhiều cửa sổ cùng lúc (gom một hàng đợi).
- **Rà soát 26/12/2026 – còn lại (chưa làm):**
  - Công cụ tải về (ffmpeg, whisper.cpp, FluidSynth, mô hình) mới chỉ dựa vào HTTPS – ghim phiên bản + SHA-256 như bản cập nhật app.
  - Biến `TMK_DLG` để chụp hộp thoại trong CI.
  - Thư mục dữ liệu chưa theo tGKIT mục 11 (`%APPDATA%\tinsoftware\tMediaKit`) – cần chuyển dữ liệu một lần.
  - Menu chuột phải chưa có ngoại lệ Shift / "app đang bận" (skill tkit-link 7c).
- **Đã làm 27/12/2026 (từ đề xuất 26/12):** karaoke MP4 hai rãnh tiếng (Beat / Có lời, `--two-tracks`, MCP `two_tracks`);
  phụ đề song ngữ offline (whisper `-tr`, ASS `Sub2`, SRT hai dòng); xóa dữ liệu riêng tư (`tmk_privacy` – JPEG / PNG trên byte,
  video / audio `-c copy`; Chuyển nhanh, menu chuột phải `08clean`, `--privacy-scan/-clean`, MCP `privacy_clean`); chuẩn hóa âm lượng
  theo nền tảng 2 lượt (−14 / −16 / −23 LUFS, −1 dBTP); tách bài theo khoảng lặng / file .cue (`tmk_audsplit`); làm sạch giọng nói
  RNNoise (mô hình Xiph BSD-3, ghim commit + SHA-256); chống rung clip (vidstab 2 bước / deshake); ảnh tổng hợp khung hình + gợi ý
  ảnh bìa (`--contact-sheet`, `--quick sheet`); bỏ khoảng lặng / tiếng đệm (silencedetect + whisper từng từ); tKar chép mốc điệp khúc,
  chuẩn hóa lời tiếng Việt (`VnNormalize`, `--kar-normalize`), Làm lại (Ctrl+Y). Hộp xác nhận dùng nút ghi đúng hành động
  (`AskAction`); hộp Có bản mới theo tGKIT; F1 trong Cài đặt / Giới thiệu.
- **Đã làm tiếp 27/12/2026:** tVid sửa bằng bản chữ (thẻ chữ, cắt theo từ / khoảng lặng); chữ / phụ đề / lớp phủ / âm thanh trên
  timeline tự dời theo khi cắt (`ShiftAfterCuts`); chống rung cả file khi video ≤ 10 phút (dài hơn ±10 giây, kéo quá thì kẹp mép);
  tải công cụ kiểm SHA-256 (GitHub `digest`, Hugging Face `x-linked-etag`, LFS – nguồn không công bố mã thì chỉ HTTPS, ghi
  `tools-download.log`); `TMK_DLG` chụp hộp thoại trong CI Windows; mở file khi app bận hỏi Dừng & làm việc mới / Để sau / Hủy;
  thư mục dữ liệu theo tGKIT mục 11 (giữ thư mục bản cũ), `--data-dir`.
- **Còn mở:** không có cửa sổ thứ hai (`--new-window` / Shift của skill tkit-link 7c) vì khoá một phiên theo thư mục dữ liệu – ngoại lệ
  có chủ ý, cần ghi vào skill bản gốc; ffmpeg macOS (evermeet.cx) chưa có mã băm công bố; `tva_sys` (tVideoAuto) cần chép lại
  `DataDirFor` cho đồng bộ; công cụ / mô hình (~0,7 GB) có thể chuyển sang `%LOCALAPPDATA%` thay vì Roaming.
- **Đề xuất công cụ mới (29/12/2026)** – ★ nên làm trước:
  - ★ Web: **đo LUFS / True Peak** trên trình duyệt (EBU R128 / ITU-R BS.1770-4) – so với −14 / −16 / −23, dẫn về tAud. S–M.
  - ★ Web + tVid: **chỉnh phụ đề** – dời ± ms, đồng bộ 2 điểm (23,976 ↔ 25 fps), SRT ↔ VTT ↔ ASS, kiểm CPS > 20, > 42 ký tự / dòng, > 2 dòng,
    < 0,83 s / > 7 s. S.
  - ★ Web: **đổi tông + dò tông / BPM** (tự viết WSOLA / phase vocoder, chroma Krumhansl, tự tương quan) – "bài này tone gì". M.
  - ★ Web: **nhạc chuông iPhone .m4r** (WebCodecs AAC + mux MP4 nhỏ; không hỗ trợ thì WAV) – mở rộng cắt nhạc. M.
  - Web: xem / xóa EXIF – GPS (bản JS của `tmk_privacy`, không nén lại). S.
  - Web: lấy khung hình video / thumbnail 1280×720 (chọn khung nét nhất – phương sai Laplace). S.
  - Web + tVid: lớp phủ vùng an toàn Shorts / Reels / TikTok. S.
  - Audiogram (video sóng âm podcast): web MediaRecorder, máy tính ffmpeg `showwaves` + phụ đề whisper. M.
  - tVid: dò chuyển cảnh (`scdet`) + tạo chương YouTube từ đoạn whisper; CLI `--scenes`, MCP `video_chapters`. M.
  - tPix: xóa phông AI (U²-Net / IS-Net Apache-2.0 – không dùng RMBG vì phi thương mại). L.
- **Tính năng gợi ý:** chèn chữ / logo vào ảnh (tPix), kéo khung để cắt ảnh, giữ phím xem ảnh gốc; xuất karaoke dọc 9:16;
  tVid: kéo ngang timeline, hít vào đầu đọc / mép clip, ảnh thu nhỏ trên hàng clip, đóng băng khung hình, mờ đầu / cuối video,
  xuất một đoạn; MCP `image_edit`; menu chuột phải chỉ hiện với file media (`AppliesTo`).

- **Xem trước thời gian thực** (`tmk_player`: mpv nhúng `--wid` + JSON IPC) – cổng bản 1.0 (1080p ≥ 25 khung/giây).
  Hiện xem trước bằng ảnh tĩnh + ffplay.
- **Tách giọng AI đóng gói sẵn** (demucs.cpp / ONNX, app tự tải như ffmpeg) thay cho `pip install demucs`; kiểm tra giấy phép
  thương mại của model trước khi đưa vào danh sách tải.
- Logo / chữ riêng của người dùng trên video karaoke (quán, kênh) – dự kiến thuộc Pro.
- Bản macOS (gói `.app`, ký, notarize).
- Mẫu dựng nhanh: video lời bài hát, video dọc 9:16 kèm phụ đề kiểu mạng xã hội, slideshow ảnh + nhạc.
- tKit Link nối thêm: tVideoAuto tải xong → mở bằng tVid; tFolderAudit chuột phải file media → tMediaKit.
