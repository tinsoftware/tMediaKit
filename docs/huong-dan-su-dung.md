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
- **Thư mục dữ liệu:** Dữ liệu (cài đặt, công cụ đã tải, mô hình) lưu ở thư mục `data` cạnh `tMediaKit.exe` nếu thư mục đó ghi được (bản portable – di chuyển cả thư mục là mang theo dữ liệu); cài trong Program Files hoặc thư mục không ghi được thì lưu ở `%APPDATA%\tinsoftware\tMediaKit` (Linux: `~/.config/tinsoftware/tMediaKit`). Máy đã dùng bản cũ vẫn giữ thư mục cũ (`%LOCALAPPDATA%\tMediaKit`), không mất gì. Tạo `portable.txt` cạnh exe để luôn dùng thư mục `data` bên cạnh. Xem thư mục đang dùng: Giới thiệu hoặc `tMediaKit-cli --data-dir`.
- **Tải công cụ an toàn:** Mọi công cụ app tự tải (ffmpeg, whisper.cpp, mô hình nhận dạng giọng nói, FluidSynth, soundfont) được kiểm tra mã SHA-256 do nơi phát hành công bố; tệp sai mã bị xóa ngay và app báo tải lại. Nguồn không công bố mã (ffmpeg cho macOS từ evermeet.cx) vẫn tải qua HTTPS. Mỗi lần tải ghi vào `tools-download.log` trong thư mục dữ liệu. Tải mô hình bị ngắt thì lần sau tải tiếp; phần dở bị hỏng tự xóa để tải lại từ đầu.

## 2. Màn hình chính

Bấm một trong 4 thẻ, hoặc **kéo thả file / thư mục** vào cửa sổ – app tự mở đúng chế độ:
- video / project → tVid, file lời karaoke / MIDI / project `.tmkk` → tKar, nhạc → tAud, ảnh → tPix;
- đang ở một chế độ dùng được file vừa thả thì app **không chuyển chế độ**: ở tVid, thả nhạc thành **track âm thanh**,
  thả `.srt` thành **phụ đề**; ở tKar, thả nhạc + file lời cùng lúc là nạp cả hai;
- thả nhiều file khác loại: app chọn chế độ hợp với đa số file (project được ưu tiên), báo các file bị bỏ qua;
- file đuôi lạ: app hỏi ffmpeg – có hình thì mở tVid, chỉ có tiếng thì mở tAud.

Nút **Trang chính** (hoặc phím Esc) để quay lại; mỗi chế độ giữ nguyên việc đang làm khi bạn chuyển qua lại.

- Khi đang ở một chế độ, **thanh đầu** hiện tên chế độ đang mở (VD *tVid · Dựng video*) cùng nút chuyển thẳng sang tVid,
  tKar, tAud, tPix – hoặc bấm **Ctrl+1 … Ctrl+4**. Chuyển qua lại không mất việc đang làm.
- Màn hình chính có mục **Mở gần đây**: file / project vừa mở hoặc lưu ở mỗi chế độ – bấm một dòng để mở lại đúng chế độ;
  **Xóa danh sách** để xóa.

Cửa sổ hẹp hoặc chữ lớn: nút ít dùng chỉ còn biểu tượng – rê chuột lên để xem tên.

**Thanh đầu:** bấm **logo / tên tMediaKit** (góc trái) để mở Giới thiệu. Bên phải: **nút phiên bản** · **Ngôn ngữ** (VI / EN) ·
**Cỡ chữ** (Aa, 90 – 175 %) · **Hướng dẫn** (F1) · **Giới thiệu** · **Cài đặt** (Ctrl+,). Đổi ngôn ngữ / cỡ chữ **áp dụng ngay**, không cần mở lại app – project đang làm (kể cả chưa lưu, lịch sử hoàn tác) và việc đang chạy (xuất video, karaoke, audio, ảnh hàng loạt…) được giữ nguyên.

**Nút phiên bản** luôn hiện, màu cho biết tình trạng cập nhật:

| Màu | Nghĩa | Bấm vào |
|---|---|---|
| Xanh lá · `0.4.3` | đang dùng bản mới nhất | mở Giới thiệu |
| Cam · *Có bản 0.4.4* / *Khởi động lại để cập nhật* | có bản mới / đã tải xong chờ khởi động lại | xem có gì mới, cập nhật / khởi động lại |
| Đỏ · *0.4.1 · đã cũ* | bản mới đã ra từ 30 ngày, hoặc cách từ 2 bản | cập nhật |
| Tối · `0.4.3` | chưa kiểm tra (chưa có mạng, tắt tự kiểm tra) | kiểm tra ngay |

