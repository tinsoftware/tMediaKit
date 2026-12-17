{ tMediaKit – tKar · lõi karaoke (không phụ thuộc LCL):
  - Mô hình: bài hát = các dòng, mỗi dòng = các chữ (từ) có thời gian bắt đầu / kết thúc (giây; -1 = chưa canh).
  - Đọc: lời thường (.txt), LRC / LRC nâng cao (<mm:ss.xx> từng chữ), ASS / SSA (thẻ \k \kf \K – Aegisub), SRT.
  - Ghi: ASS karaoke 2 dòng xen kẽ (chữ đổi màu theo từng chữ – \kf), LRC nâng cao.
  - Canh lời tự động: so khớp lời người dùng với kết quả nhận dạng từng từ của whisper.cpp (căn chuỗi kiểu
    Needleman–Wunsch, so cả có dấu lẫn không dấu); chữ không khớp được nội suy giữa hai chữ khớp gần nhất. }
unit tmk_karcore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TKarWord = record
    Text: string;
    T0, T1: Double;
  end;
  TKarWords = array of TKarWord;

  TKarLine = record
    Words: TKarWords;
  end;
  TKarLines = array of TKarLine;

  TKarStyle = record
    Font: string;
    Size: Integer;         // cỡ chữ ở khung 1920 × 1080
    ColSung, ColUnsung, ColOutline: string;   // '#RRGGBB'
    Title, Artist: string;
  end;

  { từ nhận dạng (whisper) }
  TAsrWord = record
    Text: string;
    T0, T1: Double;
  end;
  TAsrWords = array of TAsrWord;

{ lời thường: mỗi dòng một câu, tách chữ theo khoảng trắng; chưa có thời gian }
function KarFromText(const Text: string): TKarLines;
function KarToText(const L: TKarLines): string;
{ đọc theo đuôi file (.lrc .ass .ssa .srt .txt); False nếu không đọc được }
function KarLoad(const FN: string; out L: TKarLines; out Err: string): Boolean;
{ dòng có thời gian bắt đầu nhưng chữ chưa có → chia đều theo độ dài chữ tới dòng sau (hoặc +4 giây) }
procedure KarFillTimes(var L: TKarLines; Duration: Double);
function KarLineStart(const Ln: TKarLine): Double;
function KarLineEnd(const Ln: TKarLine): Double;
{ số dòng đã có thời gian / tổng số dòng có chữ }
function KarTimedCount(const L: TKarLines; out Total: Integer): Integer;
{ cộng Delta giây cho mọi mốc }
procedure KarShift(var L: TKarLines; Delta: Double);
function KarDefaultStyle: TKarStyle;
function KarSaveAss(const FN: string; const L: TKarLines; const St: TKarStyle): Boolean;
function KarSaveLrc(const FN: string; const L: TKarLines): Boolean;
{ đọc JSON của whisper-cli -oj (mỗi đoạn một từ khi chạy -ml 1 -sow) }
function AsrFromWhisperJson(const FN: string): TAsrWords;
{ gán thời gian cho lời theo từ nhận dạng; trả về số chữ khớp được }
function KarAlign(var L: TKarLines; const R: TAsrWords): Integer;
{ chữ thường, bỏ dấu câu; Fold = bỏ cả dấu thanh / dấu mũ tiếng Việt }
function NormWord(const S: string; Fold: Boolean): string;

implementation

uses
  StrUtils, Math, fpjson, jsonparser;

function DotFS: TFormatSettings;
begin
  Result := DefaultFormatSettings;
  Result.DecimalSeparator := '.';
end;

{ ───────── chuẩn hóa chữ ───────── }

const
  { chuỗi UTF-8 – đổi sang UnicodeString lúc chạy (không phụ thuộc {$codepage}); chữ hoa và thường cùng một bảng }
  FOLD_FROM = 'àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬÈÉẺẼẸÊỀẾỂỄỆÌÍỈĨỊÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢÙÚỦŨỤƯỪỨỬỮỰỲÝỶỸỴĐ';   {noi18n}
  FOLD_TO   = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyydaaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';

function NormWord(const S: string; Fold: Boolean): string;
var
  u, r, ff, ft: UnicodeString;
  i, p: Integer;
  c: WideChar;
