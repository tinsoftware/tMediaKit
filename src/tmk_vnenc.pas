{ tMediaKit – đổi chữ tiếng Việt bảng mã cũ (TCVN3 / ABC, VNI-Windows) sang UTF-8.
  File karaoke cũ (.kar, .ksc, Song.ini của KFN…) hay ghi lời bằng phông .VnTime / VNI-Times hoặc Windows-1258 (dấu thanh
  tách rời) – đọc như Windows-1252 thì ra chữ lỗi. VnDecode tự nhận: nhiều cặp chữ + dấu VNI → VNI; nhiều dấu thanh rời sau nguyên
  âm → Windows-1258; nhiều chữ có dấu TCVN3 → TCVN3; còn lại Windows-1252. UTF-8 hợp lệ giữ nguyên – trừ khi chỉ gồm chữ Latin-1
  mà thực chất là VNI / Windows-1258 đã bị đổi sang Unicode theo Windows-1252 (Song.ini của KaraFun làm từ file VNI).
  Không phụ thuộc LCL. }
unit tmk_vnenc;

{$mode objfpc}{$H+}

interface

type
  TVnEnc = (veUtf8, veCp1252, veTcvn3, veVni, veCp1258);

{ đoán bảng mã của chuỗi byte }
function VnGuess(const S: RawByteString): TVnEnc;
{ chuỗi byte → UTF-8 theo bảng mã đoán được (hoặc chỉ định) }
function VnDecode(const S: RawByteString): string;
function VnDecodeAs(const S: RawByteString; E: TVnEnc): string;
{ ghép chữ gốc + dấu thanh rời (U+0300 / 0301 / 0303 / 0309 / 0323) thành chữ dựng sẵn – chuỗi UTF-8 }
function VnCompose(const S: string): string;
{ chuẩn hóa lời tiếng Việt (UTF-8): dựng sẵn mọi chữ tổ hợp (NFC – kể cả dấu mũ / trăng / móc rời, dấu theo thứ tự bất kỳ),
  dấu thanh kiểu mới cho oa / oe / uy cuối âm tiết (hoà → hòa, khoẻ → khỏe, thuỷ → thủy; quý, hoàng, khuyến giữ nguyên),
  bỏ ký tự vô hình, gộp khoảng trắng, cắt khoảng trắng đầu / cuối dòng. Giữ nguyên số dòng. }
function VnNormalize(const S: string): string;

implementation

