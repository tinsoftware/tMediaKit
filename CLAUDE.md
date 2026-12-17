# tMediaKit – quy ước khi phát triển

> Gọi tắt khi trao đổi với AI: **tmk**. Giao diện, tài liệu, commit luôn ghi tên thật **tMediaKit**.
> Thương hiệu & quy tắc chung hệ sinh thái tinsoftware: skill **TS-SKILL** (`.claude/skills/ts-skill/SKILL.md`, bản gốc ở repo
> `tinsoftware/tVietCalendar` – sửa bên đó trước rồi chép sang), tóm tắt `docs/BRAND.md`, `docs/DESIGN.md`.
> Video giới thiệu / ảnh chia sẻ: skill **TS-VIDEO** (`.claude/skills/ts-video/SKILL.md`).
> **Giao diện app PC theo tGKIT** – `docs/tGKIT.md` (bản gốc ở tFolderAudit, sửa ở đó rồi chép y nguyên sang).
> Khuôn mã: **tVideoAuto** (`tinsoftware/tVideoAuto`) – unit `tmk_ui`, `tmk_sys`, `tmk_i18n`, `tmk_assets`, `tmk_field`,
> `tmk_menu` chép từ `tva_*` tương ứng (chỉ đổi tên); sửa lỗi chung thì sửa cả hai bên.

## Ghi nhớ – vai trò của Claude

- Ý tưởng là của người dùng; Claude **tư vấn** để làm đúng chuẩn, đúng thuật ngữ, đề xuất cách tốt hơn khi thấy chưa ổn –
  không làm máy móc. Tham chiếu tool cùng loại về bố cục & quy trình: CapCut (dựng video), GoldWave (audio),
  Aegisub / Sayatoo / KaraFun Studio (karaoke), IrfanView / ImageGlass (ảnh) – nhưng không ghi tên sản phẩm tham khảo
  trong giao diện (tGKIT mục 1).
- Mục tiêu **ra thị trường quốc tế**: mọi chữ hiển thị dịch được (Tiếng Việt + English trước), thuật ngữ theo `docs/thuat-ngu.md`.
- Trang giới thiệu: `https://tinsoftware.net/app/tmediakit` (`AppPageUrl`). Bản phát hành: kho `tinsoftware/tMediaKit-releases`.
- **Pháp lý:** app chỉ là công cụ; nhắc người dùng chỉ dùng nội dung mình sở hữu hoặc được phép (`RightsNote` trong
  `tmk_brand.pas`). Nhập project của phần mềm khác chỉ đọc định dạng mở hoặc không mã hóa – **không bẻ mã hóa**
  (VD draft CapCut mới). Không đưa media thật của người dùng vào repo / ảnh chụp.
- **Giấy phép:** ffmpeg, mpv, whisper.cpp, demucs.cpp, FluidSynth… chạy như **chương trình riêng**, app tự tải về `tools/`,
  không đóng gói, không liên kết vào exe. Thư viện biên dịch vào exe phải cho phép liên kết tĩnh (LCL, BGRABitmap).
  Model AI: kiểm tra giấy phép thương mại trước khi đưa vào danh sách tải.

## Sản phẩm

Một app, 4 chế độ (`tmk_modes`): **tVid** dựng video · **tKar** karaoke · **tWav** audio · **tPix** ảnh. Tóm tắt kế hoạch và
lộ trình: `docs/prd.md`. Thứ tự làm: nền tảng → tPix + tWav → tKar → tVid.

## Kiến trúc (src/)

