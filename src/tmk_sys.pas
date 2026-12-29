{ tMediaKit – hệ thống: thư mục dữ liệu (cài đặt / portable), chạy tiến trình con đọc từng dòng,
  dừng cả cây tiến trình, tìm công cụ đi kèm (ffmpeg, mpv, whisper.cpp…) – chép từ tva_sys của tVideoAuto.
  Không phụ thuộc LCL – dùng chung cho bản giao diện và bản dòng lệnh. }
unit tmk_sys;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Process, Zipper;

type
  TLineEvent = procedure(const Line: string) of object;

  { TLineProcess – chạy chương trình, trả về từng dòng đầu ra (stdout + stderr gộp) }

  TLineProcess = class
  private
    FProc: TProcess;
    FBuf: string;
    FOnLine: TLineEvent;
    FAborted: Boolean;
    procedure Emit(const S: string);
  public
    constructor Create(const Exe: string; Args: TStrings);
    destructor Destroy; override;
    procedure Start;
    { đọc hết dữ liệu đang có; trả về False khi tiến trình đã kết thúc và đọc xong }
    function Pump: Boolean;
    { dừng nhẹ (Ctrl+C / SIGINT) để yt-dlp/ffmpeg kịp đóng file, quá Grace ms thì dừng hẳn cả cây }
    procedure Stop(GraceMs: Integer = 4000);
    function ExitCode: Integer;
    function Pid: Integer;
    { gửi chữ vào đầu vào chuẩn (VD trả lời câu hỏi của rclone) / đóng đầu vào }
    procedure SendInput(const S: string);
    procedure CloseInput;
    property OnLine: TLineEvent read FOnLine write FOnLine;
    property Aborted: Boolean read FAborted;
  end;

{ chạy đồng bộ, gom toàn bộ đầu ra; TimeoutMs = 0 → không giới hạn }
function RunCapture(const Exe: string; const Args: array of string; out Output: string;
  TimeoutMs: Integer = 60000): Integer;

threadvar
  { cờ huỷ của luồng đang chạy (TWorker gán) – RunCapture thấy cờ bật thì dừng tiến trình con, trả -2 }
  CaptureCancel: PBoolean;

{ luồng hiện tại đã được yêu cầu dừng (bấm Dừng) – vòng lặp hàng loạt kiểm tra để thoát sớm }
function CaptureCancelled: Boolean;
{ ghi nguyên tử: ghi FN.tmp (đẩy xuống đĩa) rồi đổi tên đè FN – mất điện / ổ đầy giữa chừng không làm hỏng file cũ }
function SaveStringsAtomic(SL: TStrings; const FN: string): Boolean;
{ đổi tên Src thành Dst, thay luôn Dst nếu có (một bước – không có lúc nào mất cả hai file) }
function ReplaceFile(const Src, Dst: string): Boolean;

{ số kiểu ffmpeg / JSON (dấu chấm thập phân) – không theo ngôn ngữ máy (Windows tiếng Việt dùng dấu phẩy) }
function DotFmt: TFormatSettings;
function ExeDir: string;
{ đường dẫn đầy đủ của chính exe, UTF-8 (Windows: GetModuleFileNameW – ParamStr(0) là ANSI, thư mục có dấu bị hỏng) }
function SelfExe: string;
{ giải nén zip KHÔNG tin cậy vào OutDir: từ chối mục có đường dẫn tuyệt đối, ổ đĩa, '..' hoặc liên kết tượng trưng (zip slip);
  Flat = bỏ thư mục con, chỉ lấy tên file. False + Err khi zip hỏng / có mục nguy hiểm (không giải nén gì) }
function SafeUnzip(const Zip, OutDir: string; Flat: Boolean; out Err: string): Boolean;
{ tạo file rỗng chỉ khi CHƯA có (nguyên tử – hai tiến trình không cùng giữ một tên); False nếu đã có / không tạo được }
function CreateExclusive(const FN: string): Boolean;
{ P là liên kết tượng trưng / junction (kể cả liên kết hỏng – FileExists không thấy) }
function PathIsLink(const P: string): Boolean;
{ có gì ở P chưa (file, thư mục hoặc liên kết – kể cả liên kết hỏng) }
function PathTaken(const P: string): Boolean;
{ A và B là cùng một file trên đĩa (cùng ổ + cùng số hiệu file – nhận cả liên kết, hard link, chữ hoa / thường);
  không đọc được thì so đường dẫn đầy đủ }
function SameFileIdentity(const A, B: string): Boolean;
{ file tạm rỗng mới tạo (CreateExclusive) cạnh Dst, cùng đuôi: ".<tên>.tmk<pid>-<n><đuôi>" – ghi xong đổi tên đè Dst
  (ReplaceFile). '' nếu không tạo được }
function ReserveTempNear(const Dst: string): string;
{ tiến trình Pid còn chạy }
function ProcessAlive(Pid: Integer): Boolean;
{ xoá cả cây thư mục, KHÔNG đi theo liên kết tượng trưng / junction (chỉ gỡ liên kết) – thay cho rm -rf / rmdir /s }
procedure DelTree(const Dir: string);
{ biến môi trường dạng UTF-8 (Windows: đọc bản Unicode – đường dẫn có dấu không hỏng) }
function EnvUtf8(const Name: string): string;
{ tham số dòng lệnh dạng UTF-8 (Windows: ParamStr là bảng mã ANSI → "Kênh thử" thành "K?nh th?") }
function ArgCount: Integer;
function Arg(I: Integer): string;
function DataDir: string;          // cấu hình, lịch sử, danh sách đã tải
function ToolsDir: string;         // ffmpeg, mpv, whisper.cpp… tải về tự động
{ cookie do Trình duyệt trong app (Windows, WebView2) ghi ra – định dạng Netscape cho yt-dlp --cookies }
function AppCookiesFile: string;
function IsPortable: boolean;
function DefaultOutputDir: string;
function ExeName(const Base: string): string;   // thêm .exe trên Windows
{ tìm công cụ: thư mục tools → cạnh exe → PATH; '' nếu không có }
function FindTool(const Base: string): string;
function OSName: string;           // 'windows' | 'macos' | 'linux'
function NowStamp: string;         // 2026-12-03 21:05:09
function SafeFileName(const S: string; MaxLen: Integer = 120): string;
function HumanBytes(B: Int64): string;
function HumanDuration(Sec: Int64): string;
function FileSizeOf(const FN: string): Int64;
procedure OpenInShell(const PathOrUrl: string);
{ chỉ cho một phiên tMediaKit dùng một thư mục dữ liệu (giao diện hoặc --watch) – False nếu đã có phiên khác }
function AcquireInstanceLock: Boolean;
{ nhả khóa 1 phiên (trước khi mở lại app) }
procedure ReleaseInstanceLock;
{ chạy lại chính app (đổi ngôn ngữ / cỡ chữ / sau khi cập nhật) – phiên mới chờ phiên này thoát }
procedure RelaunchSelf;
{ dung lượng trống / tổng của ổ chứa Dir (byte); -1 nếu không đọc được }
function DiskFreeOf(const Dir: string; out Total: Int64): Int64;
{ curl có sẵn (Windows 10+ / macOS / Linux) }
function CurlExe: string;

