{ tMediaKit – tKar · lõi karaoke (không phụ thuộc LCL):
  - Mô hình: bài hát = các dòng, mỗi dòng = các chữ (từ) có thời gian bắt đầu / kết thúc (giây; -1 = chưa canh).
  - Đọc: lời thường (.txt), LRC / LRC nâng cao (<mm:ss.xx> từng chữ), ASS / SSA (thẻ \k \kf \K – Aegisub), SRT,
    UltraStar (.txt có #BPM), KSC (Sayatoo – thử nghiệm), KAR / MIDI (lời trong sự kiện meta, theo bản đồ nhịp).
  - Song ca: dấu [Nam] / [Nữ] / [Song ca] / [Chung] đầu dòng – áp cho các dòng sau tới dấu kế tiếp; mỗi vai một màu chữ.
  - Ghi: ASS karaoke 2 dòng xen kẽ (chữ đổi màu theo từng chữ – \kf, đếm nhịp 3 chấm trước câu đầu / sau nhạc dạo dài),
    LRC nâng cao.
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
    Role: Integer;         // ROLE_NONE / ROLE_MALE / ROLE_FEMALE / ROLE_BOTH
  end;
  TKarLines = array of TKarLine;

  TKarStyle = record
    Font: string;
    Size: Integer;         // cỡ chữ ở khung 1920 × 1080
    ColSung, ColUnsung, ColOutline: string;   // '#RRGGBB'
    ColMale, ColFemale, ColBoth: string;      // màu chữ đã hát theo vai song ca
    Title, Artist: string;
    Countdown: Boolean;    // 3 chấm đếm nhịp trước câu đầu và sau đoạn nhạc dạo ≥ 8 giây
  end;

  { thông tin đi kèm file lời (UltraStar, KAR): tên bài, ca sĩ, file nhạc }
  TKarMeta = record
    Title, Artist, Audio: string;
    Bg: string;            // ảnh nền đi kèm (KFN)
  end;

  { từ nhận dạng (whisper) }
  TAsrWord = record
    Text: string;
    T0, T1: Double;
  end;
  TAsrWords = array of TAsrWord;

const
  ROLE_NONE = 0;
  ROLE_MALE = 1;
  ROLE_FEMALE = 2;
  ROLE_BOTH = 3;

{ lời thường: mỗi dòng một câu, tách chữ theo khoảng trắng; chưa có thời gian. Dòng "[Nam]" / "[Nữ]" / "[Song ca]" đổi vai }
function KarFromText(const Text: string): TKarLines;
function KarToText(const L: TKarLines): string;
{ đọc theo đuôi file (.lrc .ass .ssa .srt .txt); False nếu không đọc được }
function KarLoad(const FN: string; out L: TKarLines; out Err: string): Boolean;
{ như KarLoad, kèm tên bài / ca sĩ / file nhạc nếu file lời có (UltraStar, KAR) }
function KarLoadEx(const FN: string; out L: TKarLines; out Meta: TKarMeta; out Err: string): Boolean;
{ mã lỗi kỹ thuật của KarLoadEx ('empty', 'truncated'…) → câu hiển thị (đã dịch); lỗi lạ giữ nguyên văn để dò }
function KarErrText(const Err: string): string;
{ nhân mọi mốc với K (đổi tốc độ nhạc ×f → K = 1 / f) }
procedure KarScale(var L: TKarLines; K: Double);
{ "[Nam] lời…" → vai + phần lời còn lại; -1 nếu dòng không bắt đầu bằng dấu vai }
function RoleMarker(const Line: string; out Rest: string): Integer;
function RoleTag(R: Integer): string;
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
{ khoá so câu lặp: chữ đã chuẩn hóa (VnNormalize), viết thường (cả chữ hoa có dấu), bỏ dấu câu, cách nhau một khoảng trắng }
function KarLineKey(const Ln: TKarLine): string;
{ câu có mốc đầu nhưng mốc từng chữ còn thiếu hoặc chỉ là chia đều theo độ dài chữ (KarFillTimes) }
function KarLineRough(const Ln: TKarLine): Boolean;
{ Chép mốc điệp khúc: câu lặp lại (cùng KarLineKey, cùng số chữ) có mốc đầu câu nhưng mốc chữ thô → chép nhịp từng chữ của lần
  hát trước gần nhất đã canh đủ (khoảng cách so với đầu câu; co giãn theo độ dài câu nếu biết mốc cuối, không thì giữ độ dài, không
  lấn sang câu sau). Câu lặp chưa có mốc nào nằm giữa hai câu đã canh → đặt vào khoảng trống đó. Trả về số câu đã chép. }
function KarCopyRepeats(var L: TKarLines): Integer;
{ Chuẩn hóa lời tiếng Việt (VnNormalize) từng chữ, giữ mốc: chữ có khoảng trắng đặc biệt bên trong (NBSP, U+2000–200A…)
  tách thành nhiều chữ – chia mốc theo độ dài chữ; chữ chỉ gồm ký tự vô hình (ZWSP…) bỏ đi, mốc cuối dồn cho chữ trước.
  Trả về số chữ đã đổi }
function KarNormalizeLines(var L: TKarLines): Integer;

implementation

uses
  StrUtils, Math, RegExpr, fpjson, jsonparser, tmk_vnenc, tmk_kfn, tmk_sys, tmk_i18n;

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

function KarLineKey(const Ln: TKarLine): string;
var
  ff: UnicodeString;
  u: UnicodeString;
  j, i, p, half: Integer;
  w: string;
begin
  Result := '';
  ff := UTF8Decode(FOLD_FROM);
  half := Length(ff) div 2;   // nửa đầu chữ thường, nửa sau chữ hoa cùng thứ tự
  for j := 0 to High(Ln.Words) do
  begin
    u := UTF8Decode(VnNormalize(Ln.Words[j].Text));   // dựng sẵn (NFC) + dấu kiểu mới: "hoà" lần trước = "hòa" lần sau
    for i := 1 to Length(u) do
    begin
      p := Pos(u[i], ff);
      if p > half then
        u[i] := ff[p - half];
    end;
    w := NormWord(UTF8Encode(u), False);
    if w <> '' then
    begin
      if Result <> '' then
        Result := Result + ' ';
      Result := Result + w;
    end;
  end;
end;

function KarLineRough(const Ln: TKarLine): Boolean;
const
  TOL = 0.01;
var
  j, n, total, acc: Integer;
  a, b: Double;
begin
  n := Length(Ln.Words);
  if (n < 2) or (Ln.Words[0].T0 < 0) then
    Exit(False);
  for j := 0 to n - 1 do
    if (Ln.Words[j].T0 < 0) or (Ln.Words[j].T1 <= Ln.Words[j].T0) then
      Exit(True);
  // đủ mốc: thô nếu đúng kiểu chia đều theo độ dài chữ (liền nhau, tỉ lệ số ký tự) của KarFillTimes
  a := Ln.Words[0].T0;
  b := Ln.Words[n - 1].T1;
  total := 0;
  for j := 0 to n - 1 do
    Inc(total, Max(1, Length(Ln.Words[j].Text)));
  acc := 0;
  for j := 0 to n - 1 do
  begin
    if Abs(Ln.Words[j].T0 - (a + (b - a) * acc / total)) > TOL then
      Exit(False);
    Inc(acc, Max(1, Length(Ln.Words[j].Text)));
    if Abs(Ln.Words[j].T1 - (a + (b - a) * acc / total)) > TOL then
      Exit(False);
  end;
  Result := True;
end;

function KarCopyRepeats(var L: TKarLines): Integer;
var
  i, j, k, src, n: Integer;
  key: string;
  keys: array of string;
  s0, sd, t0, td, nxt, prevEnd, gap: Double;
  untimed: Boolean;

  function FullyTimed(const Ln: TKarLine): Boolean;
  var
    m: Integer;
  begin
    if Length(Ln.Words) < 2 then
      Exit(False);
    for m := 0 to High(Ln.Words) do
      if (Ln.Words[m].T0 < 0) or (Ln.Words[m].T1 <= Ln.Words[m].T0) then
        Exit(False);
    Result := not KarLineRough(Ln);
  end;

  function AllUntimed(const Ln: TKarLine): Boolean;
  var
    m: Integer;
  begin
    for m := 0 to High(Ln.Words) do
      if (Ln.Words[m].T0 >= 0) or (Ln.Words[m].T1 >= 0) then
        Exit(False);
    Result := Length(Ln.Words) >= 2;
  end;

begin
  Result := 0;
  // khoá từng câu tính một lần (chỉ chép mốc, chữ không đổi) – bài dài không phải chuẩn hóa lại mỗi lần so
  SetLength(keys, Length(L));
  for i := 0 to High(L) do
    keys[i] := KarLineKey(L[i]);
  for i := 1 to High(L) do
  begin
    untimed := AllUntimed(L[i]);
    if not (untimed or KarLineRough(L[i])) then
      Continue;
    key := keys[i];
    if key = '' then
      Continue;
    n := Length(L[i].Words);
    src := -1;
    for k := i - 1 downto 0 do
      if (Length(L[k].Words) = n) and FullyTimed(L[k]) and (keys[k] = key) then
      begin
        src := k;
        Break;
      end;
    if src < 0 then
      Continue;
    s0 := L[src].Words[0].T0;
    sd := L[src].Words[n - 1].T1 - s0;
    if sd <= 0 then
      Continue;
    // mốc câu sau (giới hạn không lấn sang)
    nxt := -1;
    for k := i + 1 to High(L) do
      if KarLineStart(L[k]) >= 0 then
      begin
        nxt := KarLineStart(L[k]);
        Break;
      end;
    if untimed then
    begin
      // câu chưa canh nằm giữa hai câu đã canh: đặt vào khoảng trống, co lại nếu khoảng trống ngắn hơn lần hát trước
      prevEnd := KarLineEnd(L[i - 1]);
      if (prevEnd < 0) or (nxt <= prevEnd) then
        Continue;
      gap := nxt - prevEnd;
      if gap < 0.3 * sd then
        Continue;
      td := Min(sd, gap - Min(0.2, gap * 0.1));
      t0 := prevEnd + (gap - td) / 2;
    end
    else
    begin
      t0 := L[i].Words[0].T0;
      // mốc cuối gõ riêng (chữ giữa còn trống) thì co giãn theo; đã chia đều thì mốc cuối chỉ là ước lượng – giữ độ dài
      td := sd;
      if (L[i].Words[n - 1].T1 > t0) and (L[i].Words[1].T0 < 0) then
        td := L[i].Words[n - 1].T1 - t0
      else if (nxt > t0) and (t0 + td > nxt - 0.05) then
        td := Max(0.2 * sd, nxt - 0.05 - t0);
    end;
    for j := 0 to n - 1 do
    begin
      L[i].Words[j].T0 := t0 + (L[src].Words[j].T0 - s0) * td / sd;
      L[i].Words[j].T1 := t0 + (L[src].Words[j].T1 - s0) * td / sd;
    end;
    Inc(Result);
  end;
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

procedure AddLine(var L: TKarLines; const W: TKarWords; Role: Integer = ROLE_NONE);
begin
  if Length(W) = 0 then
    Exit;
  SetLength(L, Length(L) + 1);
  L[High(L)].Words := W;
  L[High(L)].Role := Role;
end;

function KarFromText(const Text: string): TKarLines;
var
  sl: TStringList;
  i, r, role: Integer;
  rest: string;
begin
  Result := nil;
  role := ROLE_NONE;
  sl := TStringList.Create;
  try
    sl.Text := Text;
    for i := 0 to sl.Count - 1 do
    begin
      r := RoleMarker(Trim(sl[i]), rest);
      if r >= 0 then
        role := r
      else
        rest := Trim(sl[i]);
      AddLine(Result, SplitWords(rest), role);
    end;
  finally
    sl.Free;
  end;
end;

function KarToText(const L: TKarLines): string;
var
  i, j, role: Integer;
  s: string;
begin
  Result := '';
  role := ROLE_NONE;
  for i := 0 to High(L) do
  begin
    s := '';
    // dấu vai chỉ ghi khi đổi vai (cùng dòng với lời)
    if L[i].Role <> role then
    begin
      role := L[i].Role;
      s := RoleTag(role) + ' ';
    end;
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
  i, j, k, m, total, acc: Integer;
  a, b, nxt, ea, eb: Double;
  allT0, partial: Boolean;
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
    // có mốc một số chữ (VD dừng canh từng chữ giữa câu): giữ mốc đã gõ, chỉ chia đoạn chữ chưa có mốc
    partial := False;
    for j := 1 to High(L[i].Words) do
      if L[i].Words[j].T0 >= 0 then
        partial := True;
    if partial then
    begin
      j := 0;
      while j <= High(L[i].Words) do
      begin
        k := j + 1;
        while (k <= High(L[i].Words)) and (L[i].Words[k].T0 < 0) do
          Inc(k);
        ea := L[i].Words[j].T0;
        if k <= High(L[i].Words) then
          eb := L[i].Words[k].T0
        else
          eb := b;
        if eb <= ea then
          eb := ea + 0.2 * (k - j);
        total := 0;
        for m := j to k - 1 do
          Inc(total, Max(1, Length(L[i].Words[m].Text)));
        acc := 0;
        for m := j to k - 1 do
        begin
          L[i].Words[m].T0 := ea + (eb - ea) * acc / total;
          Inc(acc, Max(1, Length(L[i].Words[m].Text)));
          L[i].Words[m].T1 := ea + (eb - ea) * acc / total;
        end;
        j := k;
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
{ đọc file chữ: BOM UTF-8 / UTF-16 LE / BE, còn lại đoán UTF-8 / TCVN3 / VNI / Windows-1252 → UTF-8 }
procedure LoadTextFile(SL: TStrings; const FN: string);
var
  fs: TFileStream;
  b: RawByteString;
  u: UnicodeString;
  i: Integer;
begin
  fs := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    SetLength(b, fs.Size);
    if fs.Size > 0 then
      fs.ReadBuffer(b[1], fs.Size);
  finally
    fs.Free;
  end;
  if (Length(b) >= 2) and (((b[1] = #$FF) and (b[2] = #$FE)) or ((b[1] = #$FE) and (b[2] = #$FF))) then
  begin
    SetLength(u, (Length(b) - 2) div 2);
    for i := 1 to Length(u) do
      if b[1] = #$FF then
        u[i] := WideChar(Ord(b[2 * i + 1]) or (Ord(b[2 * i + 2]) shl 8))
      else
        u[i] := WideChar((Ord(b[2 * i + 1]) shl 8) or Ord(b[2 * i + 2]));
    SL.Text := UTF8Encode(u);
    Exit;
  end;
  if (Length(b) >= 3) and (b[1] = #$EF) and (b[2] = #$BB) and (b[3] = #$BF) then
    Delete(b, 1, 3);
  SL.Text := VnDecode(b);
end;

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
  i, p, q, k, j: Integer;
  s, txt, tag: string;
  t0, wt, off: Double;
  ws: TKarWords;
  w: TKarWord;
  role, rr: Integer;
  rest: string;
  times: array of Double;
  tmp: TKarLine;
  unsorted: Boolean;
begin
  L := nil;
  role := ROLE_NONE;
  off := 0;
  unsorted := False;
  sl := TStringList.Create;
  try
    LoadTextFile(sl, FN);
    for i := 0 to sl.Count - 1 do
    begin
      s := Trim(sl[i]);
      if (s = '') or (s[1] <> '[') then
        Continue;
      // [offset:+500] – mili giây, dương = lời hiện sớm hơn
      if LowerCase(Copy(s, 1, 8)) = '[offset:' then
      begin
        p := Pos(']', s);
        if p > 0 then
          off := StrToFloatDef(Trim(Copy(s, 9, p - 9)), 0, DotFS) / 1000;
        Continue;
      end;
      // một hay nhiều mốc đầu dòng: [00:12.00][01:30.00]điệp khúc (LRC rút gọn – mỗi mốc một dòng)
      times := nil;
      while (s <> '') and (s[1] = '[') do
      begin
        p := Pos(']', s);
        if p = 0 then
          Break;
        t0 := ClockSec(Copy(s, 2, p - 2));
        if t0 < 0 then
          Break;   // thẻ thông tin [ar:…] [ti:…] hoặc dấu vai [Nữ]
        SetLength(times, Length(times) + 1);
        times[High(times)] := t0;
        Delete(s, 1, p);
        s := TrimLeft(s);
      end;
      if Length(times) = 0 then
        Continue;
      if Length(times) > 1 then
        unsorted := True;
      txt := Trim(s);
      // dấu vai song ca ngay sau mốc: [00:12.00][Nữ] lời…
      rr := RoleMarker(txt, rest);
      if rr >= 0 then
      begin
        role := rr;
        txt := rest;
      end;
      if txt = '' then
        Continue;
      if Pos('<', txt) = 0 then
      begin
        for k := 0 to High(times) do
        begin
          ws := SplitWords(txt);
          if Length(ws) > 0 then
            ws[0].T0 := times[k];
          AddLine(L, ws, role);
        end;
        Continue;
      end;
      // LRC nâng cao: mỗi chữ có <mốc> đứng trước
      ws := nil;
      wt := times[0];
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
      AddLine(L, ws, role);
    end;
  finally
    sl.Free;
  end;
  // dòng của LRC rút gọn nằm rải rác → xếp theo thời gian (chèn, giữ thứ tự dòng cùng mốc)
  if unsorted then
    for i := 1 to High(L) do
    begin
      tmp := L[i];
      j := i - 1;
      while (j >= 0) and (KarLineStart(L[j]) > KarLineStart(tmp)) do
      begin
        L[j + 1] := L[j];
        Dec(j);
      end;
      L[j + 1] := tmp;
    end;
  if off <> 0 then
    KarShift(L, -off);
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
    LoadTextFile(sl, FN);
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
  s, txt, e: string;
  t0, t1: Double;
  ws: TKarWords;
  re: TRegExpr;
begin
  L := nil;
  sl := TStringList.Create;
  try
    LoadTextFile(sl, FN);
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
      // giờ kết thúc (sau "-->", bỏ phần toạ độ X1:… nếu có) → mốc cuối dòng thay vì đoán
      e := Trim(Copy(s, p + 3, MaxInt));
      if Pos(' ', e) > 0 then
        e := Copy(e, 1, Pos(' ', e) - 1);
      t1 := ClockSec(e);
      txt := '';
      Inc(i);
      while (i < sl.Count) and (Trim(sl[i]) <> '') do
      begin
        txt := Trim(txt + ' ' + Trim(sl[i]));
        Inc(i);
      end;
      // bỏ thẻ định dạng <i>, <font …>, {\an8}
      re := TRegExpr.Create('<[^>]*>|\{\\[^}]*\}');
      try
        txt := Trim(re.Replace(txt, '', False));
      finally
        re.Free;
      end;
      ws := SplitWords(txt);
      if Length(ws) > 0 then
      begin
        ws[0].T0 := t0;
        if t1 > t0 then
          ws[High(ws)].T1 := t1;
      end;
      AddLine(L, ws);
    end;
  finally
    sl.Free;
  end;
  Result := Length(L) > 0;
end;

{ ───────── vai song ca ───────── }

{ "[Nam]" / "[Nữ]" / "[Song ca]" (cả "[M]" "[F]" "[Duet]" "[Cả hai]") ở đầu dòng → vai; -1 nếu không phải dấu vai.
  Rest = phần còn lại của dòng }
function RoleMarker(const Line: string; out Rest: string): Integer;
var
  p: Integer;
  tag: string;
begin
  Result := -1;
  Rest := Line;
  if (Line = '') or (Line[1] <> '[') then
    Exit;
  p := Pos(']', Line);
  if p = 0 then
    Exit;
  tag := LowerCase(Trim(Copy(Line, 2, p - 2)));
  if (tag = 'nam') or (tag = 'm') or (tag = 'male') then
    Result := ROLE_MALE
  else if (tag = 'nữ') {noi18n} or (tag = 'nu') or (tag = 'f') or (tag = 'female') then
    Result := ROLE_FEMALE
  else if (tag = 'song ca') or (tag = 'cả hai') {noi18n} or (tag = 'ca hai') or (tag = 'duet') or (tag = 'both') then
    Result := ROLE_BOTH
  else if (tag = 'chung') or (tag = '-') then
    Result := ROLE_NONE;
  if Result >= 0 then
    Rest := Trim(Copy(Line, p + 1, MaxInt));
end;

function RoleTag(R: Integer): string;
begin
  case R of
    ROLE_MALE: Result := '[Nam]';
    ROLE_FEMALE: Result := '[Nữ]';   {noi18n}
    ROLE_BOTH: Result := '[Song ca]';
  else
    Result := '[Chung]';
  end;
end;

procedure KarScale(var L: TKarLines; K: Double);
var
  i, j: Integer;
begin
  if (K <= 0) or (K = 1) then
    Exit;
  for i := 0 to High(L) do
    for j := 0 to High(L[i].Words) do
    begin
      if L[i].Words[j].T0 >= 0 then
        L[i].Words[j].T0 := L[i].Words[j].T0 * K;
      if L[i].Words[j].T1 >= 0 then
        L[i].Words[j].T1 := L[i].Words[j].T1 * K;
    end;
end;

{ ───────── UltraStar (.txt có #BPM) ───────── }

{ ": nhịp_đầu độ_dài cao_độ âm_tiết" · "- nhịp" xuống dòng · "E" hết. Giây = GAP/1000 + nhịp × 60 / (BPM × 4).
  Âm tiết bắt đầu bằng khoảng trắng = chữ mới; "~" = kéo dài âm tiết trước. }
function LoadUltraStar(const FN: string; out L: TKarLines; var Meta: TKarMeta): Boolean;
var
  sl: TStringList;
  i, p: Integer;
  s, k, v, syl: string;
  bpm, gap, beat, len, t0, t1: Double;
  ws: TKarWords;
  newWord: Boolean;

  function Num(const X: string): Double;
  begin
    Result := StrToFloatDef(StringReplace(Trim(X), ',', '.', []), 0, DotFS);
  end;

  procedure Flush;
  begin
    AddLine(L, ws);
    ws := nil;
  end;

begin
  L := nil;
  ws := nil;
  bpm := 0;
  gap := 0;
  sl := TStringList.Create;
  try
    LoadTextFile(sl, FN);
    for i := 0 to sl.Count - 1 do
    begin
      s := TrimRight(sl[i]);
      if s = '' then
        Continue;
      if s[1] = '#' then
      begin
        p := Pos(':', s);
        if p = 0 then
          Continue;
        k := UpperCase(Copy(s, 2, p - 2));
        v := Trim(Copy(s, p + 1, MaxInt));
        if k = 'BPM' then bpm := Num(v)
        else if k = 'GAP' then gap := Num(v)
        else if k = 'TITLE' then Meta.Title := v
        else if k = 'ARTIST' then Meta.Artist := v
        else if (k = 'MP3') or (k = 'AUDIO') then Meta.Audio := v;
        Continue;
      end;
      if bpm <= 0 then
        Continue;
      case s[1] of
        ':', '*', 'F', 'R', 'G':
          begin
            // ": 12 4 5 chữ" – âm tiết là phần sau trường thứ 4 (giữ khoảng trắng đầu)
            v := Copy(s, 2, MaxInt);
            beat := Num(ExtractWord(1, v, [' ']));
            len := Num(ExtractWord(2, v, [' ']));
            // bỏ 3 số đầu (nhịp, độ dài, cao độ); âm tiết giữ khoảng trắng đầu
            syl := TrimLeft(v);
            for p := 1 to 3 do
              syl := Copy(TrimLeft(syl), Pos(' ', TrimLeft(syl)) + 1, MaxInt);
            t0 := gap / 1000 + beat * 60 / (bpm * 4);
            t1 := gap / 1000 + (beat + len) * 60 / (bpm * 4);
            if (syl = '~') and (Length(ws) > 0) then
            begin
              ws[High(ws)].T1 := t1;
              Continue;
            end;
            newWord := (Length(ws) = 0) or (syl = '') or (syl[1] = ' ');
            syl := Trim(syl);
            if syl = '' then
              Continue;
            if newWord then
            begin
              SetLength(ws, Length(ws) + 1);
              ws[High(ws)].Text := syl;
              ws[High(ws)].T0 := t0;
              ws[High(ws)].T1 := t1;
            end
            else
            begin
              ws[High(ws)].Text := ws[High(ws)].Text + syl;
              ws[High(ws)].T1 := t1;
            end;
          end;
        '-': Flush;
        'E': Break;
      end;
    end;
    Flush;
  finally
    sl.Free;
  end;
  Result := Length(L) > 0;
end;

{ ───────── KSC (Sayatoo Karaoke Title Maker) – thử nghiệm ───────── }

{ karaoke.add('00:12.345', '00:15.678', 'lời', '300,250,…');  – thời gian mỗi phần (ms) theo thứ tự chữ (tách theo khoảng
  trắng; [ ] gộp nhiều chữ thành một phần). Số phần lệch số chữ → chia đều. }
function LoadKsc(const FN: string; out L: TKarLines): Boolean;
var
  sl: TStringList;
  i, j, n, q: Integer;
  s, a, b, txt, durs: string;
  parts: array of string;
  t0, t1, t, d: Double;
  ws: TKarWords;

  { lấy chuỗi '…' thứ K trong s }
  function Quoted(K: Integer): string;
  var
    c, st, idx: Integer;
  begin
    Result := '';
    idx := 0;
    c := 1;
    while c <= Length(s) do
    begin
      if s[c] = '''' then
      begin
        st := c + 1;
        Inc(c);
        while (c <= Length(s)) and (s[c] <> '''') do
          Inc(c);
        Inc(idx);
        if idx = K then
          Exit(Copy(s, st, c - st));
      end;
      Inc(c);
    end;
  end;

begin
  L := nil;
  sl := TStringList.Create;
  try
    LoadTextFile(sl, FN);
    for i := 0 to sl.Count - 1 do
    begin
      s := Trim(sl[i]);
      if Pos('karaoke.add', LowerCase(s)) <> 1 then
        Continue;
      a := Quoted(1);
      b := Quoted(2);
      txt := Quoted(3);
      durs := Quoted(4);
      t0 := ClockSec(a);
      t1 := ClockSec(b);
      if (t0 < 0) or (txt = '') then
        Continue;
      // phần: [cụm chữ] hoặc từng chữ
      parts := nil;
      txt := StringReplace(txt, '[', ' [', [rfReplaceAll]);
      txt := StringReplace(txt, ']', '] ', [rfReplaceAll]);
      j := 1;
      while j <= Length(txt) do
      begin
        if txt[j] = ' ' then
        begin
          Inc(j);
          Continue;
        end;
        if txt[j] = '[' then
        begin
          q := PosEx(']', txt, j);
          if q = 0 then q := Length(txt) + 1;
          SetLength(parts, Length(parts) + 1);
          parts[High(parts)] := Trim(Copy(txt, j + 1, q - j - 1));
          j := q + 1;
        end
        else
        begin
          q := PosEx(' ', txt, j);
          if q = 0 then q := Length(txt) + 1;
          SetLength(parts, Length(parts) + 1);
          parts[High(parts)] := Copy(txt, j, q - j);
          j := q;
        end;
      end;
      n := Length(parts);
      if n = 0 then
        Continue;
      ws := nil;
      SetLength(ws, n);
      t := t0;
      for j := 0 to n - 1 do
      begin
        ws[j].Text := parts[j];
        if WordCount(durs, [',']) = n then
          d := StrToIntDef(Trim(ExtractWord(j + 1, durs, [','])), 0) / 1000
        else if t1 > t0 then
          d := (t1 - t0) / n
        else
          d := 0.4;
        ws[j].T0 := t;
        ws[j].T1 := t + d;
        t := t + d;
      end;
      AddLine(L, ws);
    end;
  finally
    sl.Free;
  end;
  Result := Length(L) > 0;
end;

{ ───────── KAR / MIDI (lời trong sự kiện meta) ───────── }

{ chuỗi không phải UTF-8 hợp lệ → coi là Windows-1252 (KAR cũ) }
{ chuỗi byte (UTF-8, Windows-1252, TCVN3 hoặc VNI) → UTF-8 }
function ToUtf8(const S: RawByteString): string;
begin
  Result := VnDecode(S);
end;

type
  TMidiText = record
    Tick: Int64;
    Kind: Byte;     // 1 = text, 5 = lyric
    Text: RawByteString;
  end;
  TTempo = record
    Tick: Int64;
    Usq: Int64;     // micro giây / phách
  end;

function LoadMidi(const FN: string; out L: TKarLines; var Meta: TKarMeta): Boolean;
var
  fs: TFileStream;
  buf: array of Byte;
  pos, trackEnd, ntrk, division, tr, i, j: Integer;
  tick: Int64;
  status, typ: Byte;
  len: Int64;
  texts: array of TMidiText;
  tempos: array of TTempo;
  tmp: TTempo;
  useKind: Byte;
  ws: TKarWords;
  s: RawByteString;
  t: Double;
  hasLyric: Boolean;
  syl: string;
  newWord: Boolean;
  enc: TVnEnc;
  gap: Boolean;           // vừa gặp mẩu chỉ có dấu cách (file ghi từng chữ cái một) → chữ mới

  function U8: Byte;
  begin
    if (pos >= 0) and (pos < Length(buf)) then Result := buf[pos] else Result := 0;
    Inc(pos);
  end;

  function U16: Integer;
  begin
    Result := U8 shl 8;
    Result := Result or U8;
  end;

  function U32: Int64;
  begin
    Result := Int64(U16) shl 16;
    Result := Result or U16;
  end;

  function VLQ: Int64;
  var
    b: Byte;
    n: Integer;
  begin
    Result := 0;
    n := 0;
    repeat
      b := U8;
      Result := (Result shl 7) or (b and $7F);
      Inc(n);
    until (b and $80 = 0) or (pos >= Length(buf)) or (n >= 4);   // chuẩn MIDI: tối đa 4 byte (≤ 0x0FFFFFFF)
  end;

  { tick → giây theo bản đồ nhịp (tempo) }
  function Sec(T: Int64): Double;
  var
    k: Integer;
    lastTick, usq: Int64;
  begin
    Result := 0;
    lastTick := 0;
    usq := 500000;
    for k := 0 to High(tempos) do
    begin
      if tempos[k].Tick >= T then
        Break;
      Result := Result + (tempos[k].Tick - lastTick) * usq / 1e6 / division;
      lastTick := tempos[k].Tick;
      usq := tempos[k].Usq;
    end;
    Result := Result + (T - lastTick) * usq / 1e6 / division;
  end;

  procedure Flush;
  begin
    AddLine(L, ws);
    ws := nil;
  end;

begin
  L := nil;
  Result := False;
  fs := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    SetLength(buf, fs.Size);
    if fs.Size > 0 then
      fs.ReadBuffer(buf[0], fs.Size);
  finally
    fs.Free;
  end;
  pos := 0;
  // vỏ RIFF RMID (một số .mid / .kar): "RIFF" <cỡ> "RMID" "data" <cỡ> <MIDI chuẩn>
  if (Length(buf) > 20) and (buf[0] = Ord('R')) and (buf[1] = Ord('I')) and (buf[2] = Ord('F')) and (buf[3] = Ord('F')) and
    (buf[8] = Ord('R')) and (buf[9] = Ord('M')) and (buf[10] = Ord('I')) and (buf[11] = Ord('D')) then
  begin
    i := 12;
    while i + 8 <= Length(buf) do
    begin
      len := buf[i + 4] or (buf[i + 5] shl 8) or (buf[i + 6] shl 16) or (Int64(buf[i + 7]) shl 24);
      if len > Length(buf) - i - 8 then
        len := Length(buf) - i - 8;   // độ dài khối ghi sai / quá lớn → không vòng lặp vô hạn, không đọc tràn
      if (buf[i] = Ord('d')) and (buf[i + 1] = Ord('a')) and (buf[i + 2] = Ord('t')) and (buf[i + 3] = Ord('a')) then
      begin
        buf := Copy(buf, i + 8, len);
        Break;
      end;
      i := i + 8 + len + (len and 1);
    end;
  end;
  if (Length(buf) < 14) or (buf[0] <> Ord('M')) or (buf[1] <> Ord('T')) or (buf[2] <> Ord('h')) or (buf[3] <> Ord('d')) then
    Exit;
  pos := 4;
  len := U32;
  U16;                 // định dạng
  ntrk := U16;
  division := U16;
  if (division and $8000) <> 0 then
    Exit;              // nhịp SMPTE – chưa hỗ trợ
  if (division = 0) or (len > Length(buf)) then
    Exit;              // file hỏng
  pos := 8 + len;
  texts := nil;
  tempos := nil;
  for tr := 1 to ntrk do
  begin
    if pos + 8 > Length(buf) then
      Break;
    if not ((buf[pos] = Ord('M')) and (buf[pos + 1] = Ord('T')) and (buf[pos + 2] = Ord('r')) and (buf[pos + 3] = Ord('k'))) then
      Break;
    pos := pos + 4;
    len := U32;
    trackEnd := Min(pos + len, Length(buf));   // độ dài rãnh ghi sai không làm đọc quá cuối file
    tick := 0;
    status := 0;
    while pos < trackEnd do
    begin
      tick := tick + VLQ;
      typ := U8;
      if typ = $FF then
      begin
        typ := U8;
        len := VLQ;
        // file hỏng / cắt cụt: độ dài sự kiện vượt quá dữ liệu còn lại → dừng đọc rãnh (không đọc tràn bộ đệm)
        if (len < 0) or (pos + len > Length(buf)) then
          Break;
        if (typ = $51) and (len = 3) then
        begin
          SetLength(tempos, Length(tempos) + 1);
          tempos[High(tempos)].Tick := tick;
          tempos[High(tempos)].Usq := (Int64(buf[pos]) shl 16) or (Int64(buf[pos + 1]) shl 8) or buf[pos + 2];
        end
        else if (typ = 1) or (typ = 5) then
        begin
          SetLength(s, len);
          if len > 0 then
            Move(buf[pos], s[1], len);
          SetLength(texts, Length(texts) + 1);
          texts[High(texts)].Tick := tick;
          texts[High(texts)].Kind := typ;
          texts[High(texts)].Text := s;
        end;
        pos := pos + len;
        if typ = $2F then
          Break;
      end
      else if (typ = $F0) or (typ = $F7) then
      begin
        len := VLQ;
        if len > trackEnd - pos then
          Break;              // SysEx dài hơn phần còn lại của rãnh → file hỏng
        pos := pos + len;
      end
      else
      begin
        if (typ and $80) <> 0 then
          status := typ
        else
          Dec(pos);   // running status: byte vừa đọc là dữ liệu
        case status and $F0 of
          $C0, $D0: pos := pos + 1;
        else
          pos := pos + 2;
        end;
      end;
    end;
    pos := trackEnd;
  end;
  // sắp bản đồ nhịp theo tick (chèn đơn giản)
  for i := 1 to High(tempos) do
    for j := i downto 1 do
      if tempos[j].Tick < tempos[j - 1].Tick then
      begin
        tmp := tempos[j];
        tempos[j] := tempos[j - 1];
        tempos[j - 1] := tmp;
      end;
  // lời ở sự kiện lyric (5) hay text (1, chuẩn .kar Soft Karaoke): chọn loại có nhiều mẩu lời hơn
  // (nhiều file có cả hai – một loại chỉ chứa tên bài / bản quyền)
  j := 0;
  for i := 0 to High(texts) do
    if (Trim(texts[i].Text) <> '') and ((texts[i].Text[1] <> '@') or (texts[i].Kind = 5)) then
      if texts[i].Kind = 5 then Inc(j) else Dec(j);
  hasLyric := j > 0;
  if hasLyric then useKind := 5 else useKind := 1;
  // bảng mã đoán trên toàn bộ lời (một mẩu ngắn không đủ để đoán)
  s := '';
  for i := 0 to High(texts) do
    if texts[i].Kind = useKind then
      s := s + texts[i].Text;   // nối liền: dấu thanh rời (Windows-1258) có thể nằm ở mẩu sau
  enc := VnGuess(s);
  gap := False;
  ws := nil;
  for i := 0 to High(texts) do
  begin
    if texts[i].Kind <> useKind then
      Continue;
    s := texts[i].Text;
    if (useKind = 1) and (s <> '') and (s[1] = '@') then
    begin
      // @T tên bài, @L ngôn ngữ, @I thông tin… (chuẩn .kar)
      if (Length(s) > 2) and (s[2] = 'T') then
      begin
        if Meta.Title = '' then Meta.Title := Trim(VnDecodeAs(Copy(s, 3, MaxInt), enc))
        else if Meta.Artist = '' then Meta.Artist := Trim(VnDecodeAs(Copy(s, 3, MaxInt), enc));
      end;
      Continue;
    end;
    t := Sec(texts[i].Tick);
    // "/" hoặc "\" đầu chuỗi (KAR), CR / LF (lyric) = xuống dòng
    if (s <> '') and (s[1] in ['/', '\']) then
    begin
      Flush;
      Delete(s, 1, 1);
    end;
    newWord := (Length(ws) = 0) or ((s <> '') and (s[1] = ' ')) or gap;
    gap := False;
    if (Length(ws) > 0) and (ws[High(ws)].Text <> '') and (ws[High(ws)].Text[Length(ws[High(ws)].Text)] = ' ') then
      newWord := True;
    syl := VnDecodeAs(s, enc);
    j := Length(syl);
    while (j > 0) and (syl[j] in [#10, #13]) do
      Dec(j);
    if j < Length(syl) then
    begin
      syl := Copy(syl, 1, j);
      if Trim(syl) <> '' then
      begin
        if newWord or (Length(ws) = 0) then
        begin
          SetLength(ws, Length(ws) + 1);
          ws[High(ws)].Text := Trim(syl);
          ws[High(ws)].T0 := t;
          ws[High(ws)].T1 := -1;
        end
        else
          ws[High(ws)].Text := ws[High(ws)].Text + Trim(syl);
      end;
      Flush;
      Continue;
    end;
    if Trim(syl) = '' then
    begin
      if syl <> '' then
        gap := True;
      Continue;
    end;
    if newWord then
    begin
      // chữ trước kết thúc bằng khoảng trắng → bỏ khoảng trắng đó
      if Length(ws) > 0 then
        ws[High(ws)].Text := Trim(ws[High(ws)].Text);
      SetLength(ws, Length(ws) + 1);
      ws[High(ws)].Text := TrimLeft(syl);
      ws[High(ws)].T0 := t;
      ws[High(ws)].T1 := -1;
    end
    else
      ws[High(ws)].Text := ws[High(ws)].Text + syl;
  end;
  Flush;
  for i := 0 to High(L) do
    for j := 0 to High(L[i].Words) do
      L[i].Words[j].Text := Trim(VnCompose(L[i].Words[j].Text));
  Result := Length(L) > 0;
end;

{ Karaoke Builder Studio (.kbp): mỗi âm tiết một dòng "chữ/ bắt đầu/ kết thúc/ kiểu" (1/100 giây); âm tiết kết thúc
  bằng dấu cách là hết chữ; dòng tiêu đề (C1/A/…), PAGEV2, dòng trống là sang câu mới; dòng ' là chú thích }
function LoadKbp(const FN: string; out L: TKarLines): Boolean;
var
  sl: TStringList;
  re: TRegExpr;
  i: Integer;
  ws: TKarWords;
  syl: string;
  a, b: Double;
  endWord: Boolean;

  procedure Flush;
  begin
    if Length(ws) > 0 then
    begin
      ws[High(ws)].Text := Trim(ws[High(ws)].Text);
      AddLine(L, ws);
    end;
    ws := nil;
  end;

begin
  L := nil;
  ws := nil;
  endWord := True;
  sl := TStringList.Create;
  re := TRegExpr.Create('^([^/]*)/\s*(\d+)/\s*(\d+)/\s*(-?\d+)\s*$');
  try
    LoadTextFile(sl, FN);
    for i := 0 to sl.Count - 1 do
    begin
      if (sl[i] <> '') and (sl[i][1] = '''') then
        Continue;
      if re.Exec(sl[i]) and (Trim(re.Match[1]) <> '') then
      begin
        syl := re.Match[1];
        a := StrToIntDef(re.Match[2], 0) / 100;
        b := StrToIntDef(re.Match[3], 0) / 100;
        if endWord or (Length(ws) = 0) then
        begin
          SetLength(ws, Length(ws) + 1);
          ws[High(ws)].Text := TrimLeft(syl);
          ws[High(ws)].T0 := a;
        end
        else
          ws[High(ws)].Text := ws[High(ws)].Text + syl;
        ws[High(ws)].T1 := b;
        endWord := (syl <> '') and (syl[Length(syl)] = ' ');
        if endWord then
          ws[High(ws)].Text := Trim(ws[High(ws)].Text);
      end
      else
      begin
        Flush;
        endWord := True;
      end;
    end;
    Flush;
  finally
    re.Free;
    sl.Free;
  end;
  Result := Length(L) > 0;
end;

function KarErrText(const Err: string): string;
begin
  if (Err = 'empty') or (Err = '') then   {noi18n}
    Result := _('file không có lời, hoặc định dạng không đúng / file hỏng.')
  else if (Err = 'not KFN') or (Err = 'truncated') or (Err = 'bad header') or (Err = 'bad directory') then   {noi18n}
    Result := _('file KaraFun hỏng hoặc không đúng định dạng.')
  else if Err = 'no Song.ini' then   {noi18n}
    Result := _('gói KaraFun không có phần lời (thiếu Song.ini).')
  else
    Result := _('file hỏng hoặc không đúng định dạng') + ' (' + Err + ')';
end;

function KarLoadEx(const FN: string; out L: TKarLines; out Meta: TKarMeta; out Err: string): Boolean;
var
  e, head: string;
  sl: TStringList;
begin
  Err := '';
  L := nil;
  Meta := Default(TKarMeta);
  e := LowerCase(ExtractFileExt(FN));
  try
    if e = '.lrc' then
      Result := LoadLrc(FN, L)
    else if (e = '.ass') or (e = '.ssa') then
      Result := LoadAss(FN, L)
    else if e = '.srt' then
      Result := LoadSrt(FN, L)
    else if e = '.ksc' then
      Result := LoadKsc(FN, L)
    else if (e = '.kar') or (e = '.mid') or (e = '.midi') then
      Result := LoadMidi(FN, L, Meta)
    else if e = '.kfn' then
      // nhạc / ảnh nền trong gói giải ra DataDir/kfn/<tên bài> (giữ lại – project .tmkk trỏ tới đó)
      Result := KfnLoad(FN, IncludeTrailingPathDelimiter(DataDir) + 'kfn' + PathDelim + ChangeFileExt(ExtractFileName(FN), ''),
        L, Meta, Err)
    else if e = '.kbp' then
      Result := LoadKbp(FN, L)
    else if e = '.cdg' then
    begin
      Err := 'cdg';   {noi18n}   // CD+G là hình, không có lời dạng chữ – giao diện chuyển sang MP4
      Result := False;
    end
    else
    begin
      sl := TStringList.Create;
      try
        LoadTextFile(sl, FN);
        head := UpperCase(Copy(sl.Text, 1, 2000));
        if Pos('#BPM:', head) > 0 then
          Result := LoadUltraStar(FN, L, Meta)
        else
        begin
          L := KarFromText(sl.Text);
          Result := Length(L) > 0;
        end;
      finally
        sl.Free;
      end;
    end;
    // file nhạc ghi trong UltraStar là đường dẫn tương đối
    if (Meta.Audio <> '') and not FileExists(Meta.Audio) then
      Meta.Audio := ExtractFilePath(ExpandFileName(FN)) + Meta.Audio;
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

function KarLoad(const FN: string; out L: TKarLines; out Err: string): Boolean;
var
  meta: TKarMeta;
begin
  Result := KarLoadEx(FN, L, meta, Err);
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
  Result.ColMale := '#60A5FA';
  Result.ColFemale := '#F472B6';
  Result.ColBoth := '#FDE047';
  Result.Title := '';
  Result.Artist := '';
  Result.Countdown := True;
end;

{ một chấm tròn bán kính 13 tâm (X, 0) – lệnh vẽ ASS (\p1) }
function DotPath(X: Integer): string;
begin
  Result := Format('m %d -13 b %d -13 %d -7 %d 0 b %d 7 %d 13 %d 13 b %d 13 %d 7 %d 0 b %d -7 %d -13 %d -13',
    [X, X + 7, X + 13, X + 13, X + 13, X + 7, X, X - 7, X - 13, X - 13, X - 13, X - 7, X]);
end;

{ ASS karaoke: dòng chẵn ở trên (KaraTop), dòng lẻ ở dưới (KaraBot); mỗi vai song ca một cặp kiểu chữ (màu chữ đã hát).
  Đếm nhịp: 3 chấm tròn (vẽ bằng \p1 – không phụ thuộc phông) tắt dần mỗi giây trước câu đầu và câu sau nhạc dạo ≥ 8 giây. }
function KarSaveAss(const FN: string; const L: TKarLines; const St: TKarStyle): Boolean;
var
  sl: TStringList;
  i, j, cs, r, k, n: Integer;
  a, b, show, hide, prevStart, prevEnd, firstStart, t, c0: Double;
  txt, style, sung, dots: string;
  cols: array[0..3] of string;
begin
  cols[ROLE_NONE] := St.ColSung;
  cols[ROLE_MALE] := St.ColMale;
  cols[ROLE_FEMALE] := St.ColFemale;
  cols[ROLE_BOTH] := St.ColBoth;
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
    // \kf: chữ chưa hát = Secondary, đã hát = Primary. Vai 0 giữ tên KaraTop / KaraBot (tương thích bản trước)
    for r := 0 to 3 do
    begin
      if r = 0 then sung := '' else sung := IntToStr(r);
      sl.Add(Format('Style: KaraTop%s,%s,%d,%s,%s,%s,&H80000000,-1,0,0,0,100,100,0,0,1,5,2,1,140,140,250,1',
        [sung, St.Font, St.Size, AssColor(cols[r]), AssColor(St.ColUnsung), AssColor(St.ColOutline)]));
      sl.Add(Format('Style: KaraBot%s,%s,%d,%s,%s,%s,&H80000000,-1,0,0,0,100,100,0,0,1,5,2,3,140,140,120,1',
        [sung, St.Font, St.Size, AssColor(cols[r]), AssColor(St.ColUnsung), AssColor(St.ColOutline)]));
    end;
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
    prevEnd := -100;
    n := 0;
    for i := 0 to High(L) do
    begin
      a := KarLineStart(L[i]);
      b := KarLineEnd(L[i]);
      if (a < 0) or (b <= a) then
        Continue;
      r := EnsureRange(L[i].Role, 0, 3);
      // đếm nhịp: câu đầu (cách đầu bài ≥ 3 giây) hoặc sau nhạc dạo ≥ 8 giây
      if St.Countdown and (a >= 3) and ((n = 0) or (a - prevEnd >= 8)) then
        for k := 3 downto 1 do
        begin
          dots := '';
          for j := 1 to k do
            dots := dots + DotPath((j - 1) * 48) + ' ';
          c0 := a - k;
          sl.Add(Format('Dialogue: 1,%s,%s,Title,,0,0,0,,{\an7\pos(140,%d)\1c%s\3c%s\bord3\shad0\p1}%s{\p0}',
            [AssTime(c0), AssTime(c0 + 1), 1080 - 250 - St.Size - 70, AssColor(cols[r]), AssColor(St.ColOutline), Trim(dots)]));
        end;
      // hiện trước khi hát: từ lúc câu trước bắt đầu (2 dòng xen kẽ), tối đa 4 giây trước
      show := Max(Max(0, a - 4), prevStart);
      if n = 0 then
        show := Max(0, a - 3);
      hide := b + 0.4;
      if Odd(n) then style := 'KaraBot' else style := 'KaraTop';
      if r > 0 then
        style := style + IntToStr(r);
      txt := '';
      // làm tròn cộng dồn theo mốc tuyệt đối (xăng-ti-giây) – làm tròn từng đoạn riêng sẽ lệch dần ở câu dài
      cs := Round(a * 100) - Round(show * 100);
      if cs > 0 then
        txt := txt + Format('{\k%d}', [cs]);
      t := a;
      for j := 0 to High(L[i].Words) do
      begin
        // khoảng lặng giữa hai chữ
        cs := Round(L[i].Words[j].T0 * 100) - Round(t * 100);
        if cs > 0 then
          txt := txt + Format('{\k%d}', [cs]);
        cs := Max(1, Round(L[i].Words[j].T1 * 100) - Round(L[i].Words[j].T0 * 100));
        txt := txt + Format('{\kf%d}', [cs]) + L[i].Words[j].Text;
        if j < High(L[i].Words) then
          txt := txt + ' ';
        t := L[i].Words[j].T1;
      end;
      sl.Add(Format('Dialogue: 0,%s,%s,%s,,0,0,0,,%s', [AssTime(show), AssTime(hide), style, txt]));
      prevStart := a;
      prevEnd := b;
      Inc(n);
    end;
    Result := SaveStringsAtomic(sl, FN);   // ghi .tmp rồi đổi tên – không làm hỏng file cũ khi mất điện / ổ đầy
  finally
    sl.Free;
  end;
end;

function LrcTime(T: Double): string;
var
  cs, m: Int64;
begin
  if T < 0 then
    T := 0;
  // tính từ xăng-ti-giây: 59,996 giây → 01:00.00 (trước đây ra "00:60.00", trình phát chặt chẽ từ chối)
  cs := Round(T * 100);
  m := cs div 6000;
  Result := Format('%.2d:%.2d.%.2d', [m, (cs mod 6000) div 100, cs mod 100]);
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
    Result := SaveStringsAtomic(sl, FN);   // ghi .tmp rồi đổi tên – không làm hỏng file cũ khi mất điện / ổ đầy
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

{ ───────── chuẩn hóa lời ───────── }

function KarNormalizeLines(var L: TKarLines): Integer;
var
  i, j, k, tot, acc: Integer;
  nw, src: TKarWords;
  parts: TKarWords;
  t: string;
  nl: TKarLines;
  w: TKarWord;
  t0, t1: Double;
begin
  Result := 0;
  nl := nil;
  for i := 0 to High(L) do
  begin
    src := L[i].Words;
    nw := nil;
    for j := 0 to High(src) do
    begin
      w := src[j];
      t := VnNormalize(w.Text);
      if t = w.Text then
      begin
        SetLength(nw, Length(nw) + 1);
        nw[High(nw)] := w;
        Continue;
      end;
      Inc(Result);
      parts := SplitWords(t);
      if Length(parts) = 0 then
      begin
        // chữ vô hình: bỏ, phần thời gian của nó thuộc về chữ trước
        if (Length(nw) > 0) and (w.T1 >= 0) and ((nw[High(nw)].T1 < 0) or (w.T1 > nw[High(nw)].T1)) then
          nw[High(nw)].T1 := w.T1;
        Continue;
      end;
      if Length(parts) = 1 then
      begin
        w.Text := parts[0].Text;
        SetLength(nw, Length(nw) + 1);
        nw[High(nw)] := w;
        Continue;
      end;
      // một chữ thành nhiều chữ: chia mốc T0..T1 theo độ dài; chưa có mốc cuối thì chỉ chữ đầu giữ mốc đầu
      tot := 0;
      for k := 0 to High(parts) do
        Inc(tot, Max(1, Length(UTF8Decode(parts[k].Text))));
      acc := 0;
      for k := 0 to High(parts) do
      begin
        t0 := -1;
        t1 := -1;
        if (w.T0 >= 0) and (w.T1 > w.T0) then
        begin
          t0 := w.T0 + (w.T1 - w.T0) * acc / tot;
          Inc(acc, Max(1, Length(UTF8Decode(parts[k].Text))));
          t1 := w.T0 + (w.T1 - w.T0) * acc / tot;
        end
        else if k = 0 then
          t0 := w.T0;
        parts[k].T0 := t0;
        parts[k].T1 := t1;
        SetLength(nw, Length(nw) + 1);
        nw[High(nw)] := parts[k];
      end;
    end;
    if Length(nw) = 0 then
      Continue;     // dòng chỉ có ký tự vô hình
    SetLength(nl, Length(nl) + 1);
    nl[High(nl)].Words := nw;
    nl[High(nl)].Role := L[i].Role;
  end;
  L := nl;
end;

end.