begin
  ff := UTF8Decode(FOLD_FROM);
  ft := UTF8Decode(FOLD_TO);
  u := UTF8Decode(LowerCase(S));   // LowerCase: chữ ASCII; chữ có dấu viết hoa xử lý qua bảng FOLD (Fold) hoặc giữ nguyên
  r := '';
  for i := 1 to Length(u) do
  begin
    c := u[i];
    if Fold then
    begin
      p := Pos(c, ff);
      if p > 0 then
        c := ft[p];
    end;
    // giữ chữ và số (mọi bảng chữ), bỏ dấu câu / ký hiệu
    if (Ord(c) >= 128) or ((Ord(c) >= Ord('a')) and (Ord(c) <= Ord('z'))) or ((Ord(c) >= Ord('0')) and (Ord(c) <= Ord('9'))) then
      r := r + c;
  end;
  Result := UTF8Encode(r);
end;

{ ───────── mô hình ───────── }

function SplitWords(const Line: string): TKarWords;
var
  i, n: Integer;
  w: string;
begin
  Result := nil;
  n := WordCount(Line, [' ', #9]);
  SetLength(Result, n);
  for i := 1 to n do
  begin
    w := ExtractWord(i, Line, [' ', #9]);
    Result[i - 1].Text := w;
    Result[i - 1].T0 := -1;
    Result[i - 1].T1 := -1;
  end;
end;

procedure AddLine(var L: TKarLines; const W: TKarWords);
begin
  if Length(W) = 0 then
    Exit;
  SetLength(L, Length(L) + 1);
  L[High(L)].Words := W;
end;

function KarFromText(const Text: string): TKarLines;
var
  sl: TStringList;
  i: Integer;
begin
  Result := nil;
  sl := TStringList.Create;
  try
    sl.Text := Text;
    for i := 0 to sl.Count - 1 do
      AddLine(Result, SplitWords(Trim(sl[i])));
  finally
    sl.Free;
  end;
end;

function KarToText(const L: TKarLines): string;
var
  i, j: Integer;
  s: string;
begin
  Result := '';
  for i := 0 to High(L) do
  begin
    s := '';
    for j := 0 to High(L[i].Words) do
    begin
      if j > 0 then
        s := s + ' ';
      s := s + L[i].Words[j].Text;
    end;
    Result := Result + s + LineEnding;
  end;
end;

function KarLineStart(const Ln: TKarLine): Double;
begin
  if Length(Ln.Words) = 0 then
    Exit(-1);
  Result := Ln.Words[0].T0;
end;

function KarLineEnd(const Ln: TKarLine): Double;
begin
  if Length(Ln.Words) = 0 then
    Exit(-1);
  Result := Ln.Words[High(Ln.Words)].T1;
end;

function KarTimedCount(const L: TKarLines; out Total: Integer): Integer;
var
  i: Integer;
begin
  Result := 0;
  Total := Length(L);
  for i := 0 to High(L) do
    if KarLineStart(L[i]) >= 0 then
      Inc(Result);
end;

procedure KarShift(var L: TKarLines; Delta: Double);
var
  i, j: Integer;
begin
  for i := 0 to High(L) do
    for j := 0 to High(L[i].Words) do
    begin
      if L[i].Words[j].T0 >= 0 then
        L[i].Words[j].T0 := Max(0, L[i].Words[j].T0 + Delta);
      if L[i].Words[j].T1 >= 0 then
        L[i].Words[j].T1 := Max(0, L[i].Words[j].T1 + Delta);
    end;
end;

procedure KarFillTimes(var L: TKarLines; Duration: Double);
var
  i, j, total, acc: Integer;
  a, b, nxt: Double;
  allT0: Boolean;
begin
  for i := 0 to High(L) do
  begin
    if Length(L[i].Words) = 0 then
      Continue;
    a := L[i].Words[0].T0;
    if a < 0 then
      Continue;
    nxt := -1;
    if i < High(L) then
      nxt := KarLineStart(L[i + 1]);
    // cuối dòng: mốc cuối của chữ cuối, không có thì tới trước dòng sau (tối đa 8 giây) / +4 giây
    b := L[i].Words[High(L[i].Words)].T1;
    if b <= a then
    begin
      if nxt > a then
        b := Min(nxt - 0.1, a + 8)
      else
        b := a + 4;
      if Duration > 0 then
        b := Min(b, Duration);
      b := Max(b, a + 0.5);
    end;
    allT0 := True;
    for j := 0 to High(L[i].Words) do
      if L[i].Words[j].T0 < 0 then
        allT0 := False;
    if allT0 then
    begin
      // đã có mốc bắt đầu từng chữ: chỉ điền mốc kết thúc còn thiếu
      for j := 0 to High(L[i].Words) do
        if L[i].Words[j].T1 <= L[i].Words[j].T0 then
        begin
          if j < High(L[i].Words) then
            L[i].Words[j].T1 := L[i].Words[j + 1].T0
          else
            L[i].Words[j].T1 := Max(b, L[i].Words[j].T0 + 0.2);
        end;
      Continue;
    end;
    // chỉ có mốc dòng: chia theo độ dài chữ
    total := 0;
    for j := 0 to High(L[i].Words) do
      Inc(total, Max(1, Length(L[i].Words[j].Text)));
    acc := 0;
    for j := 0 to High(L[i].Words) do
    begin
      L[i].Words[j].T0 := a + (b - a) * acc / total;
      Inc(acc, Max(1, Length(L[i].Words[j].Text)));
      L[i].Words[j].T1 := a + (b - a) * acc / total;
    end;
  end;
end;

{ ───────── đọc ───────── }

{ "01:02.50" / "1:02:03.5" → giây; -1 nếu sai }
function ClockSec(const S: string): Double;
var
  n, i: Integer;
  v: Double;
  t: string;
begin
  t := Trim(StringReplace(S, ',', '.', []));
  Result := -1;
  if t = '' then
    Exit;
  n := WordCount(t, [':']);
  if (n < 1) or (n > 3) then
    Exit;
  Result := 0;
  for i := 1 to n do
  begin
    v := StrToFloatDef(ExtractWord(i, t, [':']), -1, DotFS);
    if v < 0 then
      Exit(-1);
    Result := Result * 60 + v;
  end;
end;

{ [mm:ss.xx]lời  ·  [mm:ss.xx]<mm:ss.xx>chữ <mm:ss.xx>chữ … }
function LoadLrc(const FN: string; out L: TKarLines): Boolean;
var
  sl: TStringList;
  i, p, q: Integer;
  s, txt, tag: string;
  t0, wt: Double;
  ws: TKarWords;
  w: TKarWord;
begin
  L := nil;
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FN);
    for i := 0 to sl.Count - 1 do
    begin
      s := Trim(sl[i]);
      if (s = '') or (s[1] <> '[') then
        Continue;
      p := Pos(']', s);
      if p = 0 then
        Continue;
      t0 := ClockSec(Copy(s, 2, p - 2));
      if t0 < 0 then
        Continue;   // thẻ thông tin [ar:…] [ti:…]
      txt := Trim(Copy(s, p + 1, MaxInt));
      if txt = '' then
        Continue;
      if Pos('<', txt) = 0 then
      begin
        ws := SplitWords(txt);
        if Length(ws) > 0 then
          ws[0].T0 := t0;
        AddLine(L, ws);
        Continue;
      end;
      // LRC nâng cao: mỗi chữ có <mốc> đứng trước
      ws := nil;
      wt := t0;
      while txt <> '' do
      begin
        if txt[1] = '<' then
        begin
          q := Pos('>', txt);
          if q = 0 then
            Break;
          tag := Copy(txt, 2, q - 2);
          if ClockSec(tag) >= 0 then
            wt := ClockSec(tag);
          Delete(txt, 1, q);
          if (Length(ws) > 0) and (ws[High(ws)].T1 < 0) then
            ws[High(ws)].T1 := wt;
          Continue;
        end;
        q := Pos('<', txt);
        if q = 0 then
          q := Length(txt) + 1;
        w.Text := Trim(Copy(txt, 1, q - 1));
        Delete(txt, 1, q - 1);
        if w.Text = '' then
          Continue;
        w.T0 := wt;
        w.T1 := -1;
        SetLength(ws, Length(ws) + 1);
        ws[High(ws)] := w;
      end;
      AddLine(L, ws);
    end;
  finally
    sl.Free;
  end;
  Result := Length(L) > 0;
end;

{ Dialogue: 0,0:00:12.34,0:00:15.00,Style,,0,0,0,,{\k40}Chữ {\k25}chữ…  (\k \kf \ko \K – xăng-ti-giây)
  Âm tiết không có khoảng trắng ở giữa (VD "kon{\k15}ni") được gộp vào chữ trước. }
function LoadAss(const FN: string; out L: TKarLines): Boolean;
var
  sl: TStringList;
  i, p, k, q, n, j: Integer;
  s, txt, tag, piece, num: string;
  t0, cur, dur: Double;
  ws, parts: TKarWords;
  endSpace, glue: Boolean;
begin
  L := nil;
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FN);
    for i := 0 to sl.Count - 1 do
    begin
      s := sl[i];
      if not AnsiStartsText('Dialogue:', s) then
        Continue;
      s := Copy(s, 10, MaxInt);
      // 9 dấu phẩy trước phần chữ
      p := 0;
      k := 0;
      while (k < 9) and (p < Length(s)) do
      begin
        Inc(p);
        if s[p] = ',' then
          Inc(k);
      end;
      if k < 9 then
        Continue;
      t0 := ClockSec(ExtractWord(2, s, [',']));
      txt := Copy(s, p + 1, MaxInt);
      txt := StringReplace(txt, '\N', ' ', [rfReplaceAll]);
      txt := StringReplace(txt, '\n', ' ', [rfReplaceAll]);
      ws := nil;
      if Pos('\k', LowerCase(txt)) = 0 then
      begin
        // không có thẻ karaoke: bỏ mọi thẻ {…}, chỉ có thời gian dòng
        while Pos('{', txt) > 0 do
        begin
          q := Pos('}', txt);
          if q = 0 then
            Break;
          Delete(txt, Pos('{', txt), q - Pos('{', txt) + 1);
        end;
        ws := SplitWords(Trim(txt));
        if Length(ws) > 0 then
          ws[0].T0 := t0;
        AddLine(L, ws);
        Continue;
      end;
      cur := t0;
      dur := 0;
      endSpace := True;
      while txt <> '' do
      begin
        if txt[1] = '{' then
        begin
          q := Pos('}', txt);
          if q = 0 then
            Break;
          tag := Copy(txt, 2, q - 2);
          Delete(txt, 1, q);
          k := Pos('\k', LowerCase(tag));
          if k > 0 then
          begin
            // thẻ \k mới: âm tiết trước (kể cả âm tiết trống) kết thúc
            cur := cur + dur;
            num := Copy(tag, k + 2, MaxInt);
            if (num <> '') and (num[1] in ['f', 'F', 'o', 'O']) then
              Delete(num, 1, 1);
            q := 1;
            while (q <= Length(num)) and (num[q] in ['0'..'9']) do
              Inc(q);
            dur := StrToIntDef(Copy(num, 1, q - 1), 0) / 100;
          end;
          Continue;
        end;
        q := Pos('{', txt);
        if q = 0 then
          q := Length(txt) + 1;
        piece := Copy(txt, 1, q - 1);
        Delete(txt, 1, q - 1);
        if Trim(piece) <> '' then
        begin
          parts := SplitWords(piece);
          n := Length(parts);
          glue := (Length(ws) > 0) and (not endSpace) and not (piece[1] in [' ', #9]);
          for j := 0 to n - 1 do
            if (j = 0) and glue then
            begin
              ws[High(ws)].Text := ws[High(ws)].Text + parts[0].Text;
              ws[High(ws)].T1 := cur + dur / n;
            end
            else
            begin
              SetLength(ws, Length(ws) + 1);
              ws[High(ws)].Text := parts[j].Text;
              ws[High(ws)].T0 := cur + dur * j / n;
              ws[High(ws)].T1 := cur + dur * (j + 1) / n;
            end;
          endSpace := piece[Length(piece)] in [' ', #9];
          cur := cur + dur;
          dur := 0;
        end;
      end;
      AddLine(L, ws);
    end;
  finally
    sl.Free;
  end;
  Result := Length(L) > 0;
end;

function LoadSrt(const FN: string; out L: TKarLines): Boolean;
var
  sl: TStringList;
  i, p: Integer;
  s, txt: string;
  t0: Double;
  ws: TKarWords;
begin
  L := nil;
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FN);
    i := 0;
    while i < sl.Count do
    begin
      s := sl[i];
      p := Pos('-->', s);
      if p = 0 then
      begin
        Inc(i);
        Continue;
      end;
      t0 := ClockSec(Trim(Copy(s, 1, p - 1)));
      txt := '';
      Inc(i);
      while (i < sl.Count) and (Trim(sl[i]) <> '') do
      begin
        txt := Trim(txt + ' ' + Trim(sl[i]));
        Inc(i);
      end;
      ws := SplitWords(txt);
      if Length(ws) > 0 then
        ws[0].T0 := t0;
      AddLine(L, ws);
    end;
  finally
    sl.Free;
  end;
  Result := Length(L) > 0;
end;

function KarLoad(const FN: string; out L: TKarLines; out Err: string): Boolean;
var
  e: string;
  sl: TStringList;
begin
  Err := '';
  L := nil;
  e := LowerCase(ExtractFileExt(FN));
  try
    if e = '.lrc' then
      Result := LoadLrc(FN, L)
    else if (e = '.ass') or (e = '.ssa') then
      Result := LoadAss(FN, L)
    else if e = '.srt' then
      Result := LoadSrt(FN, L)
    else
    begin
      sl := TStringList.Create;
      try
        sl.LoadFromFile(FN);
        L := KarFromText(sl.Text);
      finally
        sl.Free;
      end;
      Result := Length(L) > 0;
    end;
  except
    on Ex: Exception do
    begin
      Err := Ex.Message;
      Result := False;
    end;
  end;
  if (not Result) and (Err = '') then
    Err := 'empty';   {noi18n}
end;

{ ───────── ghi ───────── }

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

{ '#RRGGBB' → '&H00BBGGRR' (ASS) }
function AssColor(const Hex: string): string;
var
  h: string;
begin
  h := StringReplace(Hex, '#', '', []);
  if Length(h) <> 6 then
    h := 'FFFFFF';
  Result := '&H00' + UpperCase(Copy(h, 5, 2) + Copy(h, 3, 2) + Copy(h, 1, 2));
end;

function KarDefaultStyle: TKarStyle;
begin
  Result.Font := 'Exo 2';
  Result.Size := 78;
  Result.ColSung := '#FDE047';
  Result.ColUnsung := '#FFFFFF';
  Result.ColOutline := '#0F172A';
  Result.Title := '';
  Result.Artist := '';
end;

function KarSaveAss(const FN: string; const L: TKarLines; const St: TKarStyle): Boolean;
var
  sl: TStringList;
  i, j, cs: Integer;
  a, b, show, hide, prevStart, firstStart, t: Double;
  txt, style: string;
begin
  sl := TStringList.Create;
  try
    sl.Add('[Script Info]');
    sl.Add('; tMediaKit – tKar');
    sl.Add('ScriptType: v4.00+');
    sl.Add('PlayResX: 1920');
    sl.Add('PlayResY: 1080');
    sl.Add('WrapStyle: 2');
    sl.Add('ScaledBorderAndShadow: yes');
    sl.Add('');
    sl.Add('[V4+ Styles]');
    sl.Add('Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, ' +
      'Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding');
    // \kf: chữ chưa hát = Secondary, đã hát = Primary
    sl.Add(Format('Style: KaraTop,%s,%d,%s,%s,%s,&H80000000,-1,0,0,0,100,100,0,0,1,5,2,1,140,140,250,1',
      [St.Font, St.Size, AssColor(St.ColSung), AssColor(St.ColUnsung), AssColor(St.ColOutline)]));
    sl.Add(Format('Style: KaraBot,%s,%d,%s,%s,%s,&H80000000,-1,0,0,0,100,100,0,0,1,5,2,3,140,140,120,1',
      [St.Font, St.Size, AssColor(St.ColSung), AssColor(St.ColUnsung), AssColor(St.ColOutline)]));
    sl.Add(Format('Style: Title,%s,%d,&H00FFFFFF,&H00FFFFFF,%s,&H80000000,-1,0,0,0,100,100,0,0,1,5,2,5,80,80,80,1',
      [St.Font, St.Size + 18, AssColor(St.ColOutline)]));
    sl.Add('');
    sl.Add('[Events]');
    sl.Add('Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text');
    firstStart := -1;
    for i := 0 to High(L) do
      if KarLineStart(L[i]) >= 0 then
      begin
        firstStart := KarLineStart(L[i]);
        Break;
      end;
    // tên bài + ca sĩ trước câu đầu (khi có đủ 3 giây)
    if (St.Title <> '') and (firstStart > 3) then
    begin
      txt := St.Title;
      if St.Artist <> '' then
        txt := txt + '\N{\fs' + IntToStr(St.Size) + '}' + St.Artist;
      sl.Add(Format('Dialogue: 0,%s,%s,Title,,0,0,0,,%s', [AssTime(0.3), AssTime(firstStart - 1.5), txt]));
    end;
    prevStart := 0;
    for i := 0 to High(L) do
    begin
      a := KarLineStart(L[i]);
      b := KarLineEnd(L[i]);
      if (a < 0) or (b <= a) then
        Continue;
      // hiện trước khi hát: từ lúc câu trước bắt đầu (2 dòng xen kẽ), tối đa 4 giây trước
      show := Max(Max(0, a - 4), prevStart);
      if i = 0 then
        show := Max(0, a - 3);
      hide := b + 0.4;
      if Odd(i) then
        style := 'KaraBot'
      else
        style := 'KaraTop';
      txt := '';
      t := show;
      cs := Round((a - show) * 100);
      if cs > 0 then
        txt := txt + Format('{\k%d}', [cs]);
      t := a;
      for j := 0 to High(L[i].Words) do
      begin
        // khoảng lặng giữa hai chữ
        cs := Round((L[i].Words[j].T0 - t) * 100);
        if cs > 0 then
          txt := txt + Format('{\k%d}', [cs]);
        cs := Max(1, Round((L[i].Words[j].T1 - L[i].Words[j].T0) * 100));
        txt := txt + Format('{\kf%d}', [cs]) + L[i].Words[j].Text;
        if j < High(L[i].Words) then
          txt := txt + ' ';
        t := L[i].Words[j].T1;
      end;
      sl.Add(Format('Dialogue: 0,%s,%s,%s,,0,0,0,,%s', [AssTime(show), AssTime(hide), style, txt]));
      prevStart := a;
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

function LrcTime(T: Double): string;
var
  m: Integer;
begin
  if T < 0 then
    T := 0;
  m := Trunc(T) div 60;
  Result := Format('%.2d:%s', [m, FormatFloat('00.00', T - m * 60, DotFS)]);
end;

function KarSaveLrc(const FN: string; const L: TKarLines): Boolean;
var
  sl: TStringList;
  i, j: Integer;
  s: string;
begin
  sl := TStringList.Create;
  try
    sl.Add('[re:tMediaKit]');
    for i := 0 to High(L) do
    begin
      if KarLineStart(L[i]) < 0 then
        Continue;
      s := '[' + LrcTime(KarLineStart(L[i])) + ']';
      for j := 0 to High(L[i].Words) do
      begin
        if L[i].Words[j].T0 >= 0 then
          s := s + '<' + LrcTime(L[i].Words[j].T0) + '>';
        s := s + L[i].Words[j].Text + ' ';
      end;
      if KarLineEnd(L[i]) > 0 then
        s := s + '<' + LrcTime(KarLineEnd(L[i])) + '>';
      sl.Add(TrimRight(s));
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

{ ───────── canh lời tự động ───────── }

function AsrFromWhisperJson(const FN: string): TAsrWords;
var
  sl: TStringList;
  js: TJSONData;
  arr: TJSONArray;
  it, off: TJSONObject;
  i: Integer;
  w: string;
begin
  Result := nil;
  if not FileExists(FN) then
    Exit;
  sl := TStringList.Create;
  js := nil;
  try
    sl.LoadFromFile(FN);
    js := GetJSON(sl.Text);
    if not (js is TJSONObject) then
      Exit;
    arr := TJSONObject(js).Arrays['transcription'];
    for i := 0 to arr.Count - 1 do
    begin
      if not (arr.Items[i] is TJSONObject) then
        Continue;
      it := TJSONObject(arr.Items[i]);
      w := Trim(it.Get('text', ''));
      if (w = '') or (NormWord(w, True) = '') then
        Continue;
      off := it.Objects['offsets'];
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)].Text := w;
      Result[High(Result)].T0 := off.Get('from', 0) / 1000;
      Result[High(Result)].T1 := off.Get('to', 0) / 1000;
    end;
  finally
    js.Free;
    sl.Free;
  end;
end;

function KarAlign(var L: TKarLines; const R: TAsrWords): Integer;
type
  TRef = record
    Li, Wi: Integer;
  end;
var
  refs: array of TRef;
  lw, lf, rw, rf: array of string;
  n, m, i, j, sc, best: Integer;
  dp: array of array of Integer;
  bt: array of array of Byte;    // 1 chéo, 2 bỏ chữ lời, 3 bỏ từ nhận dạng
  match: array of Integer;       // chữ lời i → từ nhận dạng (-1 = không khớp)
  t0s, t1s: array of Double;
  prevI, k: Integer;
  a, b: Double;

  function Score(x, y: Integer): Integer;
  begin
    if (lw[x] <> '') and (lw[x] = rw[y]) then
      Result := 3
    else if (lf[x] <> '') and (lf[x] = rf[y]) then
      Result := 2
    else
      Result := -2;
  end;

begin
  Result := 0;
  refs := nil;
  for i := 0 to High(L) do
    for j := 0 to High(L[i].Words) do
    begin
      SetLength(refs, Length(refs) + 1);
      refs[High(refs)].Li := i;
      refs[High(refs)].Wi := j;
    end;
  n := Length(refs);
  m := Length(R);
  if (n = 0) or (m = 0) then
    Exit;
  SetLength(lw, n);
  SetLength(lf, n);
  for i := 0 to n - 1 do
  begin
    lw[i] := NormWord(L[refs[i].Li].Words[refs[i].Wi].Text, False);
    lf[i] := NormWord(L[refs[i].Li].Words[refs[i].Wi].Text, True);
  end;
  SetLength(rw, m);
  SetLength(rf, m);
  for j := 0 to m - 1 do
  begin
    rw[j] := NormWord(R[j].Text, False);
    rf[j] := NormWord(R[j].Text, True);
  end;
  SetLength(dp, n + 1, m + 1);
  SetLength(bt, n + 1, m + 1);
  for i := 0 to n do
  begin
    dp[i][0] := -i;
    bt[i][0] := 2;
  end;
  for j := 0 to m do
  begin
    dp[0][j] := -j;
    bt[0][j] := 3;
  end;
  for i := 1 to n do
    for j := 1 to m do
    begin
      best := dp[i - 1][j - 1] + Score(i - 1, j - 1);
      bt[i][j] := 1;
      sc := dp[i - 1][j] - 1;
      if sc > best then
      begin
        best := sc;
        bt[i][j] := 2;
      end;
      sc := dp[i][j - 1] - 1;
      if sc > best then
      begin
        best := sc;
        bt[i][j] := 3;
      end;
      dp[i][j] := best;
    end;
  SetLength(match, n);
  for i := 0 to n - 1 do
    match[i] := -1;
  i := n;
  j := m;
  while (i > 0) and (j > 0) do
    case bt[i][j] of
      1:
        begin
          if Score(i - 1, j - 1) > 0 then
            match[i - 1] := j - 1;
          Dec(i);
          Dec(j);
        end;
      2: Dec(i);
    else
      Dec(j);
    end;
  // thời gian chữ khớp; chữ không khớp nội suy giữa hai chữ khớp gần nhất
  SetLength(t0s, n);
  SetLength(t1s, n);
  for i := 0 to n - 1 do
    if match[i] >= 0 then
    begin
      t0s[i] := R[match[i]].T0;
      t1s[i] := Max(R[match[i]].T1, R[match[i]].T0 + 0.05);
      Inc(Result);
    end
    else
    begin
      t0s[i] := -1;
      t1s[i] := -1;
    end;
  prevI := -1;
  for i := 0 to n do
    if (i = n) or (t0s[i] >= 0) then
    begin
      if i - prevI > 1 then
      begin
        if prevI >= 0 then a := t1s[prevI] else a := Max(0, R[0].T0 - 1);
        if i < n then b := t0s[i] else b := R[m - 1].T1 + 1;
        if b < a then b := a;
        for k := prevI + 1 to i - 1 do
        begin
          t0s[k] := a + (b - a) * (k - prevI - 1) / (i - prevI - 1);
          t1s[k] := a + (b - a) * (k - prevI) / (i - prevI - 1);
        end;
      end;
      prevI := i;
    end;
  for i := 0 to n - 1 do
  begin
    L[refs[i].Li].Words[refs[i].Wi].T0 := t0s[i];
    L[refs[i].Li].Words[refs[i].Wi].T1 := t1s[i];
  end;
end;

end.
