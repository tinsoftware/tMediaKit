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

Một app, 4 chế độ (`tmk_modes`): **tVid** dựng video · **tKar** karaoke · **tAud** audio · **tPix** ảnh. Tóm tắt kế hoạch và
lộ trình: `docs/prd.md`. Thứ tự làm: nền tảng → tPix + tAud → tKar → tVid.

## Kiến trúc (src/)

| Unit | Vai trò | LCL? |
|---|---|---|
| `tmk_brand` | tên, phiên bản, màu, link, ghi chú pháp lý | không |
| `tmk_modes` | 4 chế độ: tên, mô tả, biểu tượng, `ModeOfFile` (nhận chế độ theo đuôi file) | không |
| `tmk_sys` | `TLineProcess`, `DataDir` (`DataDirFor`: `TMK_DATA` → portable.txt / `data` cạnh exe → thư mục chuẩn `%APPDATA%\tinsoftware\tMediaKit` có sẵn → thư mục bản cũ có sẵn → cạnh exe nếu ghi được → chuẩn – tGKIT mục 11; `--data-dir`, kiểm thử `scripts/test_datadir.pas`), `ToolsDir`, `FindTool`, khóa 1 phiên – chép từ `tva_sys` | không |
| `tmk_i18n` | `_('…')`, `.po` nhúng (`tmk_lang_data.inc` sinh tự động), `TMK_LANG` – chép từ `tva_i18n` | không |
| `tmk_assets` | đọc tài nguyên nhúng (`assets/tmk_assets.res`) | không |
| `tmk_cli` | bản dòng lệnh: `--version`, `--help`, `--detect` | không |
| `tkit_link`, `tkit_license`, `tkit_ed25519`, `tkit_sha256` | lõi chung tKit – **chép y nguyên** từ tFolderAudit (bản gốc), không sửa ở đây – 4 tệp phải giống hệt từng byte mọi app. tMediaKit có trong `KIT_APPS` (khoá `tmk`, kho `tinsoftware/tMediaKit-releases`) → app tKit khác tìm / mở / tự cài được; ghi danh `KitRegisterSelf('tmk', …, TMK_CAPS)` ở `tmk_kitlink` (thêm khả năng → sửa `TMK_CAPS` + bảng mục 5 skill tkit-link bản gốc). Còn theo skill tkit-link mục 7b: `--mcp` + nút Thêm vào mọi trợ lý AI (7a), `--capabilities` / `--find-app` ở bản dòng lệnh, menu chuột phải Explorer (7c) | không |
| `tkit_browser` | cầu nối extension trình duyệt **tKit tinsoftware** (Native Messaging) – **chép y nguyên** từ tFolderAudit (bản gốc), không sửa ở đây: đăng ký `net.tinsoftware.tmk` cho Chrome / Edge / Chromium / Brave / Cốc Cốc / Firefox (HKCU / home), khung tin, vòng phục vụ `tkit.hello` · `tkit.open` · `tkit.status`. Hợp đồng: `PROTOCOL.md` của repo `tinsoftware/tKit-extension`; quy tắc: skill tkit-link mục 7d | không |
| `tmk_nativehost` | chương trình nhận của extension: tMediaKit-cli (và tMediaKit.exe khi máy chỉ có exe đó) gọi `NativeHostRun` khi `KitIsNativeHostLaunch` – trước mọi xử lý khác. Lệnh: `tmk.open {value, mode?}` (action · selection / link / page · `path`: `C:\…`, UNC, `file:///…` → kiểm tra tồn tại + `ModeOfFile` → `tMediaKit "<tệp>" [--mode …]` bằng `KitNativeLaunch`; lỗi `not_found` / `bad_params`), `tmk.home` (popup – mở Trang chính), `tkit.status` (tệp Mở gần đây), `pages` = 4 chế độ (`tkit.open` chạy `--page tvid…` – bản giao diện nhận `--page` như `--mode`). Chỉ MỞ app – không đọc nội dung, không sửa / xoá tệp. Cài đặt › Ứng dụng liên kết › khối **Trình duyệt – extension tKit tinsoftware**; dòng lệnh `--browser-status/--browser-install/--browser-uninstall`; Di chuyển… gọi `KitBrowserRefresh` (`TmkAfterMove`). Kiểm thử: `scripts/test_nativehost.py` (HOME tạm) | không |
| `tmk_mcp` | máy chủ MCP `tmediakit` (`--mcp`, JSON-RPC stdio – stdout chỉ JSON, chữ khác sang stderr): media_info, detect_mode, list_media, lyrics_info, lyrics_convert, karaoke_project / render, video_import / render, convert_media, tools_status, install_ffmpeg – chỉ tạo file MỚI (không ghi đè trừ khi `overwrite`, không xoá), `--mcp-roots`, nhật ký `mcp-log.csv`; dùng lại lệnh của `tmk_cli` (lỗi qua `CliErr` / `LastCliErr`) | không |
| `tmk_mcpclients` | nút Thêm vào mọi trợ lý AI (skill tkit-link 7a) – **chép từ `tfa_mcpclients`** (chỉ đổi tên); `--mcp-clients/--mcp-install/--mcp-uninstall`, CI thử HOME giả | không |
| `tmk_xmenu` | menu chuột phải Explorer `t M e d i a K i t ▸` (HKCU, skill tkit-link 7c – theo `tfa_xmenu`), danh sách tắt `DataDir/xmenu.off`, `--explorer-menu on\|off [--off …]` | không |
| `tmk_single` | một cửa sổ: lần mở sau chuyển tham số qua hộp thư file `DataDir/inbox/*.args` (cùng chỗ khoá `running.lock`, chạy cả Windows / Linux), cửa sổ chính hỏi 0,5 giây / lần, gom nhiều file | không |
| `tmk_xtools` | lệnh nhanh từ menu chuột phải (`--quick mp3\|wav\|mp4\|gif\|jpg\|png`, `--media-info`) – cửa sổ nhỏ riêng, không giữ khoá một phiên | có |
| `tmk_ui` | màu, `S()` / `FS()`, phông, biểu tượng Lucide, `TTmkButton`, `TTmkHeader`, `TTmkPromo` – chép từ `tva_ui` | có |
| `tmk_field`, `tmk_menu` | ô nhập, ô số, thẻ trang, ô tích, menu tự vẽ – chép từ `tva_field`, `tva_menu` | có |
| `tmk_tools` | tải ffmpeg / ffprobe / ffplay, whisper.cpp + mô hình ggml về `ToolsDir` / `DataDir/models` (theo `tva_ytdlp`, `tva_subs`); `TMK_FFMPEG_DIR`, `TMK_WHISPER` khi thử | không |
| `tmk_media` | `Probe` (ffprobe), `FFRun`, `GrabFrame`, `AudioPeaks` (PCM 8 kHz), `FilterPath` (đường dẫn trong bộ lọc), `TempName` / `CleanTemp` (`DataDir/tmp`), `PlayFile` / `StopPlay` (ffplay), `TFFTask` (ffmpeg trong luồng nền, tiến độ từ `-progress`) | không |
| `tmk_vnenc` | đoán & đổi bảng mã lời tiếng Việt: UTF-8, TCVN3, VNI, Windows-1258 (ghép dấu rời), cả VNI / 1258 đã bị đổi sang Unicode như Windows-1252 | không |
| `tmk_kfn` | đọc KaraFun `.kfn` (gói + Song.ini, mốc từng âm tiết) – **chỉ phần không mã hóa** | không |
| `tmk_privacy` | xoá dữ liệu riêng tư: JPEG / PNG bỏ EXIF / XMP / IPTC / chữ ngay trên byte (giữ hướng xoay, không nén lại), video / audio `-map_metadata -1 -c copy`; `--quick clean`, `--privacy-scan/-clean`, MCP `privacy_clean` | không |
| `tmk_audsplit` | tAud: đọc JSON loudnorm (chuẩn hóa 2 lượt theo nền tảng), silencedetect → điểm tách, đọc / ghi CUE, mẫu tên bài – kiểm thử `scripts/test_audsplit.pas` | không |
| `tmk_recent` | danh sách Mở gần đây (`DataDir/recent.txt`) – `RecentAdd` ở chỗ mở / lưu file của từng chế độ | không |
| `tmk_karcore` | lõi karaoke: dòng / chữ có thời gian, đọc LRC (cả nâng cao) / ASS `\k` / SRT / txt, `KarFillTimes`, ghi ASS karaoke 2 dòng `\kf` + LRC nâng cao, `KarAlign` (so khớp lời với từ whisper, Needleman–Wunsch, có / không dấu) | không |
| `tmk_vidcore` | lõi tVid: `TVidProject` (clip, chữ, phụ đề, nhạc nền, khung, nền mờ), tách / xóa / đổi chỗ, `.tmkv` (JSON), `ImportEdl` (CMX 3600), `SaveTextsAss`, `ExportArgs` (filter_complex: trim + tốc độ + khung → concat → ass → amix) | không |
| `tmk_view` | `TModeView` – khung chung mỗi chế độ (`BuildFrame` + `BuildView` của chế độ; `Relive` dựng lại giao diện, giữ đối tượng – xem mục đổi ngôn ngữ dưới bảng): thanh nút (Trang chính đầu tiên; `FitButtonBar` – chật thì nút phụ chỉ còn biểu tượng), dòng trạng thái, một việc nền (`RunFF` / `RunWork`, hỏi theo bộ đếm giờ), `NeedFF` / `NeedWhisper` (hỏi rồi tải), hộp thoại mở / lưu | có |
| `tmk_pix` | tPix – xem & sửa ảnh (chuỗi bộ lọc `PixVF`), hàng loạt | có |
| `tmk_aud` | tAud – `TWaveView` + sửa trên bản làm việc WAV, hoàn tác bằng chồng file tạm, hàng loạt | có |
| `tmk_kar` | tKar – soạn / canh lời, xem thử, xuất MP4 (`RenderArgs`) | có |
| `tmk_vid` | tVid – `TTimeline`, khung xem trước, chữ / phụ đề / nhạc, xuất | có |
| `tmk_main` | cửa sổ chính: thanh đầu (bấm logo = Giới thiệu; **nút phiên bản** xanh / cam / đỏ đầu dãy nút phải – Chuẩn tKit 12/2026, `RefreshVerBtn` + `UpdState` của `tmk_update`; `TModeSwitch` chuyển chế độ khi đang ở một chế độ, Ctrl+1…4; Di chuyển… chính app → `--moved-from`, `KitHandleMoved`) + 4 thẻ + `TRecentList` Mở gần đây; `OpenMode` tạo chế độ một lần rồi giữ; phím tắt chuyển cho chế độ đang mở (trừ khi đang gõ trong ô nhập) | có |

