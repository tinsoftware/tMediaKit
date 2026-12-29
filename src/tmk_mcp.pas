{ tMediaKit – máy chủ MCP (Model Context Protocol) cho trợ lý AI (Claude Desktop / Claude Code, VS Code, Cursor…).
  tMediaKit-cli --mcp: JSON-RPC 2.0 qua stdio (mỗi dòng một thông điệp; mọi chữ khác ghi ra stderr) – cùng giao thức
  với bản gốc tfa_mcp.pas của tFolderAudit (skill tkit-link mục 7a).
  Công cụ:
    • chỉ đọc: media_info, detect_mode, list_media, lyrics_info, tools_status;
    • tạo file MỚI (không bao giờ ghi đè file có sẵn trừ khi overwrite = true, không xoá gì): lyrics_convert,
      karaoke_project, karaoke_render, video_import, video_render, convert_media;
    • install_ffmpeg: tải ffmpeg từ nguồn phát hành chính thức về thư mục tools của app.
  Giới hạn: --mcp-roots (thư mục được đọc / ghi), nhật ký DataDir/mcp-log.csv.
  Mô tả công cụ viết tiếng Anh (cho mô hình AI); dữ liệu trả về là JSON. Không phụ thuộc LCL. }
unit tmk_mcp;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TMcpOptions = record
    Roots: string;          // thư mục được phép, ngăn cách ";" ('' = mọi nơi)
  end;

var
  McpOpt: TMcpOptions;

{ xử lý một thông điệp JSON-RPC (hoặc lô) → chuỗi trả lời ('' với thông báo) }
function McpHandle(const Body: string): string;
{ vòng lặp stdio – trả mã thoát }
function McpRunStdio: Integer;
{ đoạn cấu hình mcpServers để dán vào trợ lý AI }
function McpConfigSnippet(const Exe: string): string;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  Math, StrUtils, fpjson, jsonparser,
  tmk_brand, tmk_sys, tmk_modes, tmk_media, tmk_tools, tmk_karcore, tmk_license, tmk_cli, tmk_vidcore, tmk_vidimport, tmk_karproj, tmk_privacy;

{$IFDEF UNIX}
{$LINKLIB c}
function c_realpath(path: PChar; resolved: PChar): PChar; cdecl; external 'c' name 'realpath';
{$ENDIF}
{$IFDEF WINDOWS}
function GetFinalPathNameByHandleW(hFile: THandle; lpszFilePath: PWideChar; cchFilePath: DWORD; dwFlags: DWORD): DWORD; stdcall;
  external 'kernel32.dll';
{$ENDIF}

{ đường dẫn thật sau khi đi qua liên kết tượng trưng / junction (để --mcp-roots không bị vượt bằng liên kết trỏ ra ngoài);
  file chưa có (file kết quả) → phân giải thư mục cha rồi ghép tên. Không phân giải được → giữ nguyên }
function RealPath(const P: string): string;
var
  {$IFDEF UNIX}
  buf: array[0..4095] of Char;
  {$ENDIF}
  {$IFDEF WINDOWS}
  h: THandle;
  wbuf: array[0..1023] of WideChar;
  n: DWORD;
  {$ENDIF}
begin
  Result := P;
  if not FileExists(P) and not DirectoryExists(P) then
  begin
    if (ExtractFileDir(P) <> '') and (ExtractFileDir(P) <> P) then
      Result := IncludeTrailingPathDelimiter(RealPath(ExtractFileDir(P))) + ExtractFileName(P);
    Exit;
  end;
  {$IFDEF UNIX}
  if c_realpath(PChar(P), @buf[0]) <> nil then
    Result := StrPas(@buf[0]);
  {$ENDIF}
  {$IFDEF WINDOWS}
  h := CreateFileW(PWideChar(UnicodeString(P)), 0, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE, nil, OPEN_EXISTING,
    FILE_FLAG_BACKUP_SEMANTICS, 0);
  if h <> INVALID_HANDLE_VALUE then
  try
    n := GetFinalPathNameByHandleW(h, @wbuf[0], Length(wbuf), 0);
    if (n > 0) and (n < DWORD(Length(wbuf))) then
    begin
      Result := UTF8Encode(UnicodeString(PWideChar(@wbuf[0])));
      if Copy(Result, 1, 8) = '\\?\UNC\' then
        Result := '\\' + Copy(Result, 9, MaxInt)
      else if Copy(Result, 1, 4) = '\\?\' then
        Delete(Result, 1, 4);
    end;
  finally
    CloseHandle(h);
  end;
  {$ENDIF}
end;

const
  PROTO_VERSIONS: array[0..2] of string = ('2025-06-18', '2025-03-26', '2024-11-05');
  MEDIA_EXTS = '.mp4 .mkv .mov .avi .webm .m4v .wmv .flv .ts .mts .mpg .mpeg .3gp ' +
    '.mp3 .wav .flac .m4a .aac .ogg .opus .wma .aiff .aif ' +
    '.jpg .jpeg .png .webp .heic .heif .avif .bmp .gif .tif .tiff ' +
    '.lrc .ass .ssa .srt .kar .mid .midi .kfn .kbp .ksc .cdg .tmkv .tmkk';

type
  EMcpError = class(Exception)
    Code: Integer;
    constructor CreateCode(ACode: Integer; const Msg: string);
  end;

  { số thực in gọn "66.6" (fpjson in "6.66E+001") }
  TPlainFloat = class(TJSONFloatNumber)
  protected
    function GetAsString: TJSONStringType; override;
  end;

  TToolLogSink = class
    Msgs: string;
    procedure Log(const Msg: string);
  end;

