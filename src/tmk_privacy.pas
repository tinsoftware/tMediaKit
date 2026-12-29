unit tmk_privacy;

{ Xóa dữ liệu riêng tư trước khi chia sẻ: vị trí GPS, ngày giờ, đời máy, tác giả… (EXIF / XMP / IPTC / thẻ metadata).
  - JPEG: chỉ GIỮ các đoạn cần để hiện ảnh đúng – APP0 (JFIF), APP2 ICC_PROFILE (màu), APP14 Adobe (CMYK) – bỏ mọi APPn khác
    (Exif, XMP, MPF, IPTC, dữ liệu riêng của hãng…) và COM ngay trên byte, KHÔNG nén lại; cắt mọi thứ sau dấu kết thúc ảnh
    chính (EOI – ảnh xem trước, ảnh / video nhúng thêm kiểu Motion Photo). Ảnh có hướng xoay EXIF ≠ 1 → ghi lại một EXIF
    tối thiểu chỉ có Orientation (ảnh không bị hiện nằm ngang).
  - PNG: bỏ khối eXIf, tEXt, zTXt, iTXt, tIME – không nén lại; hướng xoay ≠ 1 → khối eXIf tối thiểu chỉ có Orientation.
  - WebP: bỏ khối EXIF, "XMP " và khối lạ trong RIFF, xoá cờ EXIF / XMP của VP8X – không nén lại, giữ ảnh động.
  - Video / audio: ffmpeg -c copy (không nén lại), bỏ metadata chung + từng luồng + chương, bỏ luồng dữ liệu (data) và
    phụ đề (có thể chứa toạ độ GPS theo thời gian của camera hành trình / drone).
  - HEIC → JPG chất lượng cao; AVIF / TIFF: ffmpeg ghi lại ảnh chất lượng cao.
  Ghi ra file tạm cạnh đích rồi đổi tên đè – không bao giờ ghi đè / xoá file có sẵn trừ khi được phép (Overwrite).
  Không phụ thuộc LCL (dùng cả ở bản dòng lệnh và MCP). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TPrivKind = (pkJpeg, pkPng, pkWebp, pkFF, pkNone);

{ cách xoá theo đuôi file }
function PrivacyKind(const FN: string): TPrivKind;
{ xoá thẳng trên byte (JPEG / PNG / WebP) – không cần ffmpeg }
function PrivacyIsDirect(const FN: string): Boolean;
{ những gì tìm thấy, mỗi mục một dòng (đã dịch) – '' nếu không thấy gì đáng chú ý (hoặc không đọc được) }
function PrivacyScan(const FN: string): string; overload;
{ như trên; Err <> '' khi không có file / không đọc được / loại file chưa hỗ trợ / file hỏng }
function PrivacyScan(const FN: string; out Err: string): string; overload;
{ tên file kết quả mặc định: "ảnh (sạch).jpg" (chưa có file / liên kết nào tên đó – chỉ là tên, chưa tạo) }
function PrivacyDefaultOut(const FN: string): string;
{ giữ chỗ tên kết quả mặc định: tạo nguyên tử (CreateExclusive – không đi theo liên kết hỏng) file rỗng
  "ảnh (sạch).jpg", "ảnh (sạch) 2.jpg"…; '' nếu không tạo được }
function PrivacyReserveOut(const FN: string): string;
{ JPEG / PNG / WebP: xoá ngay (nhanh, không cần ffmpeg), ghi ra file tạm rồi đổi tên đè Dst.
  False + Err nếu file hỏng / không đúng loại }
function PrivacyCleanDirect(const Src, Dst: string; out Err: string): Boolean;
{ tham số ffmpeg cho file loại pkFF (Dst có đuôi giống Src; HEIC → JPG) }
function PrivacyFFArgs(const Src, Dst: string): TStringArray;
{ trọn gói (dòng lệnh, MCP): Dst = '' → giữ chỗ tên mặc định (PrivacyReserveOut); Dst đã có → lỗi, trừ khi Overwrite;
  không bao giờ ghi vào chính Src (so cả liên kết / hard link); Found = những gì đã xoá. Lỗi → chỉ xoá file do chính hàm tạo }
function PrivacyCleanFile(const Src: string; var Dst: string; Overwrite: Boolean; out Found, Err: string): Boolean;

implementation

uses
  StrUtils, crc, tmk_sys, tmk_i18n, tmk_tools, tmk_media;

function PrivacyKind(const FN: string): TPrivKind;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(FN));
  if (e = '.jpg') or (e = '.jpeg') or (e = '.jfif') then
    Result := pkJpeg
  else if e = '.png' then
    Result := pkPng
  else if e = '.webp' then
    Result := pkWebp
  else if Pos(' ' + e + ' ', ' .mp4 .m4v .mov .mkv .webm .avi .3gp .mts .m2ts .mp3 .m4a .aac .flac .wav .ogg .opus .wma .heic .heif .avif .tif .tiff .gif ') > 0 then
    Result := pkFF
  else
    Result := pkNone;