{ ───── chọn thư mục dữ liệu (tGKIT mục 11) ─────
  1. TMK_DATA (thử nghiệm, IT)                                  → dkEnv
  2. cạnh exe đã có portable.txt hoặc thư mục data              → dkPortable  (ExeDir/data)
  3. thư mục chuẩn đã có (…/tinsoftware/tMediaKit)              → dkStandard
  4. thư mục cũ đã có (trước chuẩn: %LOCALAPPDATA%\tMediaKit, %APPDATA%\tMediaKit, ~/.config/tMediaKit,
     ~/Library/Application Support/tMediaKit) – giữ nguyên, không dời → người dùng cũ không mất cấu hình / công cụ đã tải
                                                                → dkLegacy
  5. thư mục exe ghi được và không phải thư mục hệ thống         → dkPortable  (ExeDir/data, tạo mới)
  6. còn lại: %APPDATA%\tinsoftware\tMediaKit · ~/.config/tinsoftware/tMediaKit → dkStandard }
type
  TDataKind = (dkEnv, dkPortable, dkStandard, dkLegacy);
const
  DATA_KIND_KEYS: array[TDataKind] of string = ('env', 'portable', 'standard', 'legacy');   {noi18n}
type
  TDataDirEnv = record
    DataEnv: string;               // giá trị TMK_DATA
    ExeDir: string;                // thư mục chứa exe
    Standard: string;              // thư mục chuẩn
    Legacy: TStringArray;          // thư mục cũ, theo thứ tự ưu tiên
    NoWrite: TStringArray;         // tiền tố thư mục hệ thống – không đặt dữ liệu cạnh exe dù ghi được
  end;

{ quyết định thuần (chỉ đọc đĩa: thư mục có chưa, ghi thử cạnh exe) – kiểm thử được với môi trường giả }
function DataDirFor(const E: TDataDirEnv; out Kind: TDataKind): string;
{ môi trường thật của máy này }
function DataDirEnvNow: TDataDirEnv;
{ kiểu thư mục dữ liệu đang dùng }
function DataKind: TDataKind;
{ ghi thử được vào thư mục Dir (tạo rồi xoá một tệp tạm) }
function DirWritable(const Dir: string): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows, ShellApi,{$ENDIF}
  {$IFDEF UNIX}BaseUnix, Unix,{$ENDIF}
  Math, StrUtils, tmk_brand;

{ Tiến trình con (yt-dlp là Python) phải in UTF-8 để tên video có dấu không bị lỗi.
  Windows: đặt biến cho chính tiến trình này (khởi động) → con tự kế thừa; KHÔNG chép môi trường qua TProcess vì
  GetEnvironmentString trả bảng mã ANSI (đường dẫn có dấu như C:\Users\Hùng sẽ hỏng). Unix: chép môi trường (đánh số từ 1). }
procedure CopyEnvUtf8(Env: TStrings);
{$IFNDEF WINDOWS}
var
  i: Integer;
{$ENDIF}
begin
  {$IFNDEF WINDOWS}
  for i := 1 to GetEnvironmentVariableCount do
    Env.Add(GetEnvironmentString(i));
  Env.Add('PYTHONIOENCODING=utf-8');
  Env.Add('PYTHONUTF8=1');
  {$ENDIF}
end;

{ TLineProcess }

constructor TLineProcess.Create(const Exe: string; Args: TStrings);
begin
  inherited Create;
  FProc := TProcess.Create(nil);
  FProc.Executable := Exe;
  FProc.Parameters.Assign(Args);
  FProc.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
  FProc.ShowWindow := swoHIDE;
  // yt-dlp in UTF-8 dù Windows đang dùng bảng mã khác
  FProc.Environment.Clear;
end;

destructor TLineProcess.Destroy;
begin
  if FProc.Running then
    Stop(1500);
  FProc.Free;
  inherited Destroy;
end;

procedure TLineProcess.Start;
begin
  CopyEnvUtf8(FProc.Environment);
  FProc.Execute;
end;

procedure TLineProcess.SendInput(const S: string);
begin
  if (S <> '') and FProc.Running then
  try
    FProc.Input.Write(S[1], Length(S));
  except
  end;
end;

procedure TLineProcess.CloseInput;
begin
  try
    FProc.CloseInput;
  except
  end;
end;

procedure TLineProcess.Emit(const S: string);
var
  L: string;
