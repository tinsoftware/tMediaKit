{ tMediaKit – tVid · lõi dựng video (không phụ thuộc LCL):
  - Project: một track hình (clip video / ảnh nối tiếp, mỗi clip có điểm vào / ra, tốc độ, âm lượng, chuyển cảnh vào clip,
    chỉnh sáng / tương phản / màu, xoay, lật, zoom chậm cho ảnh), track lớp phủ (logo, hình trong hình), track chữ (màu, nền,
    hiệu ứng), track phụ đề, track âm thanh (lồng tiếng, hiệu ứng – đặt ở thời điểm bất kỳ, fade), một nhạc nền (lặp, âm lượng
    riêng, fade, tự giảm khi có tiếng); khung 16:9 / 9:16 / 1:1 / 4:5, nền mờ hoặc viền đen khi clip lệch tỉ lệ;
    độ phân giải 720p – 4K, 24 – 60 khung/giây; xuất MP4, GIF, MP3.
  - Lưu / mở project .tmkv (JSON); nhập EDL (CMX 3600 – Premiere, DaVinci Resolve, Vegas xuất được).
  - Dựng lệnh ffmpeg xuất video: mỗi clip cắt + đổi tốc độ + đưa về khung → nối (concat) → chữ & phụ đề (ASS) → trộn nhạc nền.
  - Phụ đề tự động: whisper.cpp trên tiếng của cả timeline → SRT → track phụ đề; song ngữ: Text2 (bản dịch tiếng Anh,
    ghép theo thời gian – PairBilingual), ASS kiểu Sub2 nhỏ hơn, SRT 2 dòng.
  - Công cụ video: chống rung (clip trỏ sang bản chống rung, giữ OrigSrc để bỏ), bỏ khoảng lặng / tiếng đệm (ParseSilences,
    KeepParts, ReplaceClipParts), sửa bằng bản chữ (TCutItem, CutItemsRemoves), dời chữ / phụ đề / lớp phủ theo phần đã cắt
    (CutsOnTimeline, ShiftAfterCuts), ảnh tổng hợp khung hình (ContactSheetArgs), gợi ý ảnh bìa (CoverArgs). }
unit tmk_vidcore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TVidClip = record
    Src: string;
    IsImage: Boolean;
    SrcDur: Double;        // thời lượng file gốc (ảnh: 0)
    InT, OutT: Double;     // đoạn dùng trong file gốc (giây)
    Speed: Double;         // 0.25 .. 4
    Vol: Double;           // 0 .. 2 (1 = giữ nguyên)
    HasAudio: Boolean;
    Trans: string;         // chuyển cảnh từ clip trước vào clip này (tên xfade của ffmpeg; '' = cắt thẳng)
    TransDur: Double;      // giây
    Bright, Contrast, Sat: Double;   // eq: -1..1 (0), 0..3 (1), 0..3 (1)
    Rotate: Integer;       // 0 / 90 / 180 / 270
    FlipH: Boolean;
    Zoom: Boolean;         // ảnh: zoom chậm (Ken Burns)
    { chống rung: Src là bản đã chống rung (chỉ đoạn quanh InT..OutT); OrigSrc = file gốc, OrigDur = thời lượng file gốc,
      StabOff = giây đầu bản chống rung ứng với file gốc (InT gốc = InT + StabOff) – '' = chưa chống rung }
    OrigSrc: string;
    OrigDur, StabOff: Double;
  end;
  TVidClips = array of TVidClip;

  { âm thanh đặt trên timeline (lồng tiếng, hiệu ứng) }
  TVidAudio = record
    Src: string;
    At: Double;            // bắt đầu trên timeline
    InT, OutT: Double;     // đoạn dùng trong file
    Vol: Double;
    Fade: Boolean;         // fade vào / ra 0,5 giây
  end;
  TVidAudios = array of TVidAudio;

  { lớp phủ: logo / ảnh / video nhỏ đè lên hình }
  TVidOverlay = record
    Src: string;
    IsImage: Boolean;
    T0, T1: Double;        // trên timeline
    InT: Double;           // video: bắt đầu trong file
    X, Y: Double;          // tâm, tỉ lệ 0..1 của khung
    W: Double;             // bề rộng, tỉ lệ khung (1 = phủ hết bề ngang)
  end;
  TVidOverlays = array of TVidOverlay;

  TTextPos = (tpBottom, tpCenter, tpTop);

  TVidText = record
    Text: string;
    T0, T1: Double;        // giây trên timeline
    Pos: TTextPos;
    Size: Integer;         // cỡ chữ ở khung cao 1080
    Color: string;         // '#RRGGBB'
    Box: Boolean;          // nền tối sau chữ
    Anim: Integer;         // 0 không, 1 mờ dần, 2 bật lên
    Text2: string;         // phụ đề song ngữ: dòng thứ hai (bản dịch tiếng Anh) – chữ nhỏ hơn, dưới dòng gốc; '' = không có
  end;
  TVidTexts = array of TVidText;

  TVidProject = record
    Clips: TVidClips;
    Texts: TVidTexts;
    Subs: TVidTexts;
    Overlays: TVidOverlays;
    Audios: TVidAudios;
    Music: string;
    MusicVol: Double;
    MusicFade: Boolean;    // nhạc nền fade vào 1 giây, fade ra 2 giây
    Duck: Boolean;         // nhạc nền tự nhỏ lại khi có tiếng nói / âm thanh clip
    Aspect: string;        // '16:9' | '9:16' | '1:1' | '4:5'
    BlurBg: Boolean;
    Res: Integer;          // cạnh ngắn của khung: 720 / 1080 / 1440 / 2160
    Fps: Integer;          // 24 / 25 / 30 / 60
  end;

  TExportFmt = (efMp4, efGif, efMp3, efWav16k);

  { đoạn thời gian (giây) – khoảng lặng, tiếng đệm, phần giữ lại }
  TTimeRange = record
    A, B: Double;
  end;
  TTimeRanges = array of TTimeRange;

  { sửa bằng bản chữ: một từ (hoặc một khoảng lặng dài) – A..B tính từ điểm vào của clip (giây trong file) }
  TCutItem = record
    Text: string;
    A, B: Double;
    Gap: Boolean;          // khoảng lặng dài giữa hai từ (không phải từ)
    Cut: Boolean;          // đánh dấu bỏ
  end;
  TCutItems = array of TCutItem;

const
  ASPECTS: array[0..3] of string = ('16:9', '9:16', '1:1', '4:5');
  IMAGE_SEC = 4;           // ảnh thêm vào timeline dài mặc định 4 giây
  { chuyển cảnh: tên xfade của ffmpeg }
  TRANS_NAMES: array[0..11] of string = ('', 'fade', 'dissolve', 'fadeblack', 'fadewhite', 'slideleft', 'slideright',
    'wipeleft', 'wipeup', 'circleopen', 'vertopen', 'pixelize');

function NewClip: TVidClip;
{ thời lượng chuyển cảnh thật vào clip Idx (0 nếu không có; không quá nửa clip trước / clip này) }
function TransEff(const P: TVidProject; Idx: Integer): Double;
{ chuỗi lọc hình riêng của clip (xoay, lật, màu) – dùng cả cho ảnh xem trước; '' nếu không có }
function ClipVf(const C: TVidClip): string;
procedure AddOverlay(var P: TVidProject; const O: TVidOverlay);
procedure DeleteOverlay(var P: TVidProject; Idx: Integer);
procedure AddAudio(var P: TVidProject; const A: TVidAudio);
procedure DeleteAudio(var P: TVidProject; Idx: Integer);
function AudioLen(const A: TVidAudio): Double;
procedure OutSizeRes(const Aspect: string; Res: Integer; Small: Boolean; out W, H: Integer);
function ExportArgsEx(const P: TVidProject; const Dst, AssFile, FontDir: string; Small, Gpu: Boolean; Fmt: TExportFmt;
  FromT, Len: Double): TStringArray;

function NewProject: TVidProject;
function ClipLen(const C: TVidClip): Double;
function ClipStart(const P: TVidProject; Idx: Integer): Double;
function ProjDur(const P: TVidProject): Double;
{ clip chứa thời điểm T trên timeline (-1 nếu ngoài) + thời điểm tương ứng trong file gốc }
function ClipAt(const P: TVidProject; T: Double; out SrcT: Double): Integer;
procedure AddClip(var P: TVidProject; const C: TVidClip);
{ tách clip tại thời điểm T trên timeline; False nếu T sát mép clip }
function SplitAt(var P: TVidProject; T: Double): Boolean;
procedure DeleteClip(var P: TVidProject; Idx: Integer);
{ chèn bản sao clip Idx ngay sau nó }
procedure DuplicateClip(var P: TVidProject; Idx: Integer);
procedure MoveClip(var P: TVidProject; Idx, Delta: Integer);
procedure AddText(var Arr: TVidTexts; const Txt: string; T0, T1: Double; APos: TTextPos);
procedure DeleteText(var Arr: TVidTexts; Idx: Integer);
procedure OutSize(const Aspect: string; Small: Boolean; out W, H: Integer);

function SaveProject(const FN: string; const P: TVidProject): Boolean;
function LoadProject(const FN: string; out P: TVidProject; out Err: string): Boolean;
{ EDL CMX 3600: sự kiện V + "* FROM CLIP NAME:"; file nguồn tìm cạnh file EDL; Fps của timecode }
function ImportEdl(const FN: string; Fps: Double; out P: TVidProject; out Missing: string): Boolean;

{ ghi chữ + phụ đề thành ASS (khung W × H) }
function SaveTextsAss(const FN: string; const P: TVidProject; W, H: Integer): Boolean;
{ tham số ffmpeg xuất cả timeline (hoặc đoạn FromT..FromT+Len khi Len > 0). FontDir: thư mục phông cho chữ;
  Gpu: h264_nvenc thay libx264; AudioOnly: chỉ xuất tiếng WAV 16 kHz mono (cho nhận dạng giọng nói) }
function ExportArgs(const P: TVidProject; const Dst, AssFile, FontDir: string; Small, Gpu, AudioOnly: Boolean;
  FromT, Len: Double): TStringArray;
{ đọc SRT → chữ (phụ đề) }
function ParseSrtTexts(const FN: string): TVidTexts;
function DotFS: TFormatSettings;

{ ───── phụ đề song ngữ ───── }
{ ghép bản dịch En vào Text2 của Subs theo thời gian: mỗi đoạn dịch về đoạn gốc chồng lên nó nhiều nhất (không chồng thì
  đoạn gần nhất trong 1 giây); nhiều đoạn dịch cùng một đoạn gốc thì nối lại. Trả về số dòng gốc có bản dịch }
function PairBilingual(var Subs: TVidTexts; const En: TVidTexts): Integer;
{ ghi phụ đề SRT (dòng gốc + dòng thứ hai nếu có) }
function SaveSubsSrt(const FN: string; const Subs: TVidTexts): Boolean;

{ ───── bỏ khoảng lặng / tiếng đệm ───── }
{ đọc "silence_start: X" / "silence_end: Y" của bộ lọc silencedetect; Len = độ dài đoạn đã đo (khoảng lặng chưa kết thúc) }
function ParseSilences(const Log: string; Len: Double): TTimeRanges;
{ phần giữ lại của đoạn InT..OutT sau khi bỏ các đoạn Removes (cùng hệ thời gian); phần ngắn hơn MinKeep bỏ luôn }
function KeepParts(InT, OutT: Double; const Removes: TTimeRanges; MinKeep: Double): TTimeRanges;
{ thay clip Idx bằng các clip con (cùng file, cùng chỉnh) theo Parts (thời gian trong file gốc); chuyển cảnh giữ ở clip đầu }
procedure ReplaceClipParts(var P: TVidProject; Idx: Integer; const Parts: TTimeRanges);

