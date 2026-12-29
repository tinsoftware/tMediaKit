{ tMediaKit – công cụ ngoài, app tự tải về ToolsDir (theo khuôn tva_ytdlp.InstallTools + tva_subs của tVideoAuto):
  - ffmpeg + ffprobe + ffplay (Windows: gói yt-dlp/FFmpeg-Builds; macOS: evermeet.cx; Linux: trình quản lý gói).
  - whisper.cpp (whisper-cli) + mô hình ggml – phụ đề tự động (tVid), canh lời (tKar).
  - Tách giọng: công cụ ngoài nếu có trên máy (demucs / audio-separator); không có thì dùng bộ lọc ffmpeg (khử giọng giữa).
  Không phụ thuộc LCL. Thử: TMK_FFMPEG_DIR (thư mục có ffmpeg sẵn), TMK_WHISPER (whisper giả). }
unit tmk_tools;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TToolLog = procedure(const Msg: string) of object;

const
  WHISPER_MODELS: array[0..2] of string = ('base', 'small', 'turbo');
  WHISPER_FILES: array[0..2] of string = ('ggml-base.bin', 'ggml-small.bin', 'ggml-large-v3-turbo-q5_0.bin');
  WHISPER_MB: array[0..2] of Integer = (142, 466, 547);
  WHISPER_URL = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/';
  { mô hình RNNoise gốc của Xiph (rnnoise v0.1.1, BSD-3-Clause – © Mozilla, Jean-Marc Valin, Xiph.Org) ở định dạng .rnnn của
    bộ lọc arnndn; bản chuyển đổi trong kho richardpl/arnndn-models, ghim theo commit + SHA-256 (đã so: trùng từng trọng số
    với src/rnn_data.c của xiph/rnnoise v0.1.1). Không dùng các mô hình "rnnoise-models" khác – không có giấy phép rõ ràng. }
  RNNOISE_FILE = 'rnnoise-xiph-std.rnnn';   {noi18n}
  RNNOISE_URL = 'https://raw.githubusercontent.com/richardpl/arnndn-models/0fda24c46d78f0207d820bb970fbe85c1971b39c/std.rnnn';   {noi18n}
  RNNOISE_SHA256 = '6b8943dc4a9b6b24425873992a44f29c0577503276456af46a8854774faeb294';   {noi18n}

function FFmpegExe: string;
function FFprobeExe: string;
function FFplayExe: string;
function FFmpegReady: Boolean;
{ tải ffmpeg / ffprobe / ffplay về ToolsDir (curl có sẵn trong Windows 10+ / macOS) }
function InstallFFmpeg(Log: TToolLog; out Err: string): Boolean;

function WhisperExe: string;
function InstallWhisper(Log: TToolLog; out Err: string): Boolean;
function WhisperModelPath(I: Integer): string;
function WhisperModelReady(I: Integer): Boolean;
{ mô hình nhỏ nhất đã có (0..2), -1 nếu chưa có }
function WhisperModelAny: Integer;
function DownloadWhisperModel(I: Integer; Log: TToolLog; out Err: string): Boolean;

{ mô hình làm sạch giọng nói (arnndn) trong DataDir/models – tải một lần, kiểm SHA-256 }
function RnnoiseModelPath: string;
function RnnoiseModelReady: Boolean;
function DownloadRnnoiseModel(Log: TToolLog; out Err: string): Boolean;

{ công cụ tách giọng ngoài (demucs / audio-separator) trên máy – '' nếu không có }
function SeparatorExe: string;
{ tách giọng bằng Demucs (AI) nếu máy có lệnh demucs (pip install demucs): Src → file beat (không lời) trong OutDir }
function SeparateVocals(const Src, OutDir: string; out Instrumental, Err: string): Boolean;

{ FluidSynth (phát MIDI / KAR ra âm thanh) + soundfont GeneralUser GS }
function FluidSynthExe: string;
function SoundFontPath: string;
function MidiReady: Boolean;
function InstallMidi(Log: TToolLog; out Err: string): Boolean;
{ MIDI → WAV 44,1 kHz bằng FluidSynth }
function RenderMidi(const Mid, Wav: string; out Err: string): Boolean;

{ ───── kiểm tra tệp tải về (dùng nội bộ, công khai để kiểm thử) ───── }
type
  TToolAsset = record
    Url: string;
    Sha256: string;   // chữ thường hex, '' nếu nguồn không công bố
    Size: Int64;      // -1 nếu không rõ
  end;

{ JSON một Release GitHub (…/releases/latest hoặc …/releases/tags/<thẻ>) → tệp đầu tiên có tên chứa Part và kết thúc
  bằng Suffix; Sha256 lấy từ trường "digest" ("sha256:…", GitHub ghi cho tệp tải lên từ 06/2025 – tệp cũ không có) }
