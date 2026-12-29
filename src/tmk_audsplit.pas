{ tMediaKit – tAud: phần thuần (không LCL) cho Chuẩn hóa âm lượng theo nền tảng và Tách thành nhiều bài.
  - Chuẩn hóa: bảng mức chuẩn (LUFS / dBTP), đọc JSON của loudnorm (lần đo), dựng bộ lọc lần 2.
  - Tách bài: đọc kết quả silencedetect → điểm tách (giữa khoảng lặng), độ dài tối thiểu mỗi bài.
  - CUE: đọc (FILE / TRACK / INDEX 01 mm:ss:ff / TITLE / PERFORMER) và ghi (mỗi bài một FILE).
  Kiểm thử: scripts/test_audsplit.pas. }
unit tmk_audsplit;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  { mức chuẩn âm lượng theo nền tảng }
  TLoudPreset = record
    Name: string;          // tên hiển thị (đã dịch khi dùng – xem LoudPresetName)
    I, TP: Double;         // LUFS tích hợp, đỉnh thật dBTP
  end;

  { kết quả đo của loudnorm (print_format=json) }
  TLoudStats = record
    Ok: Boolean;
    InI, InTP, InLRA, InThresh, Offset: Double;   // lần 1: input_* + target_offset
    OutI, OutTP: Double;                          // lần 2: output_* (đo trên bản đã chuẩn hóa)
    Linear: Boolean;                              // lần 2: chuẩn hóa tuyến tính (False = loudnorm phải nén đỉnh)
  end;

  TSilence = record
    A, B: Double;          // silence_start, silence_end (giây)
  end;
  TSilences = array of TSilence;
  TDoubles = array of Double;

  TCueTrack = record
    Num: Integer;
    Title, Performer: string;
    FileName: string;      // FILE đang có hiệu lực khi gặp TRACK này
    Start: Double;         // INDEX 01 (giây), -1 nếu thiếu
  end;
  TCueTracks = array of TCueTrack;

  TCueSheet = record
    Title, Performer: string;
    Files: TStringList;    // các FILE khác nhau (nơi gọi giải phóng bằng CueFree)
    Tracks: TCueTracks;
  end;

const
  LOUD_PRESET_COUNT = 5;
  { đỉnh −1 dBTP cho mọi mức: đúng khuyến nghị của YouTube / Spotify / Apple / EBU R128 (R128 cho phép tới −1) }
  LOUD_PRESETS: array[0..LOUD_PRESET_COUNT - 1] of TLoudPreset = (
    (Name: 'YouTube'; I: -14; TP: -1),                    {noi18n}
    (Name: 'Spotify'; I: -14; TP: -1),                    {noi18n}
    (Name: 'TikTok / Reels'; I: -14; TP: -1),             {noi18n}
    (Name: 'Apple Music / Podcast'; I: -16; TP: -1),      {noi18n}
    (Name: 'EBU R128'; I: -23; TP: -1));                  {noi18n}
  LOUD_LRA = 11;

{ đọc khối JSON loudnorm cuối cùng trong Log (stderr ffmpeg) vào St (lần 1: input_*, target_offset; lần 2: output_*) }
function ParseLoudJson(const Log: string; out St: TLoudStats): Boolean;
{ bộ lọc lần 1 (đo) }
function LoudMeasureAF(const P: TLoudPreset): string;
{ bộ lọc lần 2 (áp, tuyến tính nếu được) theo kết quả đo; loudnorm nâng mẫu lên 192 kHz → trả về Rate }
function LoudApplyAF(const P: TLoudPreset; const St: TLoudStats; Rate: Integer): string;
{ "−19,2 LUFS" (dấu phẩy theo DecSep) }
function LufsStr(V: Double; const DecSep: Char): string;

{ silencedetect: dòng "silence_start: 12.3" / "silence_end: 15.6 | silence_duration: 3.3"; khoảng lặng chưa đóng → B = Dur }
function ParseSilences(const Log: string; Dur: Double): TSilences;
{ điểm tách = giữa mỗi khoảng lặng (bỏ khoảng lặng chạm đầu / cuối file); bài ngắn hơn MinTrack thì nhập vào bài sau
  (bài cuối ngắn thì bỏ điểm tách cuối) }