{ ───── sửa bằng bản chữ / dời chữ theo phần đã cắt ───── }
{ sắp theo thời gian rồi nối các đoạn chồng nhau hoặc cách nhau dưới MaxGap }
function MergeRanges(const R: TTimeRanges; MaxGap: Double): TTimeRanges;
{ chèn khoảng lặng dài từ MinGap giây (giữa hai từ, trước từ đầu, sau từ cuối – Len = độ dài đoạn) vào danh sách từ }
function AddGapItems(const W: TCutItems; Len, MinGap: Double): TCutItems;
{ các đoạn cần bỏ (cùng hệ thời gian với It): mỗi dãy mục liền nhau đã đánh dấu thành một đoạn; mép là từ thì chừa thêm
  Pad (lấy cả hơi đầu / cuối từ), mép là khoảng lặng thì chừa lại Breath cho tự nhiên (trừ đầu / cuối đoạn); rồi nối các
  đoạn cách nhau dưới MergeGap }
function CutItemsRemoves(const It: TCutItems; Len, Pad, Breath, MergeGap: Double): TTimeRanges;
{ các đoạn trên timeline sẽ mất khi thay clip Idx bằng Parts (thời gian trong file) – gọi TRƯỚC ReplaceClipParts }
function CutsOnTimeline(const P: TVidProject; Idx: Integer; const Parts: TTimeRanges): TTimeRanges;
{ thời điểm T của timeline cũ trên timeline mới sau khi bỏ Cuts (đã nối, sắp xếp); T rơi vào đoạn bỏ → đầu đoạn đó }
function MapAfterCuts(T: Double; const Cuts: TTimeRanges): Double;
{ dời chữ, phụ đề, lớp phủ, âm thanh đặt trên timeline theo các đoạn đã bỏ (thời gian timeline cũ): mục phía sau lùi lên,
  mục chồng lên đoạn bỏ thì ngắn lại, mục nằm trọn trong đoạn bỏ thì xoá; âm thanh chồng qua đoạn bỏ được tách thành nhiều
  mục (bỏ phần trong đoạn bỏ cho khớp hình), nhạc nền giữ nguyên. Trả về số mục đã dời / sửa / xoá.
  Chỉ đúng khi không có chuyển cảnh đổi độ dài – cắt clip thì dùng ReplaceClipPartsShift }
function ShiftAfterCuts(var P: TVidProject; const Cuts: TTimeRanges): Integer;
{ thay clip Idx bằng Parts (ReplaceClipParts) rồi dời chữ / phụ đề / lớp phủ / âm thanh theo timeline mới – tính đúng cả khi
  chuyển cảnh vào / ra clip ngắn lại (đoạn đầu / cuối ngắn hơn chuyển cảnh): ánh xạ từ ClipStart trước và sau khi thay.
  Âm thanh chồng qua đoạn bỏ bị tách thành nhiều mục (bỏ phần nằm trong đoạn bỏ). Trả về số mục đã dời / sửa / xoá }
function ReplaceClipPartsShift(var P: TVidProject; Idx: Integer; const Parts: TTimeRanges): Integer;

{ ───── chống rung ───── }
{ khoảng làm bản chống rung quanh đoạn InT..OutT của file dài Dur: file ≤ 3 phút → cả file (kéo dài clip thoải mái),
  dài hơn → thêm 10 giây mỗi bên; Dur ≤ 0 (chưa biết) → thêm 10 giây mỗi bên }
procedure StabRange(InT, OutT, Dur: Double; out A, B: Double);
{ đổi clip sang bản chống rung Stab (đoạn StabFrom.. của file gốc); Dur = thời lượng bản chống rung }
procedure ApplyStab(var C: TVidClip; const Stab: string; StabFrom, Dur: Double);
{ trở lại file gốc }
procedure RevertStab(var C: TVidClip);

{ ───── ảnh tổng hợp khung hình / ảnh bìa ───── }
{ phông cho chữ trên ảnh (drawtext): phông nhúng trong app, không có thì phông hệ thống; '' nếu không tìm thấy }
function SheetFontFile: string;
{ "1:02:03" / "2:05" }
function HmsStr(T: Double): string;
{ tham số ffmpeg: lưới Cols × Rows khung hình cách đều (mỗi khung có mốc thời gian) + dòng đầu (chữ trong file HeaderF).
  FontF / HeaderF đã qua FilterPath; FontF = '' → không có chữ }
function ContactSheetArgs(const Src, Dst, FontF, HeaderF: string; Dur: Double; W, H, Cols, Rows: Integer): TStringArray;
{ tham số ffmpeg: khung hình tiêu biểu nhất (bộ lọc thumbnail) trong 8 khung rải đều của đoạn A..A+Len }
function CoverArgs(const Src, Dst: string; A, Len: Double): TStringArray;

implementation

uses
  StrUtils, Math, fpjson, jsonparser, tmk_assets, tmk_sys;

function DotFS: TFormatSettings;
begin
  Result := DefaultFormatSettings;
  Result.DecimalSeparator := '.';
end;

function N(V: Double): string;
begin
  Result := FormatFloat('0.###', V, DotFS);
end;

function NewProject: TVidProject;
begin
  Result := Default(TVidProject);
  Result.Aspect := '16:9';
  Result.MusicVol := 0.3;
  Result.BlurBg := True;
  Result.MusicFade := True;
  Result.Duck := True;
  Result.Res := 1080;
  Result.Fps := 30;
end;

function NewClip: TVidClip;
begin
  Result := Default(TVidClip);
  Result.Speed := 1;
  Result.Vol := 1;
  Result.Contrast := 1;
  Result.Sat := 1;
  Result.TransDur := 0.8;
end;

function TransEff(const P: TVidProject; Idx: Integer): Double;
begin
  Result := 0;
  if (Idx <= 0) or (Idx > High(P.Clips)) or (P.Clips[Idx].Trans = '') then
    Exit;
  Result := Min(Max(0.1, P.Clips[Idx].TransDur), Min(ClipLen(P.Clips[Idx - 1]), ClipLen(P.Clips[Idx])) / 2);
  if Result < 0.1 then
    Result := 0;
end;

function ClipVf(const C: TVidClip): string;

  procedure Add(const F: string);
  begin
    if Result <> '' then
      Result := Result + ',';
    Result := Result + F;
  end;

begin
  Result := '';
  case C.Rotate of
    90: Add('transpose=1');
    180: Add('hflip,vflip');
    270: Add('transpose=2');
  end;
  if C.FlipH then
    Add('hflip');
  if (Abs(C.Bright) > 0.001) or (Abs(C.Contrast - 1) > 0.001) or (Abs(C.Sat - 1) > 0.001) then
    Add(Format('eq=brightness=%s:contrast=%s:saturation=%s', [FormatFloat('0.###', C.Bright, DotFS),
      FormatFloat('0.###', C.Contrast, DotFS), FormatFloat('0.###', C.Sat, DotFS)]));
end;

procedure AddOverlay(var P: TVidProject; const O: TVidOverlay);
begin
  SetLength(P.Overlays, Length(P.Overlays) + 1);
  P.Overlays[High(P.Overlays)] := O;
end;

procedure DeleteOverlay(var P: TVidProject; Idx: Integer);
var
  j: Integer;
begin
  if (Idx < 0) or (Idx > High(P.Overlays)) then
    Exit;
  for j := Idx to High(P.Overlays) - 1 do
    P.Overlays[j] := P.Overlays[j + 1];
  SetLength(P.Overlays, Length(P.Overlays) - 1);
end;

procedure AddAudio(var P: TVidProject; const A: TVidAudio);
begin
  SetLength(P.Audios, Length(P.Audios) + 1);
  P.Audios[High(P.Audios)] := A;
end;

procedure DeleteAudio(var P: TVidProject; Idx: Integer);
var
  j: Integer;
begin
  if (Idx < 0) or (Idx > High(P.Audios)) then
    Exit;
  for j := Idx to High(P.Audios) - 1 do
    P.Audios[j] := P.Audios[j + 1];
  SetLength(P.Audios, Length(P.Audios) - 1);
end;

function AudioLen(const A: TVidAudio): Double;
begin
  Result := Max(0, A.OutT - A.InT);
end;

function ClipLen(const C: TVidClip): Double;
begin
  Result := Max(0, C.OutT - C.InT) / Max(0.01, C.Speed);
end;

{ clip i bắt đầu = clip trước bắt đầu + dài clip trước − chuyển cảnh vào clip i (hai clip chồng lên nhau trong lúc chuyển) }
function ClipStart(const P: TVidProject; Idx: Integer): Double;
var
  i: Integer;
begin
  Result := 0;
  for i := 1 to Min(Idx, High(P.Clips)) do
    Result := Result + ClipLen(P.Clips[i - 1]) - TransEff(P, i);
  if (Idx > High(P.Clips)) and (Length(P.Clips) > 0) then
    Result := Result + ClipLen(P.Clips[High(P.Clips)]);
end;

function ProjDur(const P: TVidProject): Double;
begin
  Result := ClipStart(P, Length(P.Clips));
end;

function ClipAt(const P: TVidProject; T: Double; out SrcT: Double): Integer;
var
  i: Integer;
  a, l: Double;
begin
  SrcT := 0;
  Result := -1;
  for i := 0 to High(P.Clips) do
  begin
    a := ClipStart(P, i);
    l := ClipLen(P.Clips[i]);
    // vùng chuyển cảnh thuộc clip sau
    if (T >= a) and (T < a + l) then
    begin
      SrcT := P.Clips[i].InT + (T - a) * P.Clips[i].Speed;
      Result := i;
    end;
  end;
end;

procedure AddClip(var P: TVidProject; const C: TVidClip);
begin
  SetLength(P.Clips, Length(P.Clips) + 1);
  P.Clips[High(P.Clips)] := C;
end;

function SplitAt(var P: TVidProject; T: Double): Boolean;
var
  i, j: Integer;
  st: Double;
  c: TVidClip;
begin
  Result := False;
  i := ClipAt(P, T, st);
  if i < 0 then
    Exit;
  c := P.Clips[i];
  if (st - c.InT < 0.1) or (c.OutT - st < 0.1) then
    Exit;
  SetLength(P.Clips, Length(P.Clips) + 1);
  for j := High(P.Clips) downto i + 2 do
    P.Clips[j] := P.Clips[j - 1];
  P.Clips[i].OutT := st;
  c.InT := st;
  c.Trans := '';
  P.Clips[i + 1] := c;
  Result := True;
end;

procedure DeleteClip(var P: TVidProject; Idx: Integer);
var
  j: Integer;
begin
  if (Idx < 0) or (Idx > High(P.Clips)) then
    Exit;
  for j := Idx to High(P.Clips) - 1 do
    P.Clips[j] := P.Clips[j + 1];
  SetLength(P.Clips, Length(P.Clips) - 1);
end;

procedure DuplicateClip(var P: TVidProject; Idx: Integer);
var
  i: Integer;
begin
  if (Idx < 0) or (Idx > High(P.Clips)) then
    Exit;
  SetLength(P.Clips, Length(P.Clips) + 1);
  for i := High(P.Clips) downto Idx + 2 do
    P.Clips[i] := P.Clips[i - 1];
  P.Clips[Idx + 1] := P.Clips[Idx];
  P.Clips[Idx + 1].Trans := '';
end;

procedure MoveClip(var P: TVidProject; Idx, Delta: Integer);
var
  k: Integer;
  c: TVidClip;
