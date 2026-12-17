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

implementation

uses
  SysUtils, tmk_i18n;

const
  { project / lời karaoke trước, vì .mid, .kar, .ass… không phải "audio" hay "video" thông thường }
  EXT_KAR = '.kar .mid .midi .kfn .ksc .lrc .ass .ssa .cdg';
  EXT_VID = '.mp4 .mov .mkv .avi .webm .m4v .wmv .flv .ts .mts .m2ts .3gp .edl .xml .fcpxml .otio .prproj .tmkv';
  EXT_AUD = '.mp3 .wav .flac .m4a .aac .ogg .opus .wma .aif .aiff .amr';
  EXT_PIX = '.jpg .jpeg .png .gif .webp .heic .heif .avif .bmp .tif .tiff .ico .svg .cr2 .cr3 .nef .arw .dng .orf .rw2 .raf';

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
    mdKar: Result := _('Tách giọng, tự canh lời từng chữ, xuất MP4 karaoke. Mở file Aegisub, Sayatoo, KaraFun, KAR / MIDI.');
    mdAud: Result := _('Cắt, ghép, giảm ồn, chuẩn hóa âm lượng, đổi tốc độ và tông, chuyển định dạng hàng loạt.');
    mdPix: Result := _('Mở ảnh tức thì, cắt, xoay, chỉnh màu, chèn chữ, đổi định dạng và kích thước hàng loạt.');
  end;
end;

function InList(const Ext, List: string): Boolean;
begin
  Result := (Ext <> '') and (Pos(' ' + Ext + ' ', ' ' + List + ' ') > 0);
end;

function ModeOfFile(const FileName: string; out M: TMode): Boolean;
var
  ext: string;
begin
  Result := True;
  ext := LowerCase(ExtractFileExt(FileName));
  if InList(ext, EXT_KAR) then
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
