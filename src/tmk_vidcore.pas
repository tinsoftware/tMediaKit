{ tMediaKit – tVid · lõi dựng video (không phụ thuộc LCL):
  - Project: một track hình (clip video / ảnh nối tiếp, mỗi clip có điểm vào / ra, tốc độ, âm lượng), track chữ, track phụ đề,
    một nhạc nền (lặp, âm lượng riêng); khung 16:9 / 9:16 / 1:1 / 4:5, nền mờ hoặc viền đen khi clip lệch tỉ lệ.
  - Lưu / mở project .tmkv (JSON); nhập EDL (CMX 3600 – Premiere, DaVinci Resolve, Vegas xuất được).
  - Dựng lệnh ffmpeg xuất video: mỗi clip cắt + đổi tốc độ + đưa về khung → nối (concat) → chữ & phụ đề (ASS) → trộn nhạc nền.
  - Phụ đề tự động: whisper.cpp trên tiếng của cả timeline → SRT → track phụ đề. }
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
  end;
  TVidClips = array of TVidClip;

  TTextPos = (tpBottom, tpCenter, tpTop);

  TVidText = record
    Text: string;
    T0, T1: Double;        // giây trên timeline
    Pos: TTextPos;
    Size: Integer;         // cỡ chữ ở khung cao 1080
  end;
  TVidTexts = array of TVidText;

  TVidProject = record
    Clips: TVidClips;
    Texts: TVidTexts;
    Subs: TVidTexts;
    Music: string;
    MusicVol: Double;
    Aspect: string;        // '16:9' | '9:16' | '1:1' | '4:5'
    BlurBg: Boolean;
  end;

const
  ASPECTS: array[0..3] of string = ('16:9', '9:16', '1:1', '4:5');
  IMAGE_SEC = 4;           // ảnh thêm vào timeline dài mặc định 4 giây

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

implementation

uses
  StrUtils, Math, fpjson, jsonparser;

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
end;

function ClipLen(const C: TVidClip): Double;
begin
  Result := Max(0, C.OutT - C.InT) / Max(0.01, C.Speed);
end;

function ClipStart(const P: TVidProject; Idx: Integer): Double;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to Min(Idx, Length(P.Clips)) - 1 do
    Result := Result + ClipLen(P.Clips[i]);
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
  a := 0;
  for i := 0 to High(P.Clips) do
  begin
    l := ClipLen(P.Clips[i]);
    if (T >= a) and (T < a + l) then
    begin
      SrcT := P.Clips[i].InT + (T - a) * P.Clips[i].Speed;
      Exit(i);
    end;
    a := a + l;
  end;
  Result := -1;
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
  if Aspect = '9:16' then
  begin
    W := 1080; H := 1920;
  end
  else if Aspect = '1:1' then
  begin
    W := 1080; H := 1080;
  end
  else if Aspect = '4:5' then
  begin
    W := 1080; H := 1350;
  end
  else
  begin
    W := 1920; H := 1080;
  end;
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
    root.Add('version', 1);
    root.Add('aspect', P.Aspect);
    root.Add('blurBg', P.BlurBg);
    root.Add('music', P.Music);
    root.Add('musicVol', P.MusicVol);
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
      arr.Add(o);
    end;
    root.Add('clips', arr);
    root.Add('texts', TextsToJson(P.Texts));
    root.Add('subs', TextsToJson(P.Subs));
    sl.Text := root.FormatJSON;
    try
      sl.SaveToFile(FN);
      Result := True;
    except
      Result := False;
    end;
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
      P.Music := root.Get('music', '');
      P.MusicVol := root.Get('musicVol', 0.3);
      arr := root.Find('clips', jtArray) as TJSONArray;
      if arr <> nil then
        for i := 0 to arr.Count - 1 do
        begin
          o := arr.Objects[i];
          c := Default(TVidClip);
          c.Src := o.Get('src', '');
          c.IsImage := o.Get('image', False);
          c.SrcDur := o.Get('srcDur', 0.0);
          c.InT := o.Get('in', 0.0);
          c.OutT := o.Get('out', 0.0);
          c.Speed := o.Get('speed', 1.0);
          c.Vol := o.Get('vol', 1.0);
          c.HasAudio := o.Get('audio', True);
          AddClip(P, c);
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
        c := Default(TVidClip);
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

function SaveTextsAss(const FN: string; const P: TVidProject; W, H: Integer): Boolean;
const
  AN: array[TTextPos] of Integer = (2, 5, 8);
var
  sl: TStringList;
  i, fs: Integer;
  k: Double;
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
    sl.Add('');
    sl.Add('[Events]');
    sl.Add('Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text');
    for i := 0 to High(P.Subs) do
      sl.Add(Format('Dialogue: 0,%s,%s,Sub,,0,0,0,,%s', [AssTime(P.Subs[i].T0), AssTime(P.Subs[i].T1), AssText(P.Subs[i].Text)]));
    for i := 0 to High(P.Texts) do
    begin
      fs := Round(Max(16, P.Texts[i].Size) * k);
      sl.Add(Format('Dialogue: 1,%s,%s,Txt,,0,0,0,,{\an%d\fs%d}%s', [AssTime(P.Texts[i].T0), AssTime(P.Texts[i].T1),
        AN[P.Texts[i].Pos], fs, AssText(P.Texts[i].Text)]));
    end;
    try
      sl.SaveToFile(FN);
      Result := True;
    except
      Result := False;
    end;
  finally
    sl.Free;
  end;