**Cài đặt** gồm các trang:
- **Chung:** ngôn ngữ, cỡ chữ (áp dụng ngay – Cài đặt mở lại ở ngôn ngữ / cỡ mới), ô giới thiệu app ở thanh trạng thái, thư mục dữ liệu, dọn file tạm;
- **Công cụ:** tình trạng ffmpeg, whisper.cpp, FluidSynth, Demucs;
- **Ứng dụng liên kết:** mở / cài các app tinsoftware khác (tFolderAudit, tNetKit, tVideoAuto, tCleanKit, tDesKit, tCamKit). App khác gọi
  tMediaKit bằng `tMediaKit "<file>"` (tự vào đúng chế độ) hoặc `tMediaKit --mode tvid|tkar|taud|tpix`;
  Khi cài app khác, chọn **thư mục cài** (gợi ý cạnh các app tinsoftware đã có, cài thẳng vào thư mục chọn – không lồng thêm thư
  mục con). App đã có trên máy có nút **Di chuyển…** để chuyển sang thư mục khác (giữ cấu hình, sửa lối tắt). Cuối trang có khối
  **Trình duyệt – extension tKit tinsoftware** (xem mục 7).
- **Bản quyền & cập nhật:** kích hoạt Pro (mã TMK-… hoặc mã trọn bộ tKit TKS-…), tự kiểm tra bản mới, dọn bản cũ. Mục **Thư mục cài**
  ghi nơi tMediaKit đang nằm, có **Mở thư mục** và **Di chuyển…**: chép cả thư mục cài (cấu hình, giấy phép, dữ liệu portable) sang
  chỗ mới, mở lại app ở đó rồi xoá chỗ cũ, tự sửa lối tắt Desktop / Start menu, menu chuột phải, cấu hình trợ lý AI và trình duyệt
  đã kết nối extension tKit.
- **Trợ lý AI (MCP):** nút **Thêm vào mọi trợ lý AI có trên máy** (xem mục 7).
- **Menu chuột phải:** bật / tắt menu chuột phải Explorer và từng lệnh trong đó (Windows – xem mục 7).

Mọi hộp thoại đóng bằng phím **Esc**. Việc đang chạy (xuất, nhận dạng giọng nói, tách giọng, tải công cụ) dừng được bằng nút
**Dừng** ở dòng trạng thái của chế độ – file kết quả làm dở bị xoá, việc hàng loạt dừng ở file đang làm. **F1** mở đúng mục
hướng dẫn của chế độ đang dùng.

## 3. tPix – Xem & sửa ảnh

| Việc | Cách làm |
|---|---|
| Xem ảnh | Mở ảnh / kéo thả. ← → (hoặc Page Up / Page Down, Space) chuyển ảnh trong cùng thư mục |
| Xoay, lật | Bảng bên phải, hoặc phím **R** (xoay phải), **Shift+R** (xoay trái) |
| Cắt theo tỉ lệ | Chọn 1:1, 4:3, 3:2, 16:9, 9:16, 4:5 – lấy phần giữa ảnh |
| Chỉnh màu | Kéo Độ sáng, Tương phản, Bão hòa màu, **Nhiệt độ màu** (lạnh – ấm) |
| Độ nét | Kéo sang phải để làm nét, sang trái để làm mờ |
| Bộ lọc màu | Đen trắng, Nâu cổ điển, Hoài cổ, Tương phản mạnh, Phim màu, Sáng nhẹ, Âm bản |
| Tối góc, viền | **Tối góc ảnh**; **Viền trắng** mảnh / dày (theo cạnh dài) |
| Đổi kích thước | Chọn cạnh dài 3840 … 800 px |
| Lưu | **Lưu bản sao** (Ctrl+S, chọn JPG / PNG / WebP / AVIF / BMP) hoặc **Lưu đè** ảnh gốc (chỉ JPG, PNG, WebP, BMP, AVIF – GIF động, HEIC, RAW thì dùng Lưu bản sao; thông tin EXIF có thể không được giữ) |
| Hàng loạt | **Hàng loạt…** → chọn thư mục → định dạng. Chỉnh sửa đang chọn áp cho mọi ảnh; kết quả ở thư mục con `tMediaKit` |

Chỉnh sửa không phá ảnh gốc cho tới khi bạn bấm Lưu đè. **Đặt lại** để bỏ mọi chỉnh sửa.

## 4. tAud – Sửa audio

1. **Mở** file nhạc hoặc video (app lấy phần tiếng).
2. **Kéo chuột** trên dạng sóng để chọn đoạn; Shift + bấm để nới vùng chọn. **Lăn chuột** để phóng to / thu nhỏ.
3. **Space** phát / dừng (phát đoạn chọn, hoặc từ con trỏ).
4. Áp lệnh:
   - Cho đoạn chọn: **Cắt bỏ** (Delete), **Giữ đoạn chọn**, **Im lặng**, **Fade vào / ra**, **Âm lượng…** (±dB).
   - Cho cả file: **Chuẩn hóa âm lượng** (chọn nơi đăng – xem dưới), **Giảm ồn**, **Làm sạch giọng nói (AI)**, **Tốc độ…** (giữ tông),
     **Đổi tông…** (± nửa cung, giữ tốc độ), **Đảo ngược**.
   - **Hiệu ứng khác** (có đoạn chọn thì chỉ áp cho đoạn đó, không thì cả file): **Tăng bass**, **Tăng treble**, **Vang**,
     **Phòng hát** (reverb nhẹ), **Nén dải động** (giọng đều hơn), **Lọc giọng nói** (bỏ ù, bỏ rít), **Bỏ giọng ca** (bản stereo);
     **Cắt khoảng lặng đầu và cuối**; **Chèn im lặng**, **Trộn thêm file** tại vị trí con trỏ (bấm lên dạng sóng để đặt);
     **Nối thêm file vào cuối**.
