{ tMediaKit – làm việc với media qua ffmpeg (tiến trình riêng): đọc thông tin, lấy khung hình, lấy dạng sóng,
  chạy ffmpeg trong luồng nền có tiến độ (TFFTask), phát thử bằng ffplay. Không phụ thuộc LCL.
  Luồng nền không gọi ngược vào giao diện: giao diện hỏi Pct / Finished theo bộ đếm giờ. }
unit tmk_media;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Process;

type
  TMediaInfo = record
    Ok: Boolean;
    Duration: Double;       // giây
    Width, Height: Integer; // kích thước hiển thị (đã đổi chiều theo Rotation như ffmpeg tự xoay khi giải mã)
    Fps: Double;
    Rotation: Integer;      // góc xoay của video (ma trận hiển thị / thẻ rotate của điện thoại): 0 / 90 / 180 / 270
    HasVideo, HasAudio: Boolean;
  end;

  TPeaks = array of Single;   // 0..1, mỗi phần tử = biên độ lớn nhất của một đoạn

  { TFFTask – chạy một lệnh ffmpeg trong luồng nền; Total (giây) để tính phần trăm từ -progress }

  TFFTask = class(TThread)
  private
    FExe: string;
    FArgs: TStringList;
    FTotal: Double;
    FPct: Double;
    FOk: Boolean;
    FErr: string;
    FTail: TStringList;
    FCancel: Boolean;
    FFinished: Boolean;
    FProc: TObject;
    procedure Line(const S: string);
  protected
    procedure Execute; override;
  public
    { Args KHÔNG gồm tên chương trình; tự thêm -y -hide_banner -nostats -progress pipe:1 }
    constructor Create(const Exe: string; const Args: array of string; TotalSec: Double);
    destructor Destroy; override;
    procedure Cancel;
    property Pct: Double read FPct;            // 0..100
    property Ok: Boolean read FOk;
    property Err: string read FErr;
    property Finished: Boolean read FFinished;
  end;

  { TGrabTask – lấy một khung hình (GrabFrame) trong luồng nền cho khung xem trước: kéo đầu đọc trên dòng thời gian
    không làm đơ cửa sổ khi file nặng (4K HEVC, ổ mạng chậm). Giao diện hỏi Finished theo bộ đếm giờ. }

  TGrabTask = class(TThread)
  private
    FSrc, FVF, FDst, FErr: string;
    FT: Double;
    FMaxW, FMaxH: Integer;
    FOk, FFinished: Boolean;
  protected
    procedure Execute; override;
  public
    Key: string;   // khoá yêu cầu (clip + thời điểm + bộ lọc) – so với yêu cầu mới nhất khi xong
    constructor Create(const Src: string; T: Double; const VF: string; MaxW, MaxH: Integer; const Dst: string);
    property Dst: string read FDst;
    property Ok: Boolean read FOk;
    property Finished: Boolean read FFinished;
  end;

function Probe(const FN: string): TMediaInfo;
{ chạy ffmpeg đồng bộ (việc ngắn: ảnh, khung hình); False + Err (vài dòng cuối) nếu lỗi.
  TimeoutMs > 0: quá thời gian thì dừng ffmpeg (file hỏng / ổ mạng treo không làm treo theo) }