end;

function PrivacyIsDirect(const FN: string): Boolean;
begin
  Result := PrivacyKind(FN) in [pkJpeg, pkPng, pkWebp];
end;

function OutExt(const FN: string): string;
begin
  Result := ExtractFileExt(FN);
  if Pos(' ' + LowerCase(Result) + ' ', ' .heic .heif ') > 0 then
    Result := '.jpg';   // HEIC: ffmpeg không ghi lại HEIC → JPG chất lượng cao
end;

function PrivacyDefaultOut(const FN: string): string;
var
  base, ext: string;
  n: Integer;
begin
  ext := OutExt(FN);
  base := ChangeFileExt(FN, '') + ' (' + _('sạch') + ')';
  Result := base + ext;
  n := 2;
  while PathTaken(Result) and (n < 10000) do
  begin
    Result := base + ' ' + IntToStr(n) + ext;
    Inc(n);
  end;
end;

function PrivacyReserveOut(const FN: string): string;
var
  base, ext: string;
  n: Integer;
begin
  ext := OutExt(FN);
  base := ChangeFileExt(FN, '') + ' (' + _('sạch') + ')';
  Result := base + ext;
  n := 2;
  // O_EXCL / CREATE_NEW: tên là liên kết (kể cả liên kết hỏng trỏ ra ngoài) cũng coi là đã có – không ghi theo liên kết
  while not CreateExclusive(Result) do
  begin
    if n > 999 then
      Exit('');
    Result := base + ' ' + IntToStr(n) + ext;
    Inc(n);
  end;
end;

function ReadAll(const FN: string): TBytes;
var
  fs: TFileStream;
begin
  Result := nil;
  fs := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, fs.Size);
    if fs.Size > 0 then
      fs.ReadBuffer(Result[0], fs.Size);
  finally
    fs.Free;
  end;
end;

{ ghi B[0..N) ra file tạm mới cạnh Dst rồi đổi tên đè Dst (không ghi theo liên kết, không để file dở) }
procedure WriteAtomic(const Dst: string; const B: TBytes; N: Integer);
var
  tmp: string;
  fs: TFileStream;
  ok: Boolean;
begin
  tmp := ReserveTempNear(Dst);
  if tmp = '' then
    raise Exception.Create(_('Không ghi được file: ') + Dst);
  ok := False;
  try
    fs := TFileStream.Create(tmp, fmOpenWrite or fmShareDenyWrite);
    try
      fs.Size := 0;
      if N > 0 then
        fs.WriteBuffer(B[0], N);
      FileFlush(fs.Handle);
    finally
      fs.Free;
    end;
    ok := ReplaceFile(tmp, Dst);
    if not ok then
      raise Exception.Create(_('Không ghi được file: ') + Dst);
  finally
    if not ok then
      DeleteFile(tmp);
  end;
end;

{ ───────── EXIF (TIFF) ───────── }

const
  // TIFF tối thiểu (little-endian): IFD0 một thẻ Orientation – giá trị ở byte 16
  MINI_TIFF: array[0..25] of Byte = (Ord('I'), Ord('I'), $2A, 0, 8, 0, 0, 0,   // đầu TIFF, IFD0 ở byte 8
    1, 0,                                                                   // 1 thẻ
    $12, $01, 3, 0, 1, 0, 0, 0, 1, 0, 0, 0,                                 // Orientation, SHORT, 1, giá trị
    0, 0, 0, 0);                                                            // hết IFD
  MINI_ORIENT_AT = 18;

