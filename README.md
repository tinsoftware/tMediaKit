# tMediaKit – Dựng video, làm karaoke, sửa audio & ảnh

Bộ công cụ media nhẹ, dễ dùng cho **Windows** (macOS / Linux build từ cùng mã nguồn), thuộc hệ sinh thái tKit của
**tinsoftware** · https://tinsoftware.net · tinsoftware89@gmail.com

> **Bản 0.2 – MVP cả 4 chế độ** (nhánh phát triển). ffmpeg (và whisper.cpp khi dùng nhận dạng giọng nói) được app hỏi rồi tự
> tải về lần đầu. Chi tiết từng chế độ và giới hạn hiện tại: bên dưới; kế hoạch: [docs/prd.md](docs/prd.md).

## Tải về

- **Windows 10/11 (64-bit):** tải `tMediaKit-win64.zip` ở trang
  [Releases](https://github.com/tinsoftware/tMediaKit-releases/releases/latest) → giải nén → chạy `tMediaKit.exe`. Không cần cài.
- **Linux x86_64:** `tMediaKit-linux-x86_64.tar.gz` cùng trang (cần `libgtk2.0-0`, `ffmpeg`).
- Hướng dẫn: [tiếng Việt](docs/huong-dan-su-dung.md) · [English](docs/user-guide.md).

## Bản web

[tmediakit.tinsoftware.net](https://tmediakit.tinsoftware.net) – công cụ chạy ngay trên trình duyệt (không tải file lên máy chủ):
làm karaoke (canh lời bằng phím Space, xuất ASS / LRC), đổi LRC ↔ ASS, cắt nhạc, đổi định dạng ảnh. Mã nguồn ở `web/`
(Cloudflare Worker – Workers Builds tự triển khai khi đẩy lên main; chạy thử: `node web/scripts/serve.mjs`, kiểm thử:
`cd web && node --test test/*.test.js`).

## Bốn chế độ trong một cửa sổ

| Chế độ | Làm gì | Mở được |
|---|---|---|
| **tVid** · Dựng video | Cắt ghép nhiều track, chữ, phụ đề tự động, xuất theo preset TikTok / YouTube / Facebook | Video thường; project qua EDL, FCP XML, FCPXML, OTIO, Premiere `.prproj` |
| **tKar** · Làm karaoke | Tách giọng bằng AI, tự canh lời từng chữ, đổi tông, xuất MP4 karaoke | Aegisub `.ass`, Sayatoo `.ksc`, KaraFun `.kfn`, `.kar` / MIDI, `.lrc`, CD+G |
| **tAud** · Sửa audio | Sửa trên dạng sóng: cắt, ghép, fade, chuẩn hóa, giảm ồn, đổi tốc độ / tông, chuyển định dạng hàng loạt | MP3, WAV, FLAC, M4A, OGG, OPUS… |
| **tPix** · Xem & sửa ảnh | Mở ảnh tức thì, cắt, xoay, chỉnh màu, chèn chữ, xử lý hàng loạt | JPEG, PNG, WebP, HEIC, AVIF, RAW… |

Kéo thả file bất kỳ vào cửa sổ (hoặc *Mở bằng › tMediaKit*) – app tự chọn đúng chế độ. Esc về màn hình chính.

### Đã có trong bản này

- **tPix:** mở tức thì JPEG / PNG / GIF / BMP (định dạng khác qua ffmpeg), ← → chuyển ảnh trong thư mục; xoay, lật, cắt theo tỉ lệ,
  sáng / tương phản / bão hòa, đổi kích thước – xem trước ngay; lưu bản sao / lưu đè / đổi định dạng (JPG, PNG, WebP, AVIF);
  xử lý hàng loạt cả thư mục.
- **tAud:** dạng sóng, kéo chọn đoạn, lăn chuột phóng to, Space phát; cắt bỏ / giữ đoạn chọn / im lặng / fade vào – ra /
  âm lượng (đoạn chọn hoặc cả file); chuẩn hóa -16 LUFS, giảm ồn, tốc độ (giữ tông), đổi tông, đảo ngược; hoàn tác 30 bước;
  lưu MP3 / M4A / FLAC / WAV / OGG / OPUS; chuyển định dạng hàng loạt.
- **tKar:** mở nhạc + dán lời hoặc mở LRC / ASS (Aegisub) / SRT; **tự canh lời từng chữ** (whisper.cpp ngoại tuyến + so khớp với
  lời), hoặc canh bằng phím Space theo từng câu; dịch cả bài sớm / muộn 0,1 s; khử giọng (bộ lọc trừ kênh giữa), đổi tông ±6;
  nền màu / ảnh / video; xem thử 20 giây; xuất MP4 karaoke 2 dòng chữ đổi màu theo từng chữ; lưu ASS / LRC nâng cao.
- **tVid:** timeline clip video / ảnh + chữ + phụ đề + nhạc nền; tách (S), xóa, đổi chỗ, tốc độ, âm lượng clip; khung 16:9 /
  9:16 / 1:1 / 4:5 có nền mờ; **phụ đề tự động** (whisper.cpp); xem trước khung hình + xem thử 8 giây; xuất MP4 (CPU hoặc
  GPU NVIDIA); lưu / mở project `.tmkv`; nhập EDL (Premiere, DaVinci Resolve, Vegas).

### Chưa có (theo PRD, làm tiếp)

Tách giọng bằng AI (hiện là bộ lọc ffmpeg), đọc KFN / KSC / KAR-MIDI / `.prproj` / FCPXML, xem trước timeline thời gian thực
(mpv nhúng), keyframe & chuyển cảnh, chèn chữ / xóa nền ảnh, thu âm, logo & biểu tượng riêng của tMediaKit.

## Dòng lệnh

```
tMediaKit-cli --version
tMediaKit-cli --help
tMediaKit-cli --detect <file> [file…]          # in chế độ hợp với từng file: tvid / tkar / taud / tpix
tMediaKit-cli --kar-convert <lời> <kết quả>      # LRC / ASS / SRT / txt → ASS karaoke hoặc LRC nâng cao
tMediaKit-cli --vid-args <project.tmkv|edl> <mp4> # in lệnh ffmpeg tVid dùng để xuất (chạy trên máy chủ được)
```

## Dữ liệu & quyền riêng tư

- Chạy hoàn toàn trên máy; không gửi media hay project của bạn đi đâu.
- Thư mục `data` cạnh exe nếu ghi được, không thì `%APPDATA%\tinsoftware\tMediaKit\` (Linux `~/.config/tinsoftware/tMediaKit/`); máy dùng bản cũ giữ `%LOCALAPPDATA%\tMediaKit\` – hoặc **portable**: tạo file `portable.txt` cạnh `tMediaKit.exe` → dữ liệu nằm ở thư mục
  `data\` bên cạnh.
- Công cụ nặng (ffmpeg, mpv, whisper.cpp…) được app tự tải về `tools/` khi cần, không đóng gói trong app.

## Phát triển

Lazarus / Free Pascal, theo khuôn tVideoAuto. Quy ước: [`CLAUDE.md`](CLAUDE.md) · giao diện: [`docs/tGKIT.md`](docs/tGKIT.md) ·
thương hiệu: [`docs/BRAND.md`](docs/BRAND.md) · thuật ngữ: [`docs/thuat-ngu.md`](docs/thuat-ngu.md).

```
lazbuild tmk.lpi                                                  # Windows (Linux: --ws=gtk2 · macOS: --ws=cocoa)
fpc -O2 -dTMK_CONSOLE -Fusrc -FUlib/cli -FEbin tmkcli.lpr         # bản dòng lệnh
python3 scripts/i18n.py --check                                   # bản dịch
bash scripts/build-assets.sh                                      # dựng lại biểu tượng + logo (cần python3-cairosvg, npm; CI tự làm)
```

Phông chữ Chakra Petch & Exo 2: SIL Open Font License (`assets/fonts/OFL-*.txt`). Biểu tượng: Lucide (ISC).
