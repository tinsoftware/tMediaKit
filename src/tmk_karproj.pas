{ tMediaKit – tKar · project karaoke (.tmkk) và lệnh ffmpeg dựng video / beat. Không phụ thuộc LCL – dùng chung cho
  giao diện (tmk_kar), hàng đợi xuất nhiều bài và tMediaKit-cli (--kar-render).
  - Project: file nhạc, lời có thời gian từng chữ + vai song ca, tên bài / ca sĩ, nền (màu / ảnh / video lặp), cách khử giọng
    (không · lọc kênh giữa · bản beat do AI tách sẵn), tông ±6 nửa cung, tốc độ 0,8–1,2 (giữ tông), đếm nhịp.
  - Đổi tốc độ: nhạc qua atempo, mọi mốc lời nhân 1 / tốc độ – chữ vẫn khớp nhạc. }
unit tmk_karproj;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tmk_karcore;

const
  VOCAL_KEEP = 0;      // giữ nguyên giọng ca
  VOCAL_FILTER = 1;    // trừ kênh giữa (ffmpeg)
  VOCAL_BEAT = 2;      // dùng file beat (AI tách sẵn – Instrumental)

type
  TKarProject = record
    Audio: string;          // nhạc gốc
    Instrumental: string;   // beat do AI tách (VOCAL_BEAT)
    Lines: TKarLines;
    Title, Artist: string;
    Bg: string;             // '' = nền màu
    Vocal: Integer;
    Key: Integer;           // -6..6 nửa cung
    Tempo: Double;          // 0.8..1.2
    Countdown: Boolean;
    Duration: Double;       // giây (nhạc gốc)
    FontSize: Integer;      // KAR_SIZES – 0 = mặc định (78 ở khung 1080p)
    SungColor: Integer;     // chỉ số KAR_COLORS – màu chữ đã hát (lời không chia vai)
    TwoTracks: Boolean;     // MP4 / MKV hai rãnh tiếng: 1 = Beat (mặc định), 2 = Có lời (bài gốc, cùng tông / tốc độ)
  end;

const
  KAR_SIZES: array[0..3] of Integer = (64, 78, 92, 108);
  KAR_COLORS: array[0..5] of string = ('#FDE047', '#FB923C', '#4ADE80', '#22D3EE', '#F472B6', '#F87171');

function NewKarProject: TKarProject;
function KarSaveProject(const FN: string; const P: TKarProject): Boolean;
function KarLoadProject(const FN: string; out P: TKarProject; out Err: string): Boolean;
{ chuỗi bộ lọc âm thanh: khử giọng (bộ lọc), tông, tốc độ – '' nếu giữ nguyên }
function KarAudioFilter(const P: TKarProject): string;
{ file âm thanh nguồn của video: beat AI nếu chọn và có, không thì nhạc gốc }
function KarAudioSource(const P: TKarProject): string;
{ bộ lọc rãnh "Có lời": nhạc gốc chỉ đổi tông / tốc độ (không khử giọng) }
function KarVocalFilter(const P: TKarProject): string;
{ hai rãnh tiếng có nghĩa: có khử giọng / beat (Giữ nguyên giọng ca thì hai rãnh giống hệt nhau) }
function KarTwoTracksUseful(const P: TKarProject): Boolean;
{ lời đã áp tốc độ + style (tên bài, ca sĩ, đếm nhịp) → file ASS }
function KarWriteAss(const P: TKarProject; const FN: string): Boolean;
{ lệnh ffmpeg dựng video karaoke 1920 × 1080 (Small: 960 × 540, ultrafast – xem thử). FromT / Len theo thời gian video
  (đã áp tốc độ); AssFile do KarWriteAss tạo; FontDir: thư mục phông (có thể ''). }