{ khối TIFF B[T..Last): thẻ GPS (0x8825) ở IFD0? ngày giờ? đời máy? hướng xoay (0x0112)? }
procedure TiffInfo(const B: TBytes; T, Last: Integer; out HasGps, HasDate, HasCam: Boolean; out Orient: Integer);
var
  le, n, i, e, tag, typ: Integer;
  off: Int64;

  function U16(O: Integer): Integer;
  begin
    if (O < T) or (O + 1 >= Last) then
      Exit(0);
    if le = 1 then Result := B[O] or (B[O + 1] shl 8) else Result := (B[O] shl 8) or B[O + 1];
  end;

  function U32(O: Integer): Int64;
  begin
    if (O < T) or (O + 3 >= Last) then
      Exit(0);
    if le = 1 then
      Result := B[O] or (B[O + 1] shl 8) or (B[O + 2] shl 16) or (Int64(B[O + 3]) shl 24)
    else
      Result := (Int64(B[O]) shl 24) or (B[O + 1] shl 16) or (B[O + 2] shl 8) or B[O + 3];
  end;

begin
  HasGps := False;
  HasDate := False;
  HasCam := False;
  Orient := 1;
  if (Last > Length(B)) then
    Last := Length(B);
  if (T < 0) or (Last - T < 8) then
    Exit;
  if (B[T] = Ord('I')) and (B[T + 1] = Ord('I')) then le := 1
  else if (B[T] = Ord('M')) and (B[T + 1] = Ord('M')) then le := 0
  else Exit;
  off := U32(T + 4);
  if (off < 8) or (off > Last - T) then
    Exit;
  e := T + Integer(off);           // IFD0
  n := U16(e);
  if (n <= 0) or (n > 500) then
    Exit;
  for i := 0 to n - 1 do
  begin
    tag := U16(e + 2 + i * 12);
    typ := U16(e + 2 + i * 12 + 2);
    case tag of
      $8825: HasGps := True;
      $0132, $8769: HasDate := True;          // DateTime, Exif IFD (có DateTimeOriginal)
      $010F, $0110: HasCam := True;           // Make, Model
      $0112: if typ = 3 then Orient := U16(e + 2 + i * 12 + 8);
    end;
  end;
  if (Orient < 1) or (Orient > 8) then
    Orient := 1;
end;

procedure AddExifFound(var Found: string; Gps, Dt, Cam: Boolean);
begin
  if Gps then Found := Found + _('Vị trí GPS (tọa độ nơi chụp)') + LineEnding;
  if Dt then Found := Found + _('Ngày giờ chụp') + LineEnding;
  if Cam then Found := Found + _('Hãng, đời máy chụp') + LineEnding;
  if not (Gps or Dt or Cam) then Found := Found + _('Thông tin EXIF') + LineEnding;
end;

function FoundEmbedded: string;
begin
  Result := _('Ảnh / video nhúng thêm (ảnh xem trước, ảnh chuyển động…)') + LineEnding;
end;

function FoundOther: string;
begin
  Result := _('Dữ liệu riêng của máy chụp / phần mềm') + LineEnding;
end;

{ ───────── JPEG ───────── }

function HasSig(const B: TBytes; P, Len: Integer; const Sig: string): Boolean;
var
  k: Integer;
begin
  Result := Len >= Length(Sig);
  if not Result then
    Exit;
  for k := 1 to Length(Sig) do
    if B[P + k - 1] <> Ord(Sig[k]) then
      Exit(False);
end;

{ Đi qua JPEG. Clean = False: chỉ dò (Found, Orient = hướng xoay ≠ 1 đầu tiên trong các khối Exif).
  Clean = True: ghi bản sạch vào Outb[0..N), OrientIn ≠ 1 → chèn EXIF tối thiểu (sau JFIF, không có JFIF thì ngay sau SOI) }
function JpegWalk(const B: TBytes; Clean: Boolean; OrientIn: Integer; out Outb: TBytes; out N: Integer;
  out Found: string; out Orient: Integer): Boolean;