| `tmk_uistate` | `TUiSnap`: chụp / khôi phục ô người dùng chọn / gõ theo **đường dẫn component** (`<lớp>#<thứ tự trong anh em cùng lớp>`): `TComboBox` (cùng số mục), ô tích, `TTrackBar`, `TTmkSpin`, `TEdit` / `TMemo` (chữ + con trỏ), `TScrollBox` (vị trí cuộn) – tạm gỡ OnChange / OnClick / OnSelect khi khôi phục; không đụng chữ đã dịch (mẫu tNetKit `tnk_uistate`) | có |

Sắp có (theo `docs/prd.md`): `tmk_player` (mpv nhúng `--wid` + JSON IPC – xem trước thời gian thực), tách giọng AI
(demucs.cpp / ONNX), logo riêng trên video karaoke, bản macOS – xem `docs/prd.md` › Việc còn mở.

- **Đổi ngôn ngữ / cỡ chữ áp dụng ngay, không mở lại app** (nút VI/EN · Aa trên thanh đầu, Cài đặt › Chung → `QueueRelive` →
  `ReliveAsync`: `I18nInit` + `TranslateLclStrings` + `UiZoom` → `RebuildUI`). Dựng lại **trong cùng cửa sổ** (giữ vị trí / kích thước /
  phóng to, `Application.MainForm`): `DestroyUi` huỷ mọi component của form trừ đồng hồ (`MovedTimer`, `UpdTimer`, `InboxTimer`,
  `DlgTimer`, `ReliveTimer`, `ReliveWait`) và **4 chế độ**, gán nil trường giao diện còn trỏ vào cái đã huỷ – **chỉ quét khối `FUiFirst` …
  `FUiLast`** → `BuildUI` (lần sau `FBuilt`: không đặt lại vị trí / `OnShow` / đồng hồ) → **mỗi chế độ đã mở `TModeView.Relive`**:
  ĐỐI TƯỢNG chế độ không bị huỷ (project chưa lưu, lịch sử hoàn tác, bản làm việc, việc nền `FJob` – ffmpeg dựng / xuất video, karaoke,
  audio, ảnh hàng loạt, whisper, tải công cụ – cùng tiến độ và `…Done`, ffplay xem trước, khung xem trước `FGrab`), chỉ giao diện của nó
  dựng lại: `TUiSnap` chụp → huỷ component của chế độ trừ đồng hồ + control giữ trạng thái (`KeepOnRelive`: `FTimer`, `FRender`,
  `FPlayTimer`, `FFrameTimer`, dạng sóng `Wave`, timeline `Tl`, trình sửa câu `LineEd` – rời cha cũ rồi `BuildView` gắn lại) → nil khối
  trường của khung chung (`FUiFirst…FUiLast` trong `TModeView`) và của lớp con (`FUi0…FUi1`, `UiBlock`) → `BuildFrame` + `BuildView` →
  `ReliveSync` (dữ liệu → ô) → `TUiSnap.Restore` → `ReliveDone`. Hộp thư một cửa sổ (`FInboxQueue` / `FInboxLater`), kiểm tra / tải bản
  mới (`UpdThread`) là trường của form – chạy tiếp; bản GUI không chạy máy chủ MCP (chỉ `tMediaKit-cli --mcp`). Việc thoát app
  (`FormCloseQuery`: hỏi lưu, dừng phát, dọn tạm) **không** chạy khi dựng lại. Đang mở hộp thoại modal (`CanRebuild`) → **hoãn** (thanh
  trạng thái báo, `ReliveWait` tự áp dụng khi hộp đóng – không hỏi mở lại); đổi trong Cài đặt → hộp tự đóng, dựng lại rồi mở lại Cài đặt;
  lỗi giữa chừng → báo rồi `RelaunchApp` (vẫn hỏi lưu từng chế độ). `I18nInit` dựng bảng mới rồi mới thay, giữ bảng cũ một lượt (`GOldTbl`).
  **Quy tắc trường giao diện:** trường trỏ tới component do `BuildUI` / `BuildView` tạo khai báo **trong khối** của lớp đó (form:
  `FUiFirst/FUiLast`; `TModeView`: `FUiFirst/FUiLast`; chế độ: `FUi0/FUi1` + `UiBlock`), chỉ kiểu lớp TComponent (hoặc mảng tĩnh của chúng) –
  string / số / mảng động / record / `TStringList` / luồng / control giữ lại ngoài khối. **Thêm chế độ / control:** dựng trong `BuildView`
  (không tạo đồng hồ ở đó – tạo ở constructor + `KeepOnRelive`); trạng thái chỉ ở control (khung nhìn, vùng chọn) → giữ control
  (`KeepOnRelive`, `if X = nil then` tạo) hoặc nạp lại ở `ReliveSync` / `ReliveDone`. Gợi ý mặc định ở dòng trạng thái ghi bằng `SetIdleHint`.
  GTK2: các hàng chồng nhau đổi `Visible` khi cửa sổ đang hiện có thể không hiện → ẩn hết rồi hiện lại sau bố cục (`TVidView.ReliveRows`).