5. **Ctrl+Z** hoàn tác (tối đa 30 bước), **Ctrl+Y** làm lại. **Lưu thành…** (Ctrl+S) MP3, M4A, FLAC, WAV, OGG, OPUS.

**Hàng loạt…** chuyển cả thư mục sang một định dạng, có thể kèm chuẩn hóa âm lượng.

- **Chuẩn hóa âm lượng theo nơi đăng:** bấm Chuẩn hóa âm lượng rồi chọn YouTube / Spotify / TikTok (−14 LUFS), Apple Music / Podcast (−16 LUFS) hoặc Phát thanh / truyền hình EBU R128 (−23 LUFS); đỉnh tối đa −1 dBTP. tAud đo hai lượt rồi chỉnh tuyến tính (không nén méo); dòng trạng thái báo trước / sau, VD "Trước: −19,2 LUFS · đỉnh −0,3 dBTP → Sau: −14,0 LUFS". Có đoạn chọn thì chỉ chuẩn hóa đoạn đó; app nhớ mức đã chọn. Hàng loạt (Pro): chọn định dạng và mức chuẩn hóa trong một hộp thoại.
- **Tách bài… › Tách theo khoảng lặng…:** đặt ngưỡng im lặng (−60…−30 dB, mặc định −40), khoảng lặng tối thiểu (0,5–5 giây), bài ngắn nhất → TÌM ĐIỂM TÁCH. Điểm tách hiện thành vạch cam đánh số trên dạng sóng; bỏ tích một bài để gộp vào bài trước. Chọn định dạng, thư mục lưu (mặc định "<tên file> – các bài"), mẫu tên `{nn} - {name}` → XUẤT; kèm file .cue.
- **Tách bài… › Tách theo file .cue…:** mở .cue của album (một file audio lớn) – đọc TRACK, INDEX 01, TITLE, PERFORMER, tách thẳng từ file gốc và gắn tên bài, ca sĩ, album. Không ghi đè file .cue đang mở (file .cue mới thêm " (2)"), từ chối khi tên bài trùng file audio gốc.
- **Làm sạch giọng nói (AI):** bỏ ồn nền (quạt, máy lạnh, ồn phòng) mà giữ giọng nói (RNNoise); lần đầu tải mô hình 0,3 MB (mã nguồn mở BSD). Dành cho giọng nói, không dùng cho nhạc.

## 5. tKar – Làm karaoke

1. **Mở nhạc** (MP3, FLAC, M4A… hoặc video).
2. **Lời:** dán vào ô bên trái, **mỗi câu một dòng**; hoặc **Mở lời** từ:
   - `.txt`, `.lrc` (cả LRC nâng cao, LRC rút gọn nhiều mốc trên một dòng, thẻ `[offset:]`), `.srt` (lấy cả giờ kết thúc, bỏ thẻ `<i>`…);
   - `.ass` / `.ssa` (Aegisub – giữ nguyên thời gian từng chữ);
   - `.ksc` (Kara Title Maker / Sayatoo – thử nghiệm);
   - `.kar` / `.mid` (lời trong file MIDI, cả file bọc RIFF). File MIDI chưa có nhạc thì app hỏi để **phát MIDI ra âm thanh**
     bằng FluidSynth (tải một lần khoảng 35 MB);
   - `.kfn` (KaraFun): lấy lời + mốc từng âm tiết, nhạc và ảnh nền trong gói. File KFN **mã hóa** không mở được (app không
     bẻ khóa) – lưu lại trong KaraFun Studio mà không mã hóa, hoặc xuất lời ra LRC / ASS;
   - `.kbp` (Karaoke Builder Studio – lời có mốc từng âm tiết);
   - **CD+G / MP3+G** (`.cdg` + nhạc cùng tên, hoặc gói `.zip`): đây là karaoke dựng sẵn dạng hình, không có lời dạng chữ –
     app **chuyển thẳng thành video MP4** 1920 × 1080;
   - UltraStar `.txt` (có dòng `#BPM:`).
   - Lời viết bằng **bảng mã cũ TCVN3 (.VnTime), VNI (VNI-Times) hoặc Windows-1258** (dấu thanh tách rời) được tự nhận và đổi
     sang Unicode – kể cả file KaraFun làm từ lời gõ phông VNI. File KAR ghi **từng chữ cái** một vẫn được ghép đúng thành chữ.
   - **Song ca:** đặt `[Nam]`, `[Nữ]` hoặc `[Song ca]` ở đầu câu. Các câu sau giữ vai đó tới khi đổi; `[Chung]` để về màu thường.
     Mỗi vai một màu chữ (xanh / hồng / vàng).