| Unit | Vai trò | LCL? |
|---|---|---|
| `tmk_brand` | tên, phiên bản, màu, link, ghi chú pháp lý | không |
| `tmk_modes` | 4 chế độ: tên, mô tả, biểu tượng, `ModeOfFile` (nhận chế độ theo đuôi file) | không |
| `tmk_sys` | `TLineProcess`, `DataDir` (portable.txt / `TMK_DATA`), `ToolsDir`, `FindTool`, khóa 1 phiên – chép từ `tva_sys` | không |
| `tmk_i18n` | `_('…')`, `.po` nhúng (`tmk_lang_data.inc` sinh tự động), `TMK_LANG` – chép từ `tva_i18n` | không |
| `tmk_assets` | đọc tài nguyên nhúng (`assets/tmk_assets.res`) | không |
| `tmk_cli` | bản dòng lệnh: `--version`, `--help`, `--detect` | không |
| `tkit_link`, `tkit_license`, `tkit_ed25519`, `tkit_sha256` | lõi chung tKit – **chép y nguyên** từ tFolderAudit / tVideoAuto, không sửa ở đây | không |
| `tmk_ui` | màu, `S()` / `FS()`, phông, biểu tượng Lucide, `TTmkButton`, `TTmkHeader`, `TTmkPromo` – chép từ `tva_ui` | có |
| `tmk_field`, `tmk_menu` | ô nhập, ô số, thẻ trang, ô tích, menu tự vẽ – chép từ `tva_field`, `tva_menu` | có |
| `tmk_main` | cửa sổ chính: thanh đầu + 4 thẻ chế độ, kéo thả file → `OpenMode` | có |

Sắp có (theo `docs/prd.md`): `tmk_tools` (tải ffmpeg / mpv / whisper.cpp về `tools/`, theo `tva_ytdlp`), `tmk_proc`
(chuỗi xử lý ffmpeg, từ `tva_proc`), `tmk_player` (mpv nhúng `--wid` + JSON IPC), `tmk_wave` (dạng sóng: ffmpeg → PCM),
`tmk_kar*` (đọc / ghi ASS, KSC, KFN, KAR, LRC), `tmk_subs` (whisper.cpp, từ `tva_subs`), `tmk_license`, `tmk_update`,
`tmk_kitlink`, `tmk_mcp`.

- Luồng nền **không gọi ngược** vào giao diện: giao diện hỏi trạng thái theo bộ đếm giờ rồi vẽ lại (như `JobMgr.Version` của tVideoAuto).
- Không giữ khóa trong lúc chờ mạng / tiến trình con.

## Quy ước mã

- Giao diện dựng bằng code (không .lfm); DPI: `S()`, cỡ chữ `FS()` – không viết số pixel trần.
- Màu / phông / biểu tượng: `src/tmk_ui.pas`; hằng thương hiệu `src/tmk_brand.pas`. Không dùng màu logo cho chữ / nút.
- Biểu tượng Lucide đóng gói trong `assets/tmk_assets.res` – **dùng biểu tượng mới phải thêm tên vào `ICONS` trong
  `scripts/gen_assets.py` rồi chạy `scripts/build-assets.sh`** (commit cả `.res`). Hiện `.res` là bản tạm chép từ tVideoAuto:
  chưa có `film`, `mic-vocal`, `audio-waveform`, `image` và logo `TMK_LOGO_*` (thiếu thì không vẽ, không lỗi).
- Lõi không phụ thuộc LCL để `tMediaKit-cli` build bằng `fpc` thường. Biến cục bộ không đặt tên `s`/`Icon`/`Hint`/`Text`/`Monitor`
  trong form (trùng `S()` / thuộc tính TForm).
- **i18n:** chuỗi hiển thị viết tiếng Việt trong `_('…')`; sửa xong chạy `python3 scripts/i18n.py` rồi **dịch mục mới trong
  `lang/en.po`** theo `docs/thuat-ngu.md` (commit `.pot`, `.po`, `src/tmk_lang_data.inc`). Chuỗi kỹ thuật không dịch: thêm
  `{noi18n}` cuối dòng. CI chạy `scripts/i18n.py --check`.
- Lỗi của công cụ ngoài (ffmpeg…) giữ nguyên văn để dò; chỉ dịch khi hiển thị.

## Kiểm tra

- Windows: `lazbuild tmk.lpi`; Linux: `lazbuild --ws=gtk2 tmk.lpi`; dòng lệnh `fpc -O2 -dTMK_CONSOLE -Fusrc -FUlib/cli -FEbin tmkcli.lpr`.
- `tMediaKit-cli --detect` với bộ file mẫu (CI kiểm tra mỗi chế độ nhận đúng đuôi file).
- Giao diện: thử ở **1400×1000** và **1280×620**, cỡ 90–175% (tGKIT mục 1).
- CI: `.github/workflows/build.yml` – build Linux + Windows, chạy thử CLI, đóng gói `tMediaKit-win64.zip`.