constructor EMcpError.CreateCode(ACode: Integer; const Msg: string);
begin
  inherited Create(Msg);
  Code := ACode;
end;

function TPlainFloat.GetAsString: TJSONStringType;
var
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  Result := FormatFloat('0.###', AsFloat, fs);
end;

procedure TToolLogSink.Log(const Msg: string);
begin
  WriteLn(StdErr, Msg);
  Msgs := Msgs + Msg + LineEnding;
end;

function Num(V: Double): TPlainFloat;
begin
  Result := TPlainFloat.Create(RoundTo(V, -3));
end;

function Bad(const Msg: string): EMcpError;
begin
  Result := EMcpError.CreateCode(-32602, Msg);
end;

function JStr(O: TJSONObject; const K: string; const Def: string = ''): string;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  d := O.Find(K);
  if (d <> nil) and (d.JSONType in [jtString, jtNumber, jtBoolean]) then
    Result := d.AsString;
end;

function JInt(O: TJSONObject; const K: string; Def: Int64): Int64;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  d := O.Find(K);
  if d = nil then
    Exit;
  if d.JSONType = jtNumber then
    Result := d.AsInt64
  else if d.JSONType = jtString then
    Result := StrToInt64Def(d.AsString, Def);
end;

function JFloat(O: TJSONObject; const K: string; Def: Double): Double;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  d := O.Find(K);
  if d = nil then
    Exit;
  if d.JSONType = jtNumber then
    Result := d.AsFloat
  else if d.JSONType = jtString then
    Result := ParseTime(d.AsString);
end;

function JBool(O: TJSONObject; const K: string; Def: Boolean): Boolean;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  d := O.Find(K);
  if d = nil then
    Exit;
  if d.JSONType = jtBoolean then
    Result := d.AsBoolean
  else if d.JSONType = jtString then
    Result := SameText(d.AsString, 'true') or (d.AsString = '1');
end;

{ ---------- đường dẫn & phạm vi ---------- }

function SameP(const A, B: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := SameText(A, B);
  {$ELSE}
  Result := A = B;
  {$ENDIF}
end;

function UnderRoot(const P, R: string): Boolean;
var
  rr: string;
begin
  rr := IncludeTrailingPathDelimiter(ExpandFileName(R));
  Result := SameP(IncludeTrailingPathDelimiter(P), rr) or SameP(Copy(P, 1, Length(rr)), rr);
end;

procedure CheckRoots(const P: string);
var
  parts: TStringArray;
  r, rp: string;
begin
  if Trim(McpOpt.Roots) = '' then
    Exit;
  rp := RealPath(ExpandFileName(P));
  parts := McpOpt.Roots.Split([';']);
  for r in parts do
    if (Trim(r) <> '') and UnderRoot(rp, RealPath(ExpandFileName(Trim(r)))) then
      Exit;
  raise Bad('path is outside the folders allowed for tMediaKit (--mcp-roots ' + McpOpt.Roots + '): ' + P);
end;

{ file / thư mục phải có sẵn }
function InPath(Args: TJSONObject; const K: string; Folder: Boolean = False): string;
begin
  Result := Trim(JStr(Args, K));
  if Result = '' then
    raise Bad('missing argument: ' + K);
  Result := ExpandFileName(Result);
  CheckRoots(Result);
  if Folder then
  begin
    if not DirectoryExists(Result) then
      raise Bad('folder not found: ' + Result);
  end
  else if not FileExists(Result) then
    raise Bad('file not found: ' + Result);
end;

function IsSymLinkPath(const P: string): Boolean;
var
  sr: TSearchRec;
begin
  Result := False;
  if FindFirst(P, faAnyFile or faSymLink{%H-}, sr) = 0 then
  begin
    Result := (sr.Attr and faSymLink{%H-}) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

{ file kết quả: thư mục cha có sẵn, không ghi đè (trừ khi overwrite), đuôi thuộc danh sách cho phép }
function OutPath(Args: TJSONObject; const K: string; const Exts: array of string): string;
var
  e: string;
begin
  Result := Trim(JStr(Args, K));
  if Result = '' then
    raise Bad('missing argument: ' + K);
  Result := ExpandFileName(Result);
  CheckRoots(Result);
  e := LowerCase(ExtractFileExt(Result));
  if (Length(Exts) > 0) and (AnsiIndexText(e, Exts) < 0) then
    raise Bad(Format('unsupported output extension "%s" for %s – use one of: %s', [e, K, string.Join(' ', Exts)]));
  if not DirectoryExists(ExtractFileDir(Result)) then
    raise Bad('output folder does not exist: ' + ExtractFileDir(Result));
  // liên kết tượng trưng (kể cả liên kết hỏng – FileExists không thấy): ffmpeg / TStringList ghi theo liên kết ra file đích
  // ở chỗ khác → vượt --mcp-roots và lách "không ghi đè"; không ghi vào liên kết
  if IsSymLinkPath(Result) then
    raise Bad('output path is a symbolic link – choose a normal file name: ' + Result);
  if FileExists(Result) and not JBool(Args, 'overwrite', False) then
    raise Bad('output file already exists (pass overwrite=true to replace it): ' + Result);
end;

procedure NeedFF;
begin
  if FFmpegExe = '' then
    raise Bad('ffmpeg is not installed for tMediaKit yet – call install_ffmpeg (downloads the official build), or open the tMediaKit app once.');
end;

procedure McpLog(const Tool, Args, Status: string);
var
  f: TextFile;
  fn: string;
begin
  try
    fn := IncludeTrailingPathDelimiter(DataDir) + 'mcp-log.csv';
    AssignFile(f, fn);
    if FileExists(fn) then
      Append(f)
    else
    begin
      Rewrite(f);
      WriteLn(f, 'time,tool,args,status');
    end;
    WriteLn(f, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), ',', Tool, ',"', StringReplace(Args, '"', '""', [rfReplaceAll]), '","',
      StringReplace(Status, '"', '""', [rfReplaceAll]), '"');
    CloseFile(f);
  except
    // nhật ký là phụ – không làm hỏng lần gọi
  end;