3. **Canh lời** (gắn thời gian):
   - **Tự canh lời:** app nghe bài hát (whisper.cpp, chạy trên máy) và khớp từng chữ với lời bạn dán. Mất vài phút với bài 4 phút.
   - **Canh bằng phím Space:** chọn câu bắt đầu trong danh sách bên phải, bấm nút, rồi **gõ Space đúng lúc bắt đầu hát mỗi câu**.
     Esc để dừng. Chữ trong câu được chia theo độ dài. Tích **Canh bằng Space từng chữ** để gõ Space cho **từng chữ**.
   - **Sửa từng chữ:** bấm một câu trong danh sách – khung dưới hiện dạng sóng và mỗi chữ một khối. **Kéo mép khối** để chỉnh lúc
     bắt đầu / kết thúc chữ; bấm đúp vào chữ để nghe từ chữ đó; lăn chuột để phóng to. **Nghe câu**, **Nghe chậm ×0,75**,
     **Nghe lặp** để soát kỹ.
   - Lệch đều: **Sớm hơn / Muộn hơn 0,1 s** – chọn câu đầu (hoặc không chọn) thì dời cả bài; chọn câu thứ 2 trở đi thì chỉ dời
     từ câu đó tới cuối (khi bài bắt đầu lệch từ giữa).
   - **Hoàn tác (Ctrl+Z):** quay lại trước lần Tự canh lời, canh bằng Space, dời giờ, sửa chữ hoặc Mở lời (tối đa 30 bước).
   - Sửa lời trong ô bên trái (thêm / xoá dòng) không làm mất mốc của các câu không đổi.
4. **Tùy chọn:**
   - **Giọng ca:** Giữ nguyên / **Khử giọng (lọc)** (nhanh, hợp với bản thu stereo) / **Tách giọng AI (Demucs)** (sạch hơn nhiều;
     cần cài `pip install demucs`).
   - **Tông** ±6, **Tốc độ** ×0,8 – ×1,2 (lời tự khớp theo).
   - **Đếm nhịp:** 3 chấm đếm ngược trước câu đầu và sau đoạn nhạc dạo dài.
   - Tên bài / Ca sĩ (hiện ở đầu video).
   - **Kiểu chữ & nền:** cỡ chữ (nhỏ / vừa / lớn / rất lớn), màu chữ đã hát (vàng, cam, xanh lá, xanh ngọc, hồng, đỏ),
     ảnh hoặc video lặp làm nền / nền màu tối. Lưu cùng project `.tmkk` và áp cho cả **Lưu lời** ASS.
5. **Xem thử** 20 giây từ câu đang chọn, rồi **Xuất MP4** (1920 × 1080, chữ 2 dòng xen kẽ, đổi màu theo từng chữ).
   **Xuất beat** ra MP3 / M4A / WAV / FLAC (đã khử giọng, đổi tông, tốc độ).
6. **Lưu lời** ra ASS (mở tiếp được bằng Aegisub), LRC nâng cao, hoặc lời thường.
7. **Lưu project (Ctrl+S)** ra file `.tmkk` để làm tiếp sau. **Xuất hàng loạt…** dựng video cho mọi project `.tmkk` trong một
   thư mục (video nằm cạnh từng file project).

**Công cụ lời & xuất:**

- **Hai rãnh tiếng:** Kiểu chữ & nền › Hai rãnh tiếng (Beat + Có lời) – MP4 xuất ra có rãnh 1 Beat (mặc định), rãnh 2 bài gốc có lời, cùng tông và tốc độ; chọn rãnh tiếng trên VLC, TV, đầu karaoke để hát theo hoặc nghe mẫu. Tắt khi Giọng ca là Giữ nguyên. Dòng lệnh: `--kar-render bài.tmkk bài.mp4 --two-tracks`.
- **Chép mốc điệp khúc** (Công cụ lời): canh từng chữ kỹ một lần cho điệp khúc, các lần lặp chỉ cần gõ Space đầu câu (hoặc mốc dòng từ LRC) – app chép nhịp từng chữ sang câu lặp, không lấn câu sau; câu lặp chưa có mốc nằm giữa hai câu đã canh được đặt vào khoảng trống. Ctrl+Z để hoàn tác.
- **Chuẩn hóa lời tiếng Việt** (Công cụ lời): sửa lời dán từ web / PDF bị tách dấu, đặt dấu thanh kiểu mới (hoà → hòa, khoẻ → khỏe, thuỷ → thủy; quý, hoàng giữ nguyên), bỏ ký tự vô hình, khoảng trắng thừa; mốc giữ nguyên. Dòng lệnh `--kar-normalize vào.txt ra.txt`.
- **Làm lại** (Ctrl+Y / Ctrl+Shift+Z) cạnh Hoàn tác.

## 6. tVid – Dựng video

1. **Thêm clip** (chọn nhiều file) hoặc kéo thả video / ảnh vào cửa sổ. Ảnh hiện 4 giây.
2. **Timeline** có 5 hàng: clip · lớp phủ · chữ · phụ đề · âm thanh (dải hồng mảnh dưới đáy là nhạc nền).
   - Bấm để đặt đầu đọc (vạch đỏ) và chọn mục; khung trên hiện hình tại đầu đọc.
   - **Kéo mép clip** để cắt đầu / đuôi (ảnh: đổi thời lượng). **Kéo** chữ, lớp phủ, âm thanh để dời; kéo mép để đổi độ dài.
   - ← → dời đầu đọc 1 giây (Shift: 0,1 giây), Home về đầu, lăn chuột phóng to.
