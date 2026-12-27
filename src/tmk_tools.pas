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

implementation

uses
  StrUtils, zipper, tmk_sys, tmk_i18n, tkit_sha256;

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

procedure RemoveDir(const Dir: string);
var
  o: string;
  c: PBoolean;
begin
  c := CaptureCancel;
  CaptureCancel := nil;   // dọn dẹp vẫn chạy cả khi vừa bấm Dừng
  try
    {$IFDEF WINDOWS}
    RunCapture('cmd', ['/c', 'rmdir', '/s', '/q', Dir], o, 30000);
    {$ELSE}
    RunCapture('rm', ['-rf', Dir], o, 30000);
    {$ENDIF}
  finally
    CaptureCancel := c;
  end;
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
              if FileExists(Dest + w) then
                DeleteFile(Dest + w);
              if RenameFile(Dir + s.Name, Dest + w) then
                Inc(found);
            end;
      until FindNext(s) <> 0;
    finally
      FindClose(s);
    end;
  end;

begin
  found := 0;
  tmp := Dest + 'unzip' + PathDelim;
  ForceDirectories(tmp);
  try
    if SafeUnzip(Zip, tmp, False, err) then
      Scan(tmp);
  finally
    RemoveDir(tmp);   // zip hỏng cũng dọn thư mục tạm + file zip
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

function InstallFFmpeg(Log: TToolLog; out Err: string): Boolean;
var
  d: string;
begin
  Err := '';
  if FFmpegReady then
    Exit(True);
  d := ToolsDir;
  ForceDirectories(d);
  {$IF defined(WINDOWS)}
  Result := Fetch('https://github.com/yt-dlp/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl.zip',
    d + 'ffmpeg.zip', Log, Err);
  if Result then
  begin
    if Assigned(Log) then
      Log(_('Đang giải nén ffmpeg…'));
    UnzipPick(d + 'ffmpeg.zip', d, ['ffmpeg.exe', 'ffprobe.exe', 'ffplay.exe']);
    Result := FileExists(d + 'ffmpeg.exe') and FileExists(d + 'ffprobe.exe');
    if not Result then
      Err := _('Không tìm thấy đủ file trong gói tải về.');
  end;
  {$ELSEIF defined(DARWIN)}
  Result := Fetch('https://evermeet.cx/ffmpeg/getrelease/zip', d + 'ffmpeg.zip', Log, Err) and
    (UnzipPick(d + 'ffmpeg.zip', d, ['ffmpeg']) = 1);
  if Result and Fetch('https://evermeet.cx/ffmpeg/getrelease/ffprobe/zip', d + 'ffprobe.zip', Log, Err) then
    UnzipPick(d + 'ffprobe.zip', d, ['ffprobe']);
  if Fetch('https://evermeet.cx/ffmpeg/getrelease/ffplay/zip', d + 'ffplay.zip', Log, Err) then
    UnzipPick(d + 'ffplay.zip', d, ['ffplay']);
  MakeExec(d + 'ffmpeg');
  MakeExec(d + 'ffprobe');
  MakeExec(d + 'ffplay');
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
  Result := Fetch('https://github.com/ggml-org/whisper.cpp/releases/latest/download/whisper-bin-x64.zip', zip, Log, Err);
  if Result then
  begin
    // whisper-cli.exe cần các DLL đi kèm → giải nén cả gói rồi dồn .exe / .dll về tools/whisper/
    RunCapture('tar', ['-xf', zip, '-C', dir], o, 120000);
    DeleteFile(zip);
    if not FileExists(dir + 'whisper-cli.exe') then
      RunCapture('cmd', ['/c', 'for /r "' + dir + '" %f in (*.exe *.dll) do move /y "%f" "' + dir + '" >nul'], o, 60000);   {noi18n}
    if CaptureCancelled then
      RemoveDir(dir);   // Dừng giữa lúc giải nén: exe có mà thiếu DLL → xoá hết để lần sau tải lại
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
  part, o: string;
begin
  Err := '';
  if WhisperModelReady(I) then
    Exit(True);
  ForceDirectories(ModelDir);
  part := WhisperModelPath(I) + '.part';
  if Assigned(Log) then
    Log(Format(_('Đang tải mô hình nhận dạng giọng nói %s (%d MB)…'), [WHISPER_MODELS[I], WHISPER_MB[I]]));
  Result := (RunCapture(CurlExe, ['-L', '--fail', '--retry', '3', '-sS', '-C', '-', '-o', part,
    WHISPER_URL + WHISPER_FILES[I]], o, 0) = 0) and (FileSizeOf(part) > 1024 * 1024);
  if Result then
  begin
    DeleteFile(WhisperModelPath(I));
    Result := RenameFile(part, WhisperModelPath(I));
  end;
  if not Result then
    Err := _('Không tải được mô hình: ') + Trim(o);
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
  o, api, url, dir, zip: string;
  p, q: Integer;
begin
  Err := '';
  Result := False;
  if FluidSynthExe = '' then
  begin
    {$IFDEF WINDOWS}
    // bản mới nhất trên GitHub: chọn gói *win10-x64*.zip
    api := ToolsDir + 'fluidsynth.json';
    ForceDirectories(ToolsDir);
    if not Fetch('https://api.github.com/repos/FluidSynth/fluidsynth/releases/latest', api, Log, Err) then
      Exit;
    with TStringList.Create do
    try
      LoadFromFile(api);
      o := Text;
    finally
      Free;
    end;
    DeleteFile(api);
    url := '';
    p := Pos('win10-x64', o);
    while (p > 0) and (url = '') do
    begin
      q := RPosEx('"browser_download_url"', o, p);
      if q > 0 then
      begin
        // "browser_download_url": "https://…" – có hoặc không có dấu cách sau dấu hai chấm (API GitHub trả JSON định dạng đẹp)
        url := Copy(o, q + 22, MaxInt);
        url := Copy(url, Pos('"', url) + 1, MaxInt);
        url := Copy(url, 1, Pos('"', url) - 1);
        if (Pos('win10-x64', url) = 0) or not AnsiEndsText('.zip', url) then
          url := '';
      end;
      p := PosEx('win10-x64', o, p + 1);
    end;
    if url = '' then
    begin
      Err := _('Không tìm thấy gói FluidSynth cho Windows.');
      Exit;
    end;
    dir := ToolsDir + 'fluidsynth' + PathDelim;
    ForceDirectories(dir);
    zip := dir + 'fluidsynth.zip';
    if not Fetch(url, zip, Log, Err) then
      Exit;
    // fluidsynth.exe cần các DLL đi kèm → giải nén cả gói rồi dồn .exe / .dll về tools/fluidsynth/
    RunCapture('tar', ['-xf', zip, '-C', dir], o, 120000);
    DeleteFile(zip);
    if not FileExists(dir + 'fluidsynth.exe') then
      RunCapture('cmd', ['/c', 'for /r "' + dir + '" %f in (*.exe *.dll) do move /y "%f" "' + dir + '" >nul'], o, 60000);   {noi18n}
    if CaptureCancelled then
      RemoveDir(dir);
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
    if not Fetch('https://github.com/mrbumpy409/GeneralUser-GS/raw/main/GeneralUser-GS.sf2', SoundFontPath + '.part', Log, Err) then
      Exit;
    DeleteFile(SoundFontPath);
    RenameFile(SoundFontPath + '.part', SoundFontPath);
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