end;

function FileBytes(const FN: string): Int64;
var
  sr: TSearchRec;
begin
  Result := 0;
  if FindFirst(FN, faAnyFile, sr) = 0 then
  begin
    Result := sr.Size;
    SysUtils.FindClose(sr);
  end;
end;

function FileObj(const FN: string): TJSONObject;
var
  m: TMediaInfo;
  md: TMode;
begin
  Result := TJSONObject.Create(['path', FN]);
  if FileExists(FN) then
    Result.Add('bytes', TJSONInt64Number.Create(FileBytes(FN)));
  if ModeOfFile(FN, md) then
    Result.Add('mode', MODE_KEYS[md]);
  if FFmpegExe <> '' then
  begin
    m := Probe(FN);
    if m.Ok then
    begin
      Result.Add('duration_sec', Num(m.Duration));
      if m.HasVideo then
      begin
        Result.Add('width', m.Width);
        Result.Add('height', m.Height);
        Result.Add('fps', Num(m.Fps));
      end;
      Result.Add('has_video', m.HasVideo);
      Result.Add('has_audio', m.HasAudio);
    end;
  end;
end;

function Done(const Dst, Note: string): TJSONObject;
begin
  Result := TJSONObject.Create(['ok', True]);
  Result.Add('output', FileObj(Dst));
  if Note <> '' then
    Result.Add('note', Note);
end;

{ chạy một lệnh của bản dòng lệnh (stdout đã đổi sang stderr) – lỗi → EMcpError kèm câu lỗi }
procedure RunCmd(Code: Integer);
begin
  if Code <> 0 then
    raise Bad(IfThen(LastCliErr <> '', LastCliErr, 'failed (exit code ' + IntToStr(Code) + ')'));
end;

{ ---------- công cụ ---------- }

function ToolMediaInfo(Args: TJSONObject): TJSONObject;
var
  p: string;
begin
  p := InPath(Args, 'path');
  Result := FileObj(p);
  if FFmpegExe = '' then
    Result.Add('note', 'ffmpeg not installed – only the mode is known; call install_ffmpeg for duration / size.');
end;

function ToolDetect(Args: TJSONObject): TJSONObject;
var
  d: TJSONData;
  arr, res: TJSONArray;
  i: Integer;
  p: string;
  md: TMode;
  o: TJSONObject;
begin
  d := Args.Find('paths');
  if (d = nil) or (d.JSONType <> jtArray) then
    raise Bad('missing argument: paths (array of file paths)');
  arr := TJSONArray(d);
  res := TJSONArray.Create;
  for i := 0 to arr.Count - 1 do
  begin
    p := ExpandFileName(arr.Items[i].AsString);
    CheckRoots(p);
    o := TJSONObject.Create(['path', p]);
    if ModeOfFile(p, md) then
      o.Add('mode', MODE_KEYS[md])
    else
      o.Add('mode', 'unknown');
    res.Add(o);
  end;
  Result := TJSONObject.Create(['modes', 'tvid = video editing, tkar = karaoke, taud = audio editing, tpix = images']);
  Result.Add('files', res);
end;

function ToolListMedia(Args: TJSONObject): TJSONObject;
var
  dir, e: string;
  sr: TSearchRec;
  lim, n, total: Integer;
  arr: TJSONArray;
  o: TJSONObject;
  md: TMode;
begin
  dir := IncludeTrailingPathDelimiter(InPath(Args, 'folder', True));
  lim := EnsureRange(JInt(Args, 'limit', 100), 1, 1000);
  arr := TJSONArray.Create;
  n := 0;
  total := 0;
  if FindFirst(dir + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Attr and faDirectory) <> 0 then
        Continue;
      e := LowerCase(ExtractFileExt(sr.Name));
      if (e = '') or (Pos(e + ' ', MEDIA_EXTS + ' ') = 0) then
        Continue;
      Inc(total);
      if n >= lim then
        Continue;
      o := TJSONObject.Create(['name', sr.Name, 'path', dir + sr.Name]);
      o.Add('bytes', TJSONInt64Number.Create(sr.Size));
      if ModeOfFile(dir + sr.Name, md) then
        o.Add('mode', MODE_KEYS[md]);
      arr.Add(o);
      Inc(n);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  Result := TJSONObject.Create(['folder', dir, 'total', total, 'returned', n]);
  Result.Add('files', arr);
end;

function ToolLyricsInfo(Args: TJSONObject): TJSONObject;
var
  p, err, line: string;
  L: TKarLines;
  meta: TKarMeta;
  timed, total, i, j, lim: Integer;
  arr: TJSONArray;
  o: TJSONObject;
  words: Boolean;