function KarRenderArgs(const P: TKarProject; const Dst, AssFile, FontDir: string; FromT, Len: Double; Small: Boolean): TStringArray;
{ lệnh ffmpeg xuất beat (âm thanh đã khử giọng / đổi tông / tốc độ) theo đuôi Dst (.mp3 .m4a .wav .flac) }
function KarBeatArgs(const P: TKarProject; const Dst: string): TStringArray;
{ thời lượng video (giây) sau khi đổi tốc độ }
function KarOutDuration(const P: TKarProject): Double;
{ CD+G (MP3+G): file nhạc cùng tên cạnh .cdg ('' nếu không có) }
function KarCdgAudio(const Cdg: string): string;
{ gói .zip MP3+G → giải ra OutDir; True nếu có .cdg (Audio có thể '') }
function KarMp3gUnzip(const Zip, OutDir: string; out Cdg, Audio: string): Boolean;
{ lệnh ffmpeg dựng MP4 1920 × 1080 từ CD+G + nhạc (hình CD+G phóng to giữ điểm ảnh, viền đen hai bên) }
function KarCdgArgs(const Cdg, Audio, Dst: string): TStringArray;
{ kiểu chữ ASS theo project (cỡ chữ, màu, tên bài, ca sĩ, đếm nhịp) }
function KarProjStyle(const P: TKarProject): TKarStyle;

implementation

uses
  StrUtils, Math, fpjson, jsonparser, tmk_sys, tmk_media, tmk_i18n;

function DotFS: TFormatSettings;
begin
  Result := DefaultFormatSettings;
  Result.DecimalSeparator := '.';
end;

function N(V: Double): string;
begin
  Result := FormatFloat('0.###', V, DotFS);
end;

function NewKarProject: TKarProject;
begin
  Result := Default(TKarProject);
  Result.Vocal := VOCAL_FILTER;
  Result.Tempo := 1;
  Result.Countdown := True;
end;

function KarSaveProject(const FN: string; const P: TKarProject): Boolean;
var
  root, lo, wo: TJSONObject;
  lines, words: TJSONArray;
  i, j: Integer;
  sl: TStringList;
begin
  root := TJSONObject.Create;
  sl := TStringList.Create;
  try
    root.Add('app', 'tMediaKit');   {noi18n}
    root.Add('kind', 'tkar');
    root.Add('version', 1);
    root.Add('audio', P.Audio);
    root.Add('instrumental', P.Instrumental);
    root.Add('title', P.Title);
    root.Add('artist', P.Artist);
    root.Add('bg', P.Bg);
    root.Add('vocal', P.Vocal);
    root.Add('key', P.Key);
    root.Add('tempo', P.Tempo);
    root.Add('countdown', P.Countdown);
    root.Add('fontSize', P.FontSize);
    root.Add('sungColor', P.SungColor);
    root.Add('twoTracks', P.TwoTracks);
    root.Add('duration', P.Duration);
    lines := TJSONArray.Create;
    for i := 0 to High(P.Lines) do
    begin
      lo := TJSONObject.Create;
      lo.Add('role', P.Lines[i].Role);
      words := TJSONArray.Create;
      for j := 0 to High(P.Lines[i].Words) do
      begin
        wo := TJSONObject.Create;
        wo.Add('t', P.Lines[i].Words[j].Text);
        wo.Add('a', P.Lines[i].Words[j].T0);
        wo.Add('b', P.Lines[i].Words[j].T1);
        words.Add(wo);
      end;
      lo.Add('words', words);
      lines.Add(lo);
    end;
    root.Add('lines', lines);
    sl.Text := root.FormatJSON;
    Result := SaveStringsAtomic(sl, FN);   // ghi .tmp rồi đổi tên – không làm hỏng file cũ khi mất điện / ổ đầy
  finally
    sl.Free;
    root.Free;
  end;
end;

function KarLoadProject(const FN: string; out P: TKarProject; out Err: string): Boolean;
var
  sl: TStringList;
  js: TJSONData;
  root, lo, wo: TJSONObject;
  lines, words: TJSONArray;
  i, j: Integer;
  base: string;

  { đường dẫn tương đối (project chép sang máy khác) → so với thư mục project }
  function Fix(const S: string): string;
  begin
    Result := S;
    if (S <> '') and not FileExists(S) and FileExists(base + ExtractFileName(S)) then
      Result := base + ExtractFileName(S);
  end;

