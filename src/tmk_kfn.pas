{ tMediaKit – đọc file KaraFun (.kfn): gói nhiều file (Song.ini = lời + mốc thời gian, nhạc, ảnh nền…).
  Cấu trúc: "KFNB" + các thẻ (4 chữ + kiểu 1 byte: 1 = số 4 byte, 2 = độ dài 4 byte + dữ liệu) tới thẻ "ENDH";
  rồi danh mục: số file, mỗi file (tên, loại, cỡ thật, vị trí, cỡ lưu, cờ mã hóa); dữ liệu nằm ngay sau danh mục.
  Chỉ đọc phần KHÔNG mã hóa (quy tắc pháp lý của dự án: không bẻ mã hóa) – file mã hóa thì báo rõ.
  Song.ini: mục [EffN] có Text0..n (chữ cách nhau dấu cách, âm tiết cách nhau "/") và Sync0..n (mốc 1/100 giây,
  mỗi âm tiết một mốc theo thứ tự). Không phụ thuộc LCL. }
unit tmk_kfn;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tmk_karcore;

const
  KFN_SONGINI = 1;
  KFN_MUSIC = 2;
  KFN_IMAGE = 3;
  KFN_FONT = 4;
  KFN_VIDEO = 5;

type
  TKfnEntry = record
    Name: string;
    Kind: Integer;
    Size: Int64;          // cỡ thật
    Offset: Int64;        // tính từ đầu vùng dữ liệu
    Stored: Int64;        // cỡ lưu trong file
    Encrypted: Boolean;
  end;
  TKfnEntries = array of TKfnEntry;

  TKfnInfo = record
    Title, Artist: string;
    Entries: TKfnEntries;
    DataStart: Int64;
  end;

function KfnRead(const FN: string; out Info: TKfnInfo; out Err: string): Boolean;
{ chép một file trong gói ra đĩa (chỉ file không mã hóa) }
function KfnExtract(const FN: string; const Info: TKfnInfo; Idx: Integer; const Dst: string; out Err: string): Boolean;
{ lời có thời gian từ Song.ini; Meta.Audio / Meta.Bg = nhạc / ảnh nền đã giải ra OutDir (nếu không mã hóa).
  Err = 'encrypted' khi lời bị mã hóa. }
function KfnLoad(const FN, OutDir: string; out L: TKarLines; var Meta: TKarMeta; out Err: string): Boolean;
{ lời từ nội dung Song.ini (byte gốc – bảng mã đoán trên riêng các dòng lời) – tách riêng để kiểm thử }
function KfnParseSongIni(const Ini: string; out L: TKarLines; var Meta: TKarMeta): Boolean;

implementation

uses
  StrUtils, tmk_vnenc;

function KfnRead(const FN: string; out Info: TKfnInfo; out Err: string): Boolean;
var
  fs: TFileStream;
  tag: array[0..3] of Char;
  typ: Byte;
  v, n, i, nameLen: LongWord;
  b: RawByteString;
  e: TKfnEntry;

  function Dw: LongWord;
  begin
    Result := 0;
    fs.ReadBuffer(Result, 4);
    Result := LEtoN(Result);
  end;

begin
  Result := False;
  Err := '';
  Info := Default(TKfnInfo);
  fs := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    try
      fs.ReadBuffer(tag, 4);
      if tag <> 'KFNB' then
      begin
        Err := 'not KFN';   {noi18n}
        Exit;
      end;
      repeat
        fs.ReadBuffer(tag, 4);
        fs.ReadBuffer(typ, 1);
        if typ = 1 then
          v := Dw
        else if typ = 2 then
        begin
          v := Dw;
          if v > 1 shl 24 then
            raise Exception.Create('bad header');   {noi18n}
          SetLength(b, v);
          if v > 0 then
            fs.ReadBuffer(b[1], v);
          if tag = 'TITL' then Info.Title := VnDecode(b)
          else if tag = 'ARTS' then Info.Artist := VnDecode(b);
        end
        else
          raise Exception.Create('bad header');   {noi18n}
      until tag = 'ENDH';
      n := Dw;
      if n > 10000 then
        raise Exception.Create('bad directory');   {noi18n}
      for i := 1 to n do
      begin
        nameLen := Dw;
        if nameLen > 4096 then
          raise Exception.Create('bad directory');   {noi18n}
        SetLength(b, nameLen);
        if nameLen > 0 then
          fs.ReadBuffer(b[1], nameLen);
        e.Name := VnDecode(b);
        e.Kind := Dw;
        e.Size := Dw;
        e.Offset := Dw;
        e.Stored := Dw;
        e.Encrypted := (Dw and 1) <> 0;
        SetLength(Info.Entries, Length(Info.Entries) + 1);
        Info.Entries[High(Info.Entries)] := e;
      end;
      Info.DataStart := fs.Position;
      Result := True;
    except
      on Ex: Exception do
        Err := Ex.Message;
    end;
  finally
    fs.Free;
  end;