begin
  p := InPath(Args, 'path');
  if not KarLoadEx(p, L, meta, err) then
    raise Bad('cannot read lyrics: ' + err);
  timed := KarTimedCount(L, total);
  words := False;
  for i := 0 to High(L) do
    if Length(L[i].Words) > 1 then
      words := True;
  lim := EnsureRange(JInt(Args, 'max_lines', 20), 0, 500);
  arr := TJSONArray.Create;
  for i := 0 to Min(High(L), lim - 1) do
  begin
    line := '';
    for j := 0 to High(L[i].Words) do
      if (j > 0) and (L[i].Words[j - 1].Text <> '') and not (L[i].Words[j - 1].Text[Length(L[i].Words[j - 1].Text)] in [' ', '-']) and
        (L[i].Words[j].Text <> '') and (L[i].Words[j].Text[1] <> ' ') then
        line := line + ' ' + L[i].Words[j].Text
      else
        line := line + L[i].Words[j].Text;
    o := TJSONObject.Create(['text', Trim(line)]);
    if Length(L[i].Words) > 0 then
    begin
      o.Add('start_sec', Num(Max(0, L[i].Words[0].T0)));
      o.Add('end_sec', Num(Max(0, L[i].Words[High(L[i].Words)].T1)));
    end;
    arr.Add(o);
  end;
  Result := TJSONObject.Create(['path', p, 'title', meta.Title, 'artist', meta.Artist, 'audio', meta.Audio]);
  Result.Add('lines', total);
  Result.Add('timed_lines', timed);
  Result.Add('word_timing', words);
  Result.Add('preview', arr);
end;

function ToolLyricsConvert(Args: TJSONObject): TJSONObject;
var
  src, dst: string;
begin
  src := InPath(Args, 'src');
  dst := OutPath(Args, 'dst', ['.ass', '.lrc']);
  RunCmd(KarConvert(src, dst));
  Result := Done(dst, '');
end;

function ToolKarProject(Args: TJSONObject): TJSONObject;
var
  lyr, aud, dst: string;
begin
  lyr := InPath(Args, 'lyrics');
  aud := InPath(Args, 'audio');
  dst := OutPath(Args, 'dst', ['.tmkk']);
  NeedFF;
  RunCmd(KarProject(lyr, aud, dst));
  Result := Done(dst, 'Open the .tmkk file in tMediaKit (tKar) to fine-tune word timing, or pass it to karaoke_render.');
end;

{ file media nằm trong project (.tmkv / XML / EDL / CapCut / .tmkk) cũng phải ở trong --mcp-roots – không thì một project đặt
  trong thư mục được phép có thể kéo file riêng tư ở nơi khác vào video xuất ra }
procedure CheckProjectFiles(const Src: string; Kar: Boolean);
var
  vp: TVidProject;
  kp: TKarProject;
  err, missing, notes: string;
  i: Integer;

  procedure C(const F: string);
  begin
    if F <> '' then
      CheckRoots(F);
  end;

begin
  if Trim(McpOpt.Roots) = '' then
    Exit;
  if Kar then
  begin
    if AnsiIndexText(ExtractFileExt(Src), ['.cdg', '.zip']) >= 0 then
      Exit;   // CD+G: nhạc cùng tên, cùng thư mục
    if KarLoadProject(Src, kp, err) then
    begin
      C(kp.Audio);
      C(kp.Instrumental);
      C(kp.Bg);
    end;
    Exit;
  end;
  if IsImportable(Src) then
  begin
    if not ImportProject(Src, 25, vp, missing, notes, err) then
      Exit;
  end
  else if not LoadProject(Src, vp, err) then
    Exit;
  for i := 0 to High(vp.Clips) do
    C(vp.Clips[i].Src);
  for i := 0 to High(vp.Overlays) do
    C(vp.Overlays[i].Src);
  for i := 0 to High(vp.Audios) do
    C(vp.Audios[i].Src);
  C(vp.Music);
end;

function ToolKarRender(Args: TJSONObject): TJSONObject;
var
  src, dst: string;
begin
  src := InPath(Args, 'src');
  CheckProjectFiles(src, True);
  dst := OutPath(Args, 'dst', ['.mp4', '.mp3', '.m4a', '.wav', '.flac']);
  NeedFF;
  RunCmd(KarRender(src, dst, JBool(Args, 'two_tracks', False)));
  Result := Done(dst, '');
end;

function ToolVidImport(Args: TJSONObject): TJSONObject;
var
  src, dst: string;
begin
  src := InPath(Args, 'src');
  dst := OutPath(Args, 'dst', ['.tmkv']);
  RunCmd(VidImport(src, dst));
  Result := Done(dst, '');
end;

function ToolVidRender(Args: TJSONObject): TJSONObject;
var
  src, dst: string;
begin
  src := InPath(Args, 'src');
  CheckProjectFiles(src, False);
  dst := OutPath(Args, 'dst', ['.mp4', '.gif', '.mp3', '.m4a', '.wav']);
  NeedFF;
  RunCmd(VidRender(src, dst));
  Result := Done(dst, '');
end;

function ToolConvert(Args: TJSONObject): TJSONObject;
var
  src, dst, err, e: string;
  a: array of string;
  t0, dur: Double;
  w: Integer;

  procedure Add(const S: string);
  begin
    SetLength(a, Length(a) + 1);
    a[High(a)] := S;
  end;