function ParseGhAsset(const Json, Part, Suffix: string; out A: TToolAsset): Boolean;
{ tiêu đề HTTP (curl -sIL) của https://huggingface.co/<kho>/resolve/main/<tệp> → SHA-256 của tệp LFS
  (x-linked-etag) + cỡ (x-linked-size) }
function ParseHfHead(const Head: string; out A: TToolAsset): Boolean;
{ JSON của GitHub contents API cho một tệp → kiểu kiểm tra: tệp LFS ('oid sha256:' trong con trỏ) → Sha256;
  tệp thường → GitSha1 (mã blob git = SHA-1 của "blob <cỡ>\0" + nội dung) }
function ParseGhContent(const Json: string; out A: TToolAsset; out GitSha1: string): Boolean;
{ mã blob git của một tệp (SHA-1, chữ thường hex) }
function GitBlobSha1(const FN: string): string;
{ chuỗi hex SHA-256 hợp lệ (64 ký tự 0-9a-f) }
function IsSha256Hex(const H: string): Boolean;

implementation

uses
  StrUtils, zipper, fpjson, jsonparser, base64, sha1, tmk_sys, tmk_i18n, tkit_sha256;

const
  FFMPEG_WIN_REPO = 'yt-dlp/FFmpeg-Builds';   {noi18n}
  FFMPEG_WIN_URL = 'https://github.com/yt-dlp/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl.zip';   {noi18n}
  WHISPER_REPO = 'ggml-org/whisper.cpp';   {noi18n}
  WHISPER_WIN_URL = 'https://github.com/ggml-org/whisper.cpp/releases/latest/download/whisper-bin-x64.zip';   {noi18n}
  FLUID_REPO = 'FluidSynth/fluidsynth';   {noi18n}
  SF_URL = 'https://github.com/mrbumpy409/GeneralUser-GS/raw/main/GeneralUser-GS.sf2';   {noi18n}
  SF_API = 'https://api.github.com/repos/mrbumpy409/GeneralUser-GS/contents/GeneralUser-GS.sf2?ref=main';   {noi18n}

function ToolPath(const Base: string): string;
var
  d: string;
begin
  d := GetEnvironmentVariable('TMK_FFMPEG_DIR');
  if (d <> '') and FileExists(IncludeTrailingPathDelimiter(d) + ExeName(Base)) then
    Exit(IncludeTrailingPathDelimiter(d) + ExeName(Base));
  Result := FindTool(Base);
end;

function FFmpegExe: string;
begin
  Result := ToolPath('ffmpeg');
end;

function FFprobeExe: string;
begin
  Result := ToolPath('ffprobe');
end;

function FFplayExe: string;
begin
  Result := ToolPath('ffplay');
end;

function FFmpegReady: Boolean;
begin
  Result := (FFmpegExe <> '') and (FFprobeExe <> '');
end;