end;

function KfnExtract(const FN: string; const Info: TKfnInfo; Idx: Integer; const Dst: string; out Err: string): Boolean;
var
  fs, fo: TFileStream;
  e: TKfnEntry;
begin
  Result := False;
  Err := '';
  if (Idx < 0) or (Idx > High(Info.Entries)) then
    Exit;
  e := Info.Entries[Idx];
  if e.Encrypted then
  begin
    Err := 'encrypted';   {noi18n}
    Exit;
  end;
  fs := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    if Info.DataStart + e.Offset + e.Size > fs.Size then
    begin
      Err := 'truncated';   {noi18n}
      Exit;
    end;
    fs.Position := Info.DataStart + e.Offset;
    ForceDirectories(ExtractFilePath(Dst));
    fo := TFileStream.Create(Dst, fmCreate);
    try
      if e.Size > 0 then
        fo.CopyFrom(fs, e.Size);
    finally
      fo.Free;
    end;
    Result := True;
  finally
    fs.Free;
  end;
end;

function KfnParseSongIni(const Ini: string; out L: TKarLines; var Meta: TKarMeta): Boolean;
var
  sl: TStringList;
  i, k, p, best, bestCount, cnt, si: Integer;
  line, sect, key, val, syncAll, tok, part: string;
  texts: TStringList;
  syncs: array of Double;
  ws: TKarWords;
  sects: TStringList;
  wordsInLine: TStringArray;
  enc: TVnEnc;

  procedure AddSync(const S: string);
  var
    q: string;
    j: Integer;
    arr: TStringArray;
  begin
    arr := S.Split([',']);
    for j := 0 to High(arr) do
    begin
      q := Trim(arr[j]);
      if q = '' then
        Continue;
      SetLength(syncs, Length(syncs) + 1);
      syncs[High(syncs)] := StrToIntDef(q, 0) / 100;
    end;
  end;

begin
  L := nil;
  Result := False;
  sl := TStringList.Create;
  sects := TStringList.Create;
  texts := TStringList.Create;
  try
    sl.Text := Ini;
    // [General]: tên bài, ca sĩ; đếm số dòng Text của từng mục [EffN]
    sect := '';
    for i := 0 to sl.Count - 1 do
    begin
      line := Trim(sl[i]);
      if (line <> '') and (line[1] = '[') then
      begin
        sect := Copy(line, 2, Pos(']', line) - 2);
        Continue;
      end;
      p := Pos('=', line);
      if p = 0 then
        Continue;
      key := Trim(Copy(line, 1, p - 1));
      val := Copy(line, p + 1, MaxInt);
      if SameText(sect, 'General') then
      begin
        if SameText(key, 'Title') and (Meta.Title = '') then Meta.Title := Trim(VnDecode(val));
        if SameText(key, 'Artist') and (Meta.Artist = '') then Meta.Artist := Trim(VnDecode(val));
      end
      else if AnsiStartsText('Text', key) and (Trim(val) <> '') then
      begin
        k := sects.IndexOf(sect);
        if k < 0 then
          k := sects.AddObject(sect, TObject(PtrInt(0)));
        sects.Objects[k] := TObject(PtrInt(sects.Objects[k]) + 1);
      end;
    end;
    // mục lời: nhiều dòng Text nhất
    best := -1;
    bestCount := 0;
    for k := 0 to sects.Count - 1 do
      if PtrInt(sects.Objects[k]) > bestCount then
      begin
        best := k;
        bestCount := PtrInt(sects.Objects[k]);
      end;
    if best < 0 then
      Exit;
    // gom Text0..n và Sync0..n của mục đó theo số thứ tự
    sect := '';
    syncs := nil;
    syncAll := '';
    for i := 0 to sl.Count - 1 do
    begin
      line := Trim(sl[i]);
      if (line <> '') and (line[1] = '[') then
      begin
        sect := Copy(line, 2, Pos(']', line) - 2);
        Continue;
      end;
      if sect <> sects[best] then
        Continue;
      p := Pos('=', line);
      if p = 0 then
        Continue;
      key := Trim(Copy(line, 1, p - 1));
      val := Copy(line, p + 1, MaxInt);
      if AnsiStartsText('Text', key) and (StrToIntDef(Copy(key, 5, MaxInt), -1) >= 0) then
        texts.Add(val)
      else if AnsiStartsText('Sync', key) and (StrToIntDef(Copy(key, 5, MaxInt), -1) >= 0) then
        AddSync(val);
    end;
    // bảng mã (UTF-8, VNI, Windows-1258…) đoán trên lời nối liền – phần cấu hình tiếng Anh của Song.ini làm loãng dấu hiệu
    tok := '';
    for i := 0 to texts.Count - 1 do
      tok := tok + StringReplace(texts[i], '/', '', [rfReplaceAll]) + ' ';
    enc := VnGuess(tok);
    for i := 0 to texts.Count - 1 do
      texts[i] := VnDecodeAs(texts[i], enc);
    // mỗi âm tiết (tách bởi dấu cách và "/") lấy một mốc theo thứ tự
    si := 0;
    for i := 0 to texts.Count - 1 do
    begin
      line := Trim(texts[i]);
      if line = '' then
        Continue;
      ws := nil;
      wordsInLine := line.Split([' '], TStringSplitOptions.ExcludeEmpty);
      for k := 0 to High(wordsInLine) do
      begin
        tok := wordsInLine[k];
        cnt := 0;
        for part in tok.Split(['/']) do
        begin
          if part = '' then
            Continue;
          if cnt = 0 then
          begin
            SetLength(ws, Length(ws) + 1);
            ws[High(ws)].Text := part;
            ws[High(ws)].T1 := -1;
            if si <= High(syncs) then
              ws[High(ws)].T0 := syncs[si]
            else
              ws[High(ws)].T0 := -1;
          end
          else
            ws[High(ws)].Text := ws[High(ws)].Text + part;   // âm tiết sau: cùng chữ, mốc của chữ là âm tiết đầu
          Inc(cnt);
          Inc(si);
        end;
      end;
      if Length(ws) > 0 then
      begin
        SetLength(L, Length(L) + 1);
        L[High(L)].Words := ws;
        L[High(L)].Role := ROLE_NONE;
      end;
    end;
    Result := Length(L) > 0;
  finally
    texts.Free;
    sects.Free;
    sl.Free;
  end;