begin
  src := InPath(Args, 'src');
  dst := OutPath(Args, 'dst', ['.mp4', '.mkv', '.mov', '.webm', '.gif', '.mp3', '.m4a', '.wav', '.flac', '.ogg', '.opus',
    '.jpg', '.jpeg', '.png', '.webp', '.bmp']);
  NeedFF;
  t0 := JFloat(Args, 'start', 0);
  dur := JFloat(Args, 'duration', 0);
  w := JInt(Args, 'max_width', 0);
  e := LowerCase(ExtractFileExt(dst));
  a := nil;
  Add('-hide_banner');
  Add('-nostdin');
  Add('-y');   // OutPath đã chặn ghi đè khi không có overwrite
  if t0 > 0 then
  begin
    Add('-ss');
    Add(FNum(t0));
  end;
  Add('-i');
  Add(src);
  if dur > 0 then
  begin
    Add('-t');
    Add(FNum(dur));
  end;
  if (e = '.jpg') or (e = '.jpeg') or (e = '.png') or (e = '.webp') or (e = '.bmp') then
  begin
    Add('-frames:v');
    Add('1');
  end;
  if (e = '.mp3') or (e = '.m4a') or (e = '.wav') or (e = '.flac') or (e = '.ogg') or (e = '.opus') then
    Add('-vn')
  else if w > 0 then
  begin
    Add('-vf');
    Add(Format('scale=''min(%d,iw)'':-2', [w]));
  end;
  if e = '.mp3' then
  begin
    Add('-b:a');
    Add('192k');
  end;
  Add(dst);
  if not FFRun(a, err) then
    raise Bad('ffmpeg: ' + err);
  Result := Done(dst, '');
end;

function ToolPrivacy(Args: TJSONObject): TJSONObject;
var
  src, dst, found, err: string;
begin
  src := InPath(Args, 'src');
  if PrivacyKind(src) = pkNone then
    raise Bad('unsupported file type for privacy_clean: ' + ExtractFileExt(src));
  if Trim(JStr(Args, 'dst')) = '' then
  begin
    CheckRoots(PrivacyDefaultOut(src));   // cùng thư mục với src
    dst := '';                            // PrivacyCleanFile giữ chỗ tên mới (CreateExclusive – không theo liên kết)
  end
  else
  begin
    dst := OutPath(Args, 'dst', [LowerCase(ExtractFileExt(PrivacyDefaultOut(src)))]);
    // cùng một file (liên kết / hard link / khác hoa thường) – so số hiệu file thật, không so chuỗi
    if SameFileIdentity(dst, src) or SameFileName(RealPath(dst), RealPath(ExpandFileName(src))) then
      raise Bad('dst must differ from src – the original is never modified');
  end;
  if not PrivacyIsDirect(src) then
    NeedFF;
  // không xoá trước: ghi ra file tạm rồi đổi tên đè (OutPath đã chặn file có sẵn khi không có overwrite)
  if not PrivacyCleanFile(src, dst, JBool(Args, 'overwrite', False), found, err) then
    raise Bad(err);
  Result := Done(dst, '');
  Result.Add('removed', Trim(found));
end;

function ToolStatus(Args: TJSONObject): TJSONObject;
var
  o: TJSONObject;
begin
  Result := TJSONObject.Create(['app', AppName, 'version', AppVersion, 'data_dir', DataDir]);
  o := TJSONObject.Create;
  o.Add('ffmpeg', FFmpegExe);
  o.Add('ffprobe', FFprobeExe);
  o.Add('whisper', WhisperExe);
  o.Add('demucs', SeparatorExe);
  o.Add('fluidsynth', FluidSynthExe);
  Result.Add('tools', o);
  Result.Add('pro', ProActive);
  Result.Add('pro_status', ProStatusText);
  Result.Add('allowed_roots', McpOpt.Roots);
end;

function ToolInstallFFmpeg(Args: TJSONObject): TJSONObject;
var
  sink: TToolLogSink;
  err: string;
begin
  if FFmpegExe <> '' then
    Exit(TJSONObject.Create(['ok', True, 'ffmpeg', FFmpegExe, 'note', 'already installed']));
  sink := TToolLogSink.Create;
  try
    if not InstallFFmpeg(@sink.Log, err) then
      raise Bad('download failed: ' + err);
  finally
    sink.Free;
  end;
  Result := TJSONObject.Create(['ok', True, 'ffmpeg', FFmpegExe]);
end;

{ ---------- danh sách công cụ ---------- }

function Prop(const Typ, Desc: string): TJSONObject;
begin
  Result := TJSONObject.Create(['type', Typ, 'description', Desc]);
end;

function Schema(const Props: array of TJSONObject; const Names: array of string; const Required: array of string): TJSONObject;
var
  p: TJSONObject;
  ra: TJSONArray;
  i: Integer;
begin
  p := TJSONObject.Create;
  for i := 0 to High(Props) do
    p.Add(Names[i], Props[i]);
  Result := TJSONObject.Create(['type', 'object']);
  Result.Add('properties', p);
  ra := TJSONArray.Create;
  for i := 0 to High(Required) do
    ra.Add(Required[i]);
  Result.Add('required', ra);
end;

function Tool(const Name, Title, Desc: string; Sch: TJSONObject; ReadOnly: Boolean): TJSONObject;
var
  ann: TJSONObject;
begin
  Result := TJSONObject.Create(['name', Name, 'title', Title, 'description', Desc]);
  Result.Add('inputSchema', Sch);
  ann := TJSONObject.Create(['title', Title]);
  ann.Add('readOnlyHint', ReadOnly);
  ann.Add('destructiveHint', False);
  ann.Add('idempotentHint', ReadOnly);
  ann.Add('openWorldHint', Name = 'install_ffmpeg');
  Result.Add('annotations', ann);
