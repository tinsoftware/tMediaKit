{ Kiểm thử chọn thư mục dữ liệu (tmk_sys.DataDirFor – tGKIT mục 11) và đọc mã băm của tệp tải về (tmk_tools:
  Release GitHub "digest", tiêu đề Hugging Face x-linked-etag, contents API / con trỏ LFS, mã blob git).
  Chạy: fpc -Fusrc -FUlib/test -FEbin scripts/test_datadir.pas && bin/test_datadir   (in "OK n" và mã 0 nếu đạt) }
program test_datadir;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  Classes, SysUtils, base64, tmk_sys, tmk_tools, tkit_sha256;

var
  Fails, Passed: Integer;
  Root, Out_: string;

procedure Check(Cond: Boolean; const What: string);
begin
  if Cond then
    Inc(Passed)
  else
  begin
    Inc(Fails);
    WriteLn('FAIL: ', What);
  end;
end;

function Mk(const Rel: string): string;
begin
  Result := Root + Rel + PathDelim;
  ForceDirectories(Result);
end;

procedure Touch(const FN: string);
var
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    sl.Text := 'x';
    sl.SaveToFile(FN);
  finally
    sl.Free;
  end;
end;

function Env(const ExeD, Std: string; const Legacy, NoWrite: array of string): TDataDirEnv;
var
  i: Integer;
begin
  Result.DataEnv := '';
  Result.ExeDir := ExeD;
  Result.Standard := Std;
  SetLength(Result.Legacy, Length(Legacy));
  for i := 0 to High(Legacy) do
    Result.Legacy[i] := Legacy[i];
  SetLength(Result.NoWrite, Length(NoWrite));
  for i := 0 to High(NoWrite) do
    Result.NoWrite[i] := NoWrite[i];
end;

procedure TestDataDir;
var
  e: TDataDirEnv;
  k: TDataKind;
  d, exe, std, leg1, leg2, sys: string;
begin
  std := Root + 'cfg' + PathDelim + 'tinsoftware' + PathDelim + 'tMediaKit' + PathDelim;
  leg1 := Root + 'local' + PathDelim + 'tMediaKit' + PathDelim;
  leg2 := Root + 'roam' + PathDelim + 'tMediaKit' + PathDelim;

  // 1. TMK_DATA thắng tất cả
  exe := Mk('a');
  e := Env(exe, std, [leg1, leg2], []);
  e.DataEnv := Root + 'thu';
  d := DataDirFor(e, k);
  Check((k = dkEnv) and (d = Root + 'thu' + PathDelim), 'TMK_DATA');

  // 2. cài mới, thư mục exe ghi được → cạnh exe
  d := DataDirFor(Env(exe, std, [leg1, leg2], []), k);
  Check((k = dkPortable) and (d = exe + 'data' + PathDelim), 'cài mới ghi được → ExeDir/data: ' + d);
  Check(not DirectoryExists(exe + 'data'), 'chỉ chọn, không tạo thư mục');

  // 3. thư mục exe là thư mục hệ thống (Program Files…) → chuẩn
  sys := Mk('pf');
  exe := Mk('pf' + PathDelim + 'tMediaKit');
  d := DataDirFor(Env(exe, std, [leg1, leg2], [sys]), k);
  Check((k = dkStandard) and (d = std), 'thư mục hệ thống → chuẩn: ' + d);

  // 4. người dùng cũ: có thư mục cũ (LOCALAPPDATA) → giữ nguyên, không dời
  exe := Mk('b');
  ForceDirectories(leg2);
  d := DataDirFor(Env(exe, std, [leg1, leg2], []), k);
  Check((k = dkLegacy) and (d = leg2), 'thư mục cũ thứ 2 (APPDATA\tMediaKit): ' + d);
  ForceDirectories(leg1);
  d := DataDirFor(Env(exe, std, [leg1, leg2], []), k);
  Check((k = dkLegacy) and (d = leg1), 'thư mục cũ ưu tiên (LOCALAPPDATA\tMediaKit): ' + d);

  // 5. đã có thư mục chuẩn → dùng chuẩn (cả khi còn thư mục cũ)
  ForceDirectories(std);
  d := DataDirFor(Env(exe, std, [leg1, leg2], []), k);
  Check((k = dkStandard) and (d = std), 'đã có thư mục chuẩn: ' + d);

  // 6. portable.txt / thư mục data cạnh exe luôn thắng chuẩn và thư mục cũ
  Touch(exe + 'portable.txt');
  d := DataDirFor(Env(exe, std, [leg1, leg2], []), k);
  Check((k = dkPortable) and (d = exe + 'data' + PathDelim), 'portable.txt');
  exe := Mk('c');
  Mk('c' + PathDelim + 'data');
  d := DataDirFor(Env(exe, std, [leg1, leg2], [Root]), k);
  Check((k = dkPortable) and (d = exe + 'data' + PathDelim), 'thư mục data có sẵn (kể cả trong thư mục hệ thống)');

  {$IFDEF UNIX}
  // 7. thư mục exe không ghi được (không phải root) → chuẩn
  if FpGetuid <> 0 then
  begin
    exe := Mk('ro');
    RemoveDir(std);
    FpChmod(exe, &555);
    d := DataDirFor(Env(exe, std, [], []), k);
    Check((k = dkStandard) and (d = std), 'không ghi được → chuẩn: ' + d);
    FpChmod(exe, &755);
  end;
  {$ENDIF}
  Check(DirWritable(Root), 'DirWritable');
  Check(not DirWritable(Root + 'khong-co'), 'DirWritable thư mục không có');