3. **Hàng tùy chọn trên** (cả project): **Khung** 16:9 / 9:16 / 1:1 / 4:5, **Nền mờ**, **Chất lượng** 720p – 4K, **FPS**
   24 – 60, mức **Nhạc nền**, **Fade nhạc**, **Nhỏ nhạc khi có tiếng** (nhạc tự giảm khi clip / lồng tiếng có tiếng nói).
4. **Hàng tùy chọn dưới** đổi theo mục đang chọn:
   - **clip:** tốc độ, âm lượng, **chuyển cảnh vào** (mờ dần, hòa tan, qua màu đen / trắng, trượt, quét, mở tròn…) và thời
     lượng, **sáng**, **tương phản**, **màu**, **xoay**, **lật ngang**, **zoom chậm** (ảnh);
   - **chữ:** vị trí, cỡ, màu chữ, **nền chữ**, hiệu ứng (mờ dần, bật lên). Bấm đúp vào chữ để sửa nội dung;
   - **lớp phủ:** vị trí (4 góc, giữa), cỡ 10 – 100 %;
   - **âm thanh:** âm lượng, fade vào / ra.
5. **Tách (S)** tại đầu đọc, **Xóa** (Delete), **Đưa clip sang trái / phải**, **Nhân đôi clip** (Ctrl+D).
   **Hoàn tác** (Ctrl+Z) / **Làm lại** (Ctrl+Y) mọi thao tác trên timeline và tùy chọn. **Lưu khung hình** tại đầu đọc thành ảnh
   PNG / JPG (độ phân giải gốc của clip, đã áp màu / xoay / lật).
6. **Chữ:** đặt đầu đọc → **Chữ** → nhập nội dung và số giây.
7. **Lớp phủ:** logo / ảnh (mặc định góc phải trên, hiện tới hết video) hoặc video nhỏ (hình trong hình, góc phải dưới).
8. **Âm thanh:** lồng tiếng, hiệu ứng – đặt tại đầu đọc. Kéo thả file nhạc vào tVid cũng thêm vào hàng âm thanh.
9. **Phụ đề tự động:** app nhận dạng giọng nói cả video (whisper.cpp) và tạo hàng phụ đề; bấm đúp để sửa từng dòng.
   Kéo thả file `.srt` để thêm phụ đề có sẵn.
10. **Nhạc nền:** chọn file nhạc; nhạc lặp lại nếu ngắn hơn video.
11. **Xem thử** dựng 8 giây từ đầu đọc (có đủ chuyển cảnh, lớp phủ, chữ, âm thanh). Space phát nhanh file gốc của clip.
12. **Xuất:** chọn đuôi **MP4** (video), **GIF** (ảnh động, không tiếng) hoặc **MP3** (chỉ tiếng). Tích **Xuất bằng GPU (NVIDIA)**
    để xuất MP4 nhanh hơn; không được thì app đề nghị xuất bằng CPU.
13. **Lưu project** (`.tmkv`, Ctrl+S) để sửa tiếp sau.
14. **Nhập project** của phần mềm khác:

    | Phần mềm | Xuất ra | Lấy được |
    |---|---|---|
    | Premiere Pro, DaVinci Resolve, Final Cut 7 | **FCP 7 XML** (`.xml`) | clip, tốc độ, chuyển cảnh, track phụ → lớp phủ, nhạc riêng, chữ |
    | Final Cut Pro, DaVinci Resolve | **FCPXML** (`.fcpxml`, gói `.fcpxmld`) | clip, chuyển cảnh, clip nối → lớp phủ / âm thanh, title |
    | DaVinci, Kdenlive, Shotcut… | **OpenTimelineIO** (`.otio`) | clip, khoảng trống, chuyển cảnh, track âm thanh |
    | CapCut | `draft_content.json` trong thư mục project | clip, chuyển cảnh, track phụ → lớp phủ, âm thanh, chữ |
    | Premiere, DaVinci, Vegas | **EDL** (`.edl`) | đoạn cắt của track hình |

    File `.prproj` của Premiere là định dạng riêng, đổi theo phiên bản – trong Premiere chọn sequence › **File › Export ›
    Final Cut Pro XML…** rồi nhập file `.xml`. File `.veg` của Vegas Pro là định dạng nhị phân không công bố – trong Vegas chọn
    **File › Export › Final Cut Pro 7 / DaVinci Resolve (\*.xml)** rồi nhập file `.xml`.

    Đặt file video gốc cạnh file project nếu đường dẫn khác máy. Hiệu ứng màu, keyframe, mặt nạ không chuyển sang.
    CapCut bản mới mã hóa file project – khi đó xuất XML rồi nhập.