end;

function OverP: TJSONObject;
begin
  Result := Prop('boolean', 'Replace the output file if it already exists (default false – existing files are never touched).');
end;

function ToolsList: TJSONArray;
var
  arr: TJSONObject;
begin
  Result := TJSONArray.Create;
  Result.Add(Tool('media_info', 'Media info', 'Duration, resolution, fps, audio / video streams and the tMediaKit mode of one media file.',
    Schema([Prop('string', 'Absolute path of the file.')], ['path'], ['path']), True));
  arr := Prop('array', 'Absolute file paths.');
  arr.Add('items', TJSONObject.Create(['type', 'string']));
  Result.Add(Tool('detect_mode', 'Detect mode', 'Which tMediaKit mode opens each file: tvid (video editing), tkar (karaoke), taud (audio), tpix (images).',
    Schema([arr], ['paths'], ['paths']), True));
  Result.Add(Tool('list_media', 'List media files', 'List video, audio, image, lyrics and project files in one folder (not recursive) with their mode.',
    Schema([Prop('string', 'Absolute folder path.'), Prop('integer', 'Max files to return (default 100).')], ['folder', 'limit'], ['folder']), True));
  Result.Add(Tool('lyrics_info', 'Lyrics info', 'Read karaoke lyrics (LRC, enhanced LRC, ASS/SSA \k, SRT, TXT, KAR/MIDI, KaraFun KFN unencrypted, KBP, KSC, UltraStar): ' +
    'title, artist, line count, how many lines are timed, whether word timing exists, preview of the first lines. Vietnamese VNI / TCVN3 / Windows-1258 text is fixed automatically.',
    Schema([Prop('string', 'Absolute path of the lyrics / karaoke file.'), Prop('integer', 'Lines to preview (default 20).')], ['path', 'max_lines'], ['path']), True));
  Result.Add(Tool('lyrics_convert', 'Convert lyrics', 'Convert karaoke lyrics to a two-line karaoke ASS (\kf colour fill) or enhanced LRC. Creates a new file.',
    Schema([Prop('string', 'Source lyrics file.'), Prop('string', 'Output .ass or .lrc path.'), OverP], ['src', 'dst', 'overwrite'], ['src', 'dst']), False));
  Result.Add(Tool('karaoke_project', 'Create karaoke project', 'Create a tKar project (.tmkk) from a lyrics file and a music file; untimed lines are spread over the song. ' +
    'The user can then fine-tune timing in the tMediaKit app.',
    Schema([Prop('string', 'Lyrics file.'), Prop('string', 'Music / backing track (mp3, wav, m4a…).'), Prop('string', 'Output .tmkk path.'), OverP],
    ['lyrics', 'audio', 'dst', 'overwrite'], ['lyrics', 'audio', 'dst']), False));
  Result.Add(Tool('karaoke_render', 'Render karaoke', 'Render a karaoke video (MP4, two lines with colour fill) or export the backing track (mp3/m4a/wav/flac) from a .tmkk project; ' +
    'also converts CD+G (.cdg with its .mp3) or an MP3+G .zip to MP4. Can take minutes for long songs.',
    Schema([Prop('string', '.tmkk project, .cdg or MP3+G .zip.'), Prop('string', 'Output path (.mp4, .mp3, .m4a, .wav, .flac).'),
      Prop('boolean', 'MP4 / MKV with two switchable audio tracks: 1 = backing track (default), 2 = original song with vocals. ' +
      'Ignored when the project keeps vocals (both tracks would be identical). Optional, default false.'), OverP],
    ['src', 'dst', 'two_tracks', 'overwrite'], ['src', 'dst']), False));
  Result.Add(Tool('video_import', 'Import video project', 'Import a Premiere / DaVinci (FCP 7 XML), Final Cut (FCPXML), OpenTimelineIO, EDL or CapCut (unencrypted draft_content.json) ' +
    'project into a tVid project (.tmkv) that tMediaKit can open and render.',
    Schema([Prop('string', 'Project file to import.'), Prop('string', 'Output .tmkv path.'), OverP], ['src', 'dst', 'overwrite'], ['src', 'dst']), False));
  Result.Add(Tool('video_render', 'Render video project', 'Render a tVid project (.tmkv) or an importable project (XML, FCPXML, OTIO, EDL, CapCut) to MP4, GIF or audio. Can take minutes.',
    Schema([Prop('string', 'Project file.'), Prop('string', 'Output path (.mp4, .gif, .mp3, .m4a, .wav).'), OverP], ['src', 'dst', 'overwrite'], ['src', 'dst']), False));
  Result.Add(Tool('convert_media', 'Convert / cut media', 'Convert one media file with ffmpeg: video ↔ video, video → audio (mp3…), audio ↔ audio, image ↔ image (HEIC/WebP/AVIF → JPG/PNG), ' +
    'video frame → image; optionally cut (start + duration, seconds or hh:mm:ss) and limit width. Creates a new file.',
    Schema([Prop('string', 'Source file.'), Prop('string', 'Output path; the extension picks the format.'), Prop('string', 'Start time (seconds or hh:mm:ss), optional.'),
      Prop('string', 'Length to keep (seconds or hh:mm:ss), optional.'), Prop('integer', 'Max output width in pixels (video / image), optional.'), OverP],
    ['src', 'dst', 'start', 'duration', 'max_width', 'overwrite'], ['src', 'dst']), False));
  Result.Add(Tool('privacy_clean', 'Remove private metadata', 'Write a copy of a photo, video or audio file without private metadata: GPS location, capture date, ' +
    'camera / phone model, author, XMP / IPTC, embedded preview / motion-photo data. JPEG / PNG / WebP are rewritten losslessly (pixels ' +
    'untouched, orientation kept, animation kept); video / audio streams are copied without re-encoding, data streams (GPS telemetry) and ' +
    'subtitle streams are dropped. The original is never modified; an existing dst is replaced only with overwrite=true. ' +
    'Returns what was found and removed.',
    Schema([Prop('string', 'Source file (jpg, png, webp, heic, mp4, mov, mkv, mp3, m4a…).'),
      Prop('string', 'Output path, optional – default "<name> (clean).<ext>" next to the source.'), OverP],
    ['src', 'dst', 'overwrite'], ['src']), False));
  Result.Add(Tool('tools_status', 'tMediaKit status', 'Version, data folder, which helper tools are installed (ffmpeg, whisper.cpp, Demucs, FluidSynth), Pro status and allowed folders.',
    Schema([], [], []), True));
  Result.Add(Tool('install_ffmpeg', 'Install ffmpeg', 'Download ffmpeg / ffprobe from their official release builds into the tMediaKit tools folder (needed for rendering and media info). ' +
    'Ask the user before calling.', Schema([], [], []), False));