begin
  k := Idx + Delta;
  if (Idx < 0) or (Idx > High(P.Clips)) or (k < 0) or (k > High(P.Clips)) then
    Exit;
  c := P.Clips[Idx];
  P.Clips[Idx] := P.Clips[k];
  P.Clips[k] := c;
end;

procedure AddText(var Arr: TVidTexts; const Txt: string; T0, T1: Double; APos: TTextPos);
begin
  SetLength(Arr, Length(Arr) + 1);
  Arr[High(Arr)].Text := Txt;
  Arr[High(Arr)].T0 := T0;
  Arr[High(Arr)].T1 := Max(T0 + 0.2, T1);
  Arr[High(Arr)].Pos := APos;
  Arr[High(Arr)].Size := 64;
  Arr[High(Arr)].Color := '#FFFFFF';
end;

procedure DeleteText(var Arr: TVidTexts; Idx: Integer);
var
  j: Integer;
begin
  if (Idx < 0) or (Idx > High(Arr)) then
    Exit;
  for j := Idx to High(Arr) - 1 do
    Arr[j] := Arr[j + 1];
  SetLength(Arr, Length(Arr) - 1);
end;

procedure OutSize(const Aspect: string; Small: Boolean; out W, H: Integer);
begin
  OutSizeRes(Aspect, 1080, Small, W, H);
end;

procedure OutSizeRes(const Aspect: string; Res: Integer; Small: Boolean; out W, H: Integer);
begin
  if Res < 240 then
    Res := 1080;
  if Aspect = '9:16' then
  begin
    W := Res; H := Res * 16 div 9;
  end
  else if Aspect = '1:1' then
  begin
    W := Res; H := Res;
  end
  else if Aspect = '4:5' then
  begin
    W := Res; H := Res * 5 div 4;
  end
  else
  begin
    W := Res * 16 div 9; H := Res;
  end;
  W := W - W mod 2;
  H := H - H mod 2;
  if Small then
  begin
    W := W div 3 * 1;
    H := H div 3 * 1;
    W := W - W mod 2;
    H := H - H mod 2;
  end;
end;

{ ───────── project JSON ───────── }

function TextsToJson(const A: TVidTexts): TJSONArray;
var
  i: Integer;
  o: TJSONObject;
begin
  Result := TJSONArray.Create;
  for i := 0 to High(A) do
  begin
    o := TJSONObject.Create;
    o.Add('text', A[i].Text);
    o.Add('t0', A[i].T0);
    o.Add('t1', A[i].T1);
    o.Add('pos', Ord(A[i].Pos));
    o.Add('size', A[i].Size);
    o.Add('color', A[i].Color);
    o.Add('box', A[i].Box);
    o.Add('anim', A[i].Anim);
    if A[i].Text2 <> '' then
      o.Add('text2', A[i].Text2);
    Result.Add(o);
  end;
end;

function TextsFromJson(A: TJSONArray): TVidTexts;
var
  i: Integer;
  o: TJSONObject;
begin
  Result := nil;
  if A = nil then
    Exit;
  SetLength(Result, A.Count);
  for i := 0 to A.Count - 1 do
  begin
    o := A.Objects[i];
    Result[i].Text := o.Get('text', '');
    Result[i].T0 := o.Get('t0', 0.0);
    Result[i].T1 := o.Get('t1', 0.0);
    Result[i].Pos := TTextPos(EnsureRange(o.Get('pos', 0), 0, Ord(High(TTextPos))));
    Result[i].Size := o.Get('size', 64);
    Result[i].Color := o.Get('color', '#FFFFFF');
    Result[i].Box := o.Get('box', False);
    Result[i].Anim := o.Get('anim', 0);
    Result[i].Text2 := o.Get('text2', '');
  end;
end;

function SaveProject(const FN: string; const P: TVidProject): Boolean;
var
  root, o: TJSONObject;
  arr: TJSONArray;
  i: Integer;
  sl: TStringList;
begin
  root := TJSONObject.Create;
  sl := TStringList.Create;
  try
    root.Add('app', 'tMediaKit');   {noi18n}
    root.Add('kind', 'tvid');
    root.Add('version', 2);
    root.Add('aspect', P.Aspect);
    root.Add('blurBg', P.BlurBg);
    root.Add('res', P.Res);
    root.Add('fps', P.Fps);
    root.Add('music', P.Music);
    root.Add('musicVol', P.MusicVol);
    root.Add('musicFade', P.MusicFade);
    root.Add('duck', P.Duck);
    arr := TJSONArray.Create;
    for i := 0 to High(P.Clips) do
    begin
      o := TJSONObject.Create;
      o.Add('src', P.Clips[i].Src);
      o.Add('image', P.Clips[i].IsImage);
      o.Add('srcDur', P.Clips[i].SrcDur);
      o.Add('in', P.Clips[i].InT);
      o.Add('out', P.Clips[i].OutT);
      o.Add('speed', P.Clips[i].Speed);
      o.Add('vol', P.Clips[i].Vol);
      o.Add('audio', P.Clips[i].HasAudio);
      o.Add('trans', P.Clips[i].Trans);
      o.Add('transDur', P.Clips[i].TransDur);
      o.Add('bright', P.Clips[i].Bright);
      o.Add('contrast', P.Clips[i].Contrast);
      o.Add('sat', P.Clips[i].Sat);
      o.Add('rotate', P.Clips[i].Rotate);
      o.Add('flipH', P.Clips[i].FlipH);
      o.Add('zoom', P.Clips[i].Zoom);
      if P.Clips[i].OrigSrc <> '' then
      begin
        o.Add('origSrc', P.Clips[i].OrigSrc);
        o.Add('origDur', P.Clips[i].OrigDur);
        o.Add('stabOff', P.Clips[i].StabOff);
      end;
      arr.Add(o);
    end;
    root.Add('clips', arr);
    arr := TJSONArray.Create;
    for i := 0 to High(P.Overlays) do
    begin
      o := TJSONObject.Create;
      o.Add('src', P.Overlays[i].Src);
      o.Add('image', P.Overlays[i].IsImage);
      o.Add('t0', P.Overlays[i].T0);
      o.Add('t1', P.Overlays[i].T1);
      o.Add('in', P.Overlays[i].InT);
      o.Add('x', P.Overlays[i].X);
      o.Add('y', P.Overlays[i].Y);
      o.Add('w', P.Overlays[i].W);
      arr.Add(o);
    end;
    root.Add('overlays', arr);
    arr := TJSONArray.Create;
    for i := 0 to High(P.Audios) do
    begin
      o := TJSONObject.Create;
      o.Add('src', P.Audios[i].Src);
      o.Add('at', P.Audios[i].At);
      o.Add('in', P.Audios[i].InT);
      o.Add('out', P.Audios[i].OutT);
      o.Add('vol', P.Audios[i].Vol);
      o.Add('fade', P.Audios[i].Fade);
      arr.Add(o);
    end;
    root.Add('audios', arr);
    root.Add('texts', TextsToJson(P.Texts));
    root.Add('subs', TextsToJson(P.Subs));
    sl.Text := root.FormatJSON;
    Result := SaveStringsAtomic(sl, FN);   // ghi .tmp rồi đổi tên – không làm hỏng file cũ khi mất điện / ổ đầy
  finally
    sl.Free;
    root.Free;
  end;
end;

function LoadProject(const FN: string; out P: TVidProject; out Err: string): Boolean;
var
  sl: TStringList;
  js: TJSONData;
  root, o: TJSONObject;
  arr: TJSONArray;
  i: Integer;
  c: TVidClip;
  ov: TVidOverlay;
  au: TVidAudio;
begin
  Result := False;
  Err := '';
  P := NewProject;
  sl := TStringList.Create;
  js := nil;
  try
    try
      sl.LoadFromFile(FN);
      js := GetJSON(sl.Text);
      if not (js is TJSONObject) then
      begin
        Err := 'JSON';   {noi18n}
        Exit;
      end;
      root := TJSONObject(js);
      P.Aspect := root.Get('aspect', '16:9');
      P.BlurBg := root.Get('blurBg', True);
      P.Res := root.Get('res', 1080);
      P.Fps := root.Get('fps', 30);
      P.Res := EnsureRange(P.Res, 240, 4320);
      P.Fps := EnsureRange(P.Fps, 10, 120);
      P.Music := root.Get('music', '');
      P.MusicVol := root.Get('musicVol', 0.3);
      P.MusicFade := root.Get('musicFade', True);
      P.Duck := root.Get('duck', True);
      arr := root.Find('clips', jtArray) as TJSONArray;
      if arr <> nil then
        for i := 0 to arr.Count - 1 do
        begin
          o := arr.Objects[i];
          c := NewClip;
          c.Src := o.Get('src', '');
          c.IsImage := o.Get('image', False);
          c.SrcDur := o.Get('srcDur', 0.0);
          c.InT := o.Get('in', 0.0);
          c.OutT := o.Get('out', 0.0);
          c.Speed := o.Get('speed', 1.0);
          c.Vol := o.Get('vol', 1.0);
          c.HasAudio := o.Get('audio', True);
          c.Trans := o.Get('trans', '');
          c.TransDur := o.Get('transDur', 0.8);
          c.Bright := o.Get('bright', 0.0);
          c.Contrast := o.Get('contrast', 1.0);
          c.Sat := o.Get('sat', 1.0);
          c.Rotate := o.Get('rotate', 0);
          c.FlipH := o.Get('flipH', False);
          c.Zoom := o.Get('zoom', False);
          c.OrigSrc := o.Get('origSrc', '');
          c.OrigDur := o.Get('origDur', 0.0);
          c.StabOff := Max(0, o.Get('stabOff', 0.0));
          // bản chống rung đã bị xoá (dọn DataDir, mở ở máy khác) mà còn file gốc → dùng file gốc, không để clip đen
          if (c.OrigSrc <> '') and not FileExists(c.Src) and FileExists(c.OrigSrc) then
            RevertStab(c);
          // giá trị lạ (file sửa tay / trợ lý AI ghi) → kẹp về khoảng hợp lệ: speed ≤ 0 từng làm treo AtempoOf
          c.Speed := EnsureRange(c.Speed, 0.1, 10);
          c.TransDur := EnsureRange(c.TransDur, 0, 5);
          c.Vol := EnsureRange(c.Vol, 0, 4);
          c.Rotate := ((Round(c.Rotate / 90) mod 4 + 4) mod 4) * 90;
          c.InT := Max(0, c.InT);
          if c.OutT < c.InT + 0.04 then
            c.OutT := c.InT + IfThen(c.IsImage, 4, 0.04);
          AddClip(P, c);
        end;
      arr := root.Find('overlays', jtArray) as TJSONArray;
      if arr <> nil then
        for i := 0 to arr.Count - 1 do
        begin
          o := arr.Objects[i];
          ov := Default(TVidOverlay);
          ov.Src := o.Get('src', '');
          ov.IsImage := o.Get('image', True);
          ov.T0 := o.Get('t0', 0.0);
          ov.T1 := o.Get('t1', 3.0);
          ov.InT := o.Get('in', 0.0);
          ov.X := o.Get('x', 0.85);
          ov.Y := o.Get('y', 0.15);
          ov.W := o.Get('w', 0.2);
          AddOverlay(P, ov);
        end;
      arr := root.Find('audios', jtArray) as TJSONArray;
      if arr <> nil then
        for i := 0 to arr.Count - 1 do
        begin
          o := arr.Objects[i];
          au := Default(TVidAudio);
          au.Src := o.Get('src', '');
          au.At := o.Get('at', 0.0);
          au.InT := o.Get('in', 0.0);
          au.OutT := o.Get('out', 0.0);
          au.Vol := o.Get('vol', 1.0);
          au.Fade := o.Get('fade', False);
          AddAudio(P, au);
        end;
      P.Texts := TextsFromJson(root.Find('texts', jtArray) as TJSONArray);
      P.Subs := TextsFromJson(root.Find('subs', jtArray) as TJSONArray);
      Result := True;
    except
      on E: Exception do
        Err := E.Message;
    end;
  finally
    js.Free;
    sl.Free;
  end;
