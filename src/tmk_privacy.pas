unit tmk_privacy;

{ Xoá dữ liệu riêng tư trước khi chia sẻ: vị trí GPS, ngày giờ, đời máy, tác giả… (EXIF / XMP / IPTC / thẻ metadata).
  - JPEG: bỏ đoạn APP1 (Exif, XMP), APP13 (IPTC), COM ngay trên byte – KHÔNG nén lại; giữ APP0 (JFIF), APP2 (ICC màu).
    Ảnh có hướng xoay EXIF ≠ 1 → ghi lại một EXIF tối thiểu chỉ có Orientation (ảnh không bị hiện nằm ngang).
  - PNG: bỏ khối eXIf, tEXt, zTXt, iTXt, tIME – không nén lại.
  - Video / audio / ảnh khác: ffmpeg -map_metadata -1 -c copy (không nén lại); ảnh WebP / HEIC… thì ffmpeg ghi lại ảnh.
  Không phụ thuộc LCL (dùng cả ở bản dòng lệnh và MCP). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TPrivKind = (pkJpeg, pkPng, pkFF, pkNone);

{ cách xoá theo đuôi file }
function PrivacyKind(const FN: string): TPrivKind;
{ những gì tìm thấy, mỗi mục một dòng (đã dịch) – '' nếu không thấy gì đáng chú ý }
function PrivacyScan(const FN: string): string;
{ file kết quả mặc định: "ảnh (sạch).jpg" (không trùng file có sẵn) }
function PrivacyDefaultOut(const FN: string): string;
{ JPEG / PNG: xoá ngay (nhanh, không cần ffmpeg). False + Err nếu file hỏng / không đúng loại }
function PrivacyCleanDirect(const Src, Dst: string; out Err: string): Boolean;
{ tham số ffmpeg cho file loại pkFF (Dst có đuôi giống Src; ảnh lạ → ghi lại ảnh) }
function PrivacyFFArgs(const Src, Dst: string): TStringArray;
{ trọn gói (dòng lệnh, MCP): Dst = '' → PrivacyDefaultOut; không bao giờ ghi đè Src; Found = những gì đã xoá }
function PrivacyCleanFile(const Src: string; var Dst: string; out Found, Err: string): Boolean;

implementation

uses
  StrUtils, tmk_sys, tmk_i18n, tmk_tools, tmk_media;

function PrivacyKind(const FN: string): TPrivKind;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(FN));
  if (e = '.jpg') or (e = '.jpeg') or (e = '.jfif') then
    Result := pkJpeg
  else if e = '.png' then
    Result := pkPng
  else if Pos(' ' + e + ' ', ' .mp4 .m4v .mov .mkv .webm .avi .3gp .mts .m2ts .mp3 .m4a .aac .flac .wav .ogg .opus .wma .webp .heic .heif .avif .tif .tiff .gif ') > 0 then
    Result := pkFF
  else
    Result := pkNone;
end;

function PrivacyDefaultOut(const FN: string): string;
var
  base, ext: string;
  n: Integer;
begin
  ext := ExtractFileExt(FN);
  if Pos(' ' + LowerCase(ext) + ' ', ' .heic .heif ') > 0 then
    ext := '.jpg';   // HEIC: ffmpeg không ghi lại HEIC → JPG chất lượng cao
  base := ChangeFileExt(FN, '') + ' (' + _('sạch') + ')';
  Result := base + ext;
  n := 2;
  while FileExists(Result) do
  begin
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

procedure WriteAll(const FN: string; const B: TBytes; N: Integer);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(FN, fmCreate);
  try
    if N > 0 then
      fs.WriteBuffer(B[0], N);
  finally
    fs.Free;
  end;
end;

{ ───────── JPEG ───────── }

{ trong khối Exif (bắt đầu bằng "Exif\0\0"): có thẻ GPS (0x8825) ở IFD0? hướng xoay (0x0112)? }
procedure ExifInfo(const B: TBytes; P, Len: Integer; out HasGps, HasDate, HasCam: Boolean; out Orient: Integer);
var
  t, le, n, i, e, tag, typ: Integer;

  function U16(O: Integer): Integer;
  begin
    if (O < t) or (O + 1 >= P + Len) then
      Exit(0);
    if le = 1 then Result := B[O] or (B[O + 1] shl 8) else Result := (B[O] shl 8) or B[O + 1];
  end;

  function U32(O: Integer): Int64;
  begin
    if (O < t) or (O + 3 >= P + Len) then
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
  t := P + 6;                    // đầu TIFF
  if Len < 14 then
    Exit;
  if (B[t] = Ord('I')) and (B[t + 1] = Ord('I')) then le := 1
  else if (B[t] = Ord('M')) and (B[t + 1] = Ord('M')) then le := 0
  else Exit;
  e := t + U32(t + 4);           // IFD0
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
end;

function JpegScan(const B: TBytes; out Orient: Integer; out Found: string): Boolean;
var
  p, len: Integer;
  m: Byte;
  gps, dt, cam: Boolean;