begin
  Result := False;
  Err := '';
  P := NewKarProject;
  base := ExtractFilePath(ExpandFileName(FN));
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
      P.Audio := Fix(root.Get('audio', ''));
      P.Instrumental := Fix(root.Get('instrumental', ''));
      P.Title := root.Get('title', '');
      P.Artist := root.Get('artist', '');
      P.Bg := Fix(root.Get('bg', ''));
      P.Vocal := root.Get('vocal', VOCAL_FILTER);
      P.Key := EnsureRange(root.Get('key', 0), -6, 6);
      P.Tempo := EnsureRange(root.Get('tempo', 1.0), 0.5, 2.0);
      P.Countdown := root.Get('countdown', True);
      P.FontSize := root.Get('fontSize', 0);
      P.SungColor := EnsureRange(root.Get('sungColor', 0), 0, High(KAR_COLORS));
      P.Duration := root.Get('duration', 0.0);
      P.TwoTracks := root.Get('twoTracks', False);
      lines := root.Find('lines', jtArray) as TJSONArray;
      if lines <> nil then
      begin
        SetLength(P.Lines, lines.Count);
        for i := 0 to lines.Count - 1 do
        begin
          lo := lines.Objects[i];
          P.Lines[i].Role := lo.Get('role', 0);
          words := lo.Find('words', jtArray) as TJSONArray;
          if words = nil then
            Continue;
          SetLength(P.Lines[i].Words, words.Count);
          for j := 0 to words.Count - 1 do
          begin
            wo := words.Objects[j];
            P.Lines[i].Words[j].Text := wo.Get('t', '');
            P.Lines[i].Words[j].T0 := wo.Get('a', -1.0);
            P.Lines[i].Words[j].T1 := wo.Get('b', -1.0);
          end;
        end;
      end;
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

function Atempo(F: Double): string;
begin
  Result := '';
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

function KarAudioSource(const P: TKarProject): string;
begin
  if (P.Vocal = VOCAL_BEAT) and (P.Instrumental <> '') and FileExists(P.Instrumental) then
    Result := P.Instrumental
  else
    Result := P.Audio;
end;

function KarAudioFilter(const P: TKarProject): string;
var
  k, tempo: Double;
begin
  Result := 'aresample=44100';
  if (P.Vocal = VOCAL_FILTER) or ((P.Vocal = VOCAL_BEAT) and (KarAudioSource(P) = P.Audio)) then
    // trừ kênh giữa: chỉ có nghĩa với bản stereo – đưa về 2 kênh trước để file mono không làm lỗi bộ lọc
    Result := Result + ',aformat=channel_layouts=stereo,pan=stereo|c0=c0-c1|c1=c0-c1';
  tempo := P.Tempo;
  if tempo <= 0 then
    tempo := 1;
  if P.Key <> 0 then
  begin
    k := Power(2, P.Key / 12);
    // đổi tông giữ tốc độ: asetrate (tông + tốc độ ×k) rồi atempo 1/k; gộp luôn đổi tốc độ
    Result := Result + Format(',asetrate=44100*%s,aresample=44100,%s', [N(k), Atempo(tempo / k)]);
  end
  else if Abs(tempo - 1) > 0.001 then
    Result := Result + ',' + Atempo(tempo);
end;

function KarVocalFilter(const P: TKarProject): string;
var
  q: TKarProject;
begin
  q := P;
  q.Vocal := VOCAL_KEEP;
  Result := KarAudioFilter(q);
end;

function KarTwoTracksUseful(const P: TKarProject): Boolean;
begin
  Result := P.Vocal <> VOCAL_KEEP;
end;

function KarOutDuration(const P: TKarProject): Double;
begin
  if P.Tempo > 0 then
    Result := P.Duration / P.Tempo
  else
    Result := P.Duration;
end;

function KarWriteAss(const P: TKarProject; const FN: string): Boolean;
var
  L: TKarLines;
  st: TKarStyle;
  i: Integer;
begin
  // chép lời (mảng động trong record là tham chiếu – không sửa lời của project)
  SetLength(L, Length(P.Lines));
  for i := 0 to High(P.Lines) do
  begin
    L[i].Role := P.Lines[i].Role;
    L[i].Words := Copy(P.Lines[i].Words);
  end;
  KarFillTimes(L, P.Duration);
  if (P.Tempo > 0) and (Abs(P.Tempo - 1) > 0.001) then
    KarScale(L, 1 / P.Tempo);
  st := KarProjStyle(P);
  Result := KarSaveAss(FN, L, st);
end;

function KarProjStyle(const P: TKarProject): TKarStyle;
begin
  Result := KarDefaultStyle;
  if P.FontSize > 0 then
    Result.Size := EnsureRange(P.FontSize, 40, 140);
  Result.ColSung := KAR_COLORS[EnsureRange(P.SungColor, 0, High(KAR_COLORS))];
  Result.Title := P.Title;
  Result.Artist := P.Artist;
  Result.Countdown := P.Countdown;
end;