end;

{ ───────── EDL ───────── }

{ "00:01:02:12" → giây (khung hình thứ 12 theo Fps) }
function TcSec(const S: string; Fps: Double): Double;
var
  t: string;
begin
  t := StringReplace(Trim(S), ';', ':', [rfReplaceAll]);
  if WordCount(t, [':']) <> 4 then
    Exit(-1);
  Result := StrToIntDef(ExtractWord(1, t, [':']), 0) * 3600 + StrToIntDef(ExtractWord(2, t, [':']), 0) * 60 +
    StrToIntDef(ExtractWord(3, t, [':']), 0) + StrToIntDef(ExtractWord(4, t, [':']), 0) / Max(1, Fps);
end;

function ImportEdl(const FN: string; Fps: Double; out P: TVidProject; out Missing: string): Boolean;
var
  sl: TStringList;
  i, k: Integer;
  s, name, dir, tc1, tc2: string;
  c: TVidClip;
  have: Boolean;

  procedure Flush;
  begin
    if not have then
      Exit;
    if name <> '' then
    begin
      if FileExists(dir + name) then
        c.Src := dir + name
      else if FileExists(name) then
        c.Src := name
      else
      begin
        c.Src := dir + name;
        if Pos(name, Missing) = 0 then
          Missing := Missing + name + LineEnding;
      end;
      AddClip(P, c);
    end;
    have := False;
  end;