end;

function CallTool(const Name: string; Args: TJSONObject): TJSONObject;
begin
  LastCliErr := '';
  case Name of
    'media_info': Result := ToolMediaInfo(Args);
    'detect_mode': Result := ToolDetect(Args);
    'list_media': Result := ToolListMedia(Args);
    'lyrics_info': Result := ToolLyricsInfo(Args);
    'lyrics_convert': Result := ToolLyricsConvert(Args);
    'karaoke_project': Result := ToolKarProject(Args);
    'karaoke_render': Result := ToolKarRender(Args);
    'video_import': Result := ToolVidImport(Args);
    'video_render': Result := ToolVidRender(Args);
    'convert_media': Result := ToolConvert(Args);
    'privacy_clean': Result := ToolPrivacy(Args);
    'tools_status': Result := ToolStatus(Args);
    'install_ffmpeg': Result := ToolInstallFFmpeg(Args);
  else
    raise EMcpError.CreateCode(-32602, 'unknown tool: ' + Name);
  end;
end;

{ ---------- JSON-RPC ---------- }

function ErrObj(Id: TJSONData; Code: Integer; const Msg: string): TJSONObject;
begin
  Result := TJSONObject.Create(['jsonrpc', '2.0']);
  if Id <> nil then
    Result.Add('id', Id.Clone)
  else
    Result.Add('id', TJSONNull.Create);
  Result.Add('error', TJSONObject.Create(['code', Code, 'message', Msg]));
end;

function Dispatch(Req: TJSONObject): TJSONData;
var
  id, prm: TJSONData;
  method, ver, name, argsTxt: string;
  params, args, res, sc: TJSONObject;
  content: TJSONArray;
  out1: TJSONObject;
begin
  Result := nil;
  id := Req.Find('id');
  method := JStr(Req, 'method');
  prm := Req.Find('params');
  params := nil;
  if (prm <> nil) and (prm.JSONType = jtObject) then
    params := TJSONObject(prm);
  if id = nil then
    Exit;   // thông báo (notifications/initialized…) – không trả lời
  res := nil;
  try
    case method of
      'initialize':
        begin
          ver := JStr(params, 'protocolVersion');
          if AnsiIndexStr(ver, PROTO_VERSIONS) < 0 then
            ver := PROTO_VERSIONS[0];
          res := TJSONObject.Create(['protocolVersion', ver]);
          res.Add('capabilities', TJSONObject.Create(['tools', TJSONObject.Create(['listChanged', False]),
            'resources', TJSONObject.Create(['listChanged', False, 'subscribe', False]),
            'prompts', TJSONObject.Create(['listChanged', False])]));
          res.Add('serverInfo', TJSONObject.Create(['name', 'tmediakit', 'title', 'tMediaKit', 'version', AppVersion]));
          res.Add('instructions', 'tMediaKit: video editing, karaoke making, audio and image tools that run locally with ffmpeg. ' +
            'Use media_info / list_media / lyrics_info to look, then lyrics_convert, karaoke_project + karaoke_render, video_import + video_render or convert_media ' +
            'to create NEW files (existing files are never overwritten unless overwrite=true; nothing is deleted). ' +
            'If ffmpeg is missing, ask the user, then call install_ffmpeg. Only process media the user owns or has permission to use.');
        end;
      'ping':
        res := TJSONObject.Create;
      'tools/list':
        begin
          res := TJSONObject.Create;
          res.Add('tools', ToolsList);
        end;
      'tools/call':
        begin
          name := JStr(params, 'name');
          args := nil;
          if (params <> nil) and (params.Find('arguments') is TJSONObject) then
            args := TJSONObject(params.Find('arguments'));
          argsTxt := '';
          if args <> nil then
            argsTxt := args.AsJSON;
          res := TJSONObject.Create;
          content := TJSONArray.Create;
          try
            if args = nil then
              args := TJSONObject.Create
            else
              args := TJSONObject(args.Clone);
            try
              sc := CallTool(name, args);
            finally
              args.Free;
            end;
            content.Add(TJSONObject.Create(['type', 'text', 'text', sc.AsJSON]));
            res.Add('content', content);
            res.Add('structuredContent', sc);
            res.Add('isError', False);
            McpLog(name, argsTxt, 'ok');
          except
            on E: EMcpError do
            begin
              if E.Code <> -32602 then
                raise;
              // lỗi đầu vào: trả như kết quả lỗi để AI tự sửa tham số
              content.Add(TJSONObject.Create(['type', 'text', 'text', E.Message]));
              res.Add('content', content);
              res.Add('isError', True);
              McpLog(name, argsTxt, 'error: ' + E.Message);
            end;
            on E: Exception do
            begin
              content.Add(TJSONObject.Create(['type', 'text', 'text', 'tMediaKit error: ' + E.Message]));
              res.Add('content', content);
              res.Add('isError', True);
              McpLog(name, argsTxt, 'error: ' + E.Message);
            end;
          end;
        end;
      'resources/list':
        begin
          res := TJSONObject.Create;
          res.Add('resources', TJSONArray.Create);
        end;
      'resources/templates/list':
        begin
          res := TJSONObject.Create;
          res.Add('resourceTemplates', TJSONArray.Create);
        end;
      'prompts/list':
        begin
          res := TJSONObject.Create;
          res.Add('prompts', TJSONArray.Create);
        end;
      'logging/setLevel', 'completion/complete':
        res := TJSONObject.Create;
    else
      Exit(ErrObj(id, -32601, 'method not found: ' + method));
    end;
  except
    on E: EMcpError do
    begin
      FreeAndNil(res);
      Exit(ErrObj(id, E.Code, E.Message));
    end;
    on E: Exception do
    begin
      FreeAndNil(res);
      Exit(ErrObj(id, -32603, E.Message));
    end;
  end;
  out1 := TJSONObject.Create(['jsonrpc', '2.0']);
  out1.Add('id', id.Clone);
  out1.Add('result', res);
  Result := out1;