- Luồng nền **không gọi ngược** vào giao diện: giao diện hỏi trạng thái theo bộ đếm giờ rồi vẽ lại (như `JobMgr.Version` của tVideoAuto).
- Không giữ khóa trong lúc chờ mạng / tiến trình con.

## Bản web (`web/`)

- Cloudflare Worker **`tmediakit`** (JS thuần, không bước build) – `tmediakit.tinsoftware.net`; Workers Builds nối repo, thư mục gốc
  `web/`, lệnh `npx wrangler deploy` (đẩy lên main là tự lên). Tên Worker trong `wrangler.jsonc` phải trùng Worker trên Cloudflare.
- Mục đích: **SEO** + công cụ nhanh chạy trên trình duyệt (file người dùng không gửi lên máy chủ), dẫn về bản máy tính.
  `src/page.js`: trang chủ + trang riêng từng công cụ (`TOOLS`: slug, nội dung vi / en, các bước, hỏi đáp – JSON-LD WebApplication,
  FAQPage, HowTo, BreadcrumbList; canonical + hreflang vi / en / x-default), chữ giao diện công cụ `UI` (gửi cho JS qua
  `<script type="application/json" id="tmk-ui">`). `src/worker.js`: định tuyến, sitemap, robots, ads.txt, `/privacy` `/terms` →
  tinsoftware.net. `src/basic.js`: quản trị từ tVietCalendar › Quản trị › tMediaKit (`/api/site?id=tmk`) – chép từ tVideoAuto.