begin
  Found := '';
  Orient := 1;
  Result := (Length(B) > 4) and (B[0] = $FF) and (B[1] = $D8);
  if not Result then
    Exit;
  p := 2;
  while p + 4 <= Length(B) do
  begin
    if B[p] <> $FF then
      Break;
    m := B[p + 1];
    if (m = $D9) or (m = $DA) then
      Break;                       // hết phần đầu (SOS / EOI)
    len := (B[p + 2] shl 8) or B[p + 3];
    if (len < 2) or (p + 2 + len > Length(B)) then
      Break;
    if (m = $E1) and (len > 8) and (B[p + 4] = Ord('E')) and (B[p + 5] = Ord('x')) and (B[p + 6] = Ord('i')) and (B[p + 7] = Ord('f')) then
    begin
      ExifInfo(B, p + 4, len - 2, gps, dt, cam, Orient);
      if gps then Found := Found + _('Vị trí GPS (toạ độ nơi chụp)') + LineEnding;
      if dt then Found := Found + _('Ngày giờ chụp') + LineEnding;
      if cam then Found := Found + _('Hãng, đời máy chụp') + LineEnding;
      if not (gps or dt or cam) then Found := Found + _('Thông tin EXIF') + LineEnding;
    end
    else if m = $E1 then
      Found := Found + _('Thông tin XMP (phần mềm, tác giả…)') + LineEnding
    else if m = $ED then
      Found := Found + _('Thông tin IPTC (tác giả, bản quyền, địa điểm…)') + LineEnding
    else if m = $FE then
      Found := Found + _('Ghi chú trong file') + LineEnding;
    p := p + 2 + len;
  end;
end;

function JpegClean(const B: TBytes; Orient: Integer; out Outb: TBytes; out N: Integer): Boolean;
const
  // EXIF tối thiểu (little-endian): IFD0 một thẻ Orientation
  MINI: array[0..35] of Byte = ($FF, $E1, 0, 34, Ord('E'), Ord('x'), Ord('i'), Ord('f'), 0, 0,
    Ord('I'), Ord('I'), $2A, 0, 8, 0, 0, 0,         // đầu TIFF, IFD0 ở byte 8
    1, 0,                                           // 1 thẻ
    $12, $01, 3, 0, 1, 0, 0, 0, 1, 0, 0, 0,         // Orientation, SHORT, 1, giá trị (byte 28)
    0, 0, 0, 0);                                    // hết IFD
var
  p, len, startSos: Integer;
  m: Byte;
  wroteMini: Boolean;

  procedure Put(const Src: TBytes; From, Cnt: Integer);
  begin
    if Cnt <= 0 then
      Exit;
    Move(Src[From], Outb[N], Cnt);
    Inc(N, Cnt);
  end;

  procedure PutMini;
  var
    k: Integer;
  begin
    if wroteMini or (Orient <= 1) or (Orient > 8) then
      Exit;
    for k := 0 to High(MINI) do
      Outb[N + k] := MINI[k];
    Outb[N + 28] := Orient;        // giá trị thẻ (SHORT, 2 byte đầu của ô giá trị)
    Inc(N, Length(MINI));
    wroteMini := True;
  end;

begin
  Result := False;
  N := 0;
  SetLength(Outb, Length(B) + 64);
  if (Length(B) < 4) or (B[0] <> $FF) or (B[1] <> $D8) then
    Exit;
  Outb[0] := $FF;
  Outb[1] := $D8;
  N := 2;
  wroteMini := False;
  p := 2;
  startSos := -1;
  while p + 4 <= Length(B) do
  begin
    if B[p] <> $FF then
      Exit;                        // cấu trúc lạ → không đụng (trả lỗi)
    m := B[p + 1];
    if (m = $DA) or (m = $D9) then
    begin
      startSos := p;
      Break;
    end;
    len := (B[p + 2] shl 8) or B[p + 3];
    if (len < 2) or (p + 2 + len > Length(B)) then
      Exit;
    if (m = $E1) or (m = $ED) or (m = $FE) then
    begin
      // bỏ Exif / XMP / IPTC / ghi chú
    end
    else
    begin
      Put(B, p, 2 + len);
      if m = $E0 then
        PutMini;                   // ngay sau JFIF
    end;
    p := p + 2 + len;
  end;
  if startSos < 0 then
    Exit;
  PutMini;                         // không có APP0
  Put(B, startSos, Length(B) - startSos);
  Result := True;
end;

{ ───────── PNG ───────── }

function PngWalk(const B: TBytes; Clean: Boolean; out Outb: TBytes; out N: Integer; out Found: string): Boolean;
var
  p: Integer;
  len: Int64;
  typ: string;
  drop: Boolean;