function FFRun(const Args: array of string; out Err: string; TimeoutMs: Integer = 0): Boolean;
{ N dòng cuối (khác rỗng) của đầu ra công cụ – để báo lỗi }
function TailLines(const S: string; N: Integer): string;
{ khung hình tại T giây → PNG, thu vừa MaxW × MaxH (0 = giữ nguyên); VF thêm trước khi thu (có thể '') }
function GrabFrame(const Src: string; T: Double; const VF: string; MaxW, MaxH: Integer; const Dst: string;
  out Err: string): Boolean;
{ dạng sóng: Count đoạn đều nhau trên toàn file (đọc PCM 8 kHz mono) }
function AudioPeaks(const Src: string; Count: Integer; out Peaks: TPeaks; out Err: string): Boolean;
{ đường dẫn dùng trong bộ lọc ffmpeg (ass=…, fontfile=…): C:\a b\x.ass → 'C\:/a b/x.ass' }
function FilterPath(const P: string): string;
{ file tạm không trùng trong DataDir/tmp (Ext gồm dấu chấm) }
function TempName(const Ext: string): string;
procedure DelTree(const Dir: string);
procedure CleanTemp;
{ phát thử bằng ffplay từ T giây (Len > 0: chỉ phát Len giây); NoVideo: chỉ tiếng. Gọi StopPlay để dừng. }
function PlayFile(const FN: string; T, Len: Double; NoVideo: Boolean; out Err: string): Boolean;
{ như PlayFile, thêm bộ lọc âm thanh (VD atempo=0.75 – nghe chậm) và phát lặp lại đoạn đó }
function PlayFileEx(const FN: string; T, Len: Double; NoVideo: Boolean; const AF: string; Loop: Boolean; out Err: string): Boolean;
procedure StopPlay;
function Playing: Boolean;
{ 75.5 → "1:15.5"; 3725 → "1:02:05.0" }
function TimeStr(Sec: Double): string;
{ "1:02:03.5" / "75" / "1:15" → giây; sai → -1 }
function ParseTime(const S: string): Double;
{ số kiểu ffmpeg (dấu chấm thập phân) }
function FNum(V: Double): string;
{ ảnh tổng hợp khung hình (lưới Cols × Rows, mốc thời gian, dòng đầu: tên · thời lượng · độ phân giải): đọc thông tin video,
  ghi dòng đầu ra file tạm HeaderF (người gọi xoá), trả tham số ffmpeg. False + Err khi không phải video đọc được }
function PrepContactSheet(const Src, Dst: string; Cols, Rows: Integer; out Args: TStringArray; out HeaderF, Err: string): Boolean;
{ tên file mới cạnh Src không trùng file có sẵn: "<tên><Suffix>.png", "<tên><Suffix> (1).png"… }
function FreeName(const Src, Suffix, Ext: string): string;

implementation

uses
  Math, StrUtils, tmk_sys, tmk_tools, tmk_i18n, tmk_vidcore;

var
  GPlay: TProcess = nil;
  GTempSeq: Integer = 0;

function FNum(V: Double): string;
begin
  Result := FormatFloat('0.###', V, DotFmt);
end;

function TempName(const Ext: string): string;
var
  d: string;
begin
  d := DataDir + 'tmp' + PathDelim;
  ForceDirectories(d);
  // luồng nền (dạng sóng, hàng loạt) và luồng giao diện cùng gọi – tăng số thứ tự nguyên tử
  Result := d + Format('t%x-%x-%d%s', [GetProcessID, GetTickCount64 and $FFFFFF, InterLockedIncrement(GTempSeq), Ext]);
end;

{ xoá cả cây thư mục (không theo liên kết tượng trưng) }
procedure DelTree(const Dir: string);
var
  sr: TSearchRec;
  d: string;
begin
  d := IncludeTrailingPathDelimiter(Dir);
  if FindFirst(d + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      // thư mục thật thì vào trong; liên kết (symlink / junction) chỉ gỡ liên kết, không đi theo
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink{%H-}) = 0) then
        DelTree(d + sr.Name)
      else if not DeleteFile(d + sr.Name) then
        RemoveDir(d + sr.Name);   // junction Windows gỡ bằng RemoveDir
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  RemoveDir(d);
end;

procedure CleanTemp;
var
  d, mine: string;
  sr: TSearchRec;
