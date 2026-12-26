{ tMediaKit – 4 chế độ (tVid · tKar · tAud · tPix): tên, mô tả, biểu tượng và nhận chế độ theo đuôi file.
  Không phụ thuộc LCL – dùng chung cho bản giao diện và tMediaKit-cli (--detect). }
unit tmk_modes;

{$mode objfpc}{$H+}

interface

type
  TMode = (mdVid, mdKar, mdAud, mdPix);

const
  MODE_KEYS: array[TMode] of string = ('tvid', 'tkar', 'taud', 'tpix');
  MODE_NAMES: array[TMode] of string = ('tVid', 'tKar', 'tAud', 'tPix');
  { biểu tượng Lucide (scripts/gen_assets.py, màu D + B) }
  MODE_ICONS: array[TMode] of string = ('film', 'mic-vocal', 'audio-waveform', 'image');

{ "Dựng video", "Làm karaoke"… (đã dịch) }
function ModeTitle(M: TMode): string;
{ một câu mô tả ngắn (đã dịch) }
function ModeDesc(M: TMode): string;
{ chế độ hợp với file; False nếu không nhận ra đuôi file }
function ModeOfFile(const FileName: string; out M: TMode): Boolean;
{ 'tvid' → mdVid; False nếu sai tên }
function ModeOfKey(const Key: string; out M: TMode): Boolean;

type
  { loại file theo đuôi (và tên – draft_content.json của CapCut) – dùng để các chế độ nhận file kéo thả }
  TFileKind = (fkUnknown, fkVideo, fkAudio, fkImage, fkLyrics, fkSubtitle, fkMidi, fkKarProject, fkVidProject);

function FileKindOf(const FileName: string): TFileKind;

implementation

uses
  SysUtils, Classes, Math, zipper, tmk_i18n;

{ gói .zip có file .cdg (MP3+G karaoke) không – chỉ đọc danh mục, không giải nén }
function ZipHasCdg(const FN: string): Boolean;
var
  uz: TUnZipper;
  i: Integer;
begin
  Result := False;
  uz := TUnZipper.Create;
  try
    try
      uz.FileName := FN;
      uz.Examine;
      for i := 0 to uz.Entries.Count - 1 do
        if SameText(ExtractFileExt(uz.Entries[i].ArchiveFileName), '.cdg') then
          Exit(True);
    except
      Result := False;
    end;
  finally
    uz.Free;
  end;
end;

const
  { project / lời karaoke trước, vì .mid, .kar, .ass… không phải "audio" hay "video" thông thường }
  EXT_KAR = '.kar .mid .midi .kfn .kbp .ksc .lrc .ass .ssa .cdg .tmkk .txt .srt';
  EXT_VID = '.mp4 .mov .mkv .avi .webm .m4v .wmv .flv .ts .mts .m2ts .3gp .3g2 .mpg .mpeg .vob .mxf .ogv .f4v .asf .rm .rmvb ' +
    '.divx .dv .edl .xml .fcpxml .fcpxmld .otio .prproj .veg .tmkv';
  EXT_AUD = '.mp3 .wav .flac .m4a .aac .ogg .oga .opus .wma .aif .aiff .amr .ac3 .eac3 .dts .mka .mp2 .ape .wv .m4b .caf .au';
  EXT_PIX = '.jpg .jpeg .jfif .png .gif .webp .heic .heif .avif .jxl .bmp .tif .tiff .ico .svg .tga .ppm .pgm .pcx .dds ' +
    '.cr2 .cr3 .nef .arw .dng .orf .rw2 .raf';
  EXT_VIDPROJ = '.edl .xml .fcpxml .fcpxmld .otio .prproj .veg .tmkv';
  EXT_LYR = '.lrc .txt .ksc .kfn .kbp .cdg';
  EXT_SUB = '.srt .ass .ssa';
  EXT_MIDI = '.kar .mid .midi';

function ModeTitle(M: TMode): string;
begin
  case M of
    mdVid: Result := _('Dựng video');
    mdKar: Result := _('Làm karaoke');
    mdAud: Result := _('Sửa audio');
    mdPix: Result := _('Xem & sửa ảnh');
  end;
end;

