{ tMediaKit – đổi chữ tiếng Việt bảng mã cũ (TCVN3 / ABC, VNI-Windows) sang UTF-8.
  File karaoke cũ (.kar, .ksc, Song.ini của KFN…) hay ghi lời bằng phông .VnTime / VNI-Times – đọc như Windows-1252 thì ra chữ lỗi.
  VnDecode tự nhận: UTF-8 hợp lệ → giữ nguyên; nhiều cặp chữ + dấu VNI → VNI; nhiều chữ có dấu TCVN3 → TCVN3; còn lại Windows-1252.
  Không phụ thuộc LCL. }
unit tmk_vnenc;

{$mode objfpc}{$H+}

interface

type
  TVnEnc = (veUtf8, veCp1252, veTcvn3, veVni);

{ đoán bảng mã của chuỗi byte }
function VnGuess(const S: RawByteString): TVnEnc;
{ chuỗi byte → UTF-8 theo bảng mã đoán được (hoặc chỉ định) }
function VnDecode(const S: RawByteString): string;
function VnDecodeAs(const S: RawByteString; E: TVnEnc): string;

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

function VnGuess(const S: RawByteString): TVnEnc;
var
  i, letters, high, vniHits, tcvnHits: Integer;
  c: Byte;
begin
  if IsUtf8(S) then
    Exit(veUtf8);
  letters := 0;
  high := 0;
  vniHits := 0;
  tcvnHits := 0;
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
    end;
  end;
  Result := veCp1252;
  // tiếng Việt: chữ có dấu dày (≥ 8 % số chữ cái); tiếng Pháp / Tây Ban Nha chỉ lác đác
  if (letters = 0) or (high * 100 < letters * 8) then
    Exit;
  if vniHits * 2 >= high then
    Result := veVni
  else if tcvnHits * 10 >= high * 8 then
    Result := veTcvn3;
end;

function VnDecodeAs(const S: RawByteString; E: TVnEnc): string;
var
  u: UnicodeString;
  i: Integer;
  c: Byte;
  w: Word;
begin
  if E = veUtf8 then
    Exit(S);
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
    end;
    if w = 0 then
      w := Cp1252Char(c);
    u := u + WideChar(w);
    Inc(i);
  end;
  Result := UTF8Encode(u);
end;

function VnDecode(const S: RawByteString): string;
begin
  Result := VnDecodeAs(S, VnGuess(S));
end;

end.