function SplitPoints(const Sil: TSilences; Dur, MinTrack: Double): TDoubles;

{ thời gian CUE mm:ss:ff (75 khung / giây) }
function CueTimeStr(Sec: Double): string;
function ParseCueTime(const T: string): Double;   // sai → -1
function ParseCue(const Text: string; out Sheet: TCueSheet; out Err: string): Boolean;
procedure CueFree(var Sheet: TCueSheet);
{ CUE cho các bài đã tách – mỗi bài một FILE (INDEX 01 00:00:00): đúng chuẩn, trình phát / EAC / foobar2000 đọc được, không
  phụ thuộc file gốc. Files[i], Titles[i] cùng số phần tử; Ext quyết định kiểu FILE (MP3 / WAVE / AIFF). }
function BuildCue(const Title, Performer: string; const Files, Titles: array of string): string;
// tên file theo mẫu: {nn} = số bài 2 chữ số, {n} = số bài, {name} = tên (TITLE của CUE hoặc tên file gốc)
function TrackName(const Pattern: string; N: Integer; const Name: string): string;

implementation

uses
  Math, StrUtils, tmk_i18n;

function DotFS: TFormatSettings;
begin
  Result := DefaultFormatSettings;
  Result.DecimalSeparator := '.';
  Result.ThousandSeparator := #0;
end;

function NumF(V: Double): string;
begin
  Result := FormatFloat('0.###', V, DotFS);
end;

{ giá trị chuỗi "key" : "val" trong JSON phẳng; -inf / inf / thiếu → Def }
function JsonNum(const J, Key: string; Def: Double): Double;
var
  p, q: Integer;
  v: string;