end;

function AtempoOf(F: Double): string;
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

{ ───────── xuất ───────── }

function ExportArgs(const P: TVidProject; const Dst, AssFile, FontDir: string; Small, Gpu, AudioOnly: Boolean;
  FromT, Len: Double): TStringArray;
var
  a: TStringList;
  fc, v, au, cat: string;
  i, w, h, nIn, mi: Integer;
  c: TVidClip;
  total, l: Double;

  procedure Add2(const X, Y: string);
  begin
    a.Add(X);
    a.Add(Y);
  end;

begin
  OutSize(P.Aspect, Small, w, h);
  total := ProjDur(P);
  a := TStringList.Create;
  try
    // đầu vào: mỗi clip một input (ảnh: lặp 1 khung trong thời lượng của clip)
    for i := 0 to High(P.Clips) do
    begin
      c := P.Clips[i];
      if c.IsImage then
      begin
        Add2('-loop', '1');
        Add2('-framerate', '30');
        Add2('-t', N(ClipLen(c)));
      end;
      Add2('-i', c.Src);
    end;
    nIn := Length(P.Clips);
    mi := -1;
    if (P.Music <> '') and FileExists(P.Music) then
    begin
      Add2('-stream_loop', '-1');
      Add2('-i', P.Music);
      mi := nIn;
    end;
    fc := '';
    cat := '';
    for i := 0 to High(P.Clips) do
    begin
      c := P.Clips[i];
      l := ClipLen(c);
      if not AudioOnly then
      begin
        if c.IsImage then
          v := Format('[%d:v]setpts=PTS-STARTPTS', [i])
        else
          v := Format('[%d:v]trim=start=%s:end=%s,setpts=(PTS-STARTPTS)/%s', [i, N(c.InT), N(c.OutT), N(c.Speed)]);
        if P.BlurBg then
          v := v + Format(',split[s%da][s%db];[s%da]scale=%d:%d:force_original_aspect_ratio=increase,crop=%d:%d,boxblur=20:2[s%dbg];' +
            '[s%db]scale=%d:%d:force_original_aspect_ratio=decrease[s%dfg];[s%dbg][s%dfg]overlay=(W-w)/2:(H-h)/2',
            [i, i, i, w, h, w, h, i, i, w, h, i, i, i])
        else
          v := v + Format(',scale=%d:%d:force_original_aspect_ratio=decrease,pad=%d:%d:(ow-iw)/2:(oh-ih)/2:black', [w, h, w, h]);
        v := v + Format(',fps=30,format=yuv420p,setsar=1[v%d];', [i]);
        fc := fc + v;
        cat := cat + Format('[v%d]', [i]);
      end;
      if c.HasAudio and not c.IsImage then
        au := Format('[%d:a]atrim=start=%s:end=%s,asetpts=PTS-STARTPTS,%s,volume=%s,aresample=48000,' +
          'aformat=sample_fmts=fltp:channel_layouts=stereo[a%d];', [i, N(c.InT), N(c.OutT), AtempoOf(c.Speed), N(c.Vol), i])
      else
        au := Format('anullsrc=r=48000:cl=stereo,atrim=duration=%s,aformat=sample_fmts=fltp:channel_layouts=stereo[a%d];', [N(l), i]);
      fc := fc + au;
      cat := cat + Format('[a%d]', [i]);
    end;
    if AudioOnly then
      fc := fc + cat + Format('concat=n=%d:v=0:a=1[ca]', [nIn])
    else
      fc := fc + cat + Format('concat=n=%d:v=1:a=1[cv][ca]', [nIn]);
    if not AudioOnly then
    begin
      if AssFile <> '' then
      begin
        fc := fc + ';[cv]ass=filename=' + AssFile;
        if FontDir <> '' then
          fc := fc + ':fontsdir=' + FontDir;
        fc := fc + '[vout]';
      end
      else
        fc := fc + ';[cv]null[vout]';
    end;
    if (mi >= 0) and not AudioOnly then
      fc := fc + Format(';[%d:a]volume=%s,aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,atrim=duration=%s[m];' +
        '[ca][m]amix=inputs=2:duration=first:dropout_transition=0:normalize=0[aout]', [mi, N(P.MusicVol), N(total)])
    else
      fc := fc + ';[ca]anull[aout]';
    Add2('-filter_complex', fc);
    if not AudioOnly then
      Add2('-map', '[vout]');
    Add2('-map', '[aout]');
    if FromT > 0 then
      Add2('-ss', N(FromT));
    if Len > 0 then
      Add2('-t', N(Len));
    if AudioOnly then
    begin
      Add2('-ac', '1');
      Add2('-ar', '16000');
      Add2('-c:a', 'pcm_s16le');
    end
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
      Add2('-pix_fmt', 'yuv420p');
      Add2('-c:a', 'aac');
      Add2('-b:a', '192k');
      Add2('-movflags', '+faststart');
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
end;

end.