begin
  L := S;
  while (L <> '') and (L[Length(L)] in [#13, #10]) do
    SetLength(L, Length(L) - 1);
  if (L <> '') and Assigned(FOnLine) then
    FOnLine(L);
end;

function TLineProcess.Pump: Boolean;
var
  n, p: Integer;
  chunk: string;
  got: Boolean;
begin
  got := False;
  n := FProc.Output.NumBytesAvailable;
  while n > 0 do
  begin
    SetLength(chunk, n);
    n := FProc.Output.Read(chunk[1], n);
    if n <= 0 then
      Break;
    SetLength(chunk, n);
    FBuf := FBuf + chunk;
    got := True;
    n := FProc.Output.NumBytesAvailable;
  end;
  // tách dòng theo \n hoặc \r (thanh tiến trình của yt-dlp dùng \r khi không có --newline)
  repeat
    p := 1;
    while (p <= Length(FBuf)) and not (FBuf[p] in [#10, #13]) do
      Inc(p);
    if p > Length(FBuf) then
      Break;
    Emit(Copy(FBuf, 1, p - 1));
    Delete(FBuf, 1, p);
  until False;
  if FProc.Running then
    Exit(True);
  if (not got) and (FProc.Output.NumBytesAvailable = 0) then
  begin
    if FBuf <> '' then
      Emit(FBuf);
    FBuf := '';
    Exit(False);
  end;
  Result := True;
end;

{$IFDEF WINDOWS}
procedure KillTree(Pid: DWORD);
var
  o: string;
begin
  // taskkill /T dừng cả yt-dlp lẫn ffmpeg do nó gọi
  RunCapture('taskkill', ['/PID', IntToStr(Pid), '/T', '/F'], o, 10000);
end;
{$ELSE}
{ diệt cả cây tiến trình (cháu, chắt… – VD demucs.cmd → python → …): dừng tạm (SIGSTOP) tiến trình cha để nó không sinh
  thêm con, đi xuống từng con (pgrep -P) rồi mới SIGKILL – pkill -P chỉ tới con trực tiếp }
procedure KillTree(Pid: Integer; Depth: Integer = 0);
var
  o, l: string;
  sl: TStringList;
  c: Integer;
begin
  if (Pid <= 1) or (Depth > 16) then
    Exit;
  FpKill(Pid, SIGSTOP);
  if RunCapture('pgrep', ['-P', IntToStr(Pid)], o, 3000) = 0 then
  begin
    sl := TStringList.Create;
    try
      sl.Text := o;
      for l in sl do
        if TryStrToInt(Trim(l), c) and (c <> Pid) then
          KillTree(c, Depth + 1);
    finally
      sl.Free;
    end;
  end;
  FpKill(Pid, SIGKILL);
  FpKill(Pid, SIGCONT);
end;
{$ENDIF}

procedure TLineProcess.Stop(GraceMs: Integer);
var
  t: QWord;
  o: string;
begin
  if not FProc.Running then
    Exit;
  FAborted := True;
  {$IFDEF UNIX}
  // SIGINT cho các tiến trình con trước (ffmpeg ghi nốt phần cuối file), rồi tới yt-dlp
  RunCapture('pkill', ['-INT', '-P', IntToStr(FProc.ProcessID)], o, 3000);
  FpKill(FProc.ProcessID, SIGINT);
  {$ENDIF}
  {$IFDEF WINDOWS}
  // không gửi được Ctrl+C cho tiến trình không có console → dừng nhẹ bằng taskkill (không /F) rồi mới /F
  RunCapture('taskkill', ['/PID', IntToStr(FProc.ProcessID), '/T'], o, 3000);
  {$ENDIF}
  t := GetTickCount64;
  while FProc.Running and (GetTickCount64 - t < QWord(GraceMs)) do
  begin
    Pump;
    Sleep(100);
  end;
  if FProc.Running then
  begin
    KillTree(FProc.ProcessID);
    FProc.Terminate(1);
  end;
  while Pump do
    Sleep(20);
end;

function TLineProcess.ExitCode: Integer;
begin
  Result := FProc.ExitCode;
end;

function TLineProcess.Pid: Integer;
begin
  Result := FProc.ProcessID;
end;

function CaptureCancelled: Boolean;
begin
  Result := (CaptureCancel <> nil) and CaptureCancel^;
end;

function RunCapture(const Exe: string; const Args: array of string; out Output: string; TimeoutMs: Integer): Integer;
var
  p: TProcess;
  n, used: Integer;
  t: QWord;
  a: string;
  cc: PBoolean;
begin
  Output := '';
  Result := -1;
  p := TProcess.Create(nil);
  try
    p.Executable := Exe;
    for a in Args do
      p.Parameters.Add(a);
    p.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
    p.ShowWindow := swoHIDE;
    CopyEnvUtf8(p.Environment);
    try
      if CaptureCancelled then
      begin
        Output := 'cancelled';   {noi18n}
        Exit(-2);   // đã bấm Dừng: không chạy thêm tiến trình nào (hàng loạt / bước dọn dẹp sau)
      end;
      p.Execute;
    except
      on E: Exception do
      begin
        Output := E.Message;
        Exit(-1);
      end;
    end;
    t := GetTickCount64;
    used := 0;
    repeat
      n := p.Output.NumBytesAvailable;
      if n > 0 then
      begin
        // gom vào bộ đệm lớn dần gấp đôi – nối chuỗi từng mẩu là O(n²) với đầu ra dài (ffmpeg -progress, whisper)
        if used + n > Length(Output) then
          SetLength(Output, Max(used + n, 2 * Length(Output) + 4096));
        n := p.Output.Read(Output[used + 1], n);
        if n > 0 then
          Inc(used, n);
      end
      else if p.Running then
        Sleep(15);
      if (TimeoutMs > 0) and p.Running and (GetTickCount64 - t > QWord(TimeoutMs)) then
      begin
        p.Terminate(124);
        SetLength(Output, used);
        Output := Output + LineEnding + 'timeout';
        Break;
      end;
      if (CaptureCancel <> nil) and CaptureCancel^ and p.Running then
      begin
        // diệt cả tiến trình con (VD demucs.cmd / python chạy mô hình) – không để chạy ngầm tiếp sau khi Dừng
        cc := CaptureCancel;
        CaptureCancel := nil;   // RunCapture lồng bên trong không bị cờ huỷ chặn
        try
          KillTree(p.ProcessID);
        finally
          CaptureCancel := cc;
        end;
        p.Terminate(130);
        SetLength(Output, used);
        Output := Output + LineEnding + 'cancelled';
        Exit(-2);
      end;
    until (not p.Running) and (p.Output.NumBytesAvailable = 0);
    SetLength(Output, used);
    Result := p.ExitCode;
  finally
    p.Free;
  end;
end;

function ReplaceFile(const Src, Dst: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := MoveFileExW(PWideChar(UnicodeString(Src)), PWideChar(UnicodeString(Dst)),
    MOVEFILE_REPLACE_EXISTING or $8 {MOVEFILE_WRITE_THROUGH – unit Windows của FPC 3.2 chưa khai});
  {$ELSE}
  Result := FpRename(Src, Dst) = 0;
  {$ENDIF}
end;

function SaveStringsAtomic(SL: TStrings; const FN: string): Boolean;
var
  tmp: string;
  fs: TFileStream;
begin
  Result := False;
  tmp := FN + '.tmp';
  try
    fs := TFileStream.Create(tmp, fmCreate);
    try
      SL.SaveToStream(fs);
      FileFlush(fs.Handle);
    finally
      fs.Free;
    end;
    Result := ReplaceFile(tmp, FN);
  except
    Result := False;
  end;
  if not Result then
    SysUtils.DeleteFile(tmp);
end;

function DotFmt: TFormatSettings;
begin
  Result := DefaultFormatSettings;
  Result.DecimalSeparator := '.';
  Result.ThousandSeparator := ',';
end;

function ExeDir: string;
{$IFDEF WINDOWS}
var
  buf: array[0..MAX_PATH * 4] of WideChar;
  n: DWORD;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  // bản Unicode: thư mục portable có dấu (D:\Công cụ\tMediaKit) không hỏng
  n := GetModuleFileNameW(0, @buf[0], Length(buf));
  if n > 0 then
    Exit(IncludeTrailingPathDelimiter(ExtractFilePath(UTF8Encode(WideString(PWideChar(@buf[0]))))));
  {$ENDIF}
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
end;

function SelfExe: string;
begin
  Result := ExpandFileName(ExeDir + ExtractFileName(ParamStr(0)));   // tên exe là ASCII; thư mục lấy bản Unicode
end;

function CreateExclusive(const FN: string): Boolean;
{$IFDEF WINDOWS}
var
  h: THandle;
begin
  h := CreateFileW(PWideChar(UTF8Decode(FN)), GENERIC_WRITE, 0, nil, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, 0);
  Result := h <> INVALID_HANDLE_VALUE;
  if Result then
    CloseHandle(h);
end;
{$ELSE}
var
  h: cint;
begin
  h := fpOpen(FN, O_WRONLY or O_CREAT or O_EXCL, &644);
  Result := h >= 0;
  if Result then
    fpClose(h);
end;
{$ENDIF}

function PathIsLink(const P: string): Boolean;
{$IFDEF WINDOWS}
var
  at: DWORD;
begin
  at := GetFileAttributesW(PWideChar(UTF8Decode(ExcludeTrailingPathDelimiter(P))));
  Result := (at <> $FFFFFFFF) and ((at and FILE_ATTRIBUTE_REPARSE_POINT) <> 0);   // symlink + junction
end;
{$ELSE}
var
  st: Stat;
begin
  Result := (fpLstat(ExcludeTrailingPathDelimiter(P), st) = 0) and fpS_ISLNK(st.st_mode);
end;
{$ENDIF}

function PathTaken(const P: string): Boolean;
{$IFDEF WINDOWS}
begin
  Result := GetFileAttributesW(PWideChar(UTF8Decode(ExcludeTrailingPathDelimiter(P)))) <> $FFFFFFFF;
end;
{$ELSE}
var
  st: Stat;
begin
  Result := fpLstat(ExcludeTrailingPathDelimiter(P), st) = 0;
end;
{$ENDIF}

{$IFDEF WINDOWS}
function FileIdOf(const P: string; out Info: BY_HANDLE_FILE_INFORMATION): Boolean;
var
  h: THandle;
begin
  Result := False;
  h := CreateFileW(PWideChar(UTF8Decode(P)), 0, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE, nil, OPEN_EXISTING,
    FILE_FLAG_BACKUP_SEMANTICS, 0);
  if h = INVALID_HANDLE_VALUE then
    Exit;
  try
    FillChar(Info, SizeOf(Info), 0);
    Result := GetFileInformationByHandle(h, @Info);
  finally
    CloseHandle(h);
  end;
end;
{$ENDIF}

function SameFileIdentity(const A, B: string): Boolean;
{$IFDEF WINDOWS}
var
  ia, ib: BY_HANDLE_FILE_INFORMATION;
begin
  if SameText(ExpandFileName(A), ExpandFileName(B)) then
    Exit(True);
  if FileIdOf(A, ia) and FileIdOf(B, ib) then
    Exit((ia.dwVolumeSerialNumber = ib.dwVolumeSerialNumber) and (ia.nFileIndexHigh = ib.nFileIndexHigh) and
      (ia.nFileIndexLow = ib.nFileIndexLow));
  Result := False;
end;
{$ELSE}
var
  sa, sb: Stat;
begin
  if ExpandFileName(A) = ExpandFileName(B) then
    Exit(True);
  if (fpStat(A, sa) = 0) and (fpStat(B, sb) = 0) then
    Exit((sa.st_dev = sb.st_dev) and (sa.st_ino = sb.st_ino));
  Result := False;
end;
{$ENDIF}

function ProcessAlive(Pid: Integer): Boolean;
{$IFDEF WINDOWS}
var
  h: THandle;
begin
  Result := False;
  if Pid <= 0 then
    Exit;
  h := OpenProcess(SYNCHRONIZE, False, DWORD(Pid));
  if h = 0 then
    Exit(GetLastError = ERROR_ACCESS_DENIED);   // có mà không mở được (tiến trình của người dùng khác) – coi như còn
  try
    Result := WaitForSingleObject(h, 0) = WAIT_TIMEOUT;
  finally
    CloseHandle(h);
  end;
end;
{$ELSE}
begin
  Result := (Pid > 0) and ((FpKill(Pid, 0) = 0) or (fpGetErrno = ESysEPERM));
end;
{$ENDIF}

var
  GNearSeq: Integer = 0;

function ReserveTempNear(const Dst: string): string;
var
  d, nm, ext: string;
  i: Integer;
begin
  d := ExtractFilePath(ExpandFileName(Dst));
  ext := ExtractFileExt(Dst);
  nm := Copy(ChangeFileExt(ExtractFileName(Dst), ''), 1, 60);
  for i := 1 to 50 do
  begin
    Result := d + '.' + nm + Format('.tmk%x-%d', [GetProcessID, InterLockedIncrement(GNearSeq)]) + ext;   {noi18n}
    if CreateExclusive(Result) then
      Exit;
  end;
  Result := '';
end;

procedure DelTree(const Dir: string);
var
  sr: TSearchRec;
  d: string;
begin
  d := ExcludeTrailingPathDelimiter(Dir);
  if d = '' then
    Exit;
  // chính Dir là liên kết (symlink / junction) → chỉ gỡ liên kết, không xoá nội dung thư mục đích
  if PathIsLink(d) then
  begin
    if not SysUtils.DeleteFile(d) then
      SysUtils.RemoveDir(d);
    Exit;
  end;
  if not DirectoryExists(d) then
    Exit;
  d := IncludeTrailingPathDelimiter(d);
  if FindFirst(d + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      // thư mục thật thì vào trong; liên kết (symlink / junction – Windows: thuộc tính REPARSE_POINT = faSymLink)
      // chỉ gỡ liên kết, không đi theo
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink{%H-}) = 0) and not PathIsLink(d + sr.Name) then
        DelTree(d + sr.Name)
      else if not SysUtils.DeleteFile(d + sr.Name) then
        SysUtils.RemoveDir(d + sr.Name);   // junction / liên kết thư mục Windows gỡ bằng RemoveDir
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
  SysUtils.RemoveDir(d);
end;

{ ───── giải nén an toàn ─────
  TUnZipper ghi theo tên trong ĐẦU MỤC CỤC BỘ (local header, cả trường mở rộng Unicode) – có thể khác tên ở thư mục trung tâm
  mà Examine đọc. OnCreateStream tự dựng đường dẫn ghi từ chính tên đó, kiểm tra lại: nằm trong OutDir, không đi qua liên kết. }
type
  TSafeUz = class
    OutDir: string;          // đã ExpandFileName, có dấu phân cách cuối
    Flat: Boolean;
    CurFile: string;
    procedure CreateStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
    procedure DoneStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
  end;

function ZipNameSafe(const N: string): Boolean;
var
  nm: string;
  parts: TStringArray;
  k: Integer;
begin
  nm := StringReplace(N, '\', '/', [rfReplaceAll]);
  Result := False;
  if (nm = '') or (nm[1] = '/') or (Pos(':', nm) > 0) or (Pos(#0, nm) > 0) then
    Exit;
  parts := nm.Split(['/']);
  for k := 0 to High(parts) do
    if parts[k] = '..' then
      Exit;
  Result := True;
end;

function ZipEntryIsLink(E: TZipFileEntry): Boolean;
begin
  // Unix (OS 3): zipper đã dời 16 bit cao xuống; macOS (19) và loại khác: kiểu file ở 16 bit cao
  Result := E.IsLink or (((E.Attributes shr 16) and $F000) = $A000) or ((E.OS = OS_UNIX) and ((E.Attributes and $F000) = $A000));
end;

procedure TSafeUz.CreateStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
var
  nm, rel, full, cur: string;
  parts: TStringArray;
  k: Integer;
begin
  AStream := nil;
  CurFile := '';
  nm := AItem.DiskFileName;
  if DirectorySeparator <> '/' then
    nm := StringReplace(nm, DirectorySeparator, '/', [rfReplaceAll]);
  if (not ZipNameSafe(nm)) or ((AItem.UTF8DiskFileName <> '') and not ZipNameSafe(AItem.UTF8DiskFileName)) then
    raise Exception.Create('unsafe zip entry: ' + nm);   {noi18n}
  if ZipEntryIsLink(AItem) then
    raise Exception.Create('symlink in zip: ' + nm);   {noi18n}
  nm := StringReplace(nm, '\', '/', [rfReplaceAll]);
  if Flat then
  begin
    rel := Copy(nm, LastDelimiter('/', nm) + 1, MaxInt);
    if rel = '' then
    begin
      if AItem.IsDirectory then
        Exit;               // thư mục: giải nén phẳng thì bỏ qua
      raise Exception.Create('unsafe zip entry: ' + nm);   {noi18n}
    end;
  end
  else
    rel := nm;
  full := ExpandFileName(OutDir + StringReplace(rel, '/', PathDelim, [rfReplaceAll]));
  {$IFDEF WINDOWS}
  if not AnsiStartsText(OutDir, IncludeTrailingPathDelimiter(full)) or SameText(IncludeTrailingPathDelimiter(full), OutDir) then
  {$ELSE}
  if (Copy(IncludeTrailingPathDelimiter(full), 1, Length(OutDir)) <> OutDir) or (IncludeTrailingPathDelimiter(full) = OutDir) then
  {$ENDIF}
    raise Exception.Create('unsafe zip entry: ' + nm);   {noi18n}
  // không đi qua liên kết có sẵn trong OutDir (thư mục con là symlink trỏ ra ngoài)
  parts := Copy(full, Length(OutDir) + 1, MaxInt).Split([PathDelim]);
  cur := ExcludeTrailingPathDelimiter(OutDir);
  for k := 0 to High(parts) do
  begin
    if parts[k] = '' then
      Continue;
    cur := cur + PathDelim + parts[k];
    if PathIsLink(cur) then
      raise Exception.Create('zip entry goes through a link: ' + nm);   {noi18n}
  end;
  if AItem.IsDirectory then
  begin
    ForceDirectories(full);
    Exit;
  end;
  ForceDirectories(ExtractFileDir(full));
  if DirectoryExists(full) then
    raise Exception.Create('unsafe zip entry: ' + nm);   {noi18n}
  AStream := TFileStream.Create(full, fmCreate);
  CurFile := full;
end;

procedure TSafeUz.DoneStream(Sender: TObject; var AStream: TStream; AItem: TFullZipFileEntry);
{$IFDEF UNIX}
var
  mode: LongInt;
{$ENDIF}
begin
  FreeAndNil(AStream);
  if CurFile = '' then
    Exit;
  {$IFDEF UNIX}
  // giữ quyền chạy (ffmpeg / ffprobe của gói macOS) – chỉ bit thực thi, không setuid…
  if AItem.OS = OS_UNIX then mode := AItem.Attributes else mode := AItem.Attributes shr 16;
  if (AItem.OS in [OS_UNIX, OS_OSX]) and ((mode and &111) <> 0) then
    fpChmod(CurFile, &755);
  {$ENDIF}
  try
    FileSetDate(CurFile, DateTimeToFileDate(AItem.DateTime));
  except
  end;
  CurFile := '';
end;

function SafeUnzip(const Zip, OutDir: string; Flat: Boolean; out Err: string): Boolean;
var
  uz: TUnZipper;
  hk: TSafeUz;
  i: Integer;
  nm: string;
begin
  Result := False;
  Err := '';
  uz := TUnZipper.Create;
  hk := TSafeUz.Create;
  try
    try
      uz.FileName := Zip;
      hk.OutDir := IncludeTrailingPathDelimiter(ExpandFileName(OutDir));
      hk.Flat := Flat;
      uz.OutputPath := hk.OutDir;
      uz.Examine;
      // kiểm tra trước theo thư mục trung tâm (zip có mục nguy hiểm → không giải nén gì); tên ở đầu mục cục bộ
      // kiểm tra lại lúc ghi (CreateStream)
      for i := 0 to uz.Entries.Count - 1 do
      begin
        nm := StringReplace(uz.Entries[i].ArchiveFileName, '\', '/', [rfReplaceAll]);
        if not ZipNameSafe(nm) then
        begin
          Err := 'unsafe zip entry: ' + nm;   {noi18n}
          Exit;
        end;
        // liên kết tượng trưng (zip tạo trên Unix) → không theo
        if ZipEntryIsLink(uz.Entries[i]) then
        begin
          Err := 'symlink in zip: ' + nm;   {noi18n}
          Exit;
        end;
      end;
      ForceDirectories(hk.OutDir);
      uz.OnCreateStream := @hk.CreateStream;
      uz.OnDoneStream := @hk.DoneStream;
      uz.UnZipAllFiles;
      Result := True;
    except
      on E: Exception do
        Err := E.Message;
    end;
  finally
    uz.Free;
    hk.Free;
  end;
end;

function IsPortable: boolean;
begin
  // dữ liệu nằm cạnh exe (portable.txt / thư mục data, hoặc thư mục exe ghi được khi cài mới – tGKIT mục 11)
  Result := DataKind = dkPortable;
end;

{$IFDEF WINDOWS}
function CommandLineToArgvW(lpCmdLine: PWideChar; out pNumArgs: Integer): PPWideChar; stdcall; external 'shell32.dll';

var
  GArgs: array of string;
  GArgsOk: Boolean = False;

procedure LoadArgs;
var
  p: PPWideChar;
  n, i: Integer;
begin
  GArgsOk := True;
  p := CommandLineToArgvW(GetCommandLineW, n);
  if p = nil then
    Exit;
  SetLength(GArgs, n);
  for i := 0 to n - 1 do
  begin
    GArgs[i] := UTF8Encode(WideString(p[i]));
    // Explorer gửi ổ đĩa dạng "C:\" – CommandLineToArgvW coi \" là dấu nháy thường → ra C:" ; trả lại C:\
    if (Length(GArgs[i]) >= 2) and (GArgs[i][Length(GArgs[i])] = '"') then
      GArgs[i][Length(GArgs[i])] := '\';
  end;
  LocalFree(HLOCAL(p));
end;
{$ENDIF}

function ArgCount: Integer;
begin
  {$IFDEF WINDOWS}
  if not GArgsOk then
    LoadArgs;
  if Length(GArgs) > 0 then
    Exit(Length(GArgs) - 1);
  {$ENDIF}
  Result := ParamCount;
end;

function Arg(I: Integer): string;
begin
  {$IFDEF WINDOWS}
  if not GArgsOk then
    LoadArgs;
  if Length(GArgs) > 0 then
  begin
    if (I >= 0) and (I < Length(GArgs)) then
      Exit(GArgs[I]);
    Exit('');
  end;
  {$ENDIF}
  Result := ParamStr(I);
end;

function EnvUtf8(const Name: string): string;
begin
  {$IFDEF WINDOWS}
  Result := UTF8Encode(SysUtils.GetEnvironmentVariable(UnicodeString(Name)));
  {$ELSE}
  Result := SysUtils.GetEnvironmentVariable(Name);
  {$ENDIF}
end;

function DirWritable(const Dir: string): Boolean;
var
  fn: string;
  h: THandle;
begin
  Result := False;
  if (Dir = '') or not DirectoryExists(Dir) then
    Exit;
  fn := IncludeTrailingPathDelimiter(Dir) + '.tmk-write-test-' + IntToStr(GetProcessID) + '.tmp';
  h := FileCreate(fn);
  if h = THandle(-1) then
    Exit;
  FileClose(h);
  SysUtils.DeleteFile(fn);
  Result := True;
end;

function SamePrefix(const Path, Prefix: string): Boolean;
var
  a, b: string;
begin
  if Prefix = '' then
    Exit(False);
  a := IncludeTrailingPathDelimiter(Path);
  b := IncludeTrailingPathDelimiter(Prefix);
  {$IFDEF WINDOWS}
  Result := AnsiStartsText(b, a);
  {$ELSE}
  Result := Copy(a, 1, Length(b)) = b;
  {$ENDIF}
end;

function DataDirFor(const E: TDataDirEnv; out Kind: TDataKind): string;
var
  d: string;
  sys: Boolean;
begin
  if E.DataEnv <> '' then
  begin
    Kind := dkEnv;
    Exit(IncludeTrailingPathDelimiter(E.DataEnv));
  end;
  Kind := dkPortable;
  Result := IncludeTrailingPathDelimiter(E.ExeDir) + 'data' + PathDelim;
  if FileExists(IncludeTrailingPathDelimiter(E.ExeDir) + 'portable.txt') or DirectoryExists(Result) then
    Exit;
  Kind := dkStandard;
  if (E.Standard <> '') and DirectoryExists(E.Standard) then
    Exit(IncludeTrailingPathDelimiter(E.Standard));
  Kind := dkLegacy;
  for d in E.Legacy do
    if (d <> '') and DirectoryExists(d) then
      Exit(IncludeTrailingPathDelimiter(d));
  sys := False;
  for d in E.NoWrite do
    if SamePrefix(E.ExeDir, d) then
      sys := True;
  Kind := dkPortable;
  if not sys and DirWritable(E.ExeDir) then
    Exit;
  Kind := dkStandard;
  Result := IncludeTrailingPathDelimiter(E.Standard);
end;

function DataDirEnvNow: TDataDirEnv;
var
  cfg: string;

  procedure Add(var A: TStringArray; const V: string);
  begin
    if V = '' then
      Exit;
    SetLength(A, Length(A) + 1);
    A[High(A)] := V;
  end;

begin
  Result.DataEnv := EnvUtf8('TMK_DATA');
  Result.ExeDir := ExeDir;
  Result.Legacy := nil;
  Result.NoWrite := nil;
  // tên app cố định (không theo tên exe) → tMediaKit.exe và tMediaKit-cli.exe dùng chung dữ liệu
  {$IF defined(WINDOWS)}
  if EnvUtf8('APPDATA') <> '' then
    Result.Standard := IncludeTrailingPathDelimiter(EnvUtf8('APPDATA')) + 'tinsoftware' + PathDelim + AppName + PathDelim
  else
    Result.Standard := IncludeTrailingPathDelimiter(EnvUtf8('LOCALAPPDATA')) + 'tinsoftware' + PathDelim + AppName + PathDelim;
  if EnvUtf8('LOCALAPPDATA') <> '' then
    Add(Result.Legacy, IncludeTrailingPathDelimiter(EnvUtf8('LOCALAPPDATA')) + AppName + PathDelim);
  if EnvUtf8('APPDATA') <> '' then
    Add(Result.Legacy, IncludeTrailingPathDelimiter(EnvUtf8('APPDATA')) + AppName + PathDelim);
  Add(Result.NoWrite, EnvUtf8('ProgramFiles'));
  Add(Result.NoWrite, EnvUtf8('ProgramFiles(x86)'));
  Add(Result.NoWrite, EnvUtf8('ProgramW6432'));
  Add(Result.NoWrite, EnvUtf8('SystemRoot'));
  {$ELSE}
  cfg := EnvUtf8('XDG_CONFIG_HOME');
  if cfg = '' then
    cfg := EnvUtf8('HOME') + '/.config';
  cfg := IncludeTrailingPathDelimiter(cfg);
  Result.Standard := cfg + 'tinsoftware/' + AppName + '/';
  Add(Result.Legacy, cfg + AppName + '/');
  {$IFDEF DARWIN}
  Add(Result.Legacy, EnvUtf8('HOME') + '/Library/Application Support/' + AppName + '/');
  // trong gói .app: không ghi vào gói (hỏng chữ ký, cập nhật thay cả gói)
  if Pos('.app/Contents/', Result.ExeDir) > 0 then
    Add(Result.NoWrite, Result.ExeDir);
  {$ENDIF}
  Add(Result.NoWrite, '/usr/');
  Add(Result.NoWrite, '/bin/');
  Add(Result.NoWrite, '/sbin/');
  Add(Result.NoWrite, '/lib/');
  Add(Result.NoWrite, '/snap/');
  Add(Result.NoWrite, '/nix/');
  Add(Result.NoWrite, '/app/');   // flatpak
  {$ENDIF}
end;

var
  GDataEnv: string = #0;   // TMK_DATA lúc chọn (đổi → chọn lại)
  GDataDir: string = '';
  GDataKind: TDataKind = dkStandard;

procedure PickDataDir;
var
  env: string;
begin
  env := EnvUtf8('TMK_DATA');
  if (GDataDir <> '') and (env = GDataEnv) then
    Exit;
  GDataDir := DataDirFor(DataDirEnvNow, GDataKind);
  GDataEnv := env;
end;

function DataKind: TDataKind;
begin
  PickDataDir;
  Result := GDataKind;
end;

function DataDir: string;
begin
  PickDataDir;
  Result := GDataDir;
  ForceDirectories(Result);
end;

function AppCookiesFile: string;
begin
  Result := DataDir + 'browser-cookies.txt';
end;

function ToolsDir: string;
begin
  Result := DataDir + 'tools' + PathDelim;
  ForceDirectories(Result);
end;

function DefaultOutputDir: string;
var
  home: string;
begin
  {$IFDEF WINDOWS}
  home := EnvUtf8('USERPROFILE');
  Result := IncludeTrailingPathDelimiter(home) + 'Videos' + PathDelim + AppName;
  {$ELSE}
  home := EnvUtf8('HOME');
  {$IFDEF DARWIN}
  Result := home + '/Movies/' + AppName;
  {$ELSE}
  Result := home + '/Videos/' + AppName;
  {$ENDIF}
  {$ENDIF}
end;

function ExeName(const Base: string): string;
begin
  {$IFDEF WINDOWS}
  Result := Base + '.exe';
  {$ELSE}
  Result := Base;
  {$ENDIF}
end;

function DiskFreeOf(const Dir: string; out Total: Int64): Int64;
var
  d: string;
  {$IFDEF WINDOWS}
  avail, tot, fr: QWord;
  w: UnicodeString;
  {$ELSE}
  st: TStatFs;
  {$ENDIF}
begin
  Result := -1;
  Total := 0;
  d := ExcludeTrailingPathDelimiter(ExpandFileName(Dir));
  // thư mục chưa tạo → đi ngược lên thư mục cha có thật
  while (d <> '') and not DirectoryExists(d) and (ExtractFileDir(d) <> d) do
    d := ExtractFileDir(d);
  {$IFDEF WINDOWS}
  w := UnicodeString(IncludeTrailingPathDelimiter(d));
  if GetDiskFreeSpaceExW(PWideChar(w), @avail, @tot, @fr) then
  begin
    Result := Int64(avail);
    Total := Int64(tot);
  end;
  {$ELSE}
  if fpStatFS(PChar(d), @st) = 0 then
  begin
    Result := Int64(st.bavail) * Int64(st.bsize);
    Total := Int64(st.blocks) * Int64(st.bsize);
  end;
  {$ENDIF}
end;

function CurlExe: string;
begin
  Result := FindTool('curl');
  {$IFDEF WINDOWS}
  if Result = '' then
    Result := SysUtils.GetEnvironmentVariable('SystemRoot') + '\System32\curl.exe';
  {$ENDIF}
end;

function FindTool(const Base: string): string;
var
  names: array of string;
  n: string;
begin
  // bản yt-dlp cho macOS tên là yt-dlp_macos
  {$IFDEF DARWIN}
  if Base = 'yt-dlp' then
    names := ['yt-dlp_macos', 'yt-dlp']
  else
  {$ENDIF}
    names := [Base];
  for n in names do
  begin
    Result := ToolsDir + ExeName(n);
    if FileExists(Result) then
      Exit;
    Result := ExeDir + ExeName(n);
    if FileExists(Result) then
      Exit;
    Result := ExeSearch(ExeName(n), SysUtils.GetEnvironmentVariable('PATH'));
    if Result <> '' then
      Exit;
    {$IFDEF DARWIN}
    for Result in ['/opt/homebrew/bin/' + n, '/usr/local/bin/' + n] do
      if FileExists(Result) then
        Exit;
    {$ENDIF}
  end;
  Result := '';
end;

function OSName: string;
begin
  {$IF defined(WINDOWS)}
  Result := 'windows';
  {$ELSEIF defined(DARWIN)}
  Result := 'macos';
  {$ELSE}
  Result := 'linux';
  {$ENDIF}
end;

function NowStamp: string;
begin
  Result := FormatDateTime('yyyy-mm-dd hh:nn:ss', Now);
end;

function SafeFileName(const S: string; MaxLen: Integer): string;
var
  i: Integer;
  c: Char;
begin
  Result := '';
  for i := 1 to Length(S) do
  begin
    c := S[i];
    if c in ['<', '>', ':', '"', '/', '\', '|', '?', '*', #0..#31] then
      Result := Result + '_'
    else
      Result := Result + c;
  end;
  Result := Trim(Result);
  while (Result <> '') and (Result[Length(Result)] in ['.', ' ']) do
    SetLength(Result, Length(Result) - 1);
  // cắt theo ký tự UTF-8 (không cắt giữa một chữ có dấu)
  if Length(Result) > MaxLen * 2 then
  begin
    i := MaxLen * 2;
    while (i > 1) and ((Ord(Result[i + 1]) and $C0) = $80) do
      Dec(i);
    Result := Trim(Copy(Result, 1, i));
  end;
  if Result = '' then
    Result := '_';
end;

function HumanBytes(B: Int64): string;
const
  U: array[0..4] of string = ('B', 'KB', 'MB', 'GB', 'TB');
var
  v: Double;
  i: Integer;
begin
  v := B;
  i := 0;
  while (v >= 1024) and (i < High(U)) do
  begin
    v := v / 1024;
    Inc(i);
  end;
  if i = 0 then
    Result := IntToStr(B) + ' B'
  else if (i >= 3) and (v < 10) then
    Result := FormatFloat('0.00', v) + ' ' + U[i]   // 1.96 GB – không làm tròn thành "2.0 GB" sát ngưỡng
  else
    Result := FormatFloat('0.0', v) + ' ' + U[i];
end;

function HumanDuration(Sec: Int64): string;
begin
  if Sec < 0 then
    Sec := 0;
  if Sec >= 3600 then
    Result := Format('%d:%.2d:%.2d', [Sec div 3600, (Sec div 60) mod 60, Sec mod 60])
  else
    Result := Format('%.2d:%.2d', [Sec div 60, Sec mod 60]);
end;

function FileSizeOf(const FN: string): Int64;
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

var
  GLock: TFileStream = nil;

function AcquireInstanceLock: Boolean;
begin
  Result := GLock <> nil;
  if Result then
    Exit;
  try
    GLock := TFileStream.Create(DataDir + 'running.lock', fmCreate or fmShareExclusive);
    Result := True;
  except
    GLock := nil;
    Result := False;
  end;
end;

procedure ReleaseInstanceLock;
begin
  FreeAndNil(GLock);
end;

procedure RelaunchSelf;
var
  p: TProcess;
begin
  ReleaseInstanceLock;
  p := TProcess.Create(nil);
  try
    p.Executable := SelfExe;
    p.Parameters.Add('--relaunch');
    p.InheritHandles := False;
    p.Options := [];
    try
      p.Execute;
    except
    end;
  finally
    p.Free;
  end;
end;

procedure OpenInShell(const PathOrUrl: string);
var
  o: string;
begin
  {$IFDEF WINDOWS}
  ShellExecuteW(0, 'open', PWideChar(UTF8Decode(PathOrUrl)), nil, nil, SW_SHOWNORMAL);
  {$ELSE}
  {$IFDEF DARWIN}
  RunCapture('open', [PathOrUrl], o, 5000);
  {$ELSE}
  RunCapture('xdg-open', [PathOrUrl], o, 5000);
  {$ENDIF}
  {$ENDIF}
end;

initialization
  // số của ffmpeg / yt-dlp / JSON luôn dùng dấu chấm thập phân – Windows tiếng Việt (dấu phẩy) đọc sai thời lượng, tiến độ…
  DefaultFormatSettings.DecimalSeparator := '.';
  DefaultFormatSettings.ThousandSeparator := ',';
  {$IFDEF WINDOWS}
  SetEnvironmentVariableW('PYTHONIOENCODING', 'utf-8');
  SetEnvironmentVariableW('PYTHONUTF8', '1');
  {$ENDIF}

finalization
  GLock.Free;
end.