end;

function KfnLoad(const FN, OutDir: string; out L: TKarLines; var Meta: TKarMeta; out Err: string): Boolean;
var
  info: TKfnInfo;
  i, iniIdx, musIdx, imgIdx: Integer;
  tmp, dst, e: string;
  sl: TStringList;
  b: RawByteString;
  fs: TFileStream;
begin
  Result := False;
  L := nil;
  if not KfnRead(FN, info, Err) then
    Exit;
  iniIdx := -1;
  musIdx := -1;
  imgIdx := -1;
  for i := 0 to High(info.Entries) do
    case info.Entries[i].Kind of
      KFN_SONGINI: if iniIdx < 0 then iniIdx := i;
      KFN_MUSIC: if musIdx < 0 then musIdx := i;
      KFN_IMAGE: if imgIdx < 0 then imgIdx := i;
    end;
  if iniIdx < 0 then
    for i := 0 to High(info.Entries) do
      if SameText(info.Entries[i].Name, 'Song.ini') then
        iniIdx := i;
  if iniIdx < 0 then
  begin
    Err := 'no Song.ini';   {noi18n}
    Exit;
  end;
  if info.Entries[iniIdx].Encrypted then
  begin
    Err := 'encrypted';   {noi18n}
    Exit;
  end;
  ForceDirectories(OutDir);
  tmp := IncludeTrailingPathDelimiter(OutDir) + 'Song.ini';
  if not KfnExtract(FN, info, iniIdx, tmp, Err) then
    Exit;
  fs := TFileStream.Create(tmp, fmOpenRead or fmShareDenyNone);
  try
    SetLength(b, fs.Size);
    if fs.Size > 0 then
      fs.ReadBuffer(b[1], fs.Size);
  finally
    fs.Free;
  end;
  if (Length(b) >= 3) and (b[1] = #$EF) and (b[2] = #$BB) and (b[3] = #$BF) then
    Delete(b, 1, 3);
  Meta.Title := info.Title;
  Meta.Artist := info.Artist;
  sl := TStringList.Create;
  try
    if not KfnParseSongIni(b, L, Meta) then
    begin
      Err := 'empty';   {noi18n}
      Exit;
    end;
  finally
    sl.Free;
  end;
  // nhạc & ảnh nền (bỏ qua nếu mã hóa – người dùng tự mở nhạc)
  if (musIdx >= 0) and not info.Entries[musIdx].Encrypted then
  begin
    dst := IncludeTrailingPathDelimiter(OutDir) + ExtractFileName(info.Entries[musIdx].Name);
    if KfnExtract(FN, info, musIdx, dst, e) then
      Meta.Audio := dst;
  end;
  if (imgIdx >= 0) and not info.Entries[imgIdx].Encrypted then
  begin
    dst := IncludeTrailingPathDelimiter(OutDir) + ExtractFileName(info.Entries[imgIdx].Name);
    if KfnExtract(FN, info, imgIdx, dst, e) then
      Meta.Bg := dst;
  end;
  Result := True;
end;

end.