begin
  Result := False;
  Found := '';
  N := 0;
  Outb := nil;
  if (Length(B) < 8) or (B[0] <> $89) or (B[1] <> Ord('P')) or (B[2] <> Ord('N')) or (B[3] <> Ord('G')) then
    Exit;
  if Clean then
  begin
    SetLength(Outb, Length(B));
    Move(B[0], Outb[0], 8);
    N := 8;
  end;
  p := 8;
  while p + 12 <= Length(B) do
  begin
    len := (Int64(B[p]) shl 24) or (B[p + 1] shl 16) or (B[p + 2] shl 8) or B[p + 3];
    if (len < 0) or (len > Length(B) - p - 12) then
      Exit;
    typ := Chr(B[p + 4]) + Chr(B[p + 5]) + Chr(B[p + 6]) + Chr(B[p + 7]);
    drop := (typ = 'eXIf') or (typ = 'tEXt') or (typ = 'zTXt') or (typ = 'iTXt') or (typ = 'tIME');
    if typ = 'eXIf' then
      Found := Found + _('Thông tin EXIF') + LineEnding
    else if drop and (typ <> 'tIME') then
      Found := Found + Format(_('Chữ kèm trong ảnh (%s)'), [typ]) + LineEnding;
    if Clean and not drop then
    begin
      Move(B[p], Outb[N], 12 + len);
      Inc(N, 12 + len);
    end;
    p := p + 12 + len;
    if typ = 'IEND' then
      Break;
  end;
  Result := True;
end;

{ ───────── ffmpeg ───────── }

function FFTagsScan(const FN: string): string;
var
  o, l, k: string;
  sl: TStringList;
  i: Integer;
begin
  Result := '';
  if FFprobeExe = '' then
    Exit;
  if RunCapture(FFprobeExe, ['-v', 'error', '-show_entries', 'format_tags:stream_tags', '-of', 'default=nw=0', FN], o, 30000) <> 0 then
    Exit;
  sl := TStringList.Create;
  try
    sl.Text := o;
    for i := 0 to sl.Count - 1 do
    begin
      l := LowerCase(sl[i]);
      if not AnsiStartsStr('tag:', l) then
        Continue;
      k := Copy(l, 5, Pos('=', l) - 5);
      if (Pos('location', k) > 0) or (Pos('gps', k) > 0) or (Pos('xyz', k) > 0) then
        Result := Result + _('Vị trí GPS (toạ độ nơi quay)') + LineEnding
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
    sl.Duplicates := dupIgnore;
    sl.Sorted := False;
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

function PrivacyScan(const FN: string): string;
var
  b, ob: TBytes;
  orient, n: Integer;
begin
  Result := '';
  try
    case PrivacyKind(FN) of
      pkJpeg:
        begin
          b := ReadAll(FN);
          JpegScan(b, orient, Result);
        end;
      pkPng:
        begin
          b := ReadAll(FN);
          PngWalk(b, False, ob, n, Result);
        end;
      pkFF:
        Result := FFTagsScan(FN);
    end;
  except
    Result := '';
  end;
  Result := Dedup(Result);
end;

function PrivacyCleanDirect(const Src, Dst: string; out Err: string): Boolean;
var
  b, ob: TBytes;
  n, orient: Integer;
  f: string;
begin
  Result := False;
  Err := '';
  try
    b := ReadAll(Src);
    case PrivacyKind(Src) of
      pkJpeg:
        begin
          JpegScan(b, orient, f);
          Result := JpegClean(b, orient, ob, n);
        end;
      pkPng:
        Result := PngWalk(b, True, ob, n, f);
    end;
    if not Result then
    begin
      Err := _('file ảnh hỏng hoặc cấu trúc lạ – không sửa');
      Exit;
    end;
    WriteAll(Dst, ob, n);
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
  if Pos(' ' + e + ' ', ' .webp .heic .heif .avif .tif .tiff ') > 0 then
    // ảnh: ghi lại (ffmpeg không chép nguyên khối ảnh các định dạng này)
    Result := ['-i', Src, '-map_metadata', '-1', '-frames:v', '1', '-q:v', '2', Dst]
  else
    // video / audio: chép nguyên luồng, bỏ metadata chung + từng luồng + chương
    Result := ['-i', Src, '-map', '0', '-map_metadata', '-1', '-map_metadata:s', '-1', '-map_chapters', '-1',
      '-c', 'copy', '-fflags', '+bitexact', Dst];
end;

function PrivacyCleanFile(const Src: string; var Dst: string; out Found, Err: string): Boolean;
begin
  Result := False;
  Found := '';
  Err := '';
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
  if Dst = '' then
    Dst := PrivacyDefaultOut(Src);
  if SameText(ExpandFileName(Dst), ExpandFileName(Src)) then
  begin
    Err := _('File kết quả phải khác file gốc.');
    Exit;
  end;
  Found := PrivacyScan(Src);
  if PrivacyKind(Src) in [pkJpeg, pkPng] then
    Result := PrivacyCleanDirect(Src, Dst, Err)
  else if FFmpegExe = '' then
    Err := _('Chưa có ffmpeg.')
  else
    Result := FFRun(PrivacyFFArgs(Src, Dst), Err);
  if (not Result) and FileExists(Dst) then
    DeleteFile(Dst);
end;

end.