end;

const
  GH_JSON =
    '{"tag_name":"v1.8.2","assets":[' +
    '{"name":"whisper-blas-bin-x64.zip","size":10,"digest":"sha256:1111111111111111111111111111111111111111111111111111111111111111",' +
    '"browser_download_url":"https://github.com/ggml-org/whisper.cpp/releases/download/v1.8.2/whisper-blas-bin-x64.zip"},' +
    '{"name":"whisper-bin-x64.zip","size":4242,"digest":"sha256:ABCDEFabcdef0123456789abcdef0123456789abcdef0123456789abcdef0123",' +
    '"browser_download_url":"https://github.com/ggml-org/whisper.cpp/releases/download/v1.8.2/whisper-bin-x64.zip"},' +
    '{"name":"old-win10-x64.zip","size":7,"digest":null,"browser_download_url":"https://github.com/o/r/releases/download/v1/old-win10-x64.zip"},' +
    '{"name":"bad-win64-gpl.zip","size":7,"browser_download_url":"http://example.com/x.zip"}]}';
  HF_HEAD =
    'HTTP/2 302'#13#10'content-type: text/plain'#13#10'x-linked-size: 147951465'#13#10 +
    'x-linked-etag: "60ed5bc3dd14eea856493d334349b405782ddcaf0028d4b5df4088345fba2efe"'#13#10 +
    'location: https://cas-bridge.xethub.hf.co/xet-bridge-us/abc'#13#10#13#10 +
    'HTTP/2 200'#13#10'content-length: 147951465'#13#10'etag: "deadbeef"'#13#10#13#10;

procedure TestParsers;
var
  a: TToolAsset;
  g, ptr, fn: string;
  sl: TStringList;