- Công cụ: `public/js/kar.js` (làm karaoke), `conv.js` (LRC ↔ ASS), `cut.js` (cắt nhạc → WAV), `img.js` (ảnh). **`kar-core.js` là bản JS
  của `tmk_karcore.pas` – sửa định dạng ASS / LRC thì sửa cả hai** (kiểm thử so với kết quả `--kar-convert` của CLI).
  `key.js` (đổi tông / dò tông + BPM – lõi `key-core.js`: phase vocoder khóa pha, Krumhansl–Kessler, chạy trong `key-worker.js`),
  `ring.js` (nhạc chuông iPhone .m4r – WebCodecs AAC + bộ ghép MP4 tự viết `m4r-core.js`; không có AAC → WAV); kiểm thử `test/audio-tools.test.js`
  (muxer thử bằng AAC ffmpeg + ffprobe, tự bỏ qua khi không có ffmpeg). Chỉ dùng mã tự viết hoặc thư viện MIT / BSD / Apache chép kèm giấy phép, không CDN.
- `lufs.js` (đo LUFS / True Peak / LRA – lõi `lufs-core.js` theo ITU-R BS.1770-4 / EBU Tech 3341–3342, đo trong `lufs-worker.js`; giải mã đúng tần số gốc bằng `sniffRate`; kiểm thử `test/tools2.test.js` so với ffmpeg `ebur128` – giá trị lưu ở `test/lufs-fixture.json`, có ffmpeg thì đo lại), `sub.js` (chỉnh phụ đề – lõi `sub-core.js`: SRT / VTT / ASS, dời giờ, đồng bộ 2 điểm, đổi fps, kiểm tra CPS / dòng / thời lượng / chồng lấn, tự sửa). Trang công cụ có thể có `answer` (trả lời nhanh dưới H1) và `s` (mục nội dung như bài viết – `toolSec`).
- SEO / AIO: `/llms.txt`, `/llms-full.txt`, `/llms-full.vi.txt` sinh từ TOOLS / TOPICS / ARTICLES (`src/llms.js`); robots.txt mời rõ các bot AI
  (`AI_BOTS` trong `basic.js`); một Organization `ORG` + `APP` (@id) trong `page.js`; mỗi bài có `answer` (25–70 từ, hiện dưới H1, JSON-LD
  `abstract`) và `takeaways` (3–4 ý), khối `{ table }` / `{ def }`; công cụ tiếng Anh ở `/en/<slugEn>`; đường dẫn lạ → 404 có khung (noindex).