const
  TCVN3_MAP: array[$A0..$FF] of Word = (
    $0000, $0102, $00C2, $00CA, $00D4, $01A0, $01AF, $0110, $0103, $00E2, $00EA, $00F4,
    $01A1, $01B0, $0111, $0000, $0000, $0000, $0000, $0000, $0000, $00E0, $1EA3, $00E3,
    $00E1, $1EA1, $0000, $1EB1, $1EB3, $1EB5, $1EAF, $0000, $0000, $0000, $0000, $0000,
    $0000, $0000, $1EB7, $1EA7, $1EA9, $1EAB, $1EA5, $1EAD, $00E8, $0000, $1EBB, $1EBD,
    $00E9, $1EB9, $1EC1, $1EC3, $1EC5, $1EBF, $1EC7, $00EC, $1EC9, $0000, $0000, $0000,
    $0129, $00ED, $1ECB, $00F2, $0000, $1ECF, $00F5, $00F3, $1ECD, $1ED3, $1ED5, $1ED7,
    $1ED1, $1ED9, $1EDD, $1EDF, $1EE1, $1EDB, $1EE3, $00F9, $0000, $1EE7, $0169, $00FA,
    $1EE5, $1EEB, $1EED, $1EEF, $1EE9, $1EF1, $1EF3, $1EF7, $1EF9, $00FD, $1EF5, $0000);
  { VNI: chữ gốc + dấu (word = dấu shl 8 or chữ gốc) }
  VNI_PAIRS: array[0..115] of array[0..1] of Word = (
    ($D941, $00C1), ($F961, $00E1), ($D841, $00C0), ($F861, $00E0), ($DB41, $1EA2), ($FB61, $1EA3),
    ($D541, $00C3), ($F561, $00E3), ($CF41, $1EA0), ($EF61, $1EA1), ($C241, $00C2), ($E261, $00E2),
    ($C141, $1EA4), ($E161, $1EA5), ($C041, $1EA6), ($E061, $1EA7), ($C541, $1EA8), ($E561, $1EA9),
    ($C341, $1EAA), ($E361, $1EAB), ($C441, $1EAC), ($E461, $1EAD), ($CA41, $0102), ($EA61, $0103),
    ($C941, $1EAE), ($E961, $1EAF), ($C841, $1EB0), ($E861, $1EB1), ($DA41, $1EB2), ($FA61, $1EB3),
    ($DC41, $1EB4), ($FC61, $1EB5), ($CB41, $1EB6), ($EB61, $1EB7), ($D945, $00C9), ($F965, $00E9),
    ($D845, $00C8), ($F865, $00E8), ($DB45, $1EBA), ($FB65, $1EBB), ($D545, $1EBC), ($F565, $1EBD),
    ($CF45, $1EB8), ($EF65, $1EB9), ($C245, $00CA), ($E265, $00EA), ($C145, $1EBE), ($E165, $1EBF),
    ($C045, $1EC0), ($E065, $1EC1), ($C545, $1EC2), ($E565, $1EC3), ($C345, $1EC4), ($E365, $1EC5),
    ($C445, $1EC6), ($E465, $1EC7), ($D94F, $00D3), ($F96F, $00F3), ($D84F, $00D2), ($F86F, $00F2),
    ($DB4F, $1ECE), ($FB6F, $1ECF), ($D54F, $00D5), ($F56F, $00F5), ($CF4F, $1ECC), ($EF6F, $1ECD),
    ($C24F, $00D4), ($E26F, $00F4), ($C14F, $1ED0), ($E16F, $1ED1), ($C04F, $1ED2), ($E06F, $1ED3),
    ($C54F, $1ED4), ($E56F, $1ED5), ($C34F, $1ED6), ($E36F, $1ED7), ($C44F, $1ED8), ($E46F, $1ED9),
    ($D9D4, $1EDA), ($F9F4, $1EDB), ($D8D4, $1EDC), ($F8F4, $1EDD), ($DBD4, $1EDE), ($FBF4, $1EDF),
    ($D5D4, $1EE0), ($F5F4, $1EE1), ($CFD4, $1EE2), ($EFF4, $1EE3), ($D955, $00DA), ($F975, $00FA),
    ($D855, $00D9), ($F875, $00F9), ($DB55, $1EE6), ($FB75, $1EE7), ($D555, $0168), ($F575, $0169),
    ($CF55, $1EE4), ($EF75, $1EE5), ($D9D6, $1EE8), ($F9F6, $1EE9), ($D8D6, $1EEA), ($F8F6, $1EEB),
    ($DBD6, $1EEC), ($FBF6, $1EED), ($D5D6, $1EEE), ($F5F6, $1EEF), ($CFD6, $1EF0), ($EFF6, $1EF1),
    ($D959, $00DD), ($F979, $00FD), ($D859, $1EF2), ($F879, $1EF3), ($DB59, $1EF6), ($FB79, $1EF7),
    ($D559, $1EF8), ($F579, $1EF9));
  VNI_SINGLE: array[0..13] of array[0..1] of Word = (
    ($D1, $0110), ($F1, $0111), ($C6, $1EC8), ($E6, $1EC9), ($D3, $0128), ($F3, $0129),
    ($D2, $1ECA), ($F2, $1ECB), ($D4, $01A0), ($F4, $01A1), ($D6, $01AF), ($F6, $01B0),
    ($CE, $1EF4), ($EE, $1EF5));
  { chữ gốc + dấu thanh tách rời (Windows-1258) → chữ dựng sẵn }
  VN_COMPOSE: array[0..119] of array[0..2] of Word = (
    ($0061, $0300, $00E0), ($0061, $0301, $00E1), ($0061, $0303, $00E3), ($0061, $0309, $1EA3), ($0061, $0323, $1EA1),
    ($0103, $0300, $1EB1), ($0103, $0301, $1EAF), ($0103, $0303, $1EB5), ($0103, $0309, $1EB3), ($0103, $0323, $1EB7),
    ($00E2, $0300, $1EA7), ($00E2, $0301, $1EA5), ($00E2, $0303, $1EAB), ($00E2, $0309, $1EA9), ($00E2, $0323, $1EAD),
    ($0065, $0300, $00E8), ($0065, $0301, $00E9), ($0065, $0303, $1EBD), ($0065, $0309, $1EBB), ($0065, $0323, $1EB9),
    ($00EA, $0300, $1EC1), ($00EA, $0301, $1EBF), ($00EA, $0303, $1EC5), ($00EA, $0309, $1EC3), ($00EA, $0323, $1EC7),
    ($0069, $0300, $00EC), ($0069, $0301, $00ED), ($0069, $0303, $0129), ($0069, $0309, $1EC9), ($0069, $0323, $1ECB),
    ($006F, $0300, $00F2), ($006F, $0301, $00F3), ($006F, $0303, $00F5), ($006F, $0309, $1ECF), ($006F, $0323, $1ECD),
    ($00F4, $0300, $1ED3), ($00F4, $0301, $1ED1), ($00F4, $0303, $1ED7), ($00F4, $0309, $1ED5), ($00F4, $0323, $1ED9),
    ($01A1, $0300, $1EDD), ($01A1, $0301, $1EDB), ($01A1, $0303, $1EE1), ($01A1, $0309, $1EDF), ($01A1, $0323, $1EE3),
    ($0075, $0300, $00F9), ($0075, $0301, $00FA), ($0075, $0303, $0169), ($0075, $0309, $1EE7), ($0075, $0323, $1EE5),
    ($01B0, $0300, $1EEB), ($01B0, $0301, $1EE9), ($01B0, $0303, $1EEF), ($01B0, $0309, $1EED), ($01B0, $0323, $1EF1),
    ($0079, $0300, $1EF3), ($0079, $0301, $00FD), ($0079, $0303, $1EF9), ($0079, $0309, $1EF7), ($0079, $0323, $1EF5),
    ($0041, $0300, $00C0), ($0041, $0301, $00C1), ($0041, $0303, $00C3), ($0041, $0309, $1EA2), ($0041, $0323, $1EA0),
    ($0102, $0300, $1EB0), ($0102, $0301, $1EAE), ($0102, $0303, $1EB4), ($0102, $0309, $1EB2), ($0102, $0323, $1EB6),
    ($00C2, $0300, $1EA6), ($00C2, $0301, $1EA4), ($00C2, $0303, $1EAA), ($00C2, $0309, $1EA8), ($00C2, $0323, $1EAC),
    ($0045, $0300, $00C8), ($0045, $0301, $00C9), ($0045, $0303, $1EBC), ($0045, $0309, $1EBA), ($0045, $0323, $1EB8),
    ($00CA, $0300, $1EC0), ($00CA, $0301, $1EBE), ($00CA, $0303, $1EC4), ($00CA, $0309, $1EC2), ($00CA, $0323, $1EC6),
    ($0049, $0300, $00CC), ($0049, $0301, $00CD), ($0049, $0303, $0128), ($0049, $0309, $1EC8), ($0049, $0323, $1ECA),
    ($004F, $0300, $00D2), ($004F, $0301, $00D3), ($004F, $0303, $00D5), ($004F, $0309, $1ECE), ($004F, $0323, $1ECC),
    ($00D4, $0300, $1ED2), ($00D4, $0301, $1ED0), ($00D4, $0303, $1ED6), ($00D4, $0309, $1ED4), ($00D4, $0323, $1ED8),
    ($01A0, $0300, $1EDC), ($01A0, $0301, $1EDA), ($01A0, $0303, $1EE0), ($01A0, $0309, $1EDE), ($01A0, $0323, $1EE2),
    ($0055, $0300, $00D9), ($0055, $0301, $00DA), ($0055, $0303, $0168), ($0055, $0309, $1EE6), ($0055, $0323, $1EE4),
    ($01AF, $0300, $1EEA), ($01AF, $0301, $1EE8), ($01AF, $0303, $1EEE), ($01AF, $0309, $1EEC), ($01AF, $0323, $1EF0),
    ($0059, $0300, $1EF2), ($0059, $0301, $00DD), ($0059, $0303, $1EF8), ($0059, $0309, $1EF6), ($0059, $0323, $1EF4));
  { Windows-1258: khác Windows-1252 ở các mã này }
  CP1258_DIFF: array[0..13] of array[0..1] of Word = (($C3, $0102), ($CC, $0300), ($D0, $0110), ($D2, $0309), ($D5, $01A0),
    ($DD, $01AF), ($DE, $0303), ($E3, $0103), ($EC, $0301), ($F0, $0111), ($F2, $0323), ($F5, $01A1), ($FD, $01B0), ($FE, $20AB));
  CP1252: array[$80..$9F] of Word = ($20AC, $81, $201A, $192, $201E, $2026, $2020, $2021, $2C6, $2030, $160, $2039, $152, $8D,
    $17D, $8F, $90, $2018, $2019, $201C, $201D, $2022, $2013, $2014, $2DC, $2122, $161, $203A, $153, $9D, $17E, $178);