var
  L, p, q, len, k, o: Integer;
  m: Byte;
  seenSos, first, wroteMini, keep, gps, dt, cam, jfif: Boolean;

  procedure Put(From, Cnt: Integer);
  begin
    if (not Clean) or (Cnt <= 0) then
      Exit;
    Move(B[From], Outb[N], Cnt);
    Inc(N, Cnt);
  end;

  procedure PutMini;
  var
    j: Integer;
  begin
    if (not Clean) or wroteMini or (OrientIn <= 1) or (OrientIn > 8) then
      Exit;
    // FF E1, độ dài (2 + 6 + 26 = 34), "Exif\0\0", TIFF tối thiểu
    Outb[N] := $FF; Outb[N + 1] := $E1; Outb[N + 2] := 0; Outb[N + 3] := 34;
    Outb[N + 4] := Ord('E'); Outb[N + 5] := Ord('x'); Outb[N + 6] := Ord('i'); Outb[N + 7] := Ord('f');
    Outb[N + 8] := 0; Outb[N + 9] := 0;
    for j := 0 to High(MINI_TIFF) do
      Outb[N + 10 + j] := MINI_TIFF[j];
    Outb[N + 10 + MINI_ORIENT_AT] := OrientIn;
    Inc(N, 10 + Length(MINI_TIFF));
    wroteMini := True;
  end;