- Thêm công cụ: một mục `TOOLS` + `toolBox()` + chữ trong `UI` + `slugEn` + `topic` + `public/js/<tên>.js` + slug vào `run_worker_first` trong
  `wrangler.jsonc` + kiểm thử. Ảnh `og.png`, `icon-192.png`, `favicon.svg` do job CI `assets` sinh từ logo (`scripts/gen_web_assets.py`).
- Chạy thử: `node web/scripts/serve.mjs` (Worker + file tĩnh, cổng 8787). Kiểm thử: `cd web && node --test test/*.test.js` (CI job `web`).

## Quy ước mã

- Giao diện dựng bằng code (không .lfm); DPI: `S()`, cỡ chữ `FS()` – không viết số pixel trần.
- Màu / phông / biểu tượng: `src/tmk_ui.pas`; hằng thương hiệu `src/tmk_brand.pas`. Không dùng màu logo cho chữ / nút.
- Biểu tượng Lucide + logo (`assets/brand/tmk-logo.svg`) + phông đóng gói trong `assets/tmk_assets.res` – **dùng biểu tượng
  mới phải thêm tên vào `ICONS` trong `scripts/gen_assets.py`**. Job CI `assets` chạy `scripts/build-assets.sh` mỗi lần build
  (ghi `.res` bằng `scripts/make_res.py` khi không có lazres) và commit lại `.res` + `tmk.ico` vào main khi đổi;
  máy dev: `bash scripts/build-assets.sh` (cần python3-cairosvg, pillow, npm). Tài nguyên thiếu thì không vẽ, không lỗi.