function IsUtf8(const S: RawByteString): Boolean;
var
  i, n: Integer;
  c: Byte;
begin
  Result := True;
  i := 1;
  while i <= Length(S) do
  begin
    c := Ord(S[i]);
    if c < $80 then n := 0
    else if (c and $E0) = $C0 then n := 1
    else if (c and $F0) = $E0 then n := 2
    else if (c and $F8) = $F0 then n := 3
    else
      Exit(False);
    Inc(i);
    while n > 0 do
    begin
      if (i > Length(S)) or ((Ord(S[i]) and $C0) <> $80) then
        Exit(False);
      Inc(i);
      Dec(n);
    end;
  end;
end;

function VniPair(Base, Mark: Byte): Word;
var
  k: Integer;
  w: Word;
begin
  w := (Word(Mark) shl 8) or Base;
  for k := 0 to High(VNI_PAIRS) do
    if VNI_PAIRS[k][0] = w then
      Exit(VNI_PAIRS[k][1]);
  Result := 0;
end;

function VniSingle(B: Byte): Word;
var
  k: Integer;
begin
  for k := 0 to High(VNI_SINGLE) do
    if VNI_SINGLE[k][0] = B then
      Exit(VNI_SINGLE[k][1]);
  Result := 0;
end;

function Cp1252Char(B: Byte): Word;
begin
  if (B >= $80) and (B <= $9F) then
    Result := CP1252[B]
  else
    Result := B;