end;

function McpHandle(const Body: string): string;
var
  d, r: TJSONData;
  arr: TJSONArray;
  i: Integer;
begin
  Result := '';
  if Trim(Body) = '' then
    Exit;
  try
    d := GetJSON(Body);
  except
    on E: Exception do
    begin
      r := ErrObj(nil, -32700, 'parse error: ' + E.Message);
      Result := r.AsJSON;
      r.Free;
      Exit;
    end;
  end;
  try
    if d is TJSONArray then
    begin
      arr := TJSONArray.Create;
      try
        for i := 0 to TJSONArray(d).Count - 1 do
          if TJSONArray(d).Items[i] is TJSONObject then
          begin
            r := Dispatch(TJSONObject(TJSONArray(d).Items[i]));
            if r <> nil then
              arr.Add(r);
          end;
        if arr.Count > 0 then
          Result := arr.AsJSON;
      finally
        arr.Free;
      end;
    end
    else if d is TJSONObject then
    begin
      r := Dispatch(TJSONObject(d));
      if r <> nil then
      begin
        Result := r.AsJSON;
        r.Free;
      end;
    end
    else
    begin
      r := ErrObj(nil, -32600, 'invalid request');
      Result := r.AsJSON;
      r.Free;
    end;
  finally
    d.Free;
  end;
end;

{ ---------- stdio ---------- }

function McpRunStdio: Integer;
var
  inp, outp: THandleStream;
  buf: array[0..65535] of Byte;
  pending, s: RawByteString;
  n, p: Integer;
  line, resp: string;

  procedure Send(const Json: string);
  begin
    s := Json + #10;
    outp.WriteBuffer(s[1], Length(s));
  end;

begin
  Result := 0;
  {$IFDEF WINDOWS}
  StdInputHandle := GetStdHandle(STD_INPUT_HANDLE);
  StdOutputHandle := GetStdHandle(STD_OUTPUT_HANDLE);
  {$ENDIF}
  inp := THandleStream.Create(StdInputHandle);
  outp := THandleStream.Create(StdOutputHandle);
  // mọi WriteLn thường (của các lệnh dòng lệnh dùng lại) chuyển sang stderr – stdout chỉ còn JSON-RPC
  Flush(Output);
  TextRec(Output).Handle := StdErrorHandle;
  pending := '';
  try
    repeat
      n := inp.Read(buf, SizeOf(buf));
      if n <= 0 then
        Break;
      SetLength(line, n);
      Move(buf[0], line[1], n);
      pending := pending + line;
      repeat
        p := Pos(#10, pending);
        if p = 0 then
          Break;
        line := TrimRight(Copy(pending, 1, p - 1));
        Delete(pending, 1, p);
        if line = '' then
          Continue;
        resp := McpHandle(line);
        if resp <> '' then
          Send(resp);
      until False;
    until False;
    if Trim(pending) <> '' then
    begin
      resp := McpHandle(pending);
      if resp <> '' then
        Send(resp);
    end;
  finally
    outp.Free;
    inp.Free;
  end;
end;

function McpConfigSnippet(const Exe: string): string;
var
  o, s, srv: TJSONObject;
  a: TJSONArray;
begin
  a := TJSONArray.Create;
  a.Add('--mcp');
  srv := TJSONObject.Create(['command', Exe]);
  srv.Add('args', a);
  s := TJSONObject.Create;
  s.Add('tmediakit', srv);
  o := TJSONObject.Create;
  o.Add('mcpServers', s);
  try
    Result := o.FormatJSON;
  finally
    o.Free;
  end;
end;

end.