- **Phát hành:** đẩy thẻ `v<VERSION>.N` (VD `v0.4.0`) (hoặc Actions › Run workflow › Phát hành) → Release ở kho này + `tinsoftware/tMediaKit-releases`
  (secret `RELEASES_TOKEN`), kèm `tMediaKit-update.json`, README và `docs/huong-dan-su-dung.md` / `docs/user-guide.md`.
  Sửa tính năng thì sửa cả hai file hướng dẫn.
  **Ghi chú phát hành:** viết `docs/release-notes/v<thẻ>.md` cho người dùng (Mới / Nhanh hơn / Sửa lỗi + phần English) trước khi
  phát hành – `scripts/release-notes.sh` dùng file này; không có thì lấy tiêu đề commit (khó đọc).
- Lõi không phụ thuộc LCL để `tMediaKit-cli` build bằng `fpc` thường. Biến cục bộ không đặt tên `s`/`Icon`/`Hint`/`Text`/`Monitor`
  trong form (trùng `S()` / thuộc tính TForm).
- **i18n:** chuỗi hiển thị viết tiếng Việt trong `_('…')`; sửa xong chạy `python3 scripts/i18n.py` rồi **dịch mục mới trong
  `lang/en.po`** theo `docs/thuat-ngu.md` (commit `.pot`, `.po`, `src/tmk_lang_data.inc`). Chuỗi kỹ thuật không dịch: thêm
  `{noi18n}` cuối dòng. CI chạy `scripts/i18n.py --check`.
- Lỗi của công cụ ngoài (ffmpeg…) giữ nguyên văn để dò; chỉ dịch khi hiển thị.
- **Tên trùng:** Pascal không phân biệt hoa thường – biến cục bộ / trường của chế độ không được trùng thành viên của
  TPanel / TControl / TModeView (`Info`, `Font`, `Active`, `Cursor`… – CI đã bắt các lỗi này). Trường riêng của control tự vẽ
  tránh tên trường private của LCL (`FCursor`…).