end;

function Cp1258Char(B: Byte): Word;
var
  k: Integer;
begin
  for k := 0 to High(CP1258_DIFF) do
    if CP1258_DIFF[k][0] = B then
      Exit(CP1258_DIFF[k][1]);
  Result := Cp1252Char(B);
end;

{ nguyên âm (Windows-1258) – dấu thanh rời đứng sau }
function IsVowel1258(B: Byte): Boolean;
begin
  Result := (Chr(B) in ['a', 'e', 'i', 'o', 'u', 'y', 'A', 'E', 'I', 'O', 'U', 'Y']) or
    (B in [$C2, $C3, $CA, $D4, $D5, $DD, $E2, $E3, $EA, $F4, $F5, $FD]);
end;

function GuessBytes(const S: RawByteString): TVnEnc;
var
  i, letters, high, vniHits, tcvnHits, markHits: Integer;
  c: Byte;
begin
  letters := 0;
  high := 0;
  vniHits := 0;
  tcvnHits := 0;
  markHits := 0;
  for i := 1 to Length(S) do
  begin
    c := Ord(S[i]);
    if c in [Ord('A')..Ord('Z'), Ord('a')..Ord('z')] then
      Inc(letters)
    else if c >= $80 then
    begin
      Inc(high);
      if (i > 1) and (VniPair(Ord(S[i - 1]), c) <> 0) then
        Inc(vniHits);
      if (c >= $A1) and (TCVN3_MAP[c] <> 0) then
        Inc(tcvnHits);
      if (c in [$CC, $D2, $DE, $EC, $F2]) and (i > 1) and IsVowel1258(Ord(S[i - 1])) then
        Inc(markHits);
    end;
  end;
  Result := veCp1252;
  // tiếng Việt: chữ có dấu dày (≥ 8 % số chữ cái); tiếng Pháp / Tây Ban Nha chỉ lác đác
  if (letters = 0) or (high * 100 < letters * 8) then
    Exit;
  if vniHits * 2 >= high then
    Result := veVni
  else if markHits * 3 >= high then
    Result := veCp1258
  else if (tcvnHits * 10 >= high * 8) and ((letters >= 12) or (high >= 2)) then
    Result := veTcvn3;   // chuỗi ngắn chỉ một chữ có dấu (VD "Café", "Señor" trong tên bài KFN) → giữ Windows-1252