begin
  Result := Def;
  p := Pos('"' + Key + '"', J);
  if p = 0 then
    Exit;
  p := PosEx(':', J, p);
  if p = 0 then
    Exit;
  Inc(p);
  while (p <= Length(J)) and (J[p] in [' ', #9, '"']) do
    Inc(p);
  q := p;
  while (q <= Length(J)) and (J[q] in ['0'..'9', '-', '+', '.', 'e', 'E']) do
    Inc(q);
  v := Copy(J, p, q - p);
  if (v = '') or (v = '-') or (v = '+') then
    Exit;
  Result := StrToFloatDef(v, Def, DotFS);
end;

function ParseLoudJson(const Log: string; out St: TLoudStats): Boolean;
var
  a, b, k: Integer;
  j: string;
begin
  FillChar(St, SizeOf(St), 0);
  // khối JSON cuối (sau dòng [Parsed_loudnorm_…])
  a := 0;
  k := Pos('"input_i"', Log);
  while k > 0 do
  begin
    a := k;
    k := PosEx('"input_i"', Log, k + 1);
  end;
  if a = 0 then
    Exit(False);
  while (a > 1) and (Log[a] <> '{') do
    Dec(a);
  b := PosEx('}', Log, a);
  if b = 0 then
    b := Length(Log);
  j := Copy(Log, a, b - a + 1);
  St.InI := JsonNum(j, 'input_i', -99);
  St.InTP := JsonNum(j, 'input_tp', 99);
  St.InLRA := JsonNum(j, 'input_lra', 0);
  St.InThresh := JsonNum(j, 'input_thresh', -70);
  St.Offset := JsonNum(j, 'target_offset', 0);
  St.OutI := JsonNum(j, 'output_i', -99);
  St.OutTP := JsonNum(j, 'output_tp', 99);
  St.Linear := Pos('"linear"', j) > 0;
  // im lặng / quá ngắn (< 0,4 s): input_i = -inf → không đo được
  St.Ok := (St.InI > -70) and (St.InI < 0) and (St.InTP < 99);
  Result := St.Ok;
end;

function LoudMeasureAF(const P: TLoudPreset): string;
begin
  Result := Format('loudnorm=I=%s:TP=%s:LRA=%d:print_format=json', [NumF(P.I), NumF(P.TP), LOUD_LRA]);   {noi18n}
end;

function LoudApplyAF(const P: TLoudPreset; const St: TLoudStats; Rate: Integer): string;
var
  lra: Double;
begin
  // LRA đích ≥ LRA đo được – nếu nhỏ hơn, loudnorm bỏ chế độ tuyến tính (nén động, đổi chất nhạc); giới hạn 20 cho ffmpeg cũ
  lra := EnsureRange(Ceil(St.InLRA + 1), LOUD_LRA, 20);
  Result := Format('loudnorm=I=%s:TP=%s:LRA=%s:measured_I=%s:measured_TP=%s:measured_LRA=%s:measured_thresh=%s:' +   {noi18n}
    'offset=%s:linear=true:print_format=json,aresample=%d',   {noi18n}
    [NumF(P.I), NumF(P.TP), NumF(lra), NumF(EnsureRange(St.InI, -99, 0)), NumF(EnsureRange(St.InTP, -99, 99)),
     NumF(EnsureRange(St.InLRA, 0, 99)), NumF(EnsureRange(St.InThresh, -99, 0)), NumF(EnsureRange(St.Offset, -99, 99)), Rate]);
end;

function LufsStr(V: Double; const DecSep: Char): string;
var
  fs: TFormatSettings;
begin
  fs := DotFS;
  fs.DecimalSeparator := DecSep;
  Result := FormatFloat('0.0', V, fs);
  if (Result <> '') and (Result[1] = '-') then
    Result := '−' + Copy(Result, 2, MaxInt);   // dấu trừ thật (U+2212) dễ đọc hơn gạch nối   {noi18n}
end;

{ ───────── silencedetect ───────── }

function NumAfter(const L, Key: string; out V: Double): Boolean;
var
  p, q: Integer;
begin
  Result := False;
  p := Pos(Key, L);
  if p = 0 then
    Exit;
  p := p + Length(Key);
  while (p <= Length(L)) and (L[p] = ' ') do
    Inc(p);
  q := p;
  while (q <= Length(L)) and (L[q] in ['0'..'9', '-', '.', 'e', 'E', '+']) do
    Inc(q);
  V := StrToFloatDef(Copy(L, p, q - p), NaN, DotFS);
  Result := not IsNan(V);
end;

function ParseSilences(const Log: string; Dur: Double): TSilences;
var
  sl: TStringList;
  i, n: Integer;
  v: Double;
  open: Boolean;
begin
  Result := nil;
  n := 0;
  open := False;
  sl := TStringList.Create;
  try
    sl.Text := StringReplace(Log, #13, #10, [rfReplaceAll]);
    for i := 0 to sl.Count - 1 do
    begin
      if NumAfter(sl[i], 'silence_start:', v) then
      begin
        if open then
          Dec(n);   // hai start liền nhau (log lỗi) – bỏ cái trước
        SetLength(Result, n + 1);
        Result[n].A := Max(0, v);
        Result[n].B := Dur;
        Inc(n);
        open := True;
      end
      else if NumAfter(sl[i], 'silence_end:', v) and open then
      begin
        Result[n - 1].B := v;
        open := False;
      end;
    end;
  finally
    sl.Free;
  end;
end;

function SplitPoints(const Sil: TSilences; Dur, MinTrack: Double): TDoubles;
var
  i, n: Integer;
  last, p: Double;
begin
  Result := nil;
  n := 0;
  last := 0;
  for i := 0 to High(Sil) do
  begin
    if (Sil[i].A <= 0.05) or (Sil[i].B >= Dur - 0.05) then
      Continue;   // lặng đầu / cuối file – không phải ranh giới bài
    p := (Sil[i].A + Sil[i].B) / 2;
    if p - last < MinTrack then
      Continue;
    SetLength(Result, n + 1);
    Result[n] := p;
    Inc(n);
    last := p;
  end;
  if (n > 0) and (Dur - Result[n - 1] < MinTrack) then
    SetLength(Result, n - 1);
end;

{ ───────── CUE ───────── }

function CueTimeStr(Sec: Double): string;
var
  f: Int64;
begin
  f := Round(Max(0, Sec) * 75);
  Result := Format('%.2d:%.2d:%.2d', [f div (75 * 60), (f div 75) mod 60, f mod 75]);
end;

function Digits(const V: string; MaxLen: Integer): Boolean;
var
  c: Char;
begin
  Result := (V <> '') and (Length(V) <= MaxLen);
  if Result then
    for c in V do
      if not (c in ['0'..'9']) then
        Exit(False);
end;

function ParseCueTime(const T: string): Double;
var
  p: TStringArray;
  m, sx, fr: Integer;
begin
  Result := -1;
  p := Trim(T).Split([':']);
  if Length(p) <> 3 then
    Exit;
  // chỉ chữ số (TryStrToInt nhận cả "$10" hệ 16, "-1", " 1"); phút tối đa 5 chữ số, giây / khung 1–2 chữ số
  if not (Digits(p[0], 5) and Digits(p[1], 2) and Digits(p[2], 2)) then
    Exit;
  if not (TryStrToInt(p[0], m) and TryStrToInt(p[1], sx) and TryStrToInt(p[2], fr)) then
    Exit;
  if (m < 0) or (sx < 0) or (sx > 59) or (fr < 0) or (fr > 74) then
    Exit;
  Result := m * 60 + sx + fr / 75;
end;

{ đối số đầu (có thể trong ngoặc kép) sau từ khoá; Rest = phần còn lại }
function CueArg(const L: string; out Rest: string): string;
var
  t: string;
  q: Integer;
begin
  t := TrimLeft(L);
  Rest := '';
  if (t <> '') and (t[1] = '"') then
  begin
    q := PosEx('"', t, 2);
    if q = 0 then
      q := Length(t) + 1;
    Result := Copy(t, 2, q - 2);
    Rest := Trim(Copy(t, q + 1, MaxInt));
  end
  else
  begin
    q := Pos(' ', t);
    if q = 0 then
      q := Length(t) + 1;
    Result := Copy(t, 1, q - 1);
    Rest := Trim(Copy(t, q + 1, MaxInt));
  end;
end;

procedure CueFree(var Sheet: TCueSheet);
begin
  FreeAndNil(Sheet.Files);
  Sheet.Tracks := nil;
end;

function ParseCue(const Text: string; out Sheet: TCueSheet; out Err: string): Boolean;
var
  sl: TStringList;
  i, n, sp: Integer;
  ln, kw, rest, rest2, curFile, a: string;
  t: Double;
begin
  Sheet.Title := '';
  Sheet.Performer := '';
  Sheet.Files := TStringList.Create;
  Sheet.Tracks := nil;
  Err := '';
  n := 0;
  curFile := '';
  sl := TStringList.Create;
  try
    sl.Text := StringReplace(Text, #13#10, #10, [rfReplaceAll]);
    for i := 0 to sl.Count - 1 do
    begin
      // tab cũng là dấu cách (CUE do một số phần mềm ghi "INDEX<tab>01<tab>00:00:00")
      ln := Trim(StringReplace(sl[i], #9, ' ', [rfReplaceAll]));
      if (i = 0) and (Copy(ln, 1, 3) = #$EF#$BB#$BF) then
        ln := Trim(Copy(ln, 4, MaxInt));   // BOM UTF-8
      if ln = '' then
        Continue;
      sp := Pos(' ', ln);
      if sp = 0 then
        sp := Length(ln) + 1;
      kw := UpperCase(Copy(ln, 1, sp - 1));
      rest := Copy(ln, sp + 1, MaxInt);
      if kw = 'FILE' then
      begin
        curFile := CueArg(rest, rest2);
        if Sheet.Files.IndexOf(curFile) < 0 then
          Sheet.Files.Add(curFile);
      end
      else if kw = 'TRACK' then
      begin
        SetLength(Sheet.Tracks, n + 1);
        Sheet.Tracks[n].Num := StrToIntDef(CueArg(rest, rest2), n + 1);
        Sheet.Tracks[n].Title := '';
        Sheet.Tracks[n].Performer := '';
        Sheet.Tracks[n].FileName := curFile;
        Sheet.Tracks[n].Start := -1;
        Inc(n);
      end
      else if kw = 'TITLE' then
      begin
        if n = 0 then Sheet.Title := CueArg(rest, rest2) else Sheet.Tracks[n - 1].Title := CueArg(rest, rest2);
      end
      else if kw = 'PERFORMER' then
      begin
        if n = 0 then Sheet.Performer := CueArg(rest, rest2) else Sheet.Tracks[n - 1].Performer := CueArg(rest, rest2);
      end
      else if (kw = 'INDEX') and (n > 0) then
      begin
        a := CueArg(rest, rest2);
        if StrToIntDef(a, -1) = 1 then
        begin
          t := ParseCueTime(rest2);
          if t < 0 then
          begin
            Err := Format(_('dòng %d: mốc thời gian sai "%s" (cần phút:giây:khung)'), [i + 1, rest2]);
            Exit(False);
          end;
          Sheet.Tracks[n - 1].Start := t;
        end;
      end;
    end;
  finally
    sl.Free;
  end;
  if n = 0 then
  begin
    Err := _('không có bài nào (TRACK)');
    Exit(False);
  end;
  for i := 0 to n - 1 do
  begin
    if Sheet.Tracks[i].Start < 0 then
    begin
      Err := Format(_('bài %d: thiếu mốc bắt đầu (INDEX 01)'), [Sheet.Tracks[i].Num]);
      Exit(False);
    end;
    if Sheet.Tracks[i].Performer = '' then
      Sheet.Tracks[i].Performer := Sheet.Performer;
    // cùng FILE thì mốc phải tăng dần
    if (i > 0) and (Sheet.Tracks[i].FileName = Sheet.Tracks[i - 1].FileName) and
      (Sheet.Tracks[i].Start <= Sheet.Tracks[i - 1].Start) then
    begin
      Err := Format(_('bài %d: mốc bắt đầu (INDEX 01) không sau bài trước'), [Sheet.Tracks[i].Num]);
      Exit(False);
    end;
  end;
  Result := True;
end;

function CueQuote(const V: string): string;
begin
  Result := '"' + StringReplace(V, '"', '''', [rfReplaceAll]) + '"';
end;

function BuildCue(const Title, Performer: string; const Files, Titles: array of string): string;
var
  i: Integer;
  e, typ: string;
begin
  Result := '';
  if Performer <> '' then
    Result := Result + 'PERFORMER ' + CueQuote(Performer) + LineEnding;
  if Title <> '' then
    Result := Result + 'TITLE ' + CueQuote(Title) + LineEnding;
  for i := 0 to High(Files) do
  begin
    e := LowerCase(ExtractFileExt(Files[i]));
    if e = '.mp3' then typ := 'MP3'
    else if (e = '.aif') or (e = '.aiff') then typ := 'AIFF'
    else typ := 'WAVE';
    Result := Result + 'FILE ' + CueQuote(ExtractFileName(Files[i])) + ' ' + typ + LineEnding +
      Format('  TRACK %.2d AUDIO', [i + 1]) + LineEnding;
    if (i <= High(Titles)) and (Titles[i] <> '') then
      Result := Result + '    TITLE ' + CueQuote(Titles[i]) + LineEnding;
    Result := Result + '    INDEX 01 00:00:00' + LineEnding;
  end;
end;

function TrackName(const Pattern: string; N: Integer; const Name: string): string;
begin
  Result := Pattern;
  if Trim(Result) = '' then
    Result := '{nn} - {name}';   {noi18n}
  Result := StringReplace(Result, '{nn}', Format('%.2d', [N]), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '{n}', IntToStr(N), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '{name}', Name, [rfReplaceAll, rfIgnoreCase]);
end;

end.