- **Pro** (`ProGate` trong `tmk_proform`, dòng lệnh `ProActive`): xuất 2K / 4K, xuất / xử lý hàng loạt, tách giọng AI – thêm tính năng
  Pro thì sửa cả `ProFeatureList`, hai file hướng dẫn và `docs/prd.md`.
- Việc nặng (ffmpeg, whisper, tải công cụ) luôn qua `RunFF` / `RunWork` của `TModeView`; thủ tục chạy nền chỉ ghi vào trường
  của chế độ, không đụng control – kết quả xử lý ở hàm `…Done` trên luồng giao diện.

## Kiểm tra

- Windows: `lazbuild tmk.lpi`; Linux: `lazbuild --ws=gtk2 tmk.lpi`; dòng lệnh `fpc -O2 -dTMK_CONSOLE -Fusrc -FUlib/cli -FEbin tmkcli.lpr`.
- Extension trình duyệt: `python3 scripts/test_nativehost.py bin/tMediaKit-cli /tmp/nh` (khung tin hello / status / tmk.open, `--browser-install` vào HOME tạm – CI chạy).
- CI (Linux) chạy thử `--detect`, `--kar-convert` (LRC nâng cao ↔ ASS `\kf`) và `--vid-args` + dựng thật video 2 clip từ EDL
  bằng ffmpeg rồi kiểm thời lượng. Lỗi biên dịch hiện thành annotation `::error::` (đọc được qua API không cần quyền quản trị).
- Giao diện: thử ở **1400×1000** và **1280×620**, cỡ 90–175% (tGKIT mục 1).
- **Thử đổi ngôn ngữ / cỡ chữ ngay** (`ReliveTestTick`, chỉ khi đặt biến – chỉ đổi trong bộ nhớ, không ghi cấu hình): `TMK_RELANG=en,vi,en` ·
  `TMK_REZOOM=125,110` (lượt thứ i dùng mục thứ i của mỗi danh sách) · `TMK_RELIVE_EVERY=<ms>` (mặc định 2000) · `TMK_RELIVE_START=<ms>`
  (lượt đầu, mặc định EVERY + 3000 – để kịp mở file / bấm Xuất trước) · `TMK_RELIVE_LOG=<tệp>` (mỗi lượt: thời gian dựng, RSS, chế độ đang
  chạy việc, `uifields=ok` – `CheckUiFields` kiểm tra khối của form và mọi chế độ) · `TMK_RELIVE_QUIT=<ms>` (dừng việc, bỏ thay đổi, đóng
  app sau lượt cuối). Mở bằng `TMK_LANG=vi` (+ `TMK_OPEN=tvid` để không bật hộp Có bản mới) rồi đổi sang `en`; đổi khi đang xuất video:
  mở `tMediaKit clip.mp4`, `xdotool` bấm Xuất + Enter trước lượt đầu; lần mở sau `tMediaKit --mode taud dai.mp3` (hộp thư một cửa sổ).
- CI: `.github/workflows/build.yml` – build Linux + Windows, chạy thử CLI, đóng gói `tMediaKit-win64.zip`.

- **Ghi chú phát hành ("Có gì mới" trong app, Release, trang tinsoftware.net/app/…) chỉ ghi tính năng / sửa lỗi** (tGKIT mục 11): `scripts/release-notes.sh` chỉ lấy commit chạm `src/`, `lang/`, tệp dự án rồi qua `scripts/tkit-notes-filter.sh` (chép y nguyên từ tFolderAudit) – bỏ CI, bản dịch, tài nguyên, CLAUDE.md, tên unit / tệp, thông tin cá nhân. **Tiêu đề commit chạm mã app viết như một dòng Có gì mới** (lời người dùng); việc hạ tầng commit riêng.