- **Phụ đề song ngữ:** Phụ đề tự động › "Song ngữ (thêm dòng tiếng Anh)": whisper.cpp nhận dạng lời gốc rồi dịch sang tiếng Anh ngay trên máy (không gửi lên mạng) – dòng gốc ở trên, dòng tiếng Anh nhỏ hơn ở dưới, lâu gấp đôi. Mô hình turbo không dịch được – app dùng small / base hoặc hỏi tải. Lời đã là tiếng Anh thì chỉ một dòng. Bấm đúp phụ đề để sửa cả hai dòng; Công cụ video › Lưu phụ đề .srt ghi cả hai dòng.
- **Công cụ video** (nút cờ lê hoặc chuột phải vào clip):
  - **Chống rung clip:** làm bản chống rung của đoạn clip đang dùng (thêm 1 giây mỗi bên) bằng vidstab 2 bước (không có thì deshake), lưu ở thư mục dữ liệu › stab; Dừng để huỷ; **Bỏ chống rung** (hoặc Ctrl+Z) để về file gốc.
  - **Bỏ khoảng lặng, tiếng đệm…:** ngưỡng (−35 dB), khoảng lặng dài từ (0,6 giây), chừa mỗi bên (0,15 giây); tích "Bỏ cả tiếng đệm" để whisper.cpp tìm và cắt "ờ, à, ừm, uh, um…" (sửa được danh sách). Clip tách thành các đoạn giữ lại; Ctrl+Z hoàn tác cả lần bỏ. Chữ / phụ đề phía sau không tự dời.
  - **Ảnh tổng hợp khung hình…:** 3×3 / 4×4 / 5×5 khung hình cách đều có mốc thời gian, dòng đầu ghi tên, thời lượng, độ phân giải – PNG cạnh video. Cũng có ở menu chuột phải Explorer (Chuyển nhanh › Ảnh tổng hợp khung hình) và `--contact-sheet <video> [ảnh.png] [--grid 4x4]`.
  - **Sửa bằng bản chữ…:** app nhận dạng giọng nói của clip ngay trên máy (whisper.cpp) rồi hiện lời thành từng thẻ chữ. Bấm vào từ để đánh dấu bỏ (gạch đỏ), bấm lần nữa để giữ; kéo chuột qua nhiều từ để đánh dấu cả đoạn; bấm đúp để nghe thử. Tích **Đánh dấu cả khoảng lặng dài hơn 1 giây** để bỏ luôn chỗ ngừng dài. Dòng dưới báo sẽ bỏ bao nhiêu đoạn, ngắn đi bao nhiêu giây → **Cắt**; Ctrl+Z một lần là về như cũ.
  - Khi bỏ khoảng lặng, tiếng đệm hay sửa bằng bản chữ: chữ, phụ đề, lớp phủ và âm thanh đặt trên timeline phía sau tự dời lên theo; phụ đề nằm trọn trong phần bị cắt thì bị xóa. Nhạc nền giữ nguyên.
  - Chống rung: video đến 3 phút được chống rung cả file (kéo dài clip thoải mái); video dài hơn chỉ làm đoạn đang dùng thêm 10 giây mỗi bên – kéo ra ngoài thì clip dừng ở mép (không có khung đen). Bản chống rung cũ tự dọn khi thư mục vượt 2 GB.
  - **Gợi ý ảnh bìa (3 ảnh):** mỗi phần ba video một khung hình rõ, nhiều chi tiết nhất, lưu cạnh video.

## 7. Menu chuột phải, trợ lý AI & bản Pro

### Menu chuột phải Explorer (Windows)

**Cài đặt › Menu chuột phải › Bật menu chuột phải tMediaKit** thêm menu **t M e d i a K i t ▸** vào menu chuột phải của file và thư
mục (Windows 11: trong *Hiện thêm tuỳ chọn*). Ghi vào HKCU – không cần quyền quản trị, tắt là gỡ sạch.

| Lệnh | Làm gì |
|---|---|
| Mở bằng tMediaKit | app tự chọn chế độ hợp với file; với thư mục: mở các file trong đó |
| Dựng video (tVid) · Làm karaoke (tKar) · Sửa audio (tAud) · Xem & sửa ảnh (tPix) | mở file thẳng vào chế độ đó |
| Chuyển nhanh ▸ | sang MP3, WAV, MP4 (H.264), GIF (10 giây đầu), JPG, PNG – cửa sổ nhỏ có tiến độ, file mới nằm cạnh file gốc (không ghi đè: thêm " (1)") |
| Thông tin media… | dung lượng, thời lượng, độ phân giải, có âm thanh không |
| Chuyển nhanh › Ảnh tổng hợp khung hình (video) | lưới 4×4 khung hình có mốc thời gian – PNG cạnh video |
| Xóa dữ liệu riêng tư (GPS, EXIF) | ghi bản sạch cạnh file gốc, bỏ vị trí GPS, ngày giờ, đời máy, tác giả; ảnh JPEG / PNG không nén lại (điểm ảnh giữ nguyên, giữ hướng xoay), video / audio chép nguyên luồng; báo những gì đã xóa; không bao giờ ghi đè file có sẵn; bỏ cả ảnh xem trước / ảnh chuyển động nhúng, luồng GPS của GoPro, DJI và phụ đề trong video; WebP xóa trên byte (giữ ảnh động) |