begin
  Check(ParseGhAsset(GH_JSON, 'whisper-bin-x64', '.zip', a), 'GitHub: tìm thấy tệp');
  Check(a.Url = 'https://github.com/ggml-org/whisper.cpp/releases/download/v1.8.2/whisper-bin-x64.zip', 'GitHub: đúng tệp (không lấy blas)');
  Check(a.Sha256 = 'abcdefabcdef0123456789abcdef0123456789abcdef0123456789abcdef0123', 'GitHub: digest → chữ thường');
  Check(a.Size = 4242, 'GitHub: cỡ');
  Check(ParseGhAsset(GH_JSON, 'win10-x64', '.zip', a) and (a.Sha256 = ''), 'GitHub: tệp cũ không có digest → Sha256 rỗng');
  Check(not ParseGhAsset(GH_JSON, 'win64', '-gpl.zip', a), 'GitHub: bỏ URL không phải https');
  Check(not ParseGhAsset('{"message":"API rate limit exceeded"}', 'x', '.zip', a), 'GitHub: JSON lỗi');
  Check(not ParseGhAsset('<html>', 'x', '.zip', a), 'GitHub: không phải JSON');

  Check(ParseHfHead(HF_HEAD, a), 'Hugging Face: có x-linked-etag');
  Check(a.Sha256 = '60ed5bc3dd14eea856493d334349b405782ddcaf0028d4b5df4088345fba2efe', 'Hugging Face: SHA-256');
  Check(a.Size = 147951465, 'Hugging Face: x-linked-size');
  Check(not ParseHfHead('HTTP/2 200'#13#10'etag: "abc"'#13#10, a), 'Hugging Face: không có x-linked-etag');

  ptr := 'version https://git-lfs.github.com/spec/v1'#10 +
    'oid sha256:4c0f7e3a2b1d9e8f7a6b5c4d3e2f1a0b9c8d7e6f5a4b3c2d1e0f9a8b7c6d5e4f'#10'size 32247272'#10;
  Check(ParseGhContent('{"name":"GeneralUser-GS.sf2","size":' + IntToStr(Length(ptr)) + ',"sha":"0123456789012345678901234567890123456789",' +
    '"encoding":"base64","content":"' + EncodeStringBase64(ptr) + '"}', a, g), 'contents API: con trỏ LFS');
  Check((a.Sha256 = '4c0f7e3a2b1d9e8f7a6b5c4d3e2f1a0b9c8d7e6f5a4b3c2d1e0f9a8b7c6d5e4f') and (a.Size = 32247272) and (g = ''),
    'contents API: LFS → SHA-256 + cỡ thật');
  Check(ParseGhContent('{"name":"GeneralUser-GS.sf2","size":32247272,"sha":"ABCDEF0123456789abcdef0123456789abcdef01","content":""}', a, g) and
    (g = 'abcdef0123456789abcdef0123456789abcdef01') and (a.Sha256 = ''), 'contents API: tệp thường → mã blob git');

  // mã blob git: "hello\n" → ce013625030ba8dba906f756967f9e9ca394464a (git hash-object)
  fn := Root + 'hello.txt';
  sl := TStringList.Create;
  try
    sl.LineBreak := #10;
    sl.Text := 'hello';
    sl.SaveToFile(fn);
  finally
    sl.Free;
  end;
  Check(GitBlobSha1(fn) = 'ce013625030ba8dba906f756967f9e9ca394464a', 'GitBlobSha1: ' + GitBlobSha1(fn));
  Check(LowerCase(Sha256File(fn)) = '5891b5b522d5df086d0ff0b110fbd9d21bb4fc7163af34d08286a2e846f6be03', 'Sha256File');
  Check(IsSha256Hex(StringOfChar('a', 64)) and not IsSha256Hex(StringOfChar('A', 64)) and not IsSha256Hex('abc'), 'IsSha256Hex');
end;

begin
  Root := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'tmk-test-datadir-' + IntToStr(GetProcessID) + PathDelim;
  ForceDirectories(Root);
  try
    TestDataDir;
    TestParsers;
  finally
    {$IFDEF UNIX}
    RunCapture('rm', ['-rf', Root], Out_, 10000);
    {$ENDIF}
  end;
  if Fails > 0 then
  begin
    WriteLn(Fails, ' FAIL, ', Passed, ' OK');
    Halt(1);
  end;
  WriteLn('OK ', Passed);
end.