{ đường dẫn trong bộ lọc ffmpeg: C:\a b\x.ass → 'C\:/a b/x.ass' }
function FPath(const S: string): string;
begin
  Result := FilterPath(S);   // thoát 2 tầng – tmk_media
end;

function ToArr(A: TStringList): TStringArray;
var
  i: Integer;
begin
  SetLength(Result, A.Count);
  for i := 0 to A.Count - 1 do
    Result[i] := A[i];
end;

function KarRenderArgs(const P: TKarProject; const Dst, AssFile, FontDir: string; FromT, Len: Double; Small: Boolean): TStringArray;
var
  a: TStringList;
  e, de, vf, src: string;
  two: Boolean;
begin
  a := TStringList.Create;
  try
    // hai rãnh tiếng: chỉ bản xuất thật ra MP4 / MKV / MOV (xem thử giữ một rãnh) và chỉ khi hai rãnh khác nhau
    de := LowerCase(ExtractFileExt(Dst));
    two := P.TwoTracks and not Small and KarTwoTracksUseful(P) and ((de = '.mp4') or (de = '.mkv') or (de = '.mov'));
    e := LowerCase(ExtractFileExt(P.Bg));
    if (P.Bg = '') or not FileExists(P.Bg) then
    begin
      a.Add('-f'); a.Add('lavfi'); a.Add('-i'); a.Add('color=c=0x0F172A:s=1920x1080:r=25');
    end
    else if (e = '.mp4') or (e = '.mov') or (e = '.mkv') or (e = '.webm') then
    begin
      a.Add('-stream_loop'); a.Add('-1'); a.Add('-i'); a.Add(P.Bg);
    end
    else
    begin
      a.Add('-loop'); a.Add('1'); a.Add('-framerate'); a.Add('25'); a.Add('-i'); a.Add(P.Bg);
    end;
    // xem thử từ giữa bài: tua ngay ở đầu vào nhạc (nhanh – trước đây -ss sau đầu vào phải dựng hết đoạn từ đầu bài) theo thời gian
    // nguồn = thời gian video × Tempo; chữ ASS giữ mốc tuyệt đối bằng cách cộng FromT vào pts trước bộ lọc ass rồi đưa về 0
    if FromT > 0 then
    begin
      a.Add('-ss'); a.Add(N(FromT * Max(0.1, P.Tempo)));
    end;
    src := KarAudioSource(P);
    a.Add('-i'); a.Add(src);
    // rãnh "Có lời" lấy từ nhạc gốc: beat AI là file riêng → thêm đầu vào thứ 3 (cùng điểm tua)
    if two and (src <> P.Audio) then
    begin
      if FromT > 0 then
      begin
        a.Add('-ss'); a.Add(N(FromT * Max(0.1, P.Tempo)));
      end;
      a.Add('-i'); a.Add(P.Audio);
    end;
    vf := 'scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,setsar=1,fps=25';
    if FromT > 0 then
      vf := vf + ',setpts=PTS+' + N(FromT) + '/TB';
    vf := vf + ',ass=filename=' + FPath(AssFile);
    if FontDir <> '' then
      vf := vf + ':fontsdir=' + FPath(FontDir);
    if FromT > 0 then
      vf := vf + ',setpts=PTS-STARTPTS';
    if Small then
      vf := vf + ',scale=960:540';
    // chỉ rãnh tiếng đầu tiên của file nhạc (file có nhiều rãnh – VD MKV beat + có lời – không sinh thêm rãnh ngoài ý muốn)
    a.Add('-map'); a.Add('0:v'); a.Add('-map'); a.Add('1:a:0');
    a.Add('-vf'); a.Add(vf);
    if two then
    begin
      // mỗi rãnh một bộ lọc riêng (-filter:a:N); rãnh 1 Beat mặc định, rãnh 2 Có lời – trình phát chọn rãnh
      a.Add('-map');
      if src <> P.Audio then a.Add('2:a:0') else a.Add('1:a:0');   // cùng nguồn: lấy lại rãnh 1:a:0 lần nữa
      a.Add('-filter:a:0'); a.Add(KarAudioFilter(P));
      a.Add('-filter:a:1'); a.Add(KarVocalFilter(P));
      a.Add('-metadata:s:a:0'); a.Add('title=' + _('Beat'));
      a.Add('-metadata:s:a:1'); a.Add('title=' + _('Có lời'));
      if de <> '.mkv' then
      begin
        // MP4 / MOV: trình phát đọc tên rãnh ở handler_name (title chỉ MKV giữ)
        a.Add('-metadata:s:a:0'); a.Add('handler_name=' + _('Beat'));
        a.Add('-metadata:s:a:1'); a.Add('handler_name=' + _('Có lời'));
      end;
      a.Add('-disposition:a:0'); a.Add('default');
      a.Add('-disposition:a:1'); a.Add('0');
    end
    else
    begin
      a.Add('-af'); a.Add(KarAudioFilter(P));
    end;
    if Len > 0 then
    begin
      a.Add('-t'); a.Add(N(Len));
    end;
    a.Add('-c:v'); a.Add('libx264');
    a.Add('-preset');
    if Small then a.Add('ultrafast') else a.Add('veryfast');
    a.Add('-crf'); a.Add('20');
    a.Add('-pix_fmt'); a.Add('yuv420p');
    a.Add('-c:a'); a.Add('aac'); a.Add('-b:a'); a.Add('192k');
    a.Add('-shortest');
    a.Add('-movflags'); a.Add('+faststart');
    a.Add(Dst);
    Result := ToArr(a);
  finally
    a.Free;
  end;