begin
  Result := False;
  Found := '';
  Orient := 1;
  N := 0;
  Outb := nil;
  L := Length(B);
  if (L < 4) or (B[0] <> $FF) or (B[1] <> $D8) then
    Exit;
  if Clean then
  begin
    SetLength(Outb, L + 64);
    Outb[0] := $FF;
    Outb[1] := $D8;
    N := 2;
  end;
  p := 2;
  seenSos := False;
  first := True;
  wroteMini := False;
  while p < L do
  begin
    if B[p] <> $FF then
    begin
      if seenSos then
        Break;                     // rác sau ảnh – cắt
      Exit;                        // cấu trúc lạ → không đụng (trả lỗi)
    end;
    while (p + 1 < L) and (B[p + 1] = $FF) do
      Inc(p);                      // byte đệm 0xFF trước dấu
    if p + 1 >= L then
      Break;
    m := B[p + 1];
    if m = $D9 then
    begin
      if not seenSos then
        Exit;
      Put(p, 2);                   // EOI ảnh chính – mọi thứ sau đó (ảnh / video nhúng) bỏ
      Inc(p, 2);
      Break;
    end;
    if (m = $01) or ((m >= $D0) and (m <= $D7)) then
    begin
      Put(p, 2);                   // dấu đứng một mình (TEM, RSTn)
      Inc(p, 2);
      Continue;
    end;
    if (m = $00) or (m = $D8) or (p + 4 > L) then
    begin
      if seenSos then
        Break;
      Exit;
    end;
    len := (B[p + 2] shl 8) or B[p + 3];
    if (len < 2) or (p + 2 + len > L) then
    begin
      if seenSos then
        Break;                     // ảnh cụt sau phần đã có
      Exit;
    end;
    jfif := (m = $E0) and HasSig(B, p + 4, len - 2, 'JFIF'#0);
    if not seenSos and not (first and jfif) then
      PutMini;                     // không có JFIF đứng đầu → ngay sau SOI
    first := False;
    keep := True;
    case m of
      $E0:
        begin
          keep := jfif;
          if not keep then
            Found := Found + FoundOther;   // JFXX (ảnh thu nhỏ), APP0 lạ
        end;
      $E1:
        begin
          keep := False;
          if HasSig(B, p + 4, len - 2, 'Exif'#0) and (len > 8) then
          begin
            TiffInfo(B, p + 10, p + 2 + len, gps, dt, cam, o);
            AddExifFound(Found, gps, dt, cam);
            if (Orient = 1) and (o <> 1) then
              Orient := o;         // nhiều khối Exif: lấy hướng xoay ≠ 1 đầu tiên
          end
          else
            Found := Found + _('Thông tin XMP (phần mềm, tác giả…)') + LineEnding;
        end;
      $E2:
        begin
          keep := HasSig(B, p + 4, len - 2, 'ICC_PROFILE'#0);
          if not keep then
          begin
            if HasSig(B, p + 4, len - 2, 'MPF'#0) then
              Found := Found + FoundEmbedded    // ảnh đa khung (MPF) – trỏ tới ảnh nối sau EOI
            else
              Found := Found + FoundOther;
          end;
        end;
      $EE:
        begin
          keep := HasSig(B, p + 4, len - 2, 'Adobe');   // biến đổi màu CMYK / YCCK
          if not keep then
            Found := Found + FoundOther;
        end;
      $ED:
        begin
          keep := False;
          Found := Found + _('Thông tin IPTC (tác giả, bản quyền, địa điểm…)') + LineEnding;
        end;
      $E3..$EC, $EF:
        begin
          keep := False;
          Found := Found + FoundOther;
        end;
      $FE:
        begin
          keep := False;
          Found := Found + _('Ghi chú trong file') + LineEnding;
        end;
    end;
    if keep then
    begin
      Put(p, 2 + len);
      if jfif and not seenSos then
        PutMini;                   // ngay sau JFIF
    end;
    p := p + 2 + len;
    if m = $DA then
    begin
      // dữ liệu ảnh nén sau SOS: bỏ qua FF00 (byte nhồi), RSTn, đệm FF; dừng ở dấu kế tiếp (DHT / SOS của ảnh
      // lũy tiến, hoặc EOI)
      seenSos := True;
      q := p;
      while q + 1 < L do
        if B[q] = $FF then
        begin
          k := B[q + 1];
          if (k = $00) or ((k >= $D0) and (k <= $D7)) then
            Inc(q, 2)
          else if k = $FF then
            Inc(q)
          else
            Break;
        end
        else
          Inc(q);
      if q + 1 >= L then
        q := L;                    // hết file mà chưa có EOI – giữ nguyên phần đã có
      Put(p, q - p);
      p := q;
    end;
  end;
  if not seenSos then
    Exit;
  // còn dữ liệu sau EOI (ảnh xem trước MPF, video Motion Photo, chữ…) – bỏ qua đệm 0 / FF
  for k := p to L - 1 do
    if (B[k] <> 0) and (B[k] <> $FF) then
    begin
      Found := Found + FoundEmbedded;
      Break;
    end;
  Result := True;
end;

{ ───────── PNG ───────── }

function PngWalk(const B: TBytes; Clean: Boolean; OrientIn: Integer; out Outb: TBytes; out N: Integer; out Found: string;
  out Orient: Integer): Boolean;
var
  p, j: Integer;
  len: Int64;
  typ: string;
  drop, gps, dt, cam, seenEnd: Boolean;
  o: Integer;
  c: Cardinal;
begin
  Result := False;
  Found := '';
  Orient := 1;
  N := 0;
  Outb := nil;
  if (Length(B) < 8) or (B[0] <> $89) or (B[1] <> Ord('P')) or (B[2] <> Ord('N')) or (B[3] <> Ord('G')) then
    Exit;
  if Clean then
  begin
    SetLength(Outb, Length(B) + 64);
    Move(B[0], Outb[0], 8);
    N := 8;
  end;
  p := 8;
  seenEnd := False;
  while p + 12 <= Length(B) do
  begin
    len := (Int64(B[p]) shl 24) or (B[p + 1] shl 16) or (B[p + 2] shl 8) or B[p + 3];
    if (len < 0) or (len > Length(B) - p - 12) then
      Exit;
    typ := Chr(B[p + 4]) + Chr(B[p + 5]) + Chr(B[p + 6]) + Chr(B[p + 7]);
    drop := (typ = 'eXIf') or (typ = 'tEXt') or (typ = 'zTXt') or (typ = 'iTXt') or (typ = 'tIME');
    if typ = 'eXIf' then
    begin
      TiffInfo(B, p + 8, p + 8 + Integer(len), gps, dt, cam, o);
      AddExifFound(Found, gps, dt, cam);
      if (Orient = 1) and (o <> 1) then
        Orient := o;
    end
    else if drop and (typ <> 'tIME') then
      Found := Found + Format(_('Chữ kèm trong ảnh (%s)'), [typ]) + LineEnding;
    if Clean and not drop then
    begin
      Move(B[p], Outb[N], 12 + len);
      Inc(N, 12 + len);
      if (typ = 'IHDR') and (OrientIn > 1) and (OrientIn <= 8) then
      begin
        // eXIf tối thiểu chỉ có Orientation, ngay sau IHDR (trước IDAT)
        Outb[N] := 0; Outb[N + 1] := 0; Outb[N + 2] := 0; Outb[N + 3] := Length(MINI_TIFF);
        Outb[N + 4] := Ord('e'); Outb[N + 5] := Ord('X'); Outb[N + 6] := Ord('I'); Outb[N + 7] := Ord('f');
        for j := 0 to High(MINI_TIFF) do
          Outb[N + 8 + j] := MINI_TIFF[j];
        Outb[N + 8 + MINI_ORIENT_AT] := OrientIn;
        c := crc32(0, nil, 0);
        c := crc32(c, @Outb[N + 4], 4 + Length(MINI_TIFF));
        j := N + 8 + Length(MINI_TIFF);
        Outb[j] := (c shr 24) and $FF; Outb[j + 1] := (c shr 16) and $FF; Outb[j + 2] := (c shr 8) and $FF; Outb[j + 3] := c and $FF;
        Inc(N, 12 + Length(MINI_TIFF));
      end;
    end;
    p := p + 12 + len;
    if typ = 'IEND' then
    begin
      seenEnd := True;
      Break;
    end;
  end;
  if seenEnd then
    for j := p to Length(B) - 1 do
      if (B[j] <> 0) and (B[j] <> $FF) then
      begin
        Found := Found + FoundEmbedded;   // dữ liệu nối sau IEND – bỏ
        Break;
      end;
  Result := True;
end;

{ ───────── WebP (RIFF) ───────── }

function WebpWalk(const B: TBytes; Clean: Boolean; out Outb: TBytes; out N: Integer; out Found: string): Boolean;
var
  L, p, endRiff, j, x: Integer;
  sz, riff: Int64;
  cc: string;
  keep, gps, dt, cam: Boolean;
  o: Integer;

  function LE32(O: Integer): Int64;
  begin
    Result := B[O] or (B[O + 1] shl 8) or (B[O + 2] shl 16) or (Int64(B[O + 3]) shl 24);
  end;

begin
  Result := False;
  Found := '';
  N := 0;
  Outb := nil;
  L := Length(B);
  if (L < 20) or not HasSig(B, 0, L, 'RIFF') or not HasSig(B, 8, L - 8, 'WEBP') then
    Exit;
  riff := LE32(4);
  if (riff < 4) or (riff + 8 > L) then
    Exit;                          // RIFF cụt
  endRiff := Integer(riff) + 8;
  if Clean then
  begin
    SetLength(Outb, L);
    Move(B[0], Outb[0], 12);
    N := 12;
  end;
  p := 12;
  while p + 8 <= endRiff do
  begin
    cc := Chr(B[p]) + Chr(B[p + 1]) + Chr(B[p + 2]) + Chr(B[p + 3]);
    sz := LE32(p + 4);
    if sz > endRiff - p - 8 then
      Exit;
    x := 8 + Integer(sz) + Integer(sz and 1);   // khối lẻ có 1 byte đệm
    if p + x > endRiff then
      x := endRiff - p;
    keep := (cc = 'VP8 ') or (cc = 'VP8L') or (cc = 'VP8X') or (cc = 'ALPH') or (cc = 'ANIM') or (cc = 'ANMF') or (cc = 'ICCP');
    if cc = 'EXIF' then
    begin
      j := p + 8;
      if HasSig(B, j, Integer(sz), 'Exif'#0#0) then
        Inc(j, 6);
      TiffInfo(B, j, p + 8 + Integer(sz), gps, dt, cam, o);
      AddExifFound(Found, gps, dt, cam);
    end
    else if cc = 'XMP ' then
      Found := Found + _('Thông tin XMP (phần mềm, tác giả…)') + LineEnding
    else if not keep then
      Found := Found + FoundOther;
    if Clean and keep then
    begin
      Move(B[p], Outb[N], x);
      if (cc = 'VP8X') and (sz >= 1) then
        Outb[N + 8] := Outb[N + 8] and not Byte($0C);   // xoá cờ EXIF (0x08) + XMP (0x04)
      Inc(N, x);
    end;
    p := p + x;
  end;
  if Clean then
  begin
    riff := N - 8;
    Outb[4] := riff and $FF; Outb[5] := (riff shr 8) and $FF; Outb[6] := (riff shr 16) and $FF; Outb[7] := (riff shr 24) and $FF;
  end;
  for j := endRiff to L - 1 do
    if (B[j] <> 0) and (B[j] <> $FF) then
    begin
      Found := Found + FoundEmbedded;
      Break;
    end;
  Result := True;
end;

{ ───────── ffmpeg ───────── }

function FFTagsScan(const FN: string; out Err: string): string;
var
  o, l, k: string;
  sl: TStringList;
  i: Integer;
begin
  Result := '';
  Err := '';
  if FFprobeExe = '' then
  begin
    Err := _('Chưa có ffmpeg.');
    Exit;
  end;
  if RunCapture(FFprobeExe, ['-v', 'error', '-show_entries', 'format_tags:stream_tags:stream=codec_type', '-of', 'default=nw=0',
    FN], o, 30000) <> 0 then
  begin
    Err := TailLines(o, 3);
    if Err = '' then
      Err := _('file ảnh hỏng hoặc cấu trúc lạ – không sửa');
    Exit;
  end;
  sl := TStringList.Create;
  try
    sl.Text := o;
    for i := 0 to sl.Count - 1 do
    begin
      l := LowerCase(Trim(sl[i]));
      if (l = 'codec_type=data') or (l = 'codec_type=subtitle') then
      begin
        // luồng dữ liệu (gpmd của GoPro, djmd của DJI…) / phụ đề (camera hành trình ghi toạ độ, tốc độ) → bỏ khi xoá
        Result := Result + _('Luồng dữ liệu / phụ đề kèm theo (có thể có vị trí GPS theo thời gian)') + LineEnding;
        Continue;
      end;
      if not AnsiStartsStr('tag:', l) then
        Continue;
      k := Copy(l, 5, Pos('=', l) - 5);
      if (Pos('location', k) > 0) or (Pos('gps', k) > 0) or (Pos('xyz', k) > 0) then
        Result := Result + _('Vị trí GPS (tọa độ nơi quay)') + LineEnding
      else if (k = 'creation_time') or (k = 'date') or (Pos('creationdate', k) > 0) then
        Result := Result + _('Ngày giờ quay / tạo') + LineEnding
      else if (Pos('make', k) > 0) or (Pos('model', k) > 0) or (Pos('software', k) > 0) then
        Result := Result + _('Hãng, đời máy / phần mềm') + LineEnding
      else if (k = 'artist') or (k = 'author') or (k = 'comment') or (k = 'description') or (k = 'copyright') or (k = 'title') then
        Result := Result + _('Tác giả, tiêu đề, ghi chú') + LineEnding;
    end;
  finally
    sl.Free;
  end;
end;

function Dedup(const S: string): string;
var
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    sl.Text := S;
    Result := '';
    while sl.Count > 0 do
    begin
      if (sl[0] <> '') and (Pos(sl[0] + LineEnding, Result) = 0) then
        Result := Result + sl[0] + LineEnding;
      sl.Delete(0);
    end;
  finally
    sl.Free;
  end;
end;

{ dò + (Clean) ghi bản sạch – JPEG / PNG / WebP }
function DirectWalk(const FN: string; const B: TBytes; Clean: Boolean; out Outb: TBytes; out N: Integer; out Found: string): Boolean;
var
  orient, o2: Integer;
  f2: string;
begin
  Result := False;
  Outb := nil;
  N := 0;
  Found := '';
  case PrivacyKind(FN) of
    pkJpeg:
      begin
        Result := JpegWalk(B, False, 1, Outb, N, Found, orient);
        if Result and Clean then
          Result := JpegWalk(B, True, orient, Outb, N, f2, o2);
      end;
    pkPng:
      begin
        Result := PngWalk(B, False, 1, Outb, N, Found, orient);
        if Result and Clean then
          Result := PngWalk(B, True, orient, Outb, N, f2, o2);
      end;
    pkWebp:
      Result := WebpWalk(B, Clean, Outb, N, Found);
  end;
end;

function PrivacyScan(const FN: string; out Err: string): string;
var
  b, ob: TBytes;
  n: Integer;
begin
  Result := '';
  Err := '';
  if not FileExists(FN) then
  begin
    Err := _('Không thấy file: ') + FN;
    Exit;
  end;
  try
    case PrivacyKind(FN) of
      pkJpeg, pkPng, pkWebp:
        begin
          b := ReadAll(FN);
          if not DirectWalk(FN, b, False, ob, n, Result) then
            Err := _('file ảnh hỏng hoặc cấu trúc lạ – không sửa');
        end;
      pkFF:
        Result := FFTagsScan(FN, Err);
    else
      Err := _('Loại file này chưa hỗ trợ xoá dữ liệu riêng tư.');
    end;
  except
    on E: Exception do
      Err := E.Message;
  end;
  if Err <> '' then
    Result := '';
  Result := Dedup(Result);
end;

function PrivacyScan(const FN: string): string;
var
  e: string;
begin
  Result := PrivacyScan(FN, e);
end;

function PrivacyCleanDirect(const Src, Dst: string; out Err: string): Boolean;
var
  b, ob: TBytes;
  n: Integer;
  f: string;
begin
  Result := False;
  Err := '';
  try
    b := ReadAll(Src);
    Result := DirectWalk(Src, b, True, ob, n, f);
    if not Result then
    begin
      Err := _('file ảnh hỏng hoặc cấu trúc lạ – không sửa');
      Exit;
    end;
    WriteAtomic(Dst, ob, n);
  except
    on E: Exception do
    begin
      Err := E.Message;
      Result := False;
    end;
  end;
end;

function PrivacyFFArgs(const Src, Dst: string): TStringArray;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(Src));
  if (e = '.heic') or (e = '.heif') then
    // HEIC → JPG (mjpeg -q:v 2 = chất lượng cao); ảnh chính
    Result := ['-i', Src, '-map_metadata', '-1', '-frames:v', '1', '-q:v', '2', Dst]
  else if e = '.avif' then
    // AVIF ghi lại bằng AV1 chất lượng cao (crf 18); giữ mọi khung – AVIF động vẫn động
    Result := ['-i', Src, '-map', '0:v', '-map_metadata', '-1', '-c:v', 'libaom-av1', '-crf', '18', '-b:v', '0', Dst]
  else if (e = '.tif') or (e = '.tiff') then
    // TIFF: bộ ghi tiff của ffmpeg không nén mất dữ liệu
    Result := ['-i', Src, '-map_metadata', '-1', '-frames:v', '1', Dst]
  else
    // video / audio / GIF: chép nguyên luồng, bỏ metadata chung + từng luồng + chương; bỏ luồng dữ liệu (telemetry GPS)
    // và phụ đề (camera hành trình ghi toạ độ vào phụ đề)
    Result := ['-i', Src, '-map', '0', '-map', '-0:d', '-map', '-0:s', '-map_metadata', '-1', '-map_metadata:s', '-1',
      '-map_chapters', '-1', '-c', 'copy', '-fflags', '+bitexact', Dst];
end;

function PrivacyCleanFile(const Src: string; var Dst: string; Overwrite: Boolean; out Found, Err: string): Boolean;
var
  reserved: Boolean;
  tmp, serr: string;
begin
  Result := False;
  Found := '';
  Err := '';
  reserved := False;
  if not FileExists(Src) then
  begin
    Err := _('Không thấy file: ') + Src;
    Exit;
  end;
  if PrivacyKind(Src) = pkNone then
  begin
    Err := _('Loại file này chưa hỗ trợ xoá dữ liệu riêng tư.');
    Exit;
  end;
  if (not PrivacyIsDirect(Src)) and (FFmpegExe = '') then
  begin
    Err := _('Chưa có ffmpeg.');
    Exit;
  end;
  if Dst = '' then
  begin
    Dst := PrivacyReserveOut(Src);
    if Dst = '' then
    begin
      Err := _('Không ghi được file: ') + PrivacyDefaultOut(Src);
      Exit;
    end;
    reserved := True;              // file rỗng do chính hàm này tạo – lỗi thì xoá
  end
  else
  begin
    Dst := ExpandFileName(Dst);
    if DirectoryExists(Dst) and not PathIsLink(Dst) then
    begin
      Err := _('File kết quả là một thư mục: ') + Dst;
      Exit;
    end;
    if SameFileIdentity(Dst, Src) then
    begin
      Err := _('File kết quả phải khác file gốc.');
      Exit;
    end;
    if PathTaken(Dst) and not Overwrite then
    begin
      Err := _('File kết quả đã có – chọn tên khác hoặc cho phép ghi đè: ') + Dst;
      Exit;
    end;
  end;
  try
    Found := PrivacyScan(Src, serr);
    if PrivacyIsDirect(Src) then
      Result := PrivacyCleanDirect(Src, Dst, Err)
    else
    begin
      // ffmpeg ghi ra file tạm mới (cùng đuôi) cạnh đích rồi đổi tên đè – không ghi theo liên kết, không để file dở
      tmp := ReserveTempNear(Dst);
      if tmp = '' then
        Err := _('Không ghi được file: ') + Dst
      else
      begin
        Result := FFRun(PrivacyFFArgs(Src, tmp), Err);
        if Result and not ReplaceFile(tmp, Dst) then
        begin
          Result := False;
          Err := _('Không ghi được file: ') + Dst;
        end;
        if not Result then
          DeleteFile(tmp);
      end;
    end;
  finally
    if (not Result) and reserved then
      DeleteFile(Dst);
  end;
end;

end.