end;

{ UTF-8 chỉ gồm chữ Windows-1252 → lại thành byte (False nếu có chữ ngoài bảng – Unicode tiếng Việt thật) }
function Utf8ToCp1252(const S: string; out B: RawByteString): Boolean;
var
  u: UnicodeString;
  i, k: Integer;
  w: Word;
  found: Boolean;
begin
  u := UTF8Decode(S);
  SetLength(B, Length(u));
  for i := 1 to Length(u) do
  begin
    w := Ord(u[i]);
    if (w < $80) or ((w >= $A0) and (w <= $FF)) then
      B[i] := Chr(w)
    else
    begin
      found := False;
      for k := $80 to $9F do
        if CP1252[k] = w then
        begin
          B[i] := Chr(k);
          found := True;
          Break;
        end;
      if not found then
        Exit(False);
    end;
  end;
  Result := True;
end;

function VnGuess(const S: RawByteString): TVnEnc;
var
  b: RawByteString;
begin
  if not IsUtf8(S) then
    Exit(GuessBytes(S));
  Result := veUtf8;
  // VNI / Windows-1258 đã bị đổi sang Unicode như Windows-1252 (chỉ nhận hai bảng mã có dấu hiệu chắc chắn)
  if Utf8ToCp1252(S, b) and (b <> S) and (GuessBytes(b) in [veVni, veCp1258]) then
    Result := GuessBytes(b);
end;

function VnDecodeAs(const S: RawByteString; E: TVnEnc): string;
var
  u: UnicodeString;
  i: Integer;
  c: Byte;
  w: Word;
  b: RawByteString;
begin
  if E = veUtf8 then
    Exit(S);
  // chuỗi UTF-8 mà bảng mã thật là VNI / Windows-1258 (xem VnGuess): đổi lại thành byte trước
  if IsUtf8(S) and Utf8ToCp1252(S, b) and (b <> S) then
    Exit(VnDecodeAs(b, E));
  u := '';
  i := 1;
  while i <= Length(S) do
  begin
    c := Ord(S[i]);
    w := 0;
    case E of
      veTcvn3:
        if c >= $A0 then
          w := TCVN3_MAP[c];
      veVni:
        begin
          if i < Length(S) then
            w := VniPair(c, Ord(S[i + 1]));
          if w <> 0 then
            Inc(i)
          else
            w := VniSingle(c);
        end;
      veCp1258:
        w := Cp1258Char(c);
    end;
    if w = 0 then
      w := Cp1252Char(c);
    u := u + WideChar(w);
    Inc(i);
  end;
  Result := UTF8Encode(u);
  if E = veCp1258 then
    Result := VnCompose(Result);
end;

function IsToneMark(W: Word): Boolean;
begin
  Result := (W = $0300) or (W = $0301) or (W = $0303) or (W = $0309) or (W = $0323);
end;

function VnCompose(const S: string): string;
var
  u, r: UnicodeString;
  i, k: Integer;
  done: Boolean;