Tắt từng lệnh bằng ô tích bên dưới. **Một cửa sổ:** tMediaKit đang mở thì file mở từ menu chuột phải, nhấp đúp hay app tKit khác được
chuyển sang cửa sổ đó (không mở thêm cửa sổ); chọn nhiều file cùng lúc được mở một lần (VD video + nhạc → vào cùng project tVid).
tMediaKit chỉ mở một cửa sổ. File mở từ menu chuột phải / Mở bằng khi app đang chạy được chuyển sang cửa sổ đang mở. Nếu chế độ nhận file đang chạy việc (xuất, tải, nhận dạng…) hoặc có thay đổi chưa lưu, app hỏi: **Dừng & làm việc mới** · **Để sau (giữ việc đang làm)** – file tự mở khi việc xong hoặc khi bạn đã lưu · **Hủy**. Thêm clip vào tVid không hỏi. Không có tùy chọn mở cửa sổ thứ hai vì hai cửa sổ không dùng chung được một thư mục dữ liệu.

### Trợ lý AI (MCP)

Cho Claude, VS Code Copilot, Cursor… dùng tMediaKit bằng lời. **Cài đặt › Trợ lý AI (MCP) › Thêm vào mọi trợ lý AI có trên máy**:
tMediaKit tự ghi đúng tệp cấu hình (Claude Desktop cả bản Microsoft Store, Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI,
VS Code, Cline, Codex, LM Studio), sao lưu tệp cũ, tự sửa tệp lỗi. Xong thì **thoát hẳn** trợ lý AI rồi mở lại. Mỗi dòng có **Thêm / sửa**
và **Gỡ**; phía dưới có cách tự sửa tay từng bước và câu hỏi mẫu.

- Hỏi bằng lời và nêu rõ đường dẫn: *"Làm video karaoke từ D:\Karaoke\bai.mp3 và lời bai.lrc"*, *"Cắt giây 30–60 của song.mp3
  thành MP3 mới"*, *"Đổi ảnh IMG_0001.HEIC sang JPG rộng tối đa 1920 px"*, *"Nhập project Premiere phim.xml rồi xuất MP4"*.
- Công cụ: thông tin media, nhận chế độ, liệt kê file media trong thư mục, đọc lời karaoke, đổi lời sang ASS / LRC, tạo project
  karaoke, dựng video karaoke / xuất beat, nhập & dựng project tVid, chuyển / cắt media, tình trạng công cụ, tải ffmpeg, xóa dữ liệu riêng tư (GPS, EXIF) của ảnh / video.
- **An toàn:** chỉ tạo file mới – không ghi đè file có sẵn (trừ khi bạn đồng ý), không xoá gì. Thêm `--mcp-roots "D:\Media"` vào
  args (hoặc `tMediaKit-cli --mcp-install all --mcp-roots "D:\Media"`) để giới hạn thư mục được đọc / ghi – cả file media
  nằm trong project cũng phải ở trong giới hạn, liên kết tượng trưng trỏ ra ngoài bị chặn. Giới hạn được giữ khi bấm Thêm / sửa
  trong Cài đặt hoặc Di chuyển… thư mục cài. Mỗi lần gọi ghi vào `mcp-log.csv` (nút **Mở nhật ký MCP**). Tên file, thời lượng, lời bài
  hát trả cho trợ lý AI được gửi tới nhà cung cấp AI đó; video, nhạc, ảnh không được gửi đi.

### Extension trình duyệt tKit tinsoftware

Extension **tKit tinsoftware** (Chrome, Edge, Brave, Cốc Cốc, Firefox) dùng chung cho mọi app tKit. **Cài đặt › Ứng dụng liên kết ›
Trình duyệt – extension tKit tinsoftware › KẾT NỐI TRÌNH DUYỆT** đăng ký tMediaKit với các trình duyệt có trên máy (chỉ cho người
dùng hiện tại, không cần quyền quản trị; **Gỡ kết nối** để bỏ). Cài extension rồi bấm **Làm mới** trong extension.

- **Chuột phải** lên đường dẫn tệp đang chọn trên trang (`C:\Nhạc\bai.mp3`, `D:\Video\clip.mp4`), lên link `file:///…` hoặc trên
  trang đang mở một tệp `file:///…` › **Mở trong tMediaKit**: app mở tệp vào đúng chế độ (video → tVid, nhạc → tAud, lời karaoke → tKar,
  ảnh → tPix); tMediaKit đang mở thì tệp mở trong cửa sổ đó. Tệp không có / không phải media → extension báo lỗi, không mở app. Chỉ mở tệp trên ổ đĩa của máy này – đường dẫn mạng (`\\máy\…`, `file://máy/…`) bị từ chối.
- **Popup** của extension: mở thẳng **tVid · tKar · tAud · tPix**, nút **Mở tMediaKit**, dòng *Mở gần đây* (tệp mở gần nhất).
- Extension chỉ nhờ tMediaKit **mở** tệp – không tải tệp lên, không sửa / xoá tệp, không mở cổng mạng, không đọc lịch sử duyệt web.
  Mọi chỉnh sửa, xuất làm trong cửa sổ tMediaKit như thường.

### Bản Pro

Dùng thử Pro 30 ngày; sau đó các tính năng sau cần mã kích hoạt (TMK-… hoặc mã trọn bộ tKit TKS-…):

- **Xuất video 2K / 4K** (bản miễn phí xuất tới 1080p);
- **Xuất / xử lý hàng loạt**: tKar Xuất hàng loạt, tPix Xử lý hàng loạt, tAud Chuyển định dạng hàng loạt;
- **Tách giọng bằng AI** (Demucs) – chưa có Pro thì dùng Khử giọng (lọc).