end;

function KarBeatArgs(const P: TKarProject; const Dst: string): TStringArray;
var
  a: TStringList;
  e: string;
begin
  a := TStringList.Create;
  try
    a.Add('-i'); a.Add(KarAudioSource(P));
    a.Add('-vn');
    a.Add('-af'); a.Add(KarAudioFilter(P));
    e := LowerCase(ExtractFileExt(Dst));
    if e = '.mp3' then
    begin
      a.Add('-c:a'); a.Add('libmp3lame'); a.Add('-q:a'); a.Add('2');
    end
    else if (e = '.m4a') or (e = '.aac') then
    begin
      a.Add('-c:a'); a.Add('aac'); a.Add('-b:a'); a.Add('192k');
    end
    else if e = '.flac' then
    begin
      a.Add('-c:a'); a.Add('flac');
    end
    else
    begin
      a.Add('-c:a'); a.Add('pcm_s16le');
    end;
    a.Add(Dst);
    Result := ToArr(a);
  finally
    a.Free;
  end;
end;

const
  CDG_AUDIO: array[0..5] of string = ('.mp3', '.ogg', '.wav', '.flac', '.m4a', '.wma');

function KarCdgAudio(const Cdg: string): string;
var
  sr: TSearchRec;
  base, dir: string;
  i: Integer;
begin
  Result := '';
  base := ChangeFileExt(ExtractFileName(Cdg), '');
  dir := ExtractFilePath(ExpandFileName(Cdg));
  // tên giống hệt (không phân biệt hoa thường – đĩa Windows / Linux)
  if FindFirst(dir + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if SameText(ChangeFileExt(sr.Name, ''), base) then
        for i := 0 to High(CDG_AUDIO) do
          if SameText(ExtractFileExt(sr.Name), CDG_AUDIO[i]) then
            Exit(dir + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
end;

function KarMp3gUnzip(const Zip, OutDir: string; out Cdg, Audio: string): Boolean;
var
  sr: TSearchRec;
  err: string;
begin
  Cdg := '';
  Audio := '';
  // zip MP3+G tải từ mạng: không tin tên mục (zip slip) – chỉ lấy file, bỏ thư mục con
  if not SafeUnzip(Zip, OutDir, True, err) then
    Exit(False);
  if FindFirst(IncludeTrailingPathDelimiter(OutDir) + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if SameText(ExtractFileExt(sr.Name), '.cdg') then
      begin
        Cdg := IncludeTrailingPathDelimiter(OutDir) + sr.Name;
        Break;
      end;
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  Result := Cdg <> '';
  if Result then
    Audio := KarCdgAudio(Cdg);
end;

function KarCdgArgs(const Cdg, Audio, Dst: string): TStringArray;
const
  VF = 'fps=30,scale=-2:1080:flags=neighbor,pad=1920:1080:(ow-iw)/2:0:black,setsar=1,format=yuv420p';   {noi18n}
begin
  if Audio <> '' then
    Result := ['-i', Cdg, '-i', Audio, '-map', '0:v', '-map', '1:a', '-vf', VF, '-c:v', 'libx264', '-preset', 'veryfast',
      '-crf', '18', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', Dst]
  else
    Result := ['-i', Cdg, '-vf', VF, '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '18', '-movflags', '+faststart', Dst];
end;

end.