begin
  u := UTF8Decode(S);
  r := '';
  for i := 1 to Length(u) do
  begin
    done := False;
    if (r <> '') and IsToneMark(Ord(u[i])) then
      for k := 0 to High(VN_COMPOSE) do
        if (VN_COMPOSE[k][0] = Ord(r[Length(r)])) and (VN_COMPOSE[k][1] = Ord(u[i])) then
        begin
          r[Length(r)] := WideChar(VN_COMPOSE[k][2]);
          done := True;
          Break;
        end;
    if not done then
      r := r + u[i];
  end;
  Result := UTF8Encode(r);
end;

const
  { chữ gốc + dấu mũ (U+0302) / trăng (U+0306) / móc (U+031B) → chữ có dấu phụ }
  VN_SHAPE: array[0..11] of array[0..2] of Word = (
    ($0061, $0302, $00E2), ($0061, $0306, $0103), ($0065, $0302, $00EA), ($006F, $0302, $00F4), ($006F, $031B, $01A1),
    ($0075, $031B, $01B0), ($0041, $0302, $00C2), ($0041, $0306, $0102), ($0045, $0302, $00CA), ($004F, $0302, $00D4),
    ($004F, $031B, $01A0), ($0055, $031B, $01AF));

{ chữ dựng sẵn → chữ gốc (giữ dấu mũ / trăng / móc) + dấu thanh (0 = không có) }
procedure SplitTone(C: Word; out Base, Tone: Word);
var
  k: Integer;
begin
  Base := C;
  Tone := 0;
  for k := 0 to High(VN_COMPOSE) do
    if VN_COMPOSE[k][2] = C then
    begin
      Base := VN_COMPOSE[k][0];
      Tone := VN_COMPOSE[k][1];
      Exit;
    end;
end;

function JoinTone(Base, Tone: Word): Word;
var
  k: Integer;
begin
  Result := Base;
  if Tone = 0 then
    Exit;
  for k := 0 to High(VN_COMPOSE) do
    if (VN_COMPOSE[k][0] = Base) and (VN_COMPOSE[k][1] = Tone) then
      Exit(VN_COMPOSE[k][2]);
  Result := 0;
end;

function ShapeOf(Base, Mark: Word): Word;
var
  k: Integer;
begin
  for k := 0 to High(VN_SHAPE) do
    if (VN_SHAPE[k][0] = Base) and (VN_SHAPE[k][1] = Mark) then
      Exit(VN_SHAPE[k][2]);
  Result := 0;
end;

{ NFC cho chữ Việt: dấu rời (thanh hoặc mũ / trăng / móc, thứ tự bất kỳ) ghép vào chữ đứng trước nếu có chữ dựng sẵn }
function NfcVn(const U: UnicodeString): UnicodeString;
var
  i, n: Integer;
  m, base, tone, c: Word;
begin
  Result := '';
  n := 0;
  SetLength(Result, Length(U));
  for i := 1 to Length(U) do
  begin
    m := Ord(U[i]);
    if (n > 0) and (IsToneMark(m) or (m = $0302) or (m = $0306) or (m = $031B)) then
    begin
      SplitTone(Ord(Result[n]), base, tone);
      c := 0;
      if IsToneMark(m) then
      begin
        if tone = 0 then
          c := JoinTone(base, m);
      end
      else
      begin
        base := ShapeOf(base, m);
        if base <> 0 then
          c := JoinTone(base, tone);
      end;
      if c <> 0 then
      begin
        Result[n] := WideChar(c);
        Continue;
      end;
    end;
    Inc(n);
    Result[n] := U[i];
  end;
  SetLength(Result, n);
end;

function IsVnLetter(C: Word): Boolean;
begin
  Result := ((C >= Ord('a')) and (C <= Ord('z'))) or ((C >= Ord('A')) and (C <= Ord('Z'))) or
    ((C >= $00C0) and (C <= $024F) and (C <> $00D7) and (C <> $00F7)) or ((C >= $1E00) and (C <= $1EFF));
end;

{ chữ gốc (bỏ dấu thanh, giữ dấu phụ) viết thường – chỉ cho a e o u y q (đủ để nhận oa / oe / uy / qu) }
function LowBase(C: Word): Word;
var
  base, tone: Word;