function ModeDesc(M: TMode): string;
begin
  case M of
    mdVid: Result := _('Cắt ghép nhiều track, chữ, phụ đề tự động, xuất cho TikTok / YouTube. Mở project Premiere, DaVinci, CapCut.');
    mdKar: Result := _('Tách giọng, tự canh lời từng chữ, xuất MP4 karaoke. Mở file KaraFun, KAR / MIDI, Aegisub, Sayatoo, Karaoke Builder, CD+G.');
    mdAud: Result := _('Cắt, ghép, giảm ồn, chuẩn hóa âm lượng, đổi tốc độ và tông, chuyển định dạng hàng loạt.');
    mdPix: Result := _('Mở ảnh tức thì, cắt, xoay, chỉnh màu, bộ lọc, viền, đổi định dạng và kích thước hàng loạt.');
  end;
end;

function InList(const Ext, List: string): Boolean;
begin
  Result := (Ext <> '') and (Pos(' ' + Ext + ' ', ' ' + List + ' ') > 0);
end;

function FileKindOf(const FileName: string): TFileKind;
var
  ext, nm: string;
begin
  ext := LowerCase(ExtractFileExt(FileName));
  nm := LowerCase(ExtractFileName(FileName));
  if (nm = 'draft_content.json') or (nm = 'draft_info.json') then   {noi18n}
    Result := fkVidProject
  else if InList(ext, EXT_VIDPROJ) then
    Result := fkVidProject
  else if ext = '.tmkk' then
    Result := fkKarProject
  else if InList(ext, EXT_MIDI) then
    Result := fkMidi
  else if InList(ext, EXT_SUB) then
    Result := fkSubtitle
  else if InList(ext, EXT_LYR) or ((ext = '.zip') and ZipHasCdg(FileName)) then
    Result := fkLyrics
  else if InList(ext, EXT_VID) then
    Result := fkVideo
  else if InList(ext, EXT_AUD) then
    Result := fkAudio
  else if InList(ext, EXT_PIX) then
    Result := fkImage
  else
    Result := fkUnknown;
end;

{ .xml / .txt là đuôi rất chung (cấu hình, ghi chú, nhật ký…) – xem 4 KB đầu: .xml phải là project dựng (xmeml của
  Premiere / DaVinci / FCP 7 hoặc fcpxml), .txt phải là chữ (không có byte 0, ≤ 2 MB). File không đọc được (đường dẫn
  tương đối khi lọc theo tên, ổ mạng…) → theo đuôi như trước }
function ContentFits(const FileName, Ext: string): Boolean;
var
  fs: TFileStream;
  buf: string;
  n: Integer;
begin
  Result := True;
  if (Ext <> '.xml') and (Ext <> '.txt') then
    Exit;
  try
    fs := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  except
    Exit;
  end;
  try
    try
      if (Ext = '.txt') and (fs.Size > 2 * 1024 * 1024) then
        Exit(False);
      SetLength(buf, 4096);
      n := fs.Read(buf[1], Length(buf));
      SetLength(buf, Max(n, 0));
      if (Copy(buf, 1, 2) = #$FF#$FE) or (Copy(buf, 1, 2) = #$FE#$FF) then
        Result := True   // UTF-16 có BOM (lời karaoke xuất từ Notepad cũ) – byte 0 là bình thường
      else if Ext = '.txt' then
        Result := Pos(#0, buf) = 0
      else
        Result := (Pos('<xmeml', buf) > 0) or (Pos('<fcpxml', buf) > 0);
    except
      Result := True;
    end;
  finally
    fs.Free;
  end;
end;

function ModeOfFile(const FileName: string; out M: TMode): Boolean;
var
  ext: string;
begin
  Result := True;
  ext := LowerCase(ExtractFileExt(FileName));
  if not ContentFits(FileName, ext) then
  begin
    M := mdVid;
    Exit(False);
  end;
  if FileKindOf(FileName) = fkVidProject then
    M := mdVid
  else if InList(ext, EXT_KAR) or ((ext = '.zip') and ZipHasCdg(FileName)) then
    M := mdKar
  else if InList(ext, EXT_VID) then
    M := mdVid
  else if InList(ext, EXT_AUD) then
    M := mdAud
  else if InList(ext, EXT_PIX) then
    M := mdPix
  else
  begin
    M := mdVid;
    Result := False;
  end;
end;

function ModeOfKey(const Key: string; out M: TMode): Boolean;
var
  i: TMode;
begin
  for i := Low(TMode) to High(TMode) do
    if SameText(Key, MODE_KEYS[i]) then
    begin
      M := i;
      Exit(True);
    end;
  M := mdVid;
  Result := False;
end;

end.