function Fetch(const Url, Dest: string; Log: TToolLog; out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  if Assigned(Log) then
    Log(Format(_('Đang tải %s …'), [Url]));
  Result := (RunCapture(CurlExe, ['-L', '--fail', '--retry', '3', '-sS', '-o', Dest, Url], o, 0) = 0) and
    (FileSizeOf(Dest) > 0);
  if not Result then
    Err := _('Lỗi tải: ') + Trim(o);
end;

function IsSha256Hex(const H: string): Boolean;
var
  c: Char;
begin
  Result := Length(H) = 64;
  if Result then
    for c in H do
      if not (c in ['0'..'9', 'a'..'f']) then
        Exit(False);
end;

function ParseGhAsset(const Json, Part, Suffix: string; out A: TToolAsset): Boolean;
var
  d: TJSONData;
  arr: TJSONArray;
  o: TJSONObject;
  i: Integer;
  nm, dg: string;
begin
  Result := False;
  A.Url := '';
  A.Sha256 := '';
  A.Size := -1;
  try
    d := GetJSON(Json);
  except
    Exit;
  end;
  try
    if not (d is TJSONObject) or (TJSONObject(d).Find('assets', jtArray) = nil) then
      Exit;
    arr := TJSONObject(d).Arrays['assets'];
    for i := 0 to arr.Count - 1 do
    begin
      if not (arr[i] is TJSONObject) then
        Continue;
      o := TJSONObject(arr[i]);
      nm := o.Get('name', '');
      if (Pos(Part, nm) = 0) or not AnsiEndsText(Suffix, nm) then
        Continue;
      A.Url := o.Get('browser_download_url', '');
      if not AnsiStartsText('https://', A.Url) then
        Continue;
      A.Size := o.Get('size', Int64(-1));
      if o.Find('digest', jtString) <> nil then
      begin
        dg := LowerCase(o.Strings['digest']);
        if AnsiStartsStr('sha256:', dg) and IsSha256Hex(Copy(dg, 8, MaxInt)) then
          A.Sha256 := Copy(dg, 8, MaxInt);
      end;
      Exit(True);
    end;
  finally
    d.Free;
  end;
end;

function ParseHfHead(const Head: string; out A: TToolAsset): Boolean;
var
  sl: TStringList;
  i, p: Integer;
  k, v: string;
begin
  A.Url := '';
  A.Sha256 := '';
  A.Size := -1;
  sl := TStringList.Create;
  try
    sl.Text := Head;
    // curl -L in tiêu đề của mọi bước chuyển hướng: lấy giá trị đầu tiên (bước huggingface.co – CDN không ghi)
    for i := 0 to sl.Count - 1 do
    begin
      p := Pos(':', sl[i]);
      if p = 0 then
        Continue;
      k := LowerCase(Trim(Copy(sl[i], 1, p - 1)));
      v := Trim(Copy(sl[i], p + 1, MaxInt));
      if (k = 'x-linked-etag') and (A.Sha256 = '') then
      begin
        v := LowerCase(StringReplace(StringReplace(v, '"', '', [rfReplaceAll]), 'W/', '', [rfIgnoreCase]));
        if IsSha256Hex(v) then
          A.Sha256 := v;
      end
      else if (k = 'x-linked-size') and (A.Size < 0) then
        A.Size := StrToInt64Def(v, -1);
    end;
  finally
    sl.Free;
  end;
  Result := A.Sha256 <> '';
end;

function ParseGhContent(const Json: string; out A: TToolAsset; out GitSha1: string): Boolean;
var
  d: TJSONData;
  o: TJSONObject;
  ptr: string;
  sl: TStringList;
  i: Integer;
begin
  Result := False;
  A.Url := '';
  A.Sha256 := '';
  A.Size := -1;
  GitSha1 := '';
  try
    d := GetJSON(Json);
  except
    Exit;
  end;
  try
    if not (d is TJSONObject) then
      Exit;
    o := TJSONObject(d);
    A.Size := o.Get('size', Int64(-1));
    ptr := '';
    if (A.Size >= 0) and (A.Size < 1024) and (o.Get('encoding', '') = 'base64') then
      try
        ptr := DecodeStringBase64(StringReplace(o.Get('content', ''), #10, '', [rfReplaceAll]));
      except
        ptr := '';
      end;
    if Pos('git-lfs', ptr) > 0 then
    begin
      // con trỏ Git LFS: "oid sha256:<hex>" + "size <cỡ thật>"
      sl := TStringList.Create;
      try
        sl.Text := ptr;
        A.Size := -1;
        for i := 0 to sl.Count - 1 do
          if AnsiStartsStr('oid sha256:', sl[i]) then
            A.Sha256 := LowerCase(Trim(Copy(sl[i], 12, MaxInt)))
          else if AnsiStartsStr('size ', sl[i]) then
            A.Size := StrToInt64Def(Trim(Copy(sl[i], 6, MaxInt)), -1);
      finally
        sl.Free;
      end;
      if not IsSha256Hex(A.Sha256) then
        A.Sha256 := '';
      Result := A.Sha256 <> '';
    end
    else
    begin
      GitSha1 := LowerCase(o.Get('sha', ''));
      Result := Length(GitSha1) = 40;
      if not Result then
        GitSha1 := '';
    end;
  finally
    d.Free;
  end;
end;

function GitBlobSha1(const FN: string): string;
var
  ctx: TSHA1Context;
  dig: TSHA1Digest;
  fs: TFileStream;
  buf: array[0..65535] of Byte;
  n: Integer;
  hdr: string;
begin
  Result := '';
  try
    fs := TFileStream.Create(FN, fmOpenRead or fmShareDenyWrite);
  except
    Exit;
  end;
  try
    SHA1Init(ctx);
    hdr := 'blob ' + IntToStr(fs.Size) + #0;   {noi18n}
    SHA1Update(ctx, hdr[1], Length(hdr));
    repeat
      n := fs.Read(buf[0], SizeOf(buf));
      if n > 0 then
        SHA1Update(ctx, buf[0], n);
    until n <= 0;
    SHA1Final(ctx, dig);
    Result := LowerCase(SHA1Print(dig));
  finally
    fs.Free;
  end;
end;

{ nhật ký tải công cụ (DataDir/tools-download.log): mỗi tệp một dòng – đã kiểm SHA-256 hay chỉ dựa vào HTTPS }
procedure DlNote(const What, Url, Check: string);
var
  f: TextFile;
  fn: string;
begin
  fn := DataDir + 'tools-download.log';
  try
    AssignFile(f, fn);
    if FileExists(fn) then
      Append(f)
    else
      Rewrite(f);
    try
      WriteLn(f, NowStamp + #9 + What + #9 + Check + #9 + Url);
    finally
      CloseFile(f);
    end;
  except
  end;
end;

{ tải JSON một URL API (GitHub) vào chuỗi; '' nếu lỗi }
function FetchText(const Url: string): string;
var
  tmp, o: string;
  sl: TStringList;
begin
  Result := '';
  tmp := ToolsDir + 'api-' + IntToStr(GetProcessID) + '-' + IntToStr(Random(1000000)) + '.json';
  try
    if RunCapture(CurlExe, ['-L', '--fail', '--retry', '2', '-sS', '-H', 'Accept: application/vnd.github+json',   {noi18n}
      '-o', tmp, Url], o, 60000) <> 0 then
      Exit;
    sl := TStringList.Create;
    try
      sl.LoadFromFile(tmp);
      Result := sl.Text;
    finally
      sl.Free;
    end;
  finally
    DeleteFile(tmp);
  end;
end;

{ tệp của Release GitHub: Tag '' = bản mới nhất }
function GhAsset(const Repo, Tag, Part, Suffix: string; out A: TToolAsset): Boolean;
var
  url: string;
begin
  if Tag = '' then
    url := 'https://api.github.com/repos/' + Repo + '/releases/latest'   {noi18n}
  else
    url := 'https://api.github.com/repos/' + Repo + '/releases/tags/' + Tag;   {noi18n}
  Result := ParseGhAsset(FetchText(url), Part, Suffix, A);
end;

{ so SHA-256 / mã blob git của tệp đã tải; sai → xoá tệp, Err rõ ràng. Không có mã để so → chỉ ghi nhật ký (HTTPS) }
function VerifyFile(const FN, What, Url, Sha, GitSha: string; Log: TToolLog; out Err: string): Boolean;
var
  h: string;
begin
  Err := '';
  if Sha <> '' then
  begin
    if Assigned(Log) then
      Log(Format(_('Đang kiểm tra SHA-256 của %s…'), [What]));
    h := LowerCase(Sha256File(FN));
    Result := h = Sha;
    DlNote(What, Url, IfThen(Result, 'sha256 ok ' + Sha, 'sha256 MISMATCH ' + h + ' <> ' + Sha));   {noi18n}
  end
  else if GitSha <> '' then
  begin
    h := GitBlobSha1(FN);
    Result := h = GitSha;
    DlNote(What, Url, IfThen(Result, 'git-blob ok ' + GitSha, 'git-blob MISMATCH ' + h + ' <> ' + GitSha));   {noi18n}
  end
  else
  begin
    // nguồn không công bố mã băm (tệp cũ trên GitHub, evermeet.cx…) – vẫn qua HTTPS; không chặn cài đặt
    DlNote(What, Url, 'no checksum published – HTTPS only');   {noi18n}
    if Assigned(Log) then
      Log(Format(_('%s: nguồn không công bố SHA-256 – chỉ kiểm qua HTTPS.'), [What]));
    Exit(True);
  end;
  if not Result then
  begin
    DeleteFile(FN);
    Err := Format(_('%s tải về không đúng (sai SHA-256) – đã xoá. Thử tải lại sau.'), [What]);
  end;
end;

{ tải + kiểm tra: Sha '' → chỉ HTTPS (có ghi nhật ký) }
function FetchChecked(const Url, Dest, What, Sha: string; Log: TToolLog; out Err: string): Boolean;
begin
  DeleteFile(Dest);
  Result := Fetch(Url, Dest, Log, Err);
  if not Result then
  begin
    DeleteFile(Dest);   // tệp dở (Dừng / mất mạng) – không để lại
    Exit;
  end;
  Result := VerifyFile(Dest, What, Url, Sha, '', Log, Err);
end;

{ giải nén Zip rồi chuyển các file tên Wanted (ở thư mục con bất kỳ) vào Dest; trả về số file lấy được }
function UnzipPick(const Zip, Dest: string; const Wanted: array of string): Integer;
var
  err: string;
  tmp: string;
  found: Integer;

  procedure Scan(const Dir: string);
  var
    s: TSearchRec;
    w: string;
  begin
    if FindFirst(Dir + '*', faAnyFile, s) = 0 then
    try
      repeat
        if (s.Name = '.') or (s.Name = '..') then
          Continue;
        if (s.Attr and faDirectory) <> 0 then
          Scan(Dir + s.Name + PathDelim)
        else
          for w in Wanted do
            if SameText(s.Name, w) then
            begin
              if ReplaceFile(Dir + s.Name, Dest + w) then
                Inc(found);
            end;
      until FindNext(s) <> 0;
    finally
      FindClose(s);
    end;
  end;

begin
  found := 0;
  // thư mục tạm riêng từng tiến trình (hai cửa sổ lệnh nhanh cùng tải không giẫm lên nhau); chỉ lấy file, bỏ thư mục con
  tmp := Dest + Format('unzip-%x', [GetProcessID]) + PathDelim;   {noi18n}
  DelTree(tmp);
  ForceDirectories(tmp);
  try
    if SafeUnzip(Zip, tmp, True, err) then
      Scan(tmp);
  finally
    DelTree(tmp);   // zip hỏng cũng dọn thư mục tạm + file zip
    DeleteFile(Zip);
  end;
  Result := found;
end;

procedure MakeExec(const FN: string);
{$IFNDEF WINDOWS}
var
  o: string;
{$ENDIF}
begin
  {$IFNDEF WINDOWS}
  RunCapture('chmod', ['+x', FN], o, 5000);
  {$IFDEF DARWIN}
  RunCapture('xattr', ['-d', 'com.apple.quarantine', FN], o, 5000);
  {$ENDIF}
  {$ENDIF}
end;

{ khoá tải ffmpeg: nhiều cửa sổ lệnh nhanh (chọn nhiều file trong Explorer) cùng thiếu ffmpeg → chỉ một cửa sổ tải,
  các cửa sổ khác chờ rồi dùng luôn. Tiến trình giữ khoá đã thoát (bị tắt ngang) hoặc khoá cũ hơn 30 phút thì bỏ. False = cửa sổ khác vừa tải xong
  (FFmpegReady) hoặc bấm Dừng }
function AcquireFFLock(const Lock: string; Log: TToolLog): Boolean;
var
  told: Boolean;
  age: LongInt;
  pid: Integer;
  sl: TStringList;
begin
  Result := False;
  told := False;
  repeat
    if FFmpegReady or CaptureCancelled then
      Exit;
    if CreateExclusive(Lock) then
    begin
      sl := TStringList.Create;
      try
        sl.Text := IntToStr(GetProcessID);
        try
          sl.SaveToFile(Lock);
        except
        end;
      finally
        sl.Free;
      end;
      Exit(True);
    end;
    // tiến trình giữ khoá đã thoát (bị tắt ngang) hoặc khoá quá cũ → bỏ khoá
    pid := 0;
    sl := TStringList.Create;
    try
      try
        sl.LoadFromFile(Lock);
        pid := StrToIntDef(Trim(sl.Text), 0);
      except
      end;
    finally
      sl.Free;
    end;
    age := FileAge(Lock);
    if ((pid > 0) and not ProcessAlive(pid)) or ((age <> -1) and (Now - FileDateToDateTime(age) > 30 / (24 * 60))) then
    begin
      DeleteFile(Lock);
      Continue;
    end;
    if (not told) and Assigned(Log) then
    begin
      Log(_('Cửa sổ tMediaKit khác đang tải ffmpeg – chờ tải xong…'));
      told := True;
    end;
    Sleep(1000);
  until False;
end;

function InstallFFmpegLocked(const D: string; Log: TToolLog; out Err: string): Boolean; forward;

function InstallFFmpeg(Log: TToolLog; out Err: string): Boolean;
var
  lock: string;
begin
  Err := '';
  if FFmpegReady then
    Exit(True);
  ForceDirectories(ToolsDir);
  lock := ToolsDir + 'ffmpeg.lock';
  if not AcquireFFLock(lock, Log) then
  begin
    Result := FFmpegReady;
    if not Result then
      Err := _('đã dừng');
    Exit;
  end;
  try
    Result := FFmpegReady or InstallFFmpegLocked(ToolsDir, Log, Err);
  finally
    DeleteFile(lock);
  end;
end;

function InstallFFmpegLocked(const D: string; Log: TToolLog; out Err: string): Boolean;
var
  z: string;
  {$IFDEF WINDOWS}
  a: TToolAsset;
  {$ENDIF}
begin
  Err := '';
  z := Format('-%x.zip', [GetProcessID]);   {noi18n}
  {$IF defined(WINDOWS)}
  // tệp + SHA-256 qua API GitHub (thẻ "latest" của FFmpeg-Builds); API lỗi (giới hạn lượt…) → tải thẳng, chỉ HTTPS
  if not GhAsset(FFMPEG_WIN_REPO, 'latest', 'master-latest-win64', '-gpl.zip', a) then
  begin
    a.Url := FFMPEG_WIN_URL;
    a.Sha256 := '';
  end;
  Result := FetchChecked(a.Url, D + 'ffmpeg' + z, 'ffmpeg', a.Sha256, Log, Err);
  if Result then
  begin
    if Assigned(Log) then
      Log(_('Đang giải nén ffmpeg…'));
    UnzipPick(D + 'ffmpeg' + z, D, ['ffmpeg.exe', 'ffprobe.exe', 'ffplay.exe']);
    Result := FileExists(D + 'ffmpeg.exe') and FileExists(D + 'ffprobe.exe');
    if not Result then
      Err := _('Không tìm thấy đủ file trong gói tải về.');
  end;
  {$ELSEIF defined(DARWIN)}
  // evermeet.cx chỉ công bố chữ ký GPG (.sig), không có SHA-256 → chỉ HTTPS (ghi vào tools-download.log)
  Result := FetchChecked('https://evermeet.cx/ffmpeg/getrelease/zip', D + 'ffmpeg' + z, 'ffmpeg', '', Log, Err) and
    (UnzipPick(D + 'ffmpeg' + z, D, ['ffmpeg']) = 1);
  if Result and FetchChecked('https://evermeet.cx/ffmpeg/getrelease/ffprobe/zip', D + 'ffprobe' + z, 'ffprobe', '', Log, Err) then
    UnzipPick(D + 'ffprobe' + z, D, ['ffprobe']);
  if FetchChecked('https://evermeet.cx/ffmpeg/getrelease/ffplay/zip', D + 'ffplay' + z, 'ffplay', '', Log, Err) then
    UnzipPick(D + 'ffplay' + z, D, ['ffplay']);
  MakeExec(D + 'ffmpeg');
  MakeExec(D + 'ffprobe');
  MakeExec(D + 'ffplay');
  Result := FFmpegReady;
  if not Result and (Err = '') then
    Err := _('Không tìm thấy đủ file trong gói tải về.');
  {$ELSE}
  Result := False;
  Err := _('Linux: cài ffmpeg bằng trình quản lý gói (VD: sudo apt install ffmpeg) rồi mở lại.');
  {$ENDIF}
end;

{ ───────── whisper.cpp ───────── }

function WhisperExe: string;
begin
  Result := GetEnvironmentVariable('TMK_WHISPER');
  if Result <> '' then
    Exit;
  Result := ToolsDir + 'whisper' + PathDelim + ExeName('whisper-cli');
  if FileExists(Result) then
    Exit;
  Result := FindTool('whisper-cli');
  if Result = '' then
    Result := FindTool('whisper-cpp');
end;

function InstallWhisper(Log: TToolLog; out Err: string): Boolean;
{$IFDEF WINDOWS}
var
  o, zip, dir: string;
  a: TToolAsset;
{$ENDIF}
begin
  Err := '';
  if WhisperExe <> '' then
    Exit(True);
  {$IFDEF WINDOWS}
  o := '';
  dir := ToolsDir + 'whisper' + PathDelim;
  ForceDirectories(dir);
  zip := dir + 'whisper.zip';
  if not GhAsset(WHISPER_REPO, '', 'whisper-bin-x64', '.zip', a) then
  begin
    a.Url := WHISPER_WIN_URL;
    a.Sha256 := '';
  end;
  Result := FetchChecked(a.Url, zip, 'whisper.cpp', a.Sha256, Log, Err);
  if Result then
  begin
    // whisper-cli.exe cần các DLL đi kèm → giải nén cả gói rồi dồn .exe / .dll về tools/whisper/
    RunCapture('tar', ['-xf', zip, '-C', dir], o, 120000);
    DeleteFile(zip);
    if not FileExists(dir + 'whisper-cli.exe') then
      RunCapture('cmd', ['/c', 'for /r "' + dir + '" %f in (*.exe *.dll) do move /y "%f" "' + dir + '" >nul'], o, 60000);   {noi18n}
    if CaptureCancelled then
      DelTree(dir);   // Dừng giữa lúc giải nén: exe có mà thiếu DLL → xoá hết để lần sau tải lại
    Result := FileExists(dir + 'whisper-cli.exe');
    if not Result then
      Err := _('Không tải được whisper.cpp – thử lại sau.') + ' ' + Trim(o);
  end;
  {$ELSE}
  Result := False;
  {$IFDEF DARWIN}
  Err := _('macOS: cài whisper.cpp bằng Homebrew: brew install whisper-cpp – rồi mở lại app.');
  {$ELSE}
  Err := _('Linux: cài whisper.cpp (gói whisper-cpp) để có lệnh whisper-cli.');
  {$ENDIF}
  {$ENDIF}
end;

function ModelDir: string;
begin
  Result := DataDir + 'models' + PathDelim;
end;

function WhisperModelPath(I: Integer): string;
begin
  Result := ModelDir + WHISPER_FILES[I];
end;

function WhisperModelReady(I: Integer): Boolean;
begin
  Result := FileSizeOf(WhisperModelPath(I)) > 1024 * 1024;
end;

function WhisperModelAny: Integer;
var
  i: Integer;
begin
  // mô hình lớn nhất đã có (base < small < turbo) – nhận dạng chính xác hơn
  for i := High(WHISPER_FILES) downto 0 do
    if WhisperModelReady(i) then
      Exit(i);
  Result := -1;
end;

function DownloadWhisperModel(I: Integer; Log: TToolLog; out Err: string): Boolean;
var
  part, o, url, head: string;
  a: TToolAsset;
  have: Int64;
begin
  Err := '';
  if WhisperModelReady(I) then
    Exit(True);
  ForceDirectories(ModelDir);
  part := WhisperModelPath(I) + '.part';
  url := WHISPER_URL + WHISPER_FILES[I];
  // SHA-256 + cỡ của tệp LFS từ tiêu đề Hugging Face (x-linked-etag / x-linked-size) – không có thì chỉ HTTPS
  head := '';
  RunCapture(CurlExe, ['-sSIL', '--max-time', '30', url], head, 40000);
  if not ParseHfHead(head, a) then
  begin
    a.Sha256 := '';
    if Assigned(Log) then
      Log(_('Không đọc được SHA-256 của mô hình – chỉ kiểm qua HTTPS.'));
  end;
  // tệp .part còn từ lần trước: dài hơn tệp thật (bản cũ / hỏng) → bỏ, tải lại từ đầu; đủ cỡ → kiểm luôn, không tải
  have := FileSizeOf(part);
  if (have > 0) and (a.Size > 0) and (have > a.Size) then
  begin
    DeleteFile(part);
    have := 0;
  end;
  if Assigned(Log) then
    Log(Format(_('Đang tải mô hình nhận dạng giọng nói %s (%d MB)…'), [WHISPER_MODELS[I], WHISPER_MB[I]]));
  if (have > 0) and (a.Size > 0) and (have = a.Size) then
    Result := True
  else
    Result := (RunCapture(CurlExe, ['-L', '--fail', '--retry', '3', '-sS', '-C', '-', '-o', part, url], o, 0) = 0) and
      (FileSizeOf(part) > 1024 * 1024);
  if not Result then
  begin
    // Dừng / mất mạng: giữ .part để lần sau tải tiếp (đã kiểm cỡ ở trên); lỗi khác (416 – .part lạ) → xoá
    if not CaptureCancelled and (Pos('416', o) > 0) then
      DeleteFile(part);
    Err := _('Không tải được mô hình: ') + Trim(o);
    Exit;
  end;
  if CaptureCancelled then
  begin
    Err := _('đã dừng');
    Exit(False);
  end;
  if (a.Size > 0) and (FileSizeOf(part) <> a.Size) then
  begin
    DeleteFile(part);
    Err := _('Mô hình tải về không đủ dung lượng – đã xoá, thử tải lại.');
    Exit(False);
  end;
  // sai mã → VerifyFile xoá .part (không tải tiếp lên tệp hỏng ở lần sau)
  if not VerifyFile(part, Format(_('mô hình %s'), [WHISPER_MODELS[I]]), url, a.Sha256, '', Log, Err) then
    Exit(False);
  DeleteFile(WhisperModelPath(I));
  Result := RenameFile(part, WhisperModelPath(I));
  if not Result then
    Err := _('Không ghi được file: ') + WhisperModelPath(I);
end;

function RnnoiseModelPath: string;
begin
  Result := ModelDir + RNNOISE_FILE;
end;

function RnnoiseModelReady: Boolean;
begin
  Result := FileSizeOf(RnnoiseModelPath) > 100 * 1024;
end;

function DownloadRnnoiseModel(Log: TToolLog; out Err: string): Boolean;
var
  part, o: string;
begin
  Err := '';
  if RnnoiseModelReady then
    Exit(True);
  ForceDirectories(ModelDir);
  part := RnnoiseModelPath + '.part';
  DeleteFile(part);
  if Assigned(Log) then
    Log(_('Đang tải mô hình làm sạch giọng nói (0,3 MB)…'));
  Result := (RunCapture(CurlExe, ['-L', '--fail', '--retry', '3', '-sS', '-o', part, RNNOISE_URL], o, 0) = 0) and
    (FileSizeOf(part) > 100 * 1024);
  if not Result then
  begin
    DeleteFile(part);
    Err := _('Không tải được mô hình: ') + Trim(o);
    Exit;
  end;
  if LowerCase(Sha256File(part)) <> RNNOISE_SHA256 then
  begin
    DeleteFile(part);
    Err := _('Mô hình tải về không đúng (sai SHA-256) – đã xoá.');
    Exit(False);
  end;
  DeleteFile(RnnoiseModelPath);
  Result := RenameFile(part, RnnoiseModelPath);
  if not Result then
    Err := _('Không ghi được file: ') + RnnoiseModelPath;
end;

function SeparatorExe: string;
begin
  Result := FindTool('demucs');
end;

function SeparateVocals(const Src, OutDir: string; out Instrumental, Err: string): Boolean;
var
  exe, o, stem: string;
begin
  Result := False;
  Instrumental := '';
  Err := '';
  exe := SeparatorExe;
  if exe = '' then
  begin
    Err := _('Chưa có Demucs (tách giọng bằng AI). Cài bằng: pip install demucs – rồi mở lại app.');
    Exit;
  end;
  ForceDirectories(OutDir);
  // --two-stems=vocals → htdemucs/<tên>/no_vocals.wav (beat) + vocals.wav
  if RunCapture(exe, ['--two-stems=vocals', '-o', OutDir, Src], o, 0) <> 0 then
  begin
    Err := _('Demucs lỗi: ') + RightStr(Trim(o), 300);
    Exit;
  end;
  stem := ChangeFileExt(ExtractFileName(Src), '');
  Instrumental := IncludeTrailingPathDelimiter(OutDir) + 'htdemucs' + PathDelim + stem + PathDelim + 'no_vocals.wav';
  Result := FileExists(Instrumental);
  if not Result then
    Err := _('Demucs không tạo được file beat.');
end;

{ ───────── FluidSynth ───────── }

function FluidSynthExe: string;
begin
  Result := ToolsDir + 'fluidsynth' + PathDelim + ExeName('fluidsynth');
  if FileExists(Result) then
    Exit;
  Result := FindTool('fluidsynth');
end;

function SoundFontPath: string;
begin
  Result := ModelDir + 'GeneralUser-GS.sf2';
end;

function MidiReady: Boolean;
begin
  Result := (FluidSynthExe <> '') and (FileSizeOf(SoundFontPath) > 1024 * 1024);
end;

function InstallMidi(Log: TToolLog; out Err: string): Boolean;
var
  gsha: string;
  a: TToolAsset;
  {$IFDEF WINDOWS}
  o, dir, zip: string;
  {$ENDIF}
begin
  Err := '';
  Result := False;
  if FluidSynthExe = '' then
  begin
    {$IFDEF WINDOWS}
    // bản mới nhất trên GitHub: chọn gói *win10-x64*.zip, SHA-256 từ trường digest của API
    ForceDirectories(ToolsDir);
    if not GhAsset(FLUID_REPO, '', 'win10-x64', '.zip', a) then
    begin
      Err := _('Không tìm thấy gói FluidSynth cho Windows.');
      Exit;
    end;
    dir := ToolsDir + 'fluidsynth' + PathDelim;
    ForceDirectories(dir);
    zip := dir + 'fluidsynth.zip';
    if not FetchChecked(a.Url, zip, 'FluidSynth', a.Sha256, Log, Err) then
      Exit;
    // fluidsynth.exe cần các DLL đi kèm → giải nén cả gói rồi dồn .exe / .dll về tools/fluidsynth/
    RunCapture('tar', ['-xf', zip, '-C', dir], o, 120000);
    DeleteFile(zip);
    if not FileExists(dir + 'fluidsynth.exe') then
      RunCapture('cmd', ['/c', 'for /r "' + dir + '" %f in (*.exe *.dll) do move /y "%f" "' + dir + '" >nul'], o, 60000);   {noi18n}
    if CaptureCancelled then
      DelTree(dir);
    if not FileExists(dir + 'fluidsynth.exe') then
    begin
      Err := _('Gói FluidSynth tải về không có fluidsynth.exe.');
      Exit;
    end;
    {$ELSE}
    Err := _('Cài FluidSynth bằng trình quản lý gói (VD: sudo apt install fluidsynth / brew install fluid-synth) rồi mở lại.');
    Exit;
    {$ENDIF}
  end;
  if FileSizeOf(SoundFontPath) <= 1024 * 1024 then
  begin
    ForceDirectories(ModelDir);
    if Assigned(Log) then
      Log(_('Đang tải soundfont GeneralUser GS (khoảng 30 MB)…'));
    // soundfont nằm trong kho (không phải Release): mã băm từ GitHub contents API – tệp LFS → SHA-256 của con trỏ,
    // tệp thường → mã blob git (SHA-1); API lỗi → chỉ HTTPS
    if not ParseGhContent(FetchText(SF_API), a, gsha) then
    begin
      a.Sha256 := '';
      gsha := '';
    end;
    DeleteFile(SoundFontPath + '.part');
    if not Fetch(SF_URL, SoundFontPath + '.part', Log, Err) then
    begin
      DeleteFile(SoundFontPath + '.part');
      Exit;
    end;
    if not VerifyFile(SoundFontPath + '.part', 'GeneralUser GS', SF_URL, a.Sha256, gsha, Log, Err) then
      Exit;
    DeleteFile(SoundFontPath);
    if not RenameFile(SoundFontPath + '.part', SoundFontPath) then
    begin
      Err := _('Không ghi được file: ') + SoundFontPath;
      Exit;
    end;
  end;
  Result := MidiReady;
  if not Result and (Err = '') then
    Err := _('Chưa cài được FluidSynth / soundfont.');
end;

function RenderMidi(const Mid, Wav: string; out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  // -n không MIDI vào, -i không dòng lệnh tương tác, -F ghi file, -r tần số, -g âm lượng
  Result := (RunCapture(FluidSynthExe, ['-ni', '-g', '0.8', '-r', '44100', '-F', Wav, SoundFontPath, Mid], o, 0) = 0) and
    (FileSizeOf(Wav) > 1000);
  if not Result then
    Err := _('FluidSynth lỗi: ') + RightStr(Trim(o), 300);
end;

end.
