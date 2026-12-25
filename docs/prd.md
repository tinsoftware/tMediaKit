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

- **Tối ưu (rà soát 12/2026 – cần sửa cấu trúc, làm lần sau):**
  - Probe / GrabFrame còn chạy trên luồng giao diện (tVid thêm clip, khung xem trước; tKar mở nhạc; tPix xem trước mỗi lần kéo
    thanh trượt) – chuyển sang luồng nền + bộ nhớ đệm theo (đường dẫn, giờ sửa); tPix dựng một bản xem trước ~1600 px rồi lọc trên đó.
  - Xuất / xem thử tVid, tKar: `-ss` sau `-i` nên càng về cuối càng chậm, mỗi clip giải mã từ đầu file – tua trước `-i`, dựng
    project con cho đoạn xem thử 8 / 20 giây.
  - Clip nhiều đoạn: đệm audio / video mỗi clip đúng độ dài (`apad,atrim` · `tpad,trim`) để tiếng hình không lệch dần.
  - Huỷ được việc whisper / Demucs / tải công cụ (TWorker chưa có cờ huỷ – đóng app phải chờ); nút Dừng ở thanh trạng thái.
  - tAud: Cắt / Im lặng dùng `atrim + concat` cho chính xác từng mẫu; đọc đỉnh sóng trực tiếp từ WAV, đo lại khi phóng to.
  - tKar: hoàn tác (trước Tự canh lời, canh Space, dời giờ); dời giờ từ câu đang chọn; canh theo `vocals.wav` của Demucs;
    sửa ô lời → khớp câu theo nội dung (đang khớp theo số thứ tự dòng).
  - Di chuyển… chép thư mục trên luồng giao diện; chuyển nhanh nhiều file mở nhiều cửa sổ cùng lúc (gom một hàng đợi).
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
