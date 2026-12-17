# Hướng dẫn sử dụng tMediaKit

tMediaKit gộp 4 công cụ trong một cửa sổ: **tVid** dựng video, **tKar** làm karaoke, **tAud** sửa audio, **tPix** xem & sửa ảnh.
Mọi xử lý chạy ngay trên máy bạn; video, nhạc, ảnh không được gửi đi đâu.

> Bản thử nghiệm. Gặp lỗi hoặc cần thêm tính năng: tinsoftware89@gmail.com

## 1. Cài đặt

- **Windows 10 / 11 (64-bit):** tải `tMediaKit-win64.zip` ở trang
  [Releases](https://github.com/tinsoftware/tMediaKit-releases/releases/latest), giải nén, chạy `tMediaKit.exe`. Không cần cài.
  SmartScreen có thể hỏi vì file chưa ký số: *More info* → *Run anyway*.
- **Linux (x86_64):** tải `tMediaKit-linux-x86_64.tar.gz`, giải nén, cài `libgtk2.0-0` và `ffmpeg`
  (`sudo apt install libgtk2.0-0 ffmpeg`), chạy `./tMediaKit`.
- **Lần đầu dùng** một chế độ cần đọc media, app hỏi tải **ffmpeg** (khoảng 130 MB, một lần). Các chức năng nhận dạng giọng nói
  (tự canh lời karaoke, phụ đề tự động) hỏi tải thêm **whisper.cpp** và mô hình nhận dạng (khoảng 470 MB, một lần).
- **Mang theo USB:** tạo file trống `portable.txt` cạnh `tMediaKit.exe` → dữ liệu lưu ở thư mục `data\` bên cạnh.

## 2. Màn hình chính

Bấm một trong 4 thẻ, hoặc **kéo thả file** vào cửa sổ – app tự mở đúng chế độ theo loại file
(video / project → tVid, file lời karaoke → tKar, nhạc → tAud, ảnh → tPix). Nút **Trang chính** (hoặc phím Esc) để quay lại;
mỗi chế độ giữ nguyên việc đang làm khi bạn chuyển qua lại.

## 3. tPix – Xem & sửa ảnh

| Việc | Cách làm |
|---|---|
| Xem ảnh | Mở ảnh / kéo thả. ← → (hoặc Page Up / Page Down, Space) chuyển ảnh trong cùng thư mục |
| Xoay, lật | Bảng bên phải, hoặc phím **R** (xoay phải), **Shift+R** (xoay trái) |
| Cắt theo tỉ lệ | Chọn 1:1, 4:3, 3:2, 16:9, 9:16, 4:5 – lấy phần giữa ảnh |
| Chỉnh màu | Kéo Độ sáng, Tương phản, Bão hòa màu |
| Đổi kích thước | Chọn cạnh dài 3840 … 800 px |
| Lưu | **Lưu bản sao** (Ctrl+S, chọn JPG / PNG / WebP / AVIF / BMP) hoặc **Lưu đè** ảnh gốc |
| Hàng loạt | **Hàng loạt…** → chọn thư mục → định dạng. Chỉnh sửa đang chọn áp cho mọi ảnh; kết quả ở thư mục con `tMediaKit` |

Chỉnh sửa không phá ảnh gốc cho tới khi bạn bấm Lưu đè. **Đặt lại** để bỏ mọi chỉnh sửa.

## 4. tAud – Sửa audio

1. **Mở** file nhạc hoặc video (app lấy phần tiếng).
2. **Kéo chuột** trên dạng sóng để chọn đoạn; Shift + bấm để nới vùng chọn. **Lăn chuột** để phóng to / thu nhỏ.
3. **Space** phát / dừng (phát đoạn chọn, hoặc từ con trỏ).
4. Áp lệnh:
   - Cho đoạn chọn: **Cắt bỏ** (Delete), **Giữ đoạn chọn**, **Im lặng**, **Fade vào / ra**, **Âm lượng…** (±dB).
   - Cho cả file: **Chuẩn hóa âm lượng** (-16 LUFS – chuẩn YouTube / podcast), **Giảm ồn**, **Tốc độ…** (giữ tông),
     **Đổi tông…** (± nửa cung, giữ tốc độ), **Đảo ngược**.
5. **Ctrl+Z** hoàn tác (tối đa 30 bước). **Lưu thành…** (Ctrl+S) MP3, M4A, FLAC, WAV, OGG, OPUS.

**Hàng loạt…** chuyển cả thư mục sang một định dạng, có thể kèm chuẩn hóa âm lượng.

## 5. tKar – Làm karaoke

1. **Mở nhạc** (MP3, FLAC, M4A… hoặc video).
2. **Lời:** dán vào ô bên trái, **mỗi câu một dòng**; hoặc **Mở lời** từ:
   - `.txt`, `.lrc` (cả LRC nâng cao), `.srt`;
   - `.ass` / `.ssa` (Aegisub – giữ nguyên thời gian từng chữ);
   - `.ksc` (Kara Title Maker / Sayatoo – thử nghiệm);
   - `.kar` / `.mid` (lời trong file MIDI). File MIDI chưa có nhạc thì app hỏi để **phát MIDI ra âm thanh** bằng FluidSynth
     (tải một lần khoảng 35 MB);
   - UltraStar `.txt` (có dòng `#BPM:`).
   - **Song ca:** đặt `[Nam]`, `[Nữ]` hoặc `[Song ca]` ở đầu câu. Các câu sau giữ vai đó tới khi đổi; `[Chung]` để về màu thường.
     Mỗi vai một màu chữ (xanh / hồng / vàng).
3. **Canh lời** (gắn thời gian):
   - **Tự canh lời:** app nghe bài hát (whisper.cpp, chạy trên máy) và khớp từng chữ với lời bạn dán. Mất vài phút với bài 4 phút.
   - **Canh bằng phím Space:** chọn câu bắt đầu trong danh sách bên phải, bấm nút, rồi **gõ Space đúng lúc bắt đầu hát mỗi câu**.
     Esc để dừng. Chữ trong câu được chia theo độ dài. Tích **Canh bằng Space từng chữ** để gõ Space cho **từng chữ**.
   - **Sửa từng chữ:** bấm một câu trong danh sách – khung dưới hiện dạng sóng và mỗi chữ một khối. **Kéo mép khối** để chỉnh lúc
     bắt đầu / kết thúc chữ; bấm đúp vào chữ để nghe từ chữ đó; lăn chuột để phóng to. **Nghe câu**, **Nghe chậm ×0,75**,
     **Nghe lặp** để soát kỹ.
   - Lệch đều cả bài: **Sớm hơn / Muộn hơn 0,1 s**.
4. **Tùy chọn:**
   - **Giọng ca:** Giữ nguyên / **Khử giọng (lọc)** (nhanh, hợp với bản thu stereo) / **Tách giọng AI (Demucs)** (sạch hơn nhiều;
     cần cài `pip install demucs`).
   - **Tông** ±6, **Tốc độ** ×0,8 – ×1,2 (lời tự khớp theo).
   - **Đếm nhịp:** 3 chấm đếm ngược trước câu đầu và sau đoạn nhạc dạo dài.
   - Tên bài / Ca sĩ (hiện ở đầu video), Ảnh nền (ảnh hoặc video lặp).
5. **Xem thử** 20 giây từ câu đang chọn, rồi **Xuất MP4** (1920 × 1080, chữ 2 dòng xen kẽ, đổi màu theo từng chữ).
   **Xuất beat** ra MP3 / M4A / WAV / FLAC (đã khử giọng, đổi tông, tốc độ).
6. **Lưu lời** ra ASS (mở tiếp được bằng Aegisub), LRC nâng cao, hoặc lời thường.
7. **Lưu project (Ctrl+S)** ra file `.tmkk` để làm tiếp sau. **Xuất hàng loạt…** dựng video cho mọi project `.tmkk` trong một
   thư mục (video nằm cạnh từng file project).

## 6. tVid – Dựng video

1. **Thêm clip** (chọn nhiều file) hoặc kéo thả video / ảnh vào cửa sổ. Ảnh hiện 4 giây.
2. **Timeline:** bấm để đặt đầu đọc (vạch đỏ); khung trên hiện hình tại đầu đọc. ← → dời đầu đọc 1 giây (Shift: 0,1 giây),
   Home về đầu, lăn chuột phóng to.
3. **Sửa clip:** bấm chọn clip → **Tách (S)** tại đầu đọc, **Xóa** (Delete), **Đưa sang trái / phải**, đổi **Tốc độ clip**,
   **Âm lượng clip** ở hàng tùy chọn.
4. **Khung:** 16:9 (YouTube), 9:16 (TikTok / Shorts / Reels), 1:1, 4:5. **Nền mờ** lấp chỗ trống khi clip lệch tỉ lệ.
5. **Chữ:** đặt đầu đọc → **Chữ** → nhập nội dung và số giây; chọn vị trí ở "Chữ mới ở". Bấm đúp vào chữ trên timeline để sửa.
6. **Phụ đề tự động:** app nhận dạng giọng nói cả video (whisper.cpp) và tạo hàng phụ đề; bấm đúp để sửa từng dòng.
7. **Nhạc nền:** chọn file nhạc, chỉnh mức Nhạc nền (10 – 100 %). Nhạc lặp lại nếu ngắn hơn video.
8. **Xem thử** dựng 8 giây từ đầu đọc (có chữ, phụ đề, nhạc). Space phát nhanh file gốc của clip tại đầu đọc.
9. **Xuất MP4.** Tích **Xuất bằng GPU (NVIDIA)** để nhanh hơn trên máy có card NVIDIA; không được thì app đề nghị xuất bằng CPU.
10. **Lưu project** (`.tmkv`, Ctrl+S) để sửa tiếp sau. **Nhập EDL** mở timeline xuất từ Premiere Pro, DaVinci Resolve, Vegas
    (File › Export › EDL): lấy đúng các đoạn cắt; hiệu ứng, chuyển cảnh, chữ của phần mềm gốc không chuyển sang.

## 7. Dòng lệnh

```
tMediaKit-cli --help
tMediaKit-cli --detect <file> [file…]              # chế độ hợp với từng file
tMediaKit-cli --kar-convert <lời> <kết quả.ass|lrc> # đổi lời karaoke (lrc, ass, srt, txt, ksc, kar, mid, UltraStar)
tMediaKit-cli --kar-project <lời> <nhạc> <bài.tmkk> # tạo project karaoke
tMediaKit-cli --kar-render <bài.tmkk> <kết quả.mp4> # dựng video karaoke (đuôi .mp3/.m4a/.wav = xuất beat)
tMediaKit-cli --vid-args <project.tmkv|edl> <mp4>   # in lệnh ffmpeg xuất project
tMediaKit-cli --capabilities                         # khả năng nhận khi app tKit khác gọi (JSON)
tMediaKit-cli --find-app <tfa|tnk|tva|tck|tmk>       # tìm app tKit khác trên máy (mã 1 = chưa có)
```

## 8. Câu hỏi thường gặp

- **Khử giọng chưa sạch?** Bản này trừ kênh giữa của bản thu stereo – giọng hát thu lệch kênh hoặc có hiệu ứng vang vẫn còn
  một phần. Tách giọng bằng AI sẽ có ở bản sau.
- **Tự canh lời lệch vài chữ?** Nghe lại, chọn câu lệch rồi dùng *Canh bằng phím Space* từ câu đó; hoặc Sớm hơn / Muộn hơn.
- **Xuất video báo lỗi?** Đọc dòng lỗi ở hộp thoại; thường do file nguồn đã bị chuyển / xóa. Gửi dòng lỗi cho tinsoftware nếu cần.
- **Dữ liệu ở đâu?** Windows: `%APPDATA%\tMediaKit\` (công cụ tải về ở `tools\`, mô hình nhận dạng ở `models\`).

Chỉ dùng video, nhạc, lời bài hát và hình ảnh bạn sở hữu hoặc được phép sử dụng.