begin
  SplitTone(C, base, tone);
  if (base >= Ord('A')) and (base <= Ord('Z')) then
    base := base + 32;
  Result := base;
end;

function IsVowelBase(B: Word): Boolean;
begin
  case B of
    $61, $65, $69, $6F, $75, $79, $E2, $EA, $F4, $103, $1A1, $1B0, $C2, $CA, $D4, $102, $1A0, $1AF: Result := True;
  else
    Result := False;
  end;
end;

{ dấu thanh kiểu mới: âm tiết kết thúc bằng oa / oe / uy (không có phụ âm cuối, không phải qu-y) – dấu ở nguyên âm đầu }
procedure NewStyleTones(var U: UnicodeString);
var
  i, j, a, b: Integer;
  b1, b2, base1, tone1, base2, tone2, c1, c2: Word;
begin
  i := 1;
  while i <= Length(U) do
  begin
    if not IsVnLetter(Ord(U[i])) then
    begin
      Inc(i);
      Continue;
    end;
    j := i;
    while (j + 1 <= Length(U)) and IsVnLetter(Ord(U[j + 1])) do
      Inc(j);
    // âm tiết U[i..j]: hai chữ cuối là cụm nguyên âm, chữ trước đó (nếu có) không phải nguyên âm
    a := j - 1;
    b := j;
    if a >= i then
    begin
      b1 := LowBase(Ord(U[a]));
      b2 := LowBase(Ord(U[b]));
      if (((b1 = Ord('o')) and ((b2 = Ord('a')) or (b2 = Ord('e')))) or ((b1 = Ord('u')) and (b2 = Ord('y')))) and
        ((a = i) or not IsVowelBase(LowBase(Ord(U[a - 1])))) and
        not ((b1 = Ord('u')) and (a > i) and (LowBase(Ord(U[a - 1])) = Ord('q'))) then
      begin
        SplitTone(Ord(U[a]), base1, tone1);
        SplitTone(Ord(U[b]), base2, tone2);
        if (tone1 = 0) and (tone2 <> 0) then
        begin
          c1 := JoinTone(base1, tone2);
          c2 := base2;
          if c1 <> 0 then
          begin
            U[a] := WideChar(c1);
            U[b] := WideChar(c2);
          end;
        end;
      end;
    end;
    i := j + 1;
  end;
end;

function VnNormalize(const S: string): string;
var
  u, ln, r: UnicodeString;
  i, p: Integer;
  c: WideChar;
  sp: Boolean;
  lines: array of UnicodeString;
begin
  u := NfcVn(UTF8Decode(S));
  NewStyleTones(u);
  // tách dòng (CRLF / LF / CR), giữ số dòng
  lines := nil;
  ln := '';
  i := 1;
  while i <= Length(u) do
  begin
    c := u[i];
    if (c = #13) or (c = #10) then
    begin
      SetLength(lines, Length(lines) + 1);
      lines[High(lines)] := ln;
      ln := '';
      if (c = #13) and (i < Length(u)) and (u[i + 1] = #10) then
        Inc(i);
    end
    else
      ln := ln + c;
    Inc(i);
  end;
  SetLength(lines, Length(lines) + 1);
  lines[High(lines)] := ln;
  Result := '';
  for p := 0 to High(lines) do
  begin
    r := '';
    sp := False;
    for i := 1 to Length(lines[p]) do
    begin
      c := lines[p][i];
      case Ord(c) of
        $200B, $200C, $200D, $FEFF, $00AD: Continue;              // ký tự vô hình
        9, $00A0, $2000..$200A, $202F, $3000: c := ' ';           // tab, khoảng trắng không ngắt…
      end;
      if c = ' ' then
      begin
        sp := r <> '';
        Continue;
      end;
      if sp then
        r := r + ' ';
      sp := False;
      r := r + c;
    end;
    if p > 0 then
      Result := Result + LineEnding;
    Result := Result + UTF8Encode(r);
  end;
end;

function VnDecode(const S: RawByteString): string;
begin
  Result := VnDecodeAs(S, VnGuess(S));
end;

end.