begin
  // DataDir/tmp dùng chung với bản dòng lệnh, máy chủ MCP và lệnh nhanh (--quick) đang chạy cùng lúc: chỉ xoá file
  // của chính tiến trình này (tiền tố t<pid>-) hoặc đã cũ hơn 1 ngày (phiên trước bị tắt ngang) – không xoá .ass / .pcm
  // mà tiến trình khác đang dùng
  d := DataDir + 'tmp' + PathDelim;
  mine := Format('t%x-', [GetProcessID]);
  if FindFirst(d + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (Pos(mine, sr.Name) <> 1) and (Now - FileDateToDateTime(sr.Time) < 1) then
        Continue;
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink{%H-}) = 0) then
        DelTree(d + sr.Name)   // thư mục giải nén gói MP3+G, tách giọng… (TempName(''))
      else
        DeleteFile(d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
end;

function TailLines(const S: string; N: Integer): string;
var
  sl: TStringList;
  i: Integer;
begin
  sl := TStringList.Create;
  try
    sl.Text := S;
    Result := '';
    for i := Max(0, sl.Count - N) to sl.Count - 1 do
      if Trim(sl[i]) <> '' then
        Result := Result + Trim(sl[i]) + LineEnding;
    Result := Trim(Result);
  finally
    sl.Free;
  end;
end;

function FFRun(const Args: array of string; out Err: string; TimeoutMs: Integer): Boolean;
var
  a: array of string;
  i: Integer;
  o: string;
begin
  Err := '';
  if FFmpegExe = '' then
  begin
    Err := _('Chưa có ffmpeg.');
    Exit(False);
  end;
  SetLength(a, Length(Args) + 3);
  a[0] := '-y';
  a[1] := '-hide_banner';
  a[2] := '-nostdin';
  for i := 0 to High(Args) do
    a[i + 3] := Args[i];
  Result := RunCapture(FFmpegExe, a, o, TimeoutMs) = 0;
  if not Result then
    Err := TailLines(o, 4);
end;

function ParseRate(const S: string): Double;
var
  p: Integer;
  a, b: Double;
begin
  Result := 0;
  p := Pos('/', S);
  if p > 0 then
  begin
    a := StrToFloatDef(Copy(S, 1, p - 1), 0, DotFmt);
    b := StrToFloatDef(Copy(S, p + 1, MaxInt), 0, DotFmt);
    if b > 0 then
      Result := a / b;
  end
  else
    Result := StrToFloatDef(S, 0, DotFmt);
end;

function Probe(const FN: string): TMediaInfo;
var
  o, k, v, l, kind: string;
  sl: TStringList;
  i, p, rot, nv: Integer;
begin
  Result := Default(TMediaInfo);
  if (FFprobeExe = '') or not FileExists(FN) then
    Exit;
  // video quay dọc trên điện thoại: hình lưu ngang + góc xoay (side data "rotation" / thẻ cũ "rotate");
  // ffprobe đời cũ không biết mục side data → chạy lại không có
  if RunCapture(FFprobeExe, ['-v', 'error', '-show_entries',
    'format=duration:stream=codec_type,width,height,avg_frame_rate:stream_tags=rotate:stream_side_data=rotation',
    '-of', 'default=nw=1', FN], o, 30000) <> 0 then
    if RunCapture(FFprobeExe, ['-v', 'error', '-show_entries',
      'format=duration:stream=codec_type,width,height,avg_frame_rate:stream_tags=rotate', '-of', 'default=nw=1', FN],
      o, 30000) <> 0 then
      Exit;
  nv := 0;
  sl := TStringList.Create;
  try
    sl.Text := o;
    kind := '';
    for i := 0 to sl.Count - 1 do
    begin
      l := Trim(sl[i]);
      p := Pos('=', l);
      if p = 0 then
        Continue;
      k := Copy(l, 1, p - 1);
      v := Copy(l, p + 1, MaxInt);
      if k = 'codec_type' then
      begin
        kind := v;
        if v = 'video' then
        begin
          Result.HasVideo := True;
          Inc(nv);
        end
        else if v = 'audio' then
          Result.HasAudio := True;
      end
      else if (k = 'width') and (kind = 'video') and (Result.Width = 0) then
        Result.Width := StrToIntDef(v, 0)
      else if (k = 'height') and (kind = 'video') and (Result.Height = 0) then
        Result.Height := StrToIntDef(v, 0)
      else if (k = 'avg_frame_rate') and (kind = 'video') and (Result.Fps = 0) then
        Result.Fps := ParseRate(v)
      else if ((k = 'rotation') or (k = 'TAG:rotate')) and (kind = 'video') and (nv = 1) then
      begin
        // chỉ luồng hình đầu tiên (cùng luồng với Width / Height)
        rot := Round(StrToFloatDef(v, 0, DotFmt)) mod 360;
        if rot < 0 then
          Inc(rot, 360);
        Result.Rotation := rot;
      end
      else if k = 'duration' then
        Result.Duration := StrToFloatDef(v, 0, DotFmt);
    end;
  finally
    sl.Free;
  end;
  // ±90°: ffmpeg tự xoay khi giải mã → khung thấy được là dọc
  if (Result.Rotation = 90) or (Result.Rotation = 270) then
  begin
    p := Result.Width;
    Result.Width := Result.Height;
    Result.Height := p;
  end;
  // ảnh tĩnh: ffprobe coi là "video" 1 khung, không có thời lượng
  Result.Ok := Result.HasVideo or Result.HasAudio;
end;

function GrabFrame(const Src: string; T: Double; const VF: string; MaxW, MaxH: Integer; const Dst: string;
  out Err: string): Boolean;
var
  f: string;
begin
  f := VF;
  if (MaxW > 0) and (MaxH > 0) then
  begin
    if f <> '' then
      f := f + ',';
    f := f + Format('scale=w=%d:h=%d:force_original_aspect_ratio=decrease', [MaxW, MaxH]);
  end;
  if f = '' then
    f := 'null';
  // một khung hình: tối đa 30 giây (trước đây không giới hạn – file hỏng / ổ mạng mất kết nối làm treo luôn cửa sổ)
  if T > 0 then
    Result := FFRun(['-ss', FNum(T), '-i', Src, '-frames:v', '1', '-vf', f, Dst], Err, 30000)
  else
    Result := FFRun(['-i', Src, '-frames:v', '1', '-vf', f, Dst], Err, 30000);
  Result := Result and FileExists(Dst);
  if (not Result) and (Err = '') then
    Err := _('Không lấy được khung hình.');
end;

function AudioPeaks(const Src: string; Count: Integer; out Peaks: TPeaks; out Err: string): Boolean;
const
  RATE = 8000;
var
  raw: string;
  fs: TFileStream;
  n, per: Int64;
  i, j, got, k, m: Integer;
  buf: array of SmallInt;
begin
  Peaks := nil;
  Result := False;
  if Count < 1 then
    Count := 1;
  raw := TempName('.pcm');
  try
    if not FFRun(['-i', Src, '-vn', '-ac', '1', '-ar', IntToStr(RATE), '-f', 's16le', '-acodec', 'pcm_s16le', raw], Err) then
      Exit;
    fs := TFileStream.Create(raw, fmOpenRead or fmShareDenyNone);
    try
      n := fs.Size div 2;
      SetLength(Peaks, Count);
      if n = 0 then
        Exit(True);
      per := Max(1, n div Count);
      SetLength(buf, per);
      for i := 0 to Count - 1 do
      begin
        got := Integer(fs.Read(buf[0], per * 2) div 2);
        m := 0;
        for j := 0 to got - 1 do
        begin
          k := Abs(buf[j]);
          if k > m then
            m := k;
        end;
        Peaks[i] := m / 32768;
        if got < per then
          Break;
      end;
      Result := True;
    finally
      fs.Free;
    end;
  finally
    DeleteFile(raw);
  end;
end;

{ đường dẫn trong bộ lọc ffmpeg (subtitles=…, movie=…): thoát 2 tầng – tầng tuỳ chọn (':' và "'") rồi tầng đồ thị lọc
  ('\', "'", ',', ';', '[', ']') – không bọc nháy, nên đường dẫn có dấu nháy đơn (VD C:\Users\O'Brien) vẫn đúng }
function FilterPath(const P: string): string;
begin
  Result := StringReplace(P, '\', '/', [rfReplaceAll]);
  // tầng 2 – tuỳ chọn của bộ lọc
  Result := StringReplace(Result, ':', '\:', [rfReplaceAll]);
  Result := StringReplace(Result, '''', '\''', [rfReplaceAll]);
  // tầng 1 – đồ thị lọc
  Result := StringReplace(Result, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '''', '\''', [rfReplaceAll]);
  Result := StringReplace(Result, ',', '\,', [rfReplaceAll]);
  Result := StringReplace(Result, ';', '\;', [rfReplaceAll]);
  Result := StringReplace(Result, '[', '\[', [rfReplaceAll]);
  Result := StringReplace(Result, ']', '\]', [rfReplaceAll]);
end;

function PlayFile(const FN: string; T, Len: Double; NoVideo: Boolean; out Err: string): Boolean;
begin
  Result := PlayFileEx(FN, T, Len, NoVideo, '', False, Err);
end;

function PlayFileEx(const FN: string; T, Len: Double; NoVideo: Boolean; const AF: string; Loop: Boolean; out Err: string): Boolean;
var
  exe: string;
begin
  Err := '';
  StopPlay;
  exe := FFplayExe;
  if exe = '' then
  begin
    Err := _('Chưa có ffplay (đi kèm ffmpeg) để phát thử.');
    Exit(False);
  end;
  GPlay := TProcess.Create(nil);
  GPlay.Executable := exe;
  if Loop then
  begin
    GPlay.Parameters.Add('-loop');
    GPlay.Parameters.Add('0');
  end
  else
    GPlay.Parameters.Add('-autoexit');
  if AF <> '' then
  begin
    GPlay.Parameters.Add('-af');
    GPlay.Parameters.Add(AF);
  end;
  GPlay.Parameters.Add('-hide_banner');
  GPlay.Parameters.Add('-loglevel');
  GPlay.Parameters.Add('error');
  if NoVideo then
    GPlay.Parameters.Add('-nodisp')
  else
  begin
    GPlay.Parameters.Add('-x');
    GPlay.Parameters.Add('960');
    GPlay.Parameters.Add('-window_title');
    GPlay.Parameters.Add('tMediaKit');   {noi18n}
  end;
  if T > 0 then
  begin
    GPlay.Parameters.Add('-ss');
    GPlay.Parameters.Add(FNum(T));
  end;
  if Len > 0 then
  begin
    GPlay.Parameters.Add('-t');
    GPlay.Parameters.Add(FNum(Len));
  end;
  GPlay.Parameters.Add(FN);
  GPlay.Options := [poNoConsole];
  try
    GPlay.Execute;
    Result := True;
  except
    on E: Exception do
    begin
      Err := E.Message;
      FreeAndNil(GPlay);
      Result := False;
    end;
  end;
end;

procedure StopPlay;
begin
  if GPlay = nil then
    Exit;
  if GPlay.Running then
    GPlay.Terminate(0);
  FreeAndNil(GPlay);
end;

function Playing: Boolean;
begin
  Result := (GPlay <> nil) and GPlay.Running;
end;

function TimeStr(Sec: Double): string;
var
  h, m: Integer;
  s: Double;
begin
  if Sec < 0 then
    Sec := 0;
  h := Trunc(Sec) div 3600;
  m := (Trunc(Sec) div 60) mod 60;
  s := Sec - h * 3600 - m * 60;
  if h > 0 then
    Result := Format('%d:%.2d:%s', [h, m, FormatFloat('00.0', s, DotFmt)])
  else
    Result := Format('%d:%s', [m, FormatFloat('00.0', s, DotFmt)]);
end;

function ParseTime(const S: string): Double;
var
  t: string;
  i, n: Integer;
  v: Double;
begin
  Result := -1;
  t := Trim(StringReplace(S, ',', '.', [rfReplaceAll]));
  if t = '' then
    Exit;
  n := WordCount(t, [':']);
  if (n > 3) or (Pos('::', t) > 0) or (t[1] = ':') or (t[Length(t)] = ':') then
    Exit;
  Result := 0;
  for i := 1 to n do
  begin
    v := StrToFloatDef(Trim(ExtractWord(i, t, [':'])), -1, DotFmt);
    if v < 0 then
      Exit(-1);
    Result := Result * 60 + v;
  end;
end;

{ TGrabTask }

constructor TGrabTask.Create(const Src: string; T: Double; const VF: string; MaxW, MaxH: Integer; const Dst: string);
begin
  FSrc := Src;
  FT := T;
  FVF := VF;
  FMaxW := MaxW;
  FMaxH := MaxH;
  FDst := Dst;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TGrabTask.Execute;
begin
  try
    FOk := GrabFrame(FSrc, FT, FVF, FMaxW, FMaxH, FDst, FErr);
  except
    on E: Exception do
    begin
      FOk := False;
      FErr := E.Message;
    end;
  end;
  FFinished := True;
end;

{ TFFTask }

constructor TFFTask.Create(const Exe: string; const Args: array of string; TotalSec: Double);
var
  a: string;
begin
  FExe := Exe;
  FArgs := TStringList.Create;
  FArgs.Add('-y');
  FArgs.Add('-hide_banner');
  FArgs.Add('-nostdin');
  FArgs.Add('-nostats');
  FArgs.Add('-progress');
  FArgs.Add('pipe:1');
  for a in Args do
    FArgs.Add(a);
  FTotal := TotalSec;
  FTail := TStringList.Create;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TFFTask.Destroy;
begin
  FArgs.Free;
  FTail.Free;
  inherited Destroy;
end;

procedure TFFTask.Cancel;
begin
  FCancel := True;
end;

procedure TFFTask.Line(const S: string);
var
  v: Double;
begin
  if AnsiStartsStr('out_time_us=', S) or AnsiStartsStr('out_time_ms=', S) then
  begin
    // cả hai khoá đều tính bằng micro giây (out_time_ms ghi nhầm tên từ lâu)
    v := StrToFloatDef(Copy(S, Pos('=', S) + 1, MaxInt), 0, DotFmt) / 1000000;
    if FTotal > 0 then
      FPct := EnsureRange(v / FTotal * 100, 0, 99.9);
  end
  else if (Pos('=', S) = 0) or (Pos(' ', S) > 0) then
  begin
    FTail.Add(S);
    while FTail.Count > 6 do
      FTail.Delete(0);
  end;
end;

procedure TFFTask.Execute;
var
  p: TLineProcess;
begin
  FOk := False;
  if FExe = '' then
  begin
    FErr := _('Chưa có ffmpeg.');
    FFinished := True;
    Exit;
  end;
  p := TLineProcess.Create(FExe, FArgs);
  FProc := p;
  try
    p.OnLine := @Line;
    try
      p.Start;
      while p.Pump do
      begin
        if FCancel then
        begin
          p.Stop(1500);
          Break;
        end;
        Sleep(40);
      end;
      FOk := (not FCancel) and (p.ExitCode = 0);
      if FCancel then
        FErr := _('Đã dừng.')
      else if not FOk then
        FErr := Trim(FTail.Text);
    except
      on E: Exception do
        FErr := E.Message;
    end;
  finally
    FProc := nil;
    p.Free;
  end;
  if FOk then
    FPct := 100;
  FFinished := True;
end;

function FreeName(const Src, Suffix, Ext: string): string;
var
  base: string;
  n: Integer;
begin
  base := ChangeFileExt(Src, '') + Suffix;
  Result := base + Ext;
  n := 1;
  while FileExists(Result) and (n < 1000) do
  begin
    Result := base + ' (' + IntToStr(n) + ')' + Ext;
    Inc(n);
  end;
end;

function PrepContactSheet(const Src, Dst: string; Cols, Rows: Integer; out Args: TStringArray; out HeaderF, Err: string): Boolean;
var
  m: TMediaInfo;
  fnt, hdr: string;
  sl: TStringList;
  sz: Int64;
begin
  Result := False;
  Args := nil;
  HeaderF := '';
  Err := '';
  m := Probe(Src);
  if not m.Ok or not m.HasVideo or (m.Duration <= 0) then
  begin
    Err := _('Không đọc được hình của video này.');
    Exit;
  end;
  fnt := SheetFontFile;
  if fnt <> '' then
  begin
    sz := FileSizeOf(Src);
    hdr := ExtractFileName(Src) + '   ·   ' + HmsStr(m.Duration) + '   ·   ' + Format('%d × %d', [m.Width, m.Height]);   {noi18n}
    if m.Fps > 0 then
      hdr := hdr + '   ·   ' + FormatFloat('0.##', m.Fps, DotFmt) + ' fps';   {noi18n}
    if sz > 0 then
      hdr := hdr + '   ·   ' + FormatFloat('0.0', sz / 1048576, DotFmt) + ' MB';   {noi18n}
    HeaderF := TempName('.txt');
    sl := TStringList.Create;
    try
      sl.Text := hdr;
      sl.WriteBOM := False;
      try
        sl.SaveToFile(HeaderF);
      except
        HeaderF := '';
      end;
    finally
      sl.Free;
    end;
  end;
  if fnt <> '' then
    fnt := FilterPath(fnt);
  if HeaderF <> '' then
    Args := ContactSheetArgs(Src, Dst, fnt, FilterPath(HeaderF), m.Duration, m.Width, m.Height, Cols, Rows)
  else
    Args := ContactSheetArgs(Src, Dst, fnt, '', m.Duration, m.Width, m.Height, Cols, Rows);
  Result := True;
end;


finalization
  StopPlay;

end.
