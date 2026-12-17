# tMediaKit – Dựng video, làm karaoke, sửa audio & ảnh

Bộ công cụ media nhẹ, dễ dùng cho **Windows** (macOS / Linux build từ cùng mã nguồn), thuộc hệ sinh thái tKit của
**tinsoftware** · https://tinsoftware.net · tinsoftware89@gmail.com

> 🚧 **Đang ở giai đoạn khung (v0.1).** Màn hình chính 4 chế độ, nhận file kéo thả và bản dòng lệnh `--detect` đã có;
> các chế độ đang được phát triển theo [kế hoạch](docs/prd.md).

## Bốn chế độ trong một cửa sổ

| Chế độ | Làm gì | Mở được |
|---|---|---|
| **tVid** · Dựng video | Cắt ghép nhiều track, chữ, phụ đề tự động, xuất theo preset TikTok / YouTube / Facebook | Video thường; project qua EDL, FCP XML, FCPXML, OTIO, Premiere `.prproj` |
| **tKar** · Làm karaoke | Tách giọng bằng AI, tự canh lời từng chữ, đổi tông, xuất MP4 karaoke | Aegisub `.ass`, Sayatoo `.ksc`, KaraFun `.kfn`, `.kar` / MIDI, `.lrc`, CD+G |
| **tAud** · Sửa audio | Sửa trên dạng sóng: cắt, ghép, fade, chuẩn hóa, giảm ồn, đổi tốc độ / tông, chuyển định dạng hàng loạt | MP3, WAV, FLAC, M4A, OGG, OPUS… |
| **tPix** · Xem & sửa ảnh | Mở ảnh tức thì, cắt, xoay, chỉnh màu, chèn chữ, xử lý hàng loạt | JPEG, PNG, WebP, HEIC, AVIF, RAW… |

Kéo thả file bất kỳ vào cửa sổ (hoặc *Mở bằng › tMediaKit*) – app tự chọn đúng chế độ.

## Dòng lệnh

```
tMediaKit-cli --version
tMediaKit-cli --help
tMediaKit-cli --detect <file> [file…]     # in chế độ hợp với từng file: tvid / tkar / taud / tpix
```

## Dữ liệu & quyền riêng tư

- Chạy hoàn toàn trên máy; không gửi media hay project của bạn đi đâu.
- Windows: `%APPDATA%\tMediaKit\` – hoặc **portable**: tạo file `portable.txt` cạnh `tMediaKit.exe` → dữ liệu nằm ở thư mục
  `data\` bên cạnh.
- Công cụ nặng (ffmpeg, mpv, whisper.cpp…) được app tự tải về `tools/` khi cần, không đóng gói trong app.

## Phát triển

Lazarus / Free Pascal, theo khuôn tVideoAuto. Quy ước: [`CLAUDE.md`](CLAUDE.md) · giao diện: [`docs/tGKIT.md`](docs/tGKIT.md) ·
thương hiệu: [`docs/BRAND.md`](docs/BRAND.md) · thuật ngữ: [`docs/thuat-ngu.md`](docs/thuat-ngu.md).

```
lazbuild tmk.lpi                                                  # Windows (Linux: --ws=gtk2 · macOS: --ws=cocoa)
fpc -O2 -dTMK_CONSOLE -Fusrc -FUlib/cli -FEbin tmkcli.lpr         # bản dòng lệnh
python3 scripts/i18n.py --check                                   # bản dịch
bash scripts/build-assets.sh                                      # dựng lại biểu tượng + logo (cần assets/brand/tmk-logo.svg)
```

Phông chữ Chakra Petch & Exo 2: SIL Open Font License (`assets/fonts/OFL-*.txt`). Biểu tượng: Lucide (ISC).