begin
  P := NewProject;
  Missing := '';
  have := False;
  name := '';
  dir := ExtractFilePath(ExpandFileName(FN));
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FN);
    for i := 0 to sl.Count - 1 do
    begin
      s := Trim(sl[i]);
      if (s <> '') and (s[1] in ['0'..'9']) and (WordCount(s, [' ', #9]) >= 8) then
      begin
        // 001  AX  V  C  00:00:10:00 00:00:20:00 00:00:00:00 00:00:10:00
        Flush;
        k := WordCount(s, [' ', #9]);
        if Pos('V', UpperCase(ExtractWord(3, s, [' ', #9]))) = 0 then
          Continue;   // chỉ lấy sự kiện hình
        tc1 := ExtractWord(k - 3, s, [' ', #9]);
        tc2 := ExtractWord(k - 2, s, [' ', #9]);
        c := NewClip;
        c.InT := TcSec(tc1, Fps);
        c.OutT := TcSec(tc2, Fps);
        c.Speed := 1;
        c.Vol := 1;
        c.HasAudio := True;
        name := '';
        have := (c.InT >= 0) and (c.OutT > c.InT);
      end
      else if AnsiStartsText('* FROM CLIP NAME:', s) then
        name := Trim(Copy(s, 18, MaxInt))
      else if AnsiStartsText('* SOURCE FILE:', s) and (name = '') then
        name := ExtractFileName(Trim(Copy(s, 15, MaxInt)));
    end;
    Flush;
  finally
    sl.Free;
  end;
  Result := Length(P.Clips) > 0;
end;

{ ───────── chữ & phụ đề → ASS ───────── }

function AssTime(T: Double): string;
var
  h, m, s, cs: Integer;
begin
  if T < 0 then
    T := 0;
  cs := Round(T * 100);
  h := cs div 360000;
  m := (cs div 6000) mod 60;
  s := (cs div 100) mod 60;
  cs := cs mod 100;
  Result := Format('%d:%.2d:%.2d.%.2d', [h, m, s, cs]);
end;

function AssText(const S: string): string;
begin
  Result := StringReplace(S, '{', '(', [rfReplaceAll]);
  Result := StringReplace(Result, '}', ')', [rfReplaceAll]);
  Result := StringReplace(Result, #13#10, '\N', [rfReplaceAll]);
  Result := StringReplace(Result, #10, '\N', [rfReplaceAll]);
end;

{ '#RRGGBB' → '&HBBGGRR&' (màu ASS) }
function AssColor(const Hex: string): string;
var
  h: string;
begin
  h := UpperCase(StringReplace(Trim(Hex), '#', '', []));
  if Length(h) <> 6 then
    h := 'FFFFFF';
  Result := '&H' + Copy(h, 5, 2) + Copy(h, 3, 2) + Copy(h, 1, 2) + '&';
end;

function SaveTextsAss(const FN: string; const P: TVidProject; W, H: Integer): Boolean;
const
  AN: array[TTextPos] of Integer = (2, 5, 8);
var
  sl: TStringList;
  i, fs: Integer;
  k: Double;
  tag, st: string;
begin
  k := H / 1080;
  sl := TStringList.Create;
  try
    sl.Add('[Script Info]');
    sl.Add('ScriptType: v4.00+');
    sl.Add(Format('PlayResX: %d', [W]));
    sl.Add(Format('PlayResY: %d', [H]));
    sl.Add('WrapStyle: 0');
    sl.Add('ScaledBorderAndShadow: yes');
    sl.Add('');
    sl.Add('[V4+ Styles]');
    sl.Add('Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, ' +
      'Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding');
    sl.Add(Format('Style: Txt,Exo 2,%d,&H00FFFFFF,&H00FFFFFF,&H00000000,&H80000000,-1,0,0,0,100,100,0,0,1,%d,2,2,%d,%d,%d,1',
      [Round(64 * k), Max(2, Round(4 * k)), Round(60 * k), Round(60 * k), Round(80 * k)]));
    // phụ đề: chữ trắng trên dải nền mờ (BorderStyle 3)
    sl.Add(Format('Style: Sub,Exo 2,%d,&H00FFFFFF,&H00FFFFFF,&H64000000,&H64000000,-1,0,0,0,100,100,0,0,3,%d,0,2,%d,%d,%d,1',
      [Round(52 * k), Max(4, Round(10 * k)), Round(80 * k), Round(80 * k), Round(60 * k)]));
    // dòng thứ hai của phụ đề song ngữ: nhỏ hơn (75%), xám nhạt hơn một chút
    sl.Add(Format('Style: Sub2,Exo 2,%d,&H00D8D8D8,&H00D8D8D8,&H64000000,&H64000000,0,0,0,0,100,100,0,0,3,%d,0,2,%d,%d,%d,1',
      [Round(39 * k), Max(3, Round(8 * k)), Round(80 * k), Round(80 * k), Round(60 * k)]));
    // chữ có nền (BorderStyle 3 – hộp tối sau chữ)
    sl.Add(Format('Style: TxtBox,Exo 2,%d,&H00FFFFFF,&H00FFFFFF,&H50000000,&H50000000,-1,0,0,0,100,100,0,0,3,%d,0,2,%d,%d,%d,1',
      [Round(64 * k), Max(4, Round(12 * k)), Round(60 * k), Round(60 * k), Round(80 * k)]));
    sl.Add('');
    sl.Add('[Events]');
    sl.Add('Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text');
    for i := 0 to High(P.Subs) do
      if Trim(P.Subs[i].Text2) <> '' then
        sl.Add(Format('Dialogue: 0,%s,%s,Sub,,0,0,0,,%s\N{\rSub2}%s', [AssTime(P.Subs[i].T0), AssTime(P.Subs[i].T1),
          AssText(P.Subs[i].Text), AssText(Trim(P.Subs[i].Text2))]))
      else
        sl.Add(Format('Dialogue: 0,%s,%s,Sub,,0,0,0,,%s', [AssTime(P.Subs[i].T0), AssTime(P.Subs[i].T1), AssText(P.Subs[i].Text)]));
    for i := 0 to High(P.Texts) do
    begin
      fs := Round(Max(16, P.Texts[i].Size) * k);
      tag := Format('\an%d\fs%d\1c%s', [AN[P.Texts[i].Pos], fs, AssColor(P.Texts[i].Color)]);
      case P.Texts[i].Anim of
        1: tag := tag + '\fad(300,300)';
        2: tag := tag + '\fad(150,200)\fscx40\fscy40\t(0,250,\fscx100\fscy100)';
      end;
      if P.Texts[i].Box then st := 'TxtBox' else st := 'Txt';
      sl.Add(Format('Dialogue: 1,%s,%s,%s,,0,0,0,,{%s}%s', [AssTime(P.Texts[i].T0), AssTime(P.Texts[i].T1), st, tag,
        AssText(P.Texts[i].Text)]));
    end;
    Result := SaveStringsAtomic(sl, FN);   // ghi .tmp rồi đổi tên – không làm hỏng file cũ khi mất điện / ổ đầy
  finally
    sl.Free;
  end;
end;

function AtempoOf(F: Double): string;
begin
  Result := '';
  if (F <= 0) or IsNan(F) or IsInfinite(F) then
    F := 1;
  while F > 2 do
  begin
    Result := Result + 'atempo=2,';
    F := F / 2;
  end;
  while F < 0.5 do
  begin
    Result := Result + 'atempo=0.5,';
    F := F / 0.5;
  end;
  Result := Result + 'atempo=' + N(F);
end;

{ ───────── xuất ───────── }

function ExportArgs(const P: TVidProject; const Dst, AssFile, FontDir: string; Small, Gpu, AudioOnly: Boolean;
  FromT, Len: Double): TStringArray;
begin
  if AudioOnly then
    Result := ExportArgsEx(P, Dst, AssFile, FontDir, Small, Gpu, efWav16k, FromT, Len)
  else
    Result := ExportArgsEx(P, Dst, AssFile, FontDir, Small, Gpu, efMp4, FromT, Len);
end;

{ hai clip liền nhau cùng file, cùng thiết lập, không chuyển cảnh, đoạn sau nằm sau đoạn trước (khe ≤ 30 giây) → giải mã chung
  một đầu vào (sau khi cắt khoảng lặng / tiếng đệm một clip thành hàng trăm đoạn: mỗi đoạn một đầu vào làm ffmpeg ngốn hàng GB RAM) }
function SameRun(const P: TVidProject; Idx: Integer): Boolean;
var
  a, b: TVidClip;
begin
  Result := False;
  if (Idx <= 0) or (Idx > High(P.Clips)) then
    Exit;
  a := P.Clips[Idx - 1];
  b := P.Clips[Idx];
  Result := not a.IsImage and not b.IsImage and (a.Src = b.Src) and (TransEff(P, Idx) = 0) and
    (Abs(a.Speed - b.Speed) < 1e-6) and (Abs(a.Vol - b.Vol) < 1e-6) and (a.HasAudio = b.HasAudio) and
    (a.Rotate = b.Rotate) and (a.FlipH = b.FlipH) and (Abs(a.Bright - b.Bright) < 1e-6) and
    (Abs(a.Contrast - b.Contrast) < 1e-6) and (Abs(a.Sat - b.Sat) < 1e-6) and
    (b.InT >= a.OutT - 0.001) and (b.InT - a.OutT <= 30);
end;

function ExportArgsEx(const P: TVidProject; const Dst, AssFile, FontDir: string; Small, Gpu: Boolean; Fmt: TExportFmt;
  FromT, Len: Double): TStringArray;
const
  AFMT = 'aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo';
type
  TRun = record
    First, Last, Inp: Integer;
    Base: Double;          // giây trong file ứng với 0 của đầu vào (-ss)
  end;
var
  a: TStringList;
  fc, v, au, accV, accA, cvf, lbl, segs: string;
  i, j, w, h, mi, fps, k, ow, g, m, nIn: Integer;
  c: TVidClip;
  total, l, eff, d: Double;
  wantV: Boolean;
  ovIn, auIn: array of Integer;
  runs: array of TRun;

  procedure Add2(const X, Y: string);
  begin
    a.Add(X);
    a.Add(Y);
  end;

  procedure AddF(const S: string);
  begin
    if fc <> '' then
      fc := fc + ';';
    fc := fc + S;
  end;

  { khung chung: xoay / màu → vừa khung (nền mờ hoặc viền đen); Tag = nhãn riêng cho nhánh nền mờ }
  function FitChain(const C0: TVidClip; Tag: Integer): string;
  begin
    Result := '';
    cvf := ClipVf(C0);
    if cvf <> '' then
      Result := ',' + cvf;
    if P.BlurBg then
      Result := Result + Format(',split[s%da][s%db];[s%da]scale=%d:%d:force_original_aspect_ratio=increase,crop=%d:%d,boxblur=20:2[s%dbg];' +
        '[s%db]scale=%d:%d:force_original_aspect_ratio=decrease[s%dfg];[s%dbg][s%dfg]overlay=(W-w)/2:(H-h)/2',
        [Tag, Tag, Tag, w, h, w, h, Tag, Tag, w, h, Tag, Tag, Tag])
    else
      Result := Result + Format(',scale=%d:%d:force_original_aspect_ratio=decrease,pad=%d:%d:(ow-iw)/2:(oh-ih)/2:black', [w, h, w, h]);
  end;

begin
  OutSizeRes(P.Aspect, P.Res, Small, w, h);
  fps := P.Fps;
  if fps <= 0 then
    fps := 30;
  if Small then
    fps := Min(fps, 30);
  total := ProjDur(P);
  wantV := Fmt in [efMp4, efGif];
  // gom các clip liền nhau cùng nguồn thành một lượt giải mã
  runs := nil;
  for i := 0 to High(P.Clips) do
    if (Length(runs) > 0) and SameRun(P, i) then
      runs[High(runs)].Last := i
    else
    begin
      SetLength(runs, Length(runs) + 1);
      runs[High(runs)].First := i;
      runs[High(runs)].Last := i;
      runs[High(runs)].Base := P.Clips[i].InT;
    end;
  nIn := Length(runs) + Length(P.Audios) + Length(P.Overlays) + 1;
  a := TStringList.Create;
  try
    // ── đầu vào: clip (mỗi lượt một đầu vào), nhạc, âm thanh, lớp phủ
    for g := 0 to High(runs) do
    begin
      runs[g].Inp := g;
      c := P.Clips[runs[g].First];
      if c.IsImage then
      begin
        Add2('-loop', '1');
        Add2('-framerate', IntToStr(fps));
        Add2('-t', N(ClipLen(c)));
      end
      else
      begin
        // nhiều đầu vào: giới hạn luồng giải mã mỗi đầu vào (mỗi luồng giữ vài khung hình)
        if nIn > 20 then
          Add2('-threads', '2');
        // tua ngay ở đầu vào (chính xác khi mã hoá lại): clip ở phút 50 không phải giải mã 50 phút trước nó như trim=start
        if c.InT > 0 then
          Add2('-ss', N(c.InT));
        Add2('-t', N(Max(0.04, P.Clips[runs[g].Last].OutT - c.InT)));
      end;
      Add2('-i', c.Src);
    end;
    k := Length(runs);
    mi := -1;
    if (P.Music <> '') and FileExists(P.Music) and (Fmt <> efWav16k) then
    begin
      Add2('-stream_loop', '-1');
      Add2('-i', P.Music);
      mi := k;
      Inc(k);
    end;
    SetLength(auIn, Length(P.Audios));
    for i := 0 to High(P.Audios) do
    begin
      Add2('-i', P.Audios[i].Src);
      auIn[i] := k;
      Inc(k);
    end;
    SetLength(ovIn, Length(P.Overlays));
    for i := 0 to High(P.Overlays) do
    begin
      ovIn[i] := -1;
      if not wantV then
        Continue;
      if P.Overlays[i].IsImage then
      begin
        Add2('-loop', '1');
        Add2('-framerate', IntToStr(fps));
        Add2('-t', N(Max(0.1, P.Overlays[i].T1)));
      end;
      Add2('-i', P.Overlays[i].Src);
      ovIn[i] := k;
      Inc(k);
    end;

    // ── từng lượt: hình về khung chung, tiếng về 48 kHz stereo; nhãn [v<clip đầu>] [a<clip đầu>]
    fc := '';
    for g := 0 to High(runs) do
    begin
      i := runs[g].First;
      c := P.Clips[i];
      m := runs[g].Last - runs[g].First + 1;
      if m = 1 then
      begin
        l := ClipLen(c);
        if wantV then
        begin
          if c.IsImage then
            v := Format('[%d:v]setpts=PTS-STARTPTS', [g])
          else
            v := Format('[%d:v]setpts=(PTS-STARTPTS)/%s', [g, N(c.Speed)]);
          v := v + FitChain(c, i);
          // ảnh: zoom chậm 1 → 1,15 suốt thời lượng clip (phóng 2× trước cho mịn)
          if c.IsImage and c.Zoom then
            v := v + Format(',scale=%d:%d,zoompan=z=''1+0.15*on/%d'':x=''iw/2-(iw/zoom/2)'':y=''ih/2-(ih/zoom/2)'':d=1:s=%dx%d:fps=%d',
              [w * 2, h * 2, Max(1, Round(l * fps)), w, h, fps]);
          // đúng độ dài clip: luồng hình ngắn hơn (file hết sớm, làm tròn khung) thì giữ khung cuối – chuyển cảnh / nối không lệch dần
          v := v + Format(',fps=%d,tpad=stop_mode=clone:stop=-1,trim=duration=%s,setpts=PTS-STARTPTS,format=yuv420p,setsar=1,settb=AVTB[v%d]',
            [fps, N(l), i]);
          AddF(v);
        end;
        if c.HasAudio and not c.IsImage then
          // tiếng hết sớm hơn hình (thường 20–100 ms) → đệm im lặng tới đúng độ dài clip
          au := Format('[%d:a]asetpts=PTS-STARTPTS,%s,volume=%s,%s,apad,atrim=duration=%s[a%d]',
            [g, AtempoOf(c.Speed), N(c.Vol), AFMT, N(l), i])
        else
          au := Format('anullsrc=r=48000:cl=stereo,atrim=duration=%s,aformat=sample_fmts=fltp:channel_layouts=stereo[a%d]', [N(l), i]);
        AddF(au);
        Continue;
      end;
      // nhiều đoạn cùng nguồn: tách luồng → cắt từng đoạn (trim theo giây trong đầu vào) → nối ngay trong bộ lọc
      if wantV then
      begin
        v := Format('[%d:v]split=%d', [g, m]);
        for j := 0 to m - 1 do
          v := v + Format('[r%dv%d]', [i, j]);
        AddF(v);
        segs := '';
        for j := 0 to m - 1 do
        begin
          c := P.Clips[i + j];
          AddF(Format('[r%dv%d]trim=start=%s:end=%s,setpts=(PTS-STARTPTS)/%s,fps=%d,tpad=stop_mode=clone:stop=-1,trim=duration=%s,setpts=PTS-STARTPTS[r%dw%d]',
            [i, j, N(c.InT - runs[g].Base), N(c.OutT - runs[g].Base), N(c.Speed), fps, N(ClipLen(c)), i, j]));
          segs := segs + Format('[r%dw%d]', [i, j]);
        end;
        AddF(segs + Format('concat=n=%d:v=1:a=0', [m]) + FitChain(P.Clips[i], i) +
          Format(',format=yuv420p,setsar=1,settb=AVTB[v%d]', [i]));
      end;
      c := P.Clips[i];
      if c.HasAudio then
      begin
        au := Format('[%d:a]asplit=%d', [g, m]);
        for j := 0 to m - 1 do
          au := au + Format('[r%da%d]', [i, j]);
        AddF(au);
        segs := '';
        for j := 0 to m - 1 do
        begin
          c := P.Clips[i + j];
          AddF(Format('[r%da%d]atrim=start=%s:end=%s,asetpts=PTS-STARTPTS,%s,volume=%s,%s,apad,atrim=duration=%s[r%db%d]',
            [i, j, N(c.InT - runs[g].Base), N(c.OutT - runs[g].Base), AtempoOf(c.Speed), N(c.Vol), AFMT, N(ClipLen(c)), i, j]));
          segs := segs + Format('[r%db%d]', [i, j]);
        end;
        AddF(segs + Format('concat=n=%d:v=0:a=1[a%d]', [m, i]));
      end
      else
      begin
        l := 0;
        for j := runs[g].First to runs[g].Last do
          l := l + ClipLen(P.Clips[j]);
        AddF(Format('anullsrc=r=48000:cl=stereo,atrim=duration=%s,aformat=sample_fmts=fltp:channel_layouts=stereo[a%d]', [N(l), i]));
      end;
    end;

    // ── nối: chuyển cảnh = xfade (hình) + acrossfade (tiếng); không chuyển cảnh = concat
    accV := 'v0';
    accA := 'a0';
    for g := 1 to High(runs) do
    begin
      i := runs[g].First;
      eff := TransEff(P, i);
      if eff > 0 then
      begin
        if wantV then
          AddF(Format('[%s][v%d]xfade=transition=%s:duration=%s:offset=%s[xv%d]', [accV, i, P.Clips[i].Trans, N(eff),
            N(ClipStart(P, i)), i]));
        AddF(Format('[%s][a%d]acrossfade=d=%s[xa%d]', [accA, i, N(eff), i]));
      end
      else
      begin
        if wantV then
          AddF(Format('[%s][v%d]concat=n=2:v=1:a=0[xv%d]', [accV, i, i]));
        AddF(Format('[%s][a%d]concat=n=2:v=0:a=1[xa%d]', [accA, i, i]));
      end;
      accV := Format('xv%d', [i]);
      accA := Format('xa%d', [i]);
    end;

    // ── hình: lớp phủ → chữ / phụ đề
    if wantV then
    begin
      for i := 0 to High(P.Overlays) do
      begin
        ow := Max(16, Round(w * EnsureRange(P.Overlays[i].W, 0.02, 1)));
        ow := ow - ow mod 2;
        if P.Overlays[i].IsImage then
          v := Format('[%d:v]scale=%d:-2,format=rgba[ov%d]', [ovIn[i], ow, i])
        else
          v := Format('[%d:v]trim=start=%s:duration=%s,setpts=PTS-STARTPTS+%s/TB,scale=%d:-2,format=rgba[ov%d]',
            [ovIn[i], N(P.Overlays[i].InT), N(Max(0.1, P.Overlays[i].T1 - P.Overlays[i].T0)), N(P.Overlays[i].T0), ow, i]);
        AddF(v);
        AddF(Format('[%s][ov%d]overlay=x=''main_w*%s-overlay_w/2'':y=''main_h*%s-overlay_h/2'':enable=''between(t,%s,%s)'':eof_action=pass[ox%d]',
          [accV, i, N(P.Overlays[i].X), N(P.Overlays[i].Y), N(P.Overlays[i].T0), N(P.Overlays[i].T1), i]));
        accV := Format('ox%d', [i]);
      end;
      if AssFile <> '' then
      begin
        lbl := '[' + accV + ']ass=filename=' + AssFile;
        if FontDir <> '' then
          lbl := lbl + ':fontsdir=' + FontDir;
        AddF(lbl + '[vout]');
      end
      else
        AddF('[' + accV + ']null[vout]');
      if Fmt = efGif then
        AddF(Format('[vout]fps=12,scale=%d:-2:flags=lanczos,split[g1][g2];[g1]palettegen[gp];[g2][gp]paletteuse[gout]',
          [Min(640, w)]));
    end;

    // ── tiếng: tiếng clip + track âm thanh = "lời"; nhạc nền trộn sau (tự nhỏ lại khi có lời nếu Duck)
    lbl := accA;
    if Length(P.Audios) > 0 then
    begin
      v := '[' + accA + ']';
      for i := 0 to High(P.Audios) do
      begin
        d := AudioLen(P.Audios[i]);
        au := Format('[%d:a]atrim=start=%s:end=%s,asetpts=PTS-STARTPTS,volume=%s', [auIn[i], N(P.Audios[i].InT),
          N(P.Audios[i].OutT), N(P.Audios[i].Vol)]);
        if P.Audios[i].Fade and (d > 1.2) then
          au := au + Format(',afade=t=in:d=0.5,afade=t=out:st=%s:d=0.5', [N(d - 0.5)]);
        au := au + Format(',adelay=delays=%d:all=1,%s[au%d]', [Round(P.Audios[i].At * 1000), AFMT, i]);
        AddF(au);
        v := v + Format('[au%d]', [i]);
      end;
      AddF(v + Format('amix=inputs=%d:duration=first:dropout_transition=0:normalize=0[voice]', [Length(P.Audios) + 1]));
      lbl := 'voice';
    end;
    if mi >= 0 then
    begin
      au := Format('[%d:a]volume=%s,%s,atrim=duration=%s', [mi, N(P.MusicVol), AFMT, N(total)]);
      if P.MusicFade and (total > 4) then
        au := au + Format(',afade=t=in:d=1,afade=t=out:st=%s:d=2', [N(total - 2)]);
      AddF(au + '[m]');
      if P.Duck then
      begin
        AddF(Format('[%s]asplit=2[vo1][vo2]', [lbl]));
        AddF('[m][vo2]sidechaincompress=threshold=0.03:ratio=8:attack=20:release=400[md]');
        AddF('[vo1][md]amix=inputs=2:duration=first:dropout_transition=0:normalize=0[aout]');
      end
      else
        AddF(Format('[%s][m]amix=inputs=2:duration=first:dropout_transition=0:normalize=0[aout]', [lbl]));
    end
    else
      AddF(Format('[%s]anull[aout]', [lbl]));
    if Fmt = efGif then
      AddF('[aout]anullsink');   // GIF không có tiếng – nhánh tiếng phải nối vào đâu đó

    Add2('-filter_complex', fc);
    case Fmt of
      efMp4:
        begin
          Add2('-map', '[vout]');
          Add2('-map', '[aout]');
        end;
      efGif: Add2('-map', '[gout]');
    else
      Add2('-map', '[aout]');
    end;
    if FromT > 0 then
      Add2('-ss', N(FromT));
    if Len > 0 then
      Add2('-t', N(Len));
    case Fmt of
      efWav16k:
        begin
          Add2('-ac', '1');
          Add2('-ar', '16000');
          Add2('-c:a', 'pcm_s16le');
        end;
      efMp3:
        begin
          Add2('-c:a', 'libmp3lame');
          Add2('-q:a', '2');
        end;
      efGif:
        Add2('-loop', '0');
    else
      begin
        if Gpu then
        begin
          Add2('-c:v', 'h264_nvenc');
          Add2('-preset', 'p5');
          Add2('-cq', '23');
        end
        else
        begin
          Add2('-c:v', 'libx264');
          if Small then Add2('-preset', 'ultrafast') else Add2('-preset', 'veryfast');
          Add2('-crf', '21');
        end;
        Add2('-r', IntToStr(fps));
        Add2('-pix_fmt', 'yuv420p');
        Add2('-c:a', 'aac');
        Add2('-b:a', '192k');
        Add2('-movflags', '+faststart');
      end;
    end;
    a.Add(Dst);
    SetLength(Result, a.Count);
    for i := 0 to a.Count - 1 do
      Result[i] := a[i];
  finally
    a.Free;
  end;
end;

function SrtSec(const S: string): Double;
var
  t: string;
begin
  t := StringReplace(Trim(S), ',', '.', []);
  if WordCount(t, [':']) <> 3 then
    Exit(-1);
  Result := StrToIntDef(ExtractWord(1, t, [':']), 0) * 3600 + StrToIntDef(ExtractWord(2, t, [':']), 0) * 60 +
    StrToFloatDef(ExtractWord(3, t, [':']), 0, DotFS);
end;

{ dòng có chữ tiếng Việt có dấu (đ, ă, â, ê, ô, ơ, ư, chữ có dấu thanh – vùng U+00C0..U+1EF9) }
function HasViMarks(const Line: string): Boolean;
var
  u: UnicodeString;
  i: Integer;
begin
  Result := False;
  u := UTF8Decode(Line);
  for i := 1 to Length(u) do
    if (Ord(u[i]) >= $C0) and (Ord(u[i]) <= $1EF9) then
      Exit(True);
end;

function IsAsciiText(const Line: string): Boolean;
var
  i, letters: Integer;
begin
  letters := 0;
  for i := 1 to Length(Line) do
  begin
    if Ord(Line[i]) >= 128 then
      Exit(False);
    if Line[i] in ['A'..'Z', 'a'..'z'] then
      Inc(letters);
  end;
  Result := letters >= 2;
end;

{ SRT song ngữ (SaveSubsSrt ghi dòng gốc + dòng dịch): đoạn đúng 2 dòng, dòng 1 tiếng Việt có dấu, dòng 2 chỉ chữ ASCII
  (tiếng Anh) → dòng 2 vào Text2. Thận trọng: chỉ khi cả file như vậy – ít nhất 2 đoạn (hoặc mọi đoạn nếu file chỉ 1 đoạn)
  đúng mẫu, ≥ 80 % số đoạn 2 dòng đúng mẫu và không đoạn nào quá 2 dòng }
procedure SplitBilingualCues(var Subs: TVidTexts);
var
  i, p, two, hit: Integer;
  l1, l2: string;

  function Lines2(const T: string; out A, B: string): Boolean;
  var
    k: Integer;
  begin
    k := Pos(LineEnding, T);
    Result := (k > 0) and (Pos(LineEnding, Copy(T, k + Length(LineEnding), MaxInt)) = 0);
    if Result then
    begin
      A := Trim(Copy(T, 1, k - 1));
      B := Trim(Copy(T, k + Length(LineEnding), MaxInt));
    end;
  end;

begin
  two := 0;
  hit := 0;
  for i := 0 to High(Subs) do
  begin
    p := Pos(LineEnding, Subs[i].Text);
    if p = 0 then
      Continue;
    if not Lines2(Subs[i].Text, l1, l2) then
      Exit;           // đoạn 3 dòng trở lên: không phải SRT song ngữ của app
    Inc(two);
    if HasViMarks(l1) and IsAsciiText(l2) then
      Inc(hit);
  end;
  if (hit = 0) or (hit < Min(2, Length(Subs))) or (hit * 5 < two * 4) then
    Exit;
  for i := 0 to High(Subs) do
    if Lines2(Subs[i].Text, l1, l2) and HasViMarks(l1) and IsAsciiText(l2) then
    begin
      Subs[i].Text := l1;
      Subs[i].Text2 := l2;
    end;
end;

function ParseSrtTexts(const FN: string): TVidTexts;
var
  sl: TStringList;
  i, p: Integer;
  a, b: Double;
  txt: string;
begin
  Result := nil;
  if not FileExists(FN) then
    Exit;
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FN);
    i := 0;
    while i < sl.Count do
    begin
      p := Pos('-->', sl[i]);
      if p = 0 then
      begin
        Inc(i);
        Continue;
      end;
      a := SrtSec(Copy(sl[i], 1, p - 1));
      b := SrtSec(Copy(sl[i], p + 3, MaxInt));
      txt := '';
      Inc(i);
      while (i < sl.Count) and (Trim(sl[i]) <> '') do
      begin
        if txt <> '' then
          txt := txt + LineEnding;
        txt := txt + Trim(sl[i]);
        Inc(i);
      end;
      if (a >= 0) and (b > a) and (txt <> '') then
        AddText(Result, txt, a, b, tpBottom);
    end;
  finally
    sl.Free;
  end;
  SplitBilingualCues(Result);
end;

{ ───────── phụ đề song ngữ ───────── }

function PairBilingual(var Subs: TVidTexts; const En: TVidTexts): Integer;
var
  i, j, best: Integer;
  ov, bestOv, d, bestD: Double;
  own: array of Integer;
begin
  Result := 0;
  for i := 0 to High(Subs) do
    Subs[i].Text2 := '';
  if (Length(Subs) = 0) or (Length(En) = 0) then
    Exit;
  SetLength(own, Length(En));
  for j := 0 to High(En) do
  begin
    best := -1;
    bestOv := 0;
    for i := 0 to High(Subs) do
    begin
      ov := Min(Subs[i].T1, En[j].T1) - Max(Subs[i].T0, En[j].T0);
      if ov > bestOv + 1e-6 then
      begin
        bestOv := ov;
        best := i;
      end;
    end;
    if best < 0 then
    begin
      // không chồng lên đoạn nào: đoạn gốc có tâm gần nhất, trong 1 giây
      bestD := 1;
      for i := 0 to High(Subs) do
      begin
        d := Abs((Subs[i].T0 + Subs[i].T1) / 2 - (En[j].T0 + En[j].T1) / 2) - (Subs[i].T1 - Subs[i].T0) / 2 -
          (En[j].T1 - En[j].T0) / 2;
        if d <= bestD then
        begin
          bestD := d;
          best := i;
        end;
      end;
    end;
    own[j] := best;
  end;
  // En đã theo thứ tự thời gian (whisper) → nối theo thứ tự
  for j := 0 to High(En) do
    if (own[j] >= 0) and (Trim(En[j].Text) <> '') then
    begin
      i := own[j];
      if Subs[i].Text2 = '' then
        Inc(Result)
      else
        Subs[i].Text2 := Subs[i].Text2 + ' ';
      Subs[i].Text2 := Subs[i].Text2 + StringReplace(Trim(En[j].Text), LineEnding, ' ', [rfReplaceAll]);
    end;
end;

function SrtTime(T: Double): string;
var
  ms: Int64;
begin
  if T < 0 then
    T := 0;
  ms := Round(T * 1000);
  Result := Format('%.2d:%.2d:%.2d,%.3d', [ms div 3600000, (ms div 60000) mod 60, (ms div 1000) mod 60, ms mod 1000]);
end;

function SaveSubsSrt(const FN: string; const Subs: TVidTexts): Boolean;
var
  sl: TStringList;
  i: Integer;
begin
  sl := TStringList.Create;
  try
    for i := 0 to High(Subs) do
    begin
      sl.Add(IntToStr(i + 1));
      sl.Add(SrtTime(Subs[i].T0) + ' --> ' + SrtTime(Subs[i].T1));
      sl.Add(Trim(Subs[i].Text));
      if Trim(Subs[i].Text2) <> '' then
        sl.Add(Trim(Subs[i].Text2));
      sl.Add('');
    end;
    try
      sl.WriteBOM := False;
      sl.SaveToFile(FN);
      Result := True;
    except
      Result := False;
    end;
  finally
    sl.Free;
  end;
end;

{ ───────── bỏ khoảng lặng / tiếng đệm ───────── }

function NumAfter(const Line, Key: string; out V: Double): Boolean;
var
  p, e: Integer;
begin
  Result := False;
  p := Pos(Key, Line);
  if p = 0 then
    Exit;
  p := p + Length(Key);
  while (p <= Length(Line)) and (Line[p] = ' ') do
    Inc(p);
  e := p;
  while (e <= Length(Line)) and (Line[e] in ['0'..'9', '.', '-', 'e', 'E', '+']) do
    Inc(e);
  Result := TryStrToFloat(Copy(Line, p, e - p), V, DotFS);
end;

function ParseSilences(const Log: string; Len: Double): TTimeRanges;
var
  sl: TStringList;
  i: Integer;
  v, a: Double;
  open: Boolean;

  procedure Add(X, Y: Double);
  begin
    if Y <= X then
      Exit;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].A := X;
    Result[High(Result)].B := Y;
  end;

begin
  Result := nil;
  open := False;
  a := 0;
  sl := TStringList.Create;
  try
    sl.Text := Log;
    for i := 0 to sl.Count - 1 do
      if NumAfter(sl[i], 'silence_start:', v) then
      begin
        a := Max(0, v);
        open := True;
      end
      else if NumAfter(sl[i], 'silence_end:', v) then
      begin
        if open then
          Add(a, v);
        open := False;
      end;
    if open and (Len > a) then
      Add(a, Len);
  finally
    sl.Free;
  end;
end;

function KeepParts(InT, OutT: Double; const Removes: TTimeRanges; MinKeep: Double): TTimeRanges;
var
  r: TTimeRanges;
  i, j: Integer;
  t: TTimeRange;
  cur: Double;

  procedure Keep(X, Y: Double);
  begin
    if Y - X < MinKeep then
      Exit;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].A := X;
    Result[High(Result)].B := Y;
  end;

begin
  Result := nil;
  // chỉ phần nằm trong clip, sắp theo thời gian
  r := nil;
  for i := 0 to High(Removes) do
    if (Removes[i].B > InT) and (Removes[i].A < OutT) and (Removes[i].B > Removes[i].A) then
    begin
      SetLength(r, Length(r) + 1);
      r[High(r)].A := Max(InT, Removes[i].A);
      r[High(r)].B := Min(OutT, Removes[i].B);
    end;
  for i := 1 to High(r) do
  begin
    t := r[i];
    j := i - 1;
    while (j >= 0) and (r[j].A > t.A) do
    begin
      r[j + 1] := r[j];
      Dec(j);
    end;
    r[j + 1] := t;
  end;
  cur := InT;
  for i := 0 to High(r) do
  begin
    if r[i].A > cur then
      Keep(cur, r[i].A);
    cur := Max(cur, r[i].B);
  end;
  if OutT > cur then
    Keep(cur, OutT);
end;

procedure ReplaceClipParts(var P: TVidProject; Idx: Integer; const Parts: TTimeRanges);
var
  c: TVidClip;
  n, i, j: Integer;
begin
  if (Idx < 0) or (Idx > High(P.Clips)) or (Length(Parts) = 0) then
    Exit;
  c := P.Clips[Idx];
  n := Length(Parts);
  SetLength(P.Clips, Length(P.Clips) + n - 1);
  // dời các clip sau ra sau n - 1 chỗ
  for j := High(P.Clips) downto Idx + n do
    P.Clips[j] := P.Clips[j - n + 1];
  for i := 0 to n - 1 do
  begin
    P.Clips[Idx + i] := c;
    P.Clips[Idx + i].InT := Parts[i].A;
    P.Clips[Idx + i].OutT := Parts[i].B;
    if i > 0 then
      P.Clips[Idx + i].Trans := '';
  end;
end;

{ ───────── sửa bằng bản chữ / dời chữ theo phần đã cắt ───────── }

procedure SortRanges(var R: TTimeRanges);
var
  i, j: Integer;
  t: TTimeRange;
begin
  for i := 1 to High(R) do
  begin
    t := R[i];
    j := i - 1;
    while (j >= 0) and (R[j].A > t.A) do
    begin
      R[j + 1] := R[j];
      Dec(j);
    end;
    R[j + 1] := t;
  end;
end;

function MergeRanges(const R: TTimeRanges; MaxGap: Double): TTimeRanges;
var
  r2: TTimeRanges;
  i: Integer;
begin
  Result := nil;
  r2 := nil;
  for i := 0 to High(R) do
    if R[i].B > R[i].A then
    begin
      SetLength(r2, Length(r2) + 1);
      r2[High(r2)] := R[i];
    end;
  SortRanges(r2);
  for i := 0 to High(r2) do
    if (Length(Result) > 0) and (r2[i].A - Result[High(Result)].B < MaxGap) then
      Result[High(Result)].B := Max(Result[High(Result)].B, r2[i].B)
    else
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := r2[i];
    end;
end;

function AddGapItems(const W: TCutItems; Len, MinGap: Double): TCutItems;
var
  i: Integer;
  prev: Double;

  procedure Add(const It: TCutItem);
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := It;
  end;

  procedure AddGap(A, B: Double);
  var
    g: TCutItem;
  begin
    if B - A < MinGap then
      Exit;
    g := Default(TCutItem);
    g.A := A;
    g.B := B;
    g.Gap := True;
    Add(g);
  end;

begin
  Result := nil;
  prev := 0;
  for i := 0 to High(W) do
  begin
    if W[i].Gap then
      Continue;
    AddGap(prev, W[i].A);
    Add(W[i]);
    prev := Max(prev, W[i].B);
  end;
  if Len > 0 then
    AddGap(prev, Len);
end;

function CutItemsRemoves(const It: TCutItems; Len, Pad, Breath, MergeGap: Double): TTimeRanges;
var
  r: TTimeRanges;
  i, j: Integer;
  a, b: Double;
begin
  r := nil;
  i := 0;
  while i <= High(It) do
  begin
    if not It[i].Cut then
    begin
      Inc(i);
      Continue;
    end;
    j := i;
    while (j < High(It)) and It[j + 1].Cut do
      Inc(j);
    a := It[i].A;
    if not It[i].Gap then
      a := a - Pad
    else if a > 0.001 then
      a := a + Breath;
    b := It[j].B;
    if not It[j].Gap then
      b := b + Pad
    else if (Len <= 0) or (b < Len - 0.001) then
      b := b - Breath;
    a := Max(0, a);
    if Len > 0 then
      b := Min(Len, b);
    if b > a then
    begin
      SetLength(r, Length(r) + 1);
      r[High(r)].A := a;
      r[High(r)].B := b;
    end;
    i := j + 1;
  end;
  Result := MergeRanges(r, MergeGap);
end;

function CutsOnTimeline(const P: TVidProject; Idx: Integer; const Parts: TTimeRanges): TTimeRanges;
var
  c: TVidClip;
  st, cur, sp: Double;
  i: Integer;
  ps: TTimeRanges;

  procedure Add(A, B: Double);
  begin
    if B - A < 0.0005 then
      Exit;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].A := st + (A - c.InT) / sp;
    Result[High(Result)].B := st + (B - c.InT) / sp;
  end;

begin
  Result := nil;
  if (Idx < 0) or (Idx > High(P.Clips)) or (Length(Parts) = 0) then
    Exit;
  c := P.Clips[Idx];
  sp := Max(0.01, c.Speed);
  st := ClipStart(P, Idx);
  ps := MergeRanges(Parts, 0);
  cur := c.InT;
  for i := 0 to High(ps) do
  begin
    Add(cur, Min(c.OutT, ps[i].A));
    cur := Max(cur, ps[i].B);
  end;
  Add(cur, c.OutT);
end;

function MapAfterCuts(T: Double; const Cuts: TTimeRanges): Double;
var
  i: Integer;
begin
  Result := T;
  for i := 0 to High(Cuts) do
    if Cuts[i].A < T then
      Result := Result - (Min(T, Cuts[i].B) - Cuts[i].A);
end;

type
  { ánh xạ timeline cũ → mới: đoạn OldA..OldB (timeline cũ) giữ lại, bắt đầu ở NewA trên timeline mới; khe giữa các đoạn = phần bỏ }
  TMapSeg = record
    OldA, OldB, NewA: Double;
  end;
  TTimeMap = array of TMapSeg;

const
  MAP_END = 1e7;      // 115 ngày – đủ xa mà phép cộng / trừ vẫn chính xác tới micro giây

procedure AddSeg(var M: TTimeMap; OldA, OldB, NewA: Double);
begin
  if OldB - OldA < 0.0005 then
    Exit;
  SetLength(M, Length(M) + 1);
  M[High(M)].OldA := OldA;
  M[High(M)].OldB := OldB;
  M[High(M)].NewA := NewA;
end;

{ T trong đoạn giữ → vị trí mới; T trong phần bỏ → cuối phần giữ ngay trước (đầu phần giữ sau nếu không có) }
function MapT(const M: TTimeMap; T: Double): Double;
var
  i: Integer;
begin
  Result := T;
  for i := 0 to High(M) do
  begin
    if T < M[i].OldA then
    begin
      if i > 0 then
        Exit(M[i - 1].NewA + M[i - 1].OldB - M[i - 1].OldA);
      Exit(M[i].NewA);
    end;
    if T < M[i].OldB then
      Exit(M[i].NewA + T - M[i].OldA);
  end;
  if Length(M) > 0 then
    Result := M[High(M)].NewA + M[High(M)].OldB - M[High(M)].OldA;
end;

{ T trong phần bỏ → đầu phần giữ kế tiếp (timeline cũ), không thì T }
function ResumeT(const M: TTimeMap; T: Double): Double;
var
  i: Integer;
begin
  Result := T;
  for i := 0 to High(M) do
  begin
    if T < M[i].OldA then
      Exit(M[i].OldA);
    if T < M[i].OldB then
      Exit(T);
  end;
end;

function ShiftByMap(var P: TVidProject; const M: TTimeMap): Integer;
var
  n: Integer;

  procedure DoTexts(var Arr: TVidTexts);
  var
    i: Integer;
    a, b: Double;
  begin
    for i := High(Arr) downto 0 do
    begin
      a := MapT(M, Arr[i].T0);
      b := MapT(M, Arr[i].T1);
      if b - a < 0.05 then
      begin
        DeleteText(Arr, i);
        Inc(n);
      end
      else if not SameValue(a, Arr[i].T0, 0.0005) or not SameValue(b, Arr[i].T1, 0.0005) then
      begin
        Arr[i].T0 := a;
        Arr[i].T1 := b;
        Inc(n);
      end;
    end;
  end;

var
  i, j: Integer;
  a, b, e, x0, x1: Double;
  au: TVidAudio;
  pieces: TVidAudios;
  res: TVidAudios;
begin
  n := 0;
  DoTexts(P.Texts);
  DoTexts(P.Subs);
  for i := High(P.Overlays) downto 0 do
  begin
    a := MapT(M, P.Overlays[i].T0);
    b := MapT(M, P.Overlays[i].T1);
    if b - a < 0.05 then
    begin
      DeleteOverlay(P, i);
      Inc(n);
      Continue;
    end;
    if SameValue(a, P.Overlays[i].T0, 0.0005) and SameValue(b, P.Overlays[i].T1, 0.0005) then
      Continue;
    // video phủ bắt đầu trong đoạn bỏ: bỏ luôn phần hình đó để phần sau vẫn khớp
    e := ResumeT(M, P.Overlays[i].T0);
    if not P.Overlays[i].IsImage then
      P.Overlays[i].InT := P.Overlays[i].InT + (e - P.Overlays[i].T0);
    P.Overlays[i].T0 := a;
    P.Overlays[i].T1 := b;
    Inc(n);
  end;
  // âm thanh: giữ phần nằm trong các đoạn giữ (mỗi đoạn một mục) – phần rơi vào đoạn bỏ bị bỏ để tiếng vẫn khớp hình
  res := nil;
  for i := 0 to High(P.Audios) do
  begin
    au := P.Audios[i];
    pieces := nil;
    for j := 0 to High(M) do
    begin
      x0 := Max(au.At, M[j].OldA);
      x1 := Min(au.At + AudioLen(au), M[j].OldB);
      if x1 - x0 < 0.05 then
        Continue;
      SetLength(pieces, Length(pieces) + 1);
      pieces[High(pieces)] := au;
      pieces[High(pieces)].At := M[j].NewA + x0 - M[j].OldA;
      pieces[High(pieces)].InT := au.InT + x0 - au.At;
      pieces[High(pieces)].OutT := au.InT + x1 - au.At;
    end;
    if Length(pieces) = 0 then
    begin
      // nằm trọn trong đoạn bỏ (hoặc quá ngắn) → xoá
      if AudioLen(au) >= 0.05 then
      begin
        Inc(n);
        Continue;
      end;
      SetLength(pieces, 1);
      pieces[0] := au;
      pieces[0].At := MapT(M, au.At);
    end;
    if Length(pieces) > 1 then
      for j := 0 to High(pieces) do
        pieces[j].Fade := False   // fade 0,5 giây ở mỗi mối cắt giữa câu nghe rất lạ
    else if Length(pieces) = 1 then
      pieces[0].Fade := au.Fade;
    if (Length(pieces) <> 1) or not SameValue(pieces[0].At, au.At, 0.0005) or not SameValue(pieces[0].InT, au.InT, 0.0005) or
      not SameValue(pieces[0].OutT, au.OutT, 0.0005) then
      Inc(n);
    for j := 0 to High(pieces) do
    begin
      SetLength(res, Length(res) + 1);
      res[High(res)] := pieces[j];
    end;
  end;
  P.Audios := res;
  Result := n;
end;

function ShiftAfterCuts(var P: TVidProject; const Cuts: TTimeRanges): Integer;
var
  cs: TTimeRanges;
  m: TTimeMap;
  i: Integer;
  cur: Double;
begin
  Result := 0;
  cs := MergeRanges(Cuts, 0);
  if Length(cs) = 0 then
    Exit;
  m := nil;
  cur := -MAP_END;
  for i := 0 to High(cs) do
  begin
    if i = 0 then
      AddSeg(m, cur, cs[i].A, cur)
    else
      AddSeg(m, cur, cs[i].A, MapAfterCuts(cur, cs));
    cur := cs[i].B;
  end;
  AddSeg(m, cur, MAP_END, MapAfterCuts(cur, cs));
  Result := ShiftByMap(P, m);
end;

function ReplaceClipPartsShift(var P: TVidProject; Idx: Integer; const Parts: TTimeRanges): Integer;
var
  c: TVidClip;
  oS, oE, sp, nS, a, b: Double;
  ps: TTimeRanges;
  hasAfter: Boolean;
  m: TTimeMap;
  k, np: Integer;
begin
  Result := 0;
  if (Idx < 0) or (Idx > High(P.Clips)) or (Length(Parts) = 0) then
    Exit;
  c := P.Clips[Idx];
  sp := Max(0.01, c.Speed);
  ps := Parts;
  np := Length(ps);
  oS := ClipStart(P, Idx);
  hasAfter := Idx < High(P.Clips);
  if hasAfter then
    oE := ClipStart(P, Idx + 1)     // vùng chuyển cảnh ra thuộc clip sau
  else
    oE := oS + ClipLen(c);
  ReplaceClipParts(P, Idx, ps);
  m := nil;
  AddSeg(m, -MAP_END, oS, -MAP_END);
  for k := 0 to np - 1 do
  begin
    nS := ClipStart(P, Idx + k);
    a := Max(oS + (ps[k].A - c.InT) / sp, oS);
    b := Min(oS + (ps[k].B - c.InT) / sp, oE);
    AddSeg(m, a, b, nS + a - (oS + (ps[k].A - c.InT) / sp));
  end;
  if hasAfter then
    AddSeg(m, oE, MAP_END, ClipStart(P, Idx + np));
  Result := ShiftByMap(P, m);
end;

{ ───────── chống rung ───────── }

procedure StabRange(InT, OutT, Dur: Double; out A, B: Double);
const
  WHOLE = 180;     // file ≤ 3 phút: làm cả file (dài hơn: chống rung cả file mất nhiều phút cho một clip ngắn)
  MARGIN = 10;     // file dài hơn: thêm 10 giây mỗi bên
begin
  if (Dur > 0) and (Dur <= WHOLE) then
  begin
    A := 0;
    B := Dur;
    Exit;
  end;
  A := Max(0, InT - MARGIN);
  B := OutT + MARGIN;
  if Dur > 0 then
    B := Min(B, Dur);
  if B < A + 0.5 then
    B := A + 0.5;
end;

procedure ApplyStab(var C: TVidClip; const Stab: string; StabFrom, Dur: Double);
begin
  if C.OrigSrc <> '' then
    RevertStab(C);
  C.OrigSrc := C.Src;
  C.OrigDur := C.SrcDur;
  C.StabOff := StabFrom;
  C.Src := Stab;
  C.InT := Max(0, C.InT - StabFrom);
  C.OutT := Max(C.InT + 0.04, C.OutT - StabFrom);
  if Dur > 0 then
  begin
    C.SrcDur := Dur;
    C.OutT := Min(C.OutT, Dur);
  end;
end;

procedure RevertStab(var C: TVidClip);
begin
  if C.OrigSrc = '' then
    Exit;
  C.Src := C.OrigSrc;
  C.SrcDur := C.OrigDur;
  C.InT := C.InT + C.StabOff;
  C.OutT := C.OutT + C.StabOff;
  C.OrigSrc := '';
  C.OrigDur := 0;
  C.StabOff := 0;
end;

{ ───────── ảnh tổng hợp khung hình / ảnh bìa ───────── }

function SheetFontFile: string;
const
  SYS: array[0..7] of string = (
    'C:\Windows\Fonts\segoeui.ttf', 'C:\Windows\Fonts\arial.ttf',   {noi18n}
    '/System/Library/Fonts/Supplemental/Arial.ttf', '/Library/Fonts/Arial.ttf',   {noi18n}
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/usr/share/fonts/TTF/DejaVuSans.ttf',   {noi18n}
    '/usr/share/fonts/dejavu/DejaVuSans.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf');   {noi18n}
var
  i: Integer;
begin
  Result := AssetFile(ResFontBodyBold, 'Exo2-Bold.ttf');   {noi18n}
  if (Result <> '') and FileExists(Result) then
    Exit;
  for i := 0 to High(SYS) do
    if FileExists(SYS[i]) then
      Exit(SYS[i]);
  Result := '';
end;

function HmsStr(T: Double): string;
var
  s: Integer;
begin
  s := Max(0, Trunc(T));
  if s >= 3600 then
    Result := Format('%d:%.2d:%.2d', [s div 3600, (s div 60) mod 60, s mod 60])
  else
    Result := Format('%d:%.2d', [s div 60, s mod 60]);
end;

const
  KEY_GAP = 20;    // giây giữa hai khung lấy mẫu – từ mức này lấy khung khoá (khoảng khung khoá thường ≤ 10 giây)

function ContactSheetArgs(const Src, Dst, FontF, HeaderF: string; Dur: Double; W, H, Cols, Rows: Integer): TStringArray;
var
  a: TStringList;
  i, cnt, cw, ch, fs, hh: Integer;
  t: Double;
  fc, lab: string;
begin
  Cols := EnsureRange(Cols, 1, 8);
  Rows := EnsureRange(Rows, 1, 8);
  cnt := Cols * Rows;
  case Cols of
    1..3: cw := 560;
    4: cw := 460;
  else
    cw := 368;
  end;
  if (W > 0) and (H > 0) then
    ch := Round(cw * H / W)
  else
    ch := cw * 9 div 16;
  ch := EnsureRange(ch, cw div 3, cw * 2);
  ch := ch - ch mod 2;
  fs := Max(14, ch div 10);
  a := TStringList.Create;
  try
    fc := '';
    for i := 0 to cnt - 1 do
    begin
      // giữa từng ô thời gian – không lấy sát cuối file (có file không giải mã được khung cuối)
      t := Max(0, Dur) * (i + 0.5) / cnt;
      // ô cách nhau ≥ 20 giây: chỉ giải mã khung khoá gần nhất trước mốc (nhanh hơn nhiều với video dài; mốc ghi là gần đúng)
      if Max(0, Dur) / cnt >= KEY_GAP then
      begin
        a.Add('-skip_frame');
        a.Add('nokey');
        a.Add('-noaccurate_seek');
      end;
      a.Add('-ss');
      a.Add(N(t));
      a.Add('-i');
      a.Add(Src);
      fc := fc + Format('[%d:v]trim=end_frame=1,setpts=PTS-STARTPTS,scale=%d:%d:force_original_aspect_ratio=decrease,' +
        'pad=%d:%d:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,format=rgb24', [i, cw, ch, cw, ch]);
      if FontF <> '' then
      begin
        lab := StringReplace(HmsStr(t), ':', '\:', [rfReplaceAll]);
        fc := fc + Format(',drawtext=fontfile=%s:expansion=none:text=''%s'':fontsize=%d:fontcolor=white:' +
          'box=1:boxcolor=black@0.6:boxborderw=4:x=w-tw-8:y=h-th-8', [FontF, lab, fs]);
      end;
      fc := fc + Format('[c%d];', [i]);
    end;
    for i := 0 to cnt - 1 do
      fc := fc + Format('[c%d]', [i]);
    fc := fc + Format('concat=n=%d:v=1:a=0,tile=%dx%d:padding=8:margin=12:color=white', [cnt, Cols, Rows]);
    if (FontF <> '') and (HeaderF <> '') then
    begin
      hh := 64;
      fc := fc + Format(',pad=iw:ih+%d:0:%d:color=white,drawtext=fontfile=%s:expansion=none:textfile=%s:' +
        'fontsize=26:fontcolor=0x1F2937:x=14:y=(%d-th)/2+6', [hh, hh, FontF, HeaderF, hh]);
    end;
    a.Add('-filter_complex');
    a.Add(fc);
    a.Add('-an');
    a.Add('-frames:v');
    a.Add('1');
    a.Add(Dst);
    SetLength(Result, a.Count);
    for i := 0 to a.Count - 1 do
      Result[i] := a[i];
  finally
    a.Free;
  end;
end;

function CoverArgs(const Src, Dst: string; A, Len: Double): TStringArray;
const
  SAMPLES = 8;
var
  i: Integer;
  fc: string;
  key: Boolean;
begin
  // SAMPLES khung rải đều trong đoạn (mỗi khung tua nhanh tới chỗ – không giải mã cả đoạn), bộ lọc thumbnail chọn một;
  // mẫu cách nhau ≥ KEY_GAP giây: chỉ giải mã khung khoá gần nhất
  key := Max(0.5, Len) / SAMPLES >= KEY_GAP;
  Result := nil;
  fc := '';
  for i := 0 to SAMPLES - 1 do
  begin
    if key then
      Result := Concat(Result, ['-skip_frame', 'nokey', '-noaccurate_seek']);
    Result := Concat(Result, ['-ss', N(Max(0, A) + Max(0.5, Len) * (i + 0.5) / SAMPLES), '-i', Src]);
    fc := fc + Format('[%d:v]trim=end_frame=1,setpts=PTS-STARTPTS,setsar=1[f%d];', [i, i]);
  end;
  for i := 0 to SAMPLES - 1 do
    fc := fc + Format('[f%d]', [i]);
  fc := fc + Format('concat=n=%d:v=1:a=0,thumbnail=%d', [SAMPLES, SAMPLES]);
  Result := Concat(Result, ['-filter_complex', fc, '-an', '-frames:v', '1', Dst]);
end;

end.