Miễn phí: dựng, sửa, xuất tới 1080p, nhập project, phụ đề tự động, trợ lý AI, menu chuột phải – video xuất ra không gắn chữ hay logo
tMediaKit.

## 8. Dòng lệnh

```
tMediaKit-cli --help
tMediaKit-cli --detect <file> [file…]              # chế độ hợp với từng file
tMediaKit-cli --kar-convert <lời> <kết quả.ass|lrc> # đổi lời karaoke (lrc, ass, srt, txt, ksc, kar, mid, UltraStar)
tMediaKit-cli --kar-project <lời> <nhạc> <bài.tmkk> # tạo project karaoke
tMediaKit-cli --kar-render <bài.tmkk> <kết quả.mp4> # dựng video karaoke (đuôi .mp3/.m4a/.wav = xuất beat)
tMediaKit-cli --kar-render <bài.cdg|bài.zip> <kết quả.mp4> # CD+G / MP3+G → MP4
tMediaKit-cli --vid-import <project.xml|fcpxml|otio|edl|draft_content.json> <bài.tmkv>   # nhập project
tMediaKit-cli --vid-render <project> <kết quả.mp4|gif|mp3>   # dựng project tVid / project nhập được
tMediaKit-cli --vid-args <project.tmkv|edl> <mp4>   # in lệnh ffmpeg xuất project
tMediaKit-cli --capabilities                         # khả năng nhận khi app tKit khác gọi (JSON)
tMediaKit-cli --find-app <tfa|tnk|tva|tck|tdk|tcc|tmk>       # tìm app tKit khác trên máy (mã 1 = chưa có)
tMediaKit-cli --mcp [--mcp-roots "<thư mục;…>"]      # máy chủ MCP cho trợ lý AI (trợ lý AI tự chạy)
tMediaKit-cli --mcp-clients                          # trợ lý AI trên máy + đã thêm tmediakit chưa
tMediaKit-cli --mcp-install <tên|all> [--mcp-roots …] # thêm tmediakit vào cấu hình trợ lý AI
tMediaKit-cli --mcp-uninstall <tên|all>              # gỡ khỏi cấu hình trợ lý AI
tMediaKit-cli --mcp-config                           # in đoạn cấu hình mcpServers
tMediaKit-cli --explorer-menu on|off [--off 06quick,07info]   # menu chuột phải Explorer (Windows)
tMediaKit-cli --kar-render <bài.tmkk> <kết quả.mp4> --two-tracks   # MP4 hai rãnh tiếng (Beat + Có lời)
tMediaKit-cli --kar-normalize <vào.txt> <ra.txt>    # chuẩn hóa lời tiếng Việt
tMediaKit-cli --contact-sheet <video> [ảnh.png] [--grid 4x4]   # ảnh tổng hợp khung hình
tMediaKit-cli --data-dir                            # thư mục dữ liệu đang dùng + kiểu (env / portable / standard / legacy)
tMediaKit-cli --privacy-scan <file>                 # tìm vị trí GPS, ngày giờ, đời máy… trong file
tMediaKit-cli --privacy-clean <file> [kết quả] [--overwrite]   # ghi bản sạch (mặc định "<tên> (sạch).<đuôi>"; không ghi đè nếu thiếu --overwrite)
tMediaKit-cli --browser-status                       # trình duyệt nào đã kết nối extension tKit tinsoftware
tMediaKit-cli --browser-install [chrome,edge,brave,firefox…]   # kết nối (không ghi = mọi trình duyệt có trên máy)
tMediaKit-cli --browser-uninstall [ds]               # gỡ kết nối
```

## 9. Câu hỏi thường gặp

- **Khử giọng chưa sạch?** Khử giọng (lọc) trừ kênh giữa của bản thu stereo – giọng hát thu lệch kênh hoặc có hiệu ứng vang
  vẫn còn một phần. Dùng **Tách giọng AI** (Demucs, bản Pro) để có beat sạch hơn nhiều.
- **Tự canh lời lệch vài chữ?** Nghe lại, chọn câu lệch rồi dùng *Canh bằng phím Space* từ câu đó; hoặc Sớm hơn / Muộn hơn.
- **Xuất video báo lỗi?** Đọc dòng lỗi ở hộp thoại; thường do file nguồn đã bị chuyển / xóa. Gửi dòng lỗi cho tinsoftware nếu cần.
- **Dữ liệu ở đâu?** Thư mục `data` cạnh exe (nếu ghi được), không thì `%APPDATA%\tinsoftware\tMediaKit\` (Linux
  `~/.config/tinsoftware/tMediaKit/`); máy dùng bản cũ giữ `%LOCALAPPDATA%\tMediaKit\`. Lệnh `tMediaKit-cli --data-dir` in đúng thư mục. Xem chính xác ở Giới thiệu › Dữ liệu lưu tại (công cụ tải về ở `tools\`, mô hình nhận dạng ở `models\`).

Chỉ dùng video, nhạc, lời bài hát và hình ảnh bạn sở hữu hoặc được phép sử dụng.
