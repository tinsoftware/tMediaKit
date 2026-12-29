{ tMediaKit – bản dòng lệnh (tMediaKit-cli, và tMediaKit.exe khi có tham số dòng lệnh).
  Không phụ thuộc LCL. Giai đoạn khung: --version, --help, --detect. Lệnh xử lý thật (--process, --karaoke…)
  thêm dần theo PRD, mỗi lệnh có mục kiểm thử trong tests/. }
unit tmk_cli;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

{ có tham số dòng lệnh cần chạy kiểu CLI (không mở cửa sổ)? Đường dẫn file trần → không (mở app vào đúng chế độ) }
function IsCliMode: Boolean;
{ chạy lệnh, trả về mã thoát: 0 được · 1 có file không nhận ra · 2 sai tham số }
function RunCli: Integer;

{ lỗi của lệnh dòng lệnh: in ra stderr và giữ câu cuối trong LastCliErr (máy chủ MCP trả lại cho trợ lý AI) }
procedure CliErr(const Msg: string);
{ các lệnh xử lý – mã thoát 0 = được; MCP gọi lại (stdout đã đổi sang stderr) }
function KarProject(const Lyr, Audio, Dst: string): Integer;
function KarRender(const Src, Dst: string; TwoTracks: Boolean = False): Integer;
{ chuẩn hóa lời tiếng Việt (VnNormalize) của một file chữ (txt / lrc / ass / srt…) → file mới UTF-8 }
function KarNormalize(const Src, Dst: string): Integer;
function KarConvert(const Src, Dst: string): Integer;
function VidImport(const Src, Dst: string): Integer;
function VidRender(const Src, Dst: string): Integer;

{ exe dòng lệnh ghi vào cấu hình trợ lý AI: tMediaKit-cli cạnh app nếu có, không thì chính exe đang chạy }
function McpCliExe: string;
{ args thêm sau --mcp khi cài vào trợ lý AI: giới hạn thư mục (--mcp-roots) lần cài bằng dòng lệnh gần nhất – lưu ở
  DataDir/mcp-roots.txt để nút Thêm / sửa trong Cài đặt và Di chuyển… không làm mất giới hạn }
function McpExtraArgs: TStringArray;
{ --mcp-clients / --mcp-install <tên|all> / --mcp-uninstall <tên|all> (skill tkit-link mục 7a) }
function RunMcpClientsCli(const Cmd, Target, Roots: string): Integer;

var
  LastCliErr: string = '';

implementation

uses
  Classes, StrUtils, Math, tmk_brand, tmk_sys, tmk_i18n, tmk_modes, tmk_karcore, tmk_vidcore, tmk_vidimport, tmk_karproj, tmk_media, tmk_tools, tkit_link, tmk_kitlink, tmk_mcp, tmk_mcpclients, tmk_xmenu, tmk_license, tmk_privacy, tmk_vnenc, tkit_browser;

procedure CliErr(const Msg: string);
begin
  LastCliErr := Msg;
  WriteLn(StdErr, Msg);
end;

function KarProject(const Lyr, Audio, Dst: string): Integer;
var
  p: TKarProject;
  meta: TKarMeta;
  err: string;
begin
  p := NewKarProject;
  if not KarLoadEx(Lyr, p.Lines, meta, err) then
  begin
    CliErr(Format(_('Không đọc được lời: %s (%s)'), [Lyr, KarErrText(err)]));
    Exit(1);
  end;
  p.Audio := ExpandFileName(Audio);
  p.Duration := Probe(p.Audio).Duration;
  p.Title := meta.Title;
  p.Artist := meta.Artist;
  KarFillTimes(p.Lines, p.Duration);
  if not KarSaveProject(Dst, p) then
  begin
    CliErr(_('Không ghi được: ') + Dst);
    Exit(1);
  end;
  WriteLn(Format(_('%d dòng, nhạc %s giây → %s'), [Length(p.Lines), FormatFloat('0.0', p.Duration, DotFS), Dst]));
  Result := 0;
end;

function KarRender(const Src, Dst: string; TwoTracks: Boolean): Integer;
var
  p: TKarProject;
  err, ass, e, cdg, aud, tmpDir: string;
  ok: Boolean;
begin
  tmpDir := '';
  // CD+G / gói MP3+G (.zip) → MP4
  e := LowerCase(ExtractFileExt(Src));
  if (e = '.cdg') or (e = '.zip') then
  begin
    if e = '.zip' then
    begin
      if not KarMp3gUnzip(Src, TempName(''), cdg, aud) then
      begin
        CliErr(Format(_('Gói không có file .cdg: %s'), [Src]));
        Exit(1);
      end;
      // bản dòng lệnh chạy một lần: dọn thư mục giải nén ngay khi dựng xong (hoặc lỗi)
      tmpDir := ExtractFilePath(cdg);
    end
    else
    begin
      cdg := Src;
      aud := KarCdgAudio(Src);
    end;
    ok := (FFmpegExe <> '') and FFRun(KarCdgArgs(cdg, aud, Dst), err);
    if tmpDir <> '' then
      DelTree(tmpDir);
    if not ok then
    begin
      CliErr(IfThen(FFmpegExe = '', _('Chưa có ffmpeg.'), err));
      Exit(1);
    end;
    WriteLn(Dst);
    Exit(0);
  end;
  if not KarLoadProject(Src, p, err) then
  begin
    CliErr(Format(_('Không đọc được project: %s (%s)'), [Src, err]));
    Exit(1);
  end;
  if FFmpegExe = '' then
  begin
    CliErr(_('Chưa có ffmpeg.'));
    Exit(1);
  end;
  if TwoTracks then
    p.TwoTracks := True;
  e := LowerCase(ExtractFileExt(Dst));
  if (e = '.mp3') or (e = '.m4a') or (e = '.wav') or (e = '.flac') then
  begin
    if not FFRun(KarBeatArgs(p, Dst), err) then
    begin
      CliErr(err);
      Exit(1);
    end;
  end
  else
  begin
    ass := TempName('.ass');
    KarWriteAss(p, ass);
    try
      if not FFRun(KarRenderArgs(p, Dst, ass, '', 0, 0, False), err) then
      begin
        CliErr(err);
        Exit(1);
      end;
    finally
      DeleteFile(ass);
    end;
  end;
  WriteLn(Dst);
  Result := 0;
end;

function KarNormalize(const Src, Dst: string): Integer;
var
  fs: TFileStream;
  b: RawByteString;
  t: string;
begin
  try
    fs := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
    try
      SetLength(b, fs.Size);
      if fs.Size > 0 then
        fs.ReadBuffer(b[1], fs.Size);
    finally
      fs.Free;
    end;
    if Copy(b, 1, 3) = #$EF#$BB#$BF then
      Delete(b, 1, 3);
    t := VnNormalize(VnDecode(b));
    fs := TFileStream.Create(Dst, fmCreate);
    try
      if t <> '' then
        fs.WriteBuffer(t[1], Length(t));
    finally
      fs.Free;
    end;
  except
    on E: Exception do
    begin
      CliErr(E.Message);
      Exit(1);
    end;
  end;
  WriteLn(Dst);
  Result := 0;
end;

function KarConvert(const Src, Dst: string): Integer;
var
  L: TKarLines;
  err: string;
  timed, total: Integer;
  ok: Boolean;
begin
  if not KarLoad(Src, L, err) then
  begin
    CliErr(Format(_('Không đọc được lời: %s (%s)'), [Src, KarErrText(err)]));
    Exit(1);
  end;
  KarFillTimes(L, 0);
  timed := KarTimedCount(L, total);
  if LowerCase(ExtractFileExt(Dst)) = '.lrc' then
    ok := KarSaveLrc(Dst, L)
  else
    ok := KarSaveAss(Dst, L, KarDefaultStyle);
  if not ok then
  begin
    CliErr(_('Không ghi được: ') + Dst);
    Exit(1);
  end;
  WriteLn(Format(_('%d dòng, %d dòng có thời gian → %s'), [total, timed, Dst]));
  Result := 0;
end;

function McpCliExe: string;
var
  d: string;
begin
  d := ExtractFilePath(SelfExe);
  Result := d + 'tMediaKit-cli' + ExtractFileExt(SelfExe);   {noi18n}
  if not FileExists(Result) then
    Result := SelfExe;
end;

function McpRootsFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'mcp-roots.txt';
end;

function McpExtraArgs: TStringArray;
var
  sl: TStringList;
begin
  Result := nil;
  if not FileExists(McpRootsFile) then
    Exit;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(McpRootsFile);
    except
      Exit;
    end;
    if Trim(sl.Text) <> '' then
      Result := ['--mcp-roots', Trim(sl.Text)];   {noi18n}
  finally
    sl.Free;
  end;
end;

procedure SaveMcpRoots(const Roots: string);
var
  sl: TStringList;
begin
  if Roots = '' then
  begin
    DeleteFile(McpRootsFile);
    Exit;
  end;
  sl := TStringList.Create;
  try
    sl.Text := Roots;
    try
      sl.SaveToFile(McpRootsFile);
    except
    end;
  finally
    sl.Free;
  end;
end;

function RunMcpClientsCli(const Cmd, Target, Roots: string): Integer;
var
  v, msg: string;
  i: Integer;
  st: TMcpClientState;
  remove, ok, any: Boolean;
  extra: array of string;
begin
  Result := 0;
  if Cmd = '--mcp-clients' then
  begin
    for i := 0 to High(MCP_CLIENTS) do
    begin
      st := McpClientState(i);
      WriteLn(Format('%-16s %-20s %s', [MCP_CLIENTS[i].Key, MCP_CLIENTS[i].Name,
        IfThen(st.Broken, _('cấu hình lỗi / đặt sai chỗ – chạy --mcp-install để sửa'), IfThen(st.Configured, _('đã thêm'),
        IfThen(st.Installed, _('có trên máy – chưa thêm'), _('không thấy trên máy'))))]));
      if st.Installed or st.Configured then
        for v in st.Files do
          WriteLn('                 ' + v);
    end;
    Exit(0);
  end;
  remove := Cmd = '--mcp-uninstall';
  if not remove then
    SaveMcpRoots(Roots);   // lần cài này quyết định giới hạn thư mục; giao diện dùng lại khi Thêm / sửa
  extra := nil;
  if Roots <> '' then
  begin
    SetLength(extra, 2);
    extra[0] := '--mcp-roots';   {noi18n}
    extra[1] := Roots;
  end;
  any := False;
  for i := 0 to High(MCP_CLIENTS) do
  begin
    if SameText(Target, 'all') then
    begin
      st := McpClientState(i);
      if not (st.Installed or (remove and st.Configured)) then
        Continue;
    end
    else if not SameText(Target, MCP_CLIENTS[i].Key) then
      Continue;
    any := True;
    if remove then
      ok := McpClientUninstall(i, msg)
    else
      ok := McpClientInstall(i, McpCliExe, extra, msg);
    WriteLn(MCP_CLIENTS[i].Name + ': ' + IfThen(ok, IfThen(remove, _('đã gỡ'), _('đã thêm')), _('lỗi')));
    if msg <> '' then
      WriteLn('  ' + StringReplace(msg, LineEnding, LineEnding + '  ', [rfReplaceAll]));
    if not ok then
      Result := 1;
  end;
  if not any then
  begin
    CliErr(_('Lỗi: cần tên trợ lý AI hoặc all – xem --mcp-clients'));
    Exit(2);
  end;
  if not remove then
    WriteLn(_('Thoát hẳn trợ lý AI (Claude Desktop: chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại để nhận máy chủ MCP.'));
end;

function IsCliMode: Boolean;
var
  a: string;
begin
  Result := False;
  if ArgCount < 1 then
    Exit;
  a := Arg(1);
  Result := (a = '--version') or (a = '--help') or (a = '-h') or (a = '--detect') or (a = '--kar-convert') or (a = '--vid-args') or (a = '--kar-project') or (a = '--kar-render') or (a = '--kar-normalize') or (a = '--vid-import') or (a = '--vid-render') or (a = '--capabilities') or (a = '--find-app') or (a = '--data-dir') or
    (a = '--mcp') or (a = '--mcp-config') or (a = '--mcp-clients') or (a = '--mcp-install') or (a = '--mcp-uninstall') or (a = '--explorer-menu') or
    (a = '--privacy-scan') or (a = '--privacy-clean') or (a = '--contact-sheet') or
    (a = '--browser-status') or (a = '--browser-install') or (a = '--browser-uninstall');
end;

procedure Usage;
begin
  WriteLn(AppName, ' ', AppVersion, ' – ', _(AppTagline));
  WriteLn;
  WriteLn(_('Cách dùng:'));
  WriteLn('  tMediaKit-cli --version');   {noi18n}
  WriteLn('  tMediaKit-cli --help');      {noi18n}
  WriteLn('  tMediaKit-cli --detect <file> [file…]');   {noi18n}
  WriteLn('      ', _('in chế độ hợp với từng file (tvid / tkar / taud / tpix); mã thoát 1 nếu có file không nhận ra'));
  WriteLn('  tMediaKit-cli --privacy-scan <file>');   {noi18n}
  WriteLn('  tMediaKit-cli --privacy-clean <file> [out] [--overwrite]');   {noi18n}
  WriteLn('      ', _('tìm / xóa vị trí GPS, ngày giờ, đời máy, tác giả trong ảnh, video, audio – ghi bản sạch, không nén lại'));
  WriteLn('  tMediaKit-cli --kar-convert <lời.lrc|ass|ssa|srt|txt|ksc|kar|mid> <kết quả.ass|lrc>');   {noi18n}
  WriteLn('      ', _('đổi lời karaoke: đọc thời gian từng chữ / từng dòng, ghi ASS karaoke 2 dòng hoặc LRC nâng cao'));
  WriteLn('  tMediaKit-cli --kar-project <lời> <nhạc> <project.tmkk>');   {noi18n}
  WriteLn('      ', _('tạo project karaoke từ file lời (có thời gian) và file nhạc'));
  WriteLn('  tMediaKit-cli --kar-render <project.tmkk|bài.cdg|bài.zip> <kết quả.mp4|mp3|m4a|wav> [--two-tracks]');   {noi18n}
  WriteLn('      ', _('dựng video karaoke (MP4) hoặc xuất beat (âm thanh) bằng ffmpeg'));
  WriteLn('      ', _('--two-tracks: MP4 hai rãnh tiếng – Beat (mặc định) và Có lời, chọn rãnh trong trình phát'));
  WriteLn('  tMediaKit-cli --kar-normalize <lời vào> <lời ra>');   {noi18n}
  WriteLn('      ', _('chuẩn hóa lời tiếng Việt: dựng sẵn chữ có dấu, dấu thanh kiểu mới (hòa, khỏe, thủy), gộp khoảng trắng'));
  WriteLn('  tMediaKit-cli --vid-import <project.xml|fcpxml|otio|edl|draft_content.json> <kết quả.tmkv>');   {noi18n}
  WriteLn('      ', _('nhập project Premiere / DaVinci (XML), Final Cut (FCPXML), OTIO, EDL, CapCut thành project tVid'));
  WriteLn('  tMediaKit-cli --vid-render <project> <kết quả.mp4|gif|mp3>');   {noi18n}
  WriteLn('      ', _('dựng project tVid (hoặc project nhập được) thành video MP4, GIF hoặc âm thanh MP3'));
  WriteLn('  tMediaKit-cli --vid-args <project.tmkv|edl> <kết quả.mp4>');   {noi18n}
  WriteLn('      ', _('in lệnh ffmpeg mà tVid dùng để xuất project (kiểm tra, chạy trên máy chủ)'));
  WriteLn('  tMediaKit-cli --contact-sheet <video> [ảnh.png] [--grid 3x3|4x4|5x5]');   {noi18n}
  WriteLn('      ', _('ảnh tổng hợp khung hình: lưới khung hình cách đều có mốc thời gian, dòng đầu ghi tên, thời lượng, độ phân giải'));
  WriteLn('  tMediaKit-cli --data-dir');   {noi18n}
  WriteLn('      ', _('in thư mục dữ liệu đang dùng (cấu hình, công cụ đã tải) và kiểu: env / portable / standard / legacy'));
  WriteLn('  tMediaKit-cli --capabilities');   {noi18n}
  WriteLn('      ', _('khả năng tMediaKit nhận khi app tKit khác gọi (JSON một dòng)'));
  WriteLn('  tMediaKit-cli --find-app <tfa|tnk|tva|tck|tdk|tcc|tmk>');   {noi18n}
  WriteLn('      ', _('tìm app tKit khác trên máy: đường dẫn, phiên bản, nơi tìm thấy (mã thoát 1 = chưa có)'));
  WriteLn('  tMediaKit-cli --mcp [--mcp-roots <thư mục;…>]');   {noi18n}
  WriteLn('      ', _('máy chủ MCP qua stdio cho trợ lý AI (trợ lý AI tự chạy – không chạy tay); chỉ tạo file mới, không ghi đè, không xoá'));
  WriteLn('  tMediaKit-cli --mcp-clients');   {noi18n}
  WriteLn('      ', _('liệt kê trợ lý AI trên máy (Claude Desktop, Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI, VS Code, Cline, Codex, LM Studio)'));
  WriteLn('  tMediaKit-cli --mcp-install <tên|all> [--mcp-roots <thư mục;…>]');   {noi18n}
  WriteLn('      ', _('tự thêm tmediakit vào cấu hình trợ lý AI (sao lưu tệp cũ)'));
  WriteLn('  tMediaKit-cli --mcp-uninstall <tên|all>');   {noi18n}
  WriteLn('      ', _('gỡ tmediakit khỏi cấu hình trợ lý AI'));
  WriteLn('  tMediaKit-cli --explorer-menu on|off [--off <mã lệnh,…>]');   {noi18n}
  WriteLn('      ', _('bật / tắt menu chuột phải tMediaKit trong Explorer (Windows, không cần quyền quản trị); --off tắt từng lệnh: 01open, 02tvid, 03tkar, 04taud, 05tpix, 06quick, 07info'));
  WriteLn('  tMediaKit-cli --browser-status | --browser-install [chrome,edge,…] | --browser-uninstall [ds]');   {noi18n}
  WriteLn('      ', _('kết nối / gỡ extension trình duyệt tKit tinsoftware (Chrome, Edge, Chromium, Brave, Cốc Cốc, Firefox) – chỉ cho người dùng hiện tại'));
  WriteLn('  tMediaKit-cli --mcp-config');   {noi18n}
  WriteLn('      ', _('in đoạn cấu hình mcpServers để dán vào trợ lý AI'));
  WriteLn;
  WriteLn(_('Mở file bằng giao diện: tMediaKit <file> – app tự chọn đúng chế độ.'));
end;

{ project tVid (.tmkv) hoặc project nhập được (XML, FCPXML, OTIO, EDL, CapCut) }
function LoadAnyVid(const Src: string; out P: TVidProject): Boolean;
var
  err, missing, notes: string;
begin
  if IsImportable(Src) then
  begin
    Result := ImportProject(Src, 25, P, missing, notes, err);
    if not Result then
      CliErr(Format(_('Không nhập được project: %s (%s)'), [Src, err]))
    else if missing <> '' then
      CliErr(_('Không tìm thấy file nguồn:') + ' ' + StringReplace(Trim(missing), LineEnding, ', ', [rfReplaceAll]));
  end
  else
  begin
    Result := LoadProject(Src, P, err);
    if not Result then
      CliErr(Format(_('Không đọc được project: %s (%s)'), [Src, err]));
  end;
end;

procedure ProbeClips(var P: TVidProject);
var
  i: Integer;
  m: TMediaInfo;
begin
  if FFmpegExe = '' then
    Exit;
  for i := 0 to High(P.Clips) do
    if (not P.Clips[i].IsImage) and FileExists(P.Clips[i].Src) then
    begin
      m := Probe(P.Clips[i].Src);
      P.Clips[i].HasAudio := m.HasAudio;
      P.Clips[i].SrcDur := m.Duration;
    end;
end;

function VidImport(const Src, Dst: string): Integer;
var
  p: TVidProject;
begin
  if not LoadAnyVid(Src, p) then
    Exit(1);
  ProbeClips(p);
  if not SaveProject(Dst, p) then
  begin
    CliErr(_('Không ghi được: ') + Dst);
    Exit(1);
  end;
  WriteLn(Format(_('%d clip, %d lớp phủ, %d âm thanh, %d chữ, dài %s giây → %s'), [Length(p.Clips), Length(p.Overlays),
    Length(p.Audios), Length(p.Texts), FormatFloat('0.0', ProjDur(p), DotFS), Dst]));
  Result := 0;
end;

function VidRender(const Src, Dst: string): Integer;
var
  p: TVidProject;
  e, ass, err: string;
  fmt: TExportFmt;
  w, h: Integer;
begin
  if not LoadAnyVid(Src, p) then
    Exit(1);
  if Length(p.Clips) = 0 then
  begin
    CliErr(_('Project chưa có clip nào (cần ít nhất một video hoặc ảnh).'));
    Exit(1);
  end;
  if FFmpegExe = '' then
  begin
    CliErr(_('Chưa có ffmpeg.'));
    Exit(1);
  end;
  ProbeClips(p);
  e := LowerCase(ExtractFileExt(Dst));
  // PRO: xuất 2K / 4K (bản miễn phí tới 1080p) – cũng áp dụng cho trợ lý AI (MCP)
  if (p.Res > 1080) and (e <> '.mp3') and (e <> '.m4a') and (e <> '.wav') and not ProActive then
  begin
    CliErr(Format(_('%s là tính năng PRO.'), [_('Xuất video 2K / 4K')]) + ' ' + ProUnlockHint);
    Exit(1);
  end;
  if e = '.gif' then fmt := efGif
  else if (e = '.mp3') or (e = '.m4a') or (e = '.wav') then fmt := efMp3
  else fmt := efMp4;
  ass := '';
  if (fmt <> efMp3) and ((Length(p.Texts) > 0) or (Length(p.Subs) > 0)) then
  begin
    OutSizeRes(p.Aspect, p.Res, False, w, h);
    ass := TempName('.ass');
    SaveTextsAss(ass, p, w, h);
  end;
  try
    if ass <> '' then
      e := FilterPath(ass)
    else
      e := '';
    if not FFRun(ExportArgsEx(p, Dst, e, '', False, False, fmt, 0, 0), err) then
    begin
      CliErr(err);
      Exit(1);
    end;
  finally
    if ass <> '' then
      DeleteFile(ass);
  end;
  WriteLn(Dst);
  Result := 0;
end;

function VidArgs(const Src, Dst: string): Integer;
var
  p: TVidProject;
  a: TStringArray;
  i: Integer;
begin
  if not LoadAnyVid(Src, p) then
    Exit(1);
  a := ExportArgs(p, Dst, '', '', False, False, False, 0, 0);
  Write('ffmpeg');   {noi18n}
  for i := 0 to High(a) do
    Write(' "', a[i], '"');
  WriteLn;
  CliErr(Format(_('%d clip, dài %s giây'), [Length(p.Clips), FormatFloat('0.0', ProjDur(p), DotFS)]));
  Result := 0;
end;

function ContactSheet(const Src, Dst, Grid: string): Integer;
var
  a: TStringArray;
  hdr, err, outF: string;
  c, r: Integer;
begin
  if not FileExists(Src) then
  begin
    CliErr(_('Không tìm thấy file:') + ' ' + Src);
    Exit(1);
  end;
  if FFmpegExe = '' then
  begin
    CliErr(_('Chưa có ffmpeg.'));
    Exit(1);
  end;
  // "4x4" / "4×4" / "4"
  c := StrToIntDef(Copy(Grid, 1, 1), 4);
  r := StrToIntDef(Copy(Grid, Length(Grid), 1), c);
  c := EnsureRange(c, 2, 6);
  r := EnsureRange(r, 2, 6);
  outF := Dst;
  if outF = '' then
    outF := FreeName(Src, '_sheet', '.png');   {noi18n}
  if not PrepContactSheet(Src, outF, c, r, a, hdr, err) then
  begin
    CliErr(err);
    Exit(1);
  end;
  try
    if not FFRun(a, err) then
    begin
      CliErr(err);
      Exit(1);
    end;
  finally
    if hdr <> '' then
      DeleteFile(hdr);
  end;
  WriteLn(outF);
  Result := 0;
end;

{ giá trị sau một cờ (VD --mcp-roots <ds>) – '' nếu không có }
function OptValue(const Flag: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to ArgCount - 1 do
    if Arg(i) = Flag then
      Exit(Arg(i + 1));
end;

function OptFlag(const Flag: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 2 to ArgCount do
    if Arg(i) = Flag then
      Exit(True);
end;

{ extension trình duyệt tKit tinsoftware (skill tkit-link mục 7d): --browser-status · --browser-install [chrome,edge,…] ·
  --browser-uninstall [ds] – không ghi danh sách = mọi trình duyệt có trên máy }
function CmdBrowser(const A: string): Integer;
var
  b: TKitBrowser;
  st: TKitBrowserState;
  lst, m: string;
  ok: Boolean;
begin
  Result := 0;
  lst := '';
  if (A <> '--browser-status') and (ArgCount >= 2) then
    lst := LowerCase(Arg(2));
  if (lst <> '') and (lst[1] = '-') then
    lst := '';
  for b := Low(TKitBrowser) to High(TKitBrowser) do
  begin
    st := KitBrowserState('tmk', b);   {noi18n}
    if A = '--browser-status' then
    begin
      WriteLn(Format('%-15s %s', [KIT_BROWSER_NAMES[b], IfThen(not st.Present, _('không có'), IfThen(st.Registered, _('đã kết nối'), _('chưa kết nối')))]));   {noi18n}
      if st.Registered then
        WriteLn('                ' + st.Detail);   {noi18n}
      Continue;
    end;
    // không ghi danh sách → mọi trình duyệt có trên máy; có danh sách → đúng các trình duyệt đó (kể cả chưa thấy thư mục)
    if lst = '' then
    begin
      if not st.Present then
        Continue;
    end
    else if Pos(LowerCase(StringReplace(StringReplace(KIT_BROWSER_NAMES[b], 'Google ', '', []), 'Microsoft ', '', [])), lst) = 0 then   {noi18n}
      Continue;
    if A = '--browser-install' then
      ok := KitBrowserInstall('tmk', McpCliExe, b, m)   {noi18n}
    else
      ok := KitBrowserUninstall('tmk', b, m);   {noi18n}
    WriteLn(m);
    if not ok then
      Result := 1;
  end;
end;

function RunCli: Integer;
var
  i: Integer;
  m: TMode;
  a, f, dst, err: string;
begin
  I18nInit('auto');
  KitLinkInit;   // ghi danh tMediaKit (bản dòng lệnh cũng ghi – skill tkit-link mục 3)
  Result := 0;
  a := '';
  if ArgCount >= 1 then
    a := Arg(1);
  if a = '--mcp' then
  begin
    McpOpt.Roots := OptValue('--mcp-roots');
    Exit(McpRunStdio);
  end
  else if a = '--mcp-config' then
  begin
    WriteLn(McpConfigSnippet(McpCliExe));
    WriteLn;
    WriteLn(_('Dán vào cấu hình MCP của trợ lý AI: Claude Desktop – claude_desktop_config.json (Settings › Developer › Edit Config);'));
    WriteLn(_('Claude Code – lệnh: claude mcp add --scope user tmediakit -- "<đường dẫn cli>" --mcp; VS Code – .vscode/mcp.json ("servers").'));
  end
  else if (a = '--mcp-clients') or (a = '--mcp-install') or (a = '--mcp-uninstall') then
  begin
    if (a <> '--mcp-clients') and (ArgCount < 2) then
    begin
      CliErr(_('Lỗi: cần tên trợ lý AI hoặc all – xem --mcp-clients'));
      Exit(2);
    end;
    if a = '--mcp-clients' then
      Exit(RunMcpClientsCli(a, '', ''));
    Exit(RunMcpClientsCli(a, Arg(2), OptValue('--mcp-roots')));
  end
  else if a = '--explorer-menu' then
  begin
    if not XMenuSupported then
    begin
      CliErr(_('Menu chuột phải chỉ có trên Windows.'));
      Exit(1);
    end;
    if (ArgCount < 2) or ((Arg(2) <> 'on') and (Arg(2) <> 'off')) then
    begin
      CliErr(_('Cần on hoặc off sau --explorer-menu.'));
      Exit(2);
    end;
    if Arg(2) = 'off' then
    begin
      XMenuRemove;
      WriteLn(_('Đã gỡ menu chuột phải tMediaKit.'));
    end
    else
    begin
      if OptValue('--off') <> '' then
        SetXMenuOff(OptValue('--off'));
      if not XMenuInstall(XMenuOff) then
      begin
        CliErr(_('Không ghi được menu chuột phải vào registry.'));
        Exit(1);
      end;
      WriteLn(Format(_('Đã thêm menu chuột phải "%s".'), [XMenuTitle]));
    end;
  end
  else if (a = '--browser-status') or (a = '--browser-install') or (a = '--browser-uninstall') then
    Exit(CmdBrowser(a))
  else if a = '--version' then
    WriteLn(AppName, ' ', AppVersion)
  else if a = '--data-dir' then
    // dòng 1: đường dẫn (script dùng được), dòng 2: kiểu (tGKIT mục 11)
    WriteLn(DataDir, LineEnding, DATA_KIND_KEYS[DataKind])
  else if a = '--capabilities' then
    WriteLn(KitCapabilitiesJson('tmk', AppVersion, TMK_CAPS))   {noi18n}
  else if a = '--find-app' then
  begin
    if ArgCount < 2 then
    begin
      CliErr(_('Thiếu khoá app sau --find-app.'));
      Exit(2);
    end;
    WriteLn(KitFindAppText(Arg(2), Result));
  end
  else if (a = '--help') or (a = '-h') or (a = '') then
    Usage
  else if a = '--detect' then
  begin
    if ArgCount < 2 then
    begin
      CliErr(_('Thiếu đường dẫn file sau --detect.'));
      Exit(2);
    end;
    for i := 2 to ArgCount do
      if ModeOfFile(Arg(i), m) then
        WriteLn(MODE_KEYS[m], #9, Arg(i))
      else
      begin
        WriteLn('unknown', #9, Arg(i));   {noi18n}
        Result := 1;
      end;
  end
  else if a = '--kar-convert' then
  begin
    if ArgCount < 3 then
    begin
      CliErr(_('Cần 2 tham số: file lời nguồn và file kết quả.'));
      Exit(2);
    end;
    Result := KarConvert(Arg(2), Arg(3));
  end
  else if (a = '--kar-project') or (a = '--kar-render') then
  begin
    if (a = '--kar-project') and (ArgCount < 4) then
    begin
      CliErr(_('Cần 3 tham số: file lời, file nhạc, file project.'));
      Exit(2);
    end;
    if (a = '--kar-render') and (ArgCount < 3) then
    begin
      CliErr(_('Cần 2 tham số: file project và file kết quả.'));
      Exit(2);
    end;
    if a = '--kar-project' then
      Result := KarProject(Arg(2), Arg(3), Arg(4))
    else
      Result := KarRender(Arg(2), Arg(3), OptFlag('--two-tracks'));
  end
  else if a = '--kar-normalize' then
  begin
    if ArgCount < 3 then
    begin
      CliErr(_('Cần 2 tham số: file lời nguồn và file kết quả.'));
      Exit(2);
    end;
    Result := KarNormalize(Arg(2), Arg(3));
  end
  else if (a = '--vid-import') or (a = '--vid-render') then
  begin
    if ArgCount < 3 then
    begin
      CliErr(_('Cần 2 tham số: file project và file kết quả.'));
      Exit(2);
    end;
    if a = '--vid-import' then
      Result := VidImport(Arg(2), Arg(3))
    else
      Result := VidRender(Arg(2), Arg(3));
  end
  else if (a = '--privacy-scan') or (a = '--privacy-clean') then
  begin
    if ArgCount < 2 then
    begin
      CliErr(_('Thiếu đường dẫn file.'));
      Exit(2);
    end;
    if a = '--privacy-scan' then
    begin
      f := PrivacyScan(Arg(2), err);
      if err <> '' then
      begin
        CliErr(err);
        Result := 1;
      end
      else if f = '' then
        WriteLn(_('Không thấy dữ liệu riêng tư đáng chú ý.'))
      else
        Write(f);
    end
    else
    begin
      dst := '';
      if (ArgCount >= 3) and (Arg(3) <> '--overwrite') then
        dst := Arg(3);
      // file kết quả đã có → lỗi, trừ khi --overwrite (không bao giờ ghi vào chính file gốc)
      if PrivacyCleanFile(Arg(2), dst, OptFlag('--overwrite'), f, err) then
      begin
        if f <> '' then
          Write(f);
        WriteLn(dst);
      end
      else
      begin
        CliErr(err);
        Result := 1;
      end;
    end;
  end
  else if a = '--contact-sheet' then
  begin
    if ArgCount < 2 then
    begin
      CliErr(_('Thiếu đường dẫn video sau --contact-sheet.'));
      Exit(2);
    end;
    if (ArgCount >= 3) and (Arg(3) <> '--grid') then
      Result := ContactSheet(Arg(2), Arg(3), OptValue('--grid'))
    else
      Result := ContactSheet(Arg(2), '', OptValue('--grid'));
  end
  else if a = '--vid-args' then
  begin
    if ArgCount < 3 then
    begin
      CliErr(_('Cần 2 tham số: file project và file kết quả.'));
      Exit(2);
    end;
    Result := VidArgs(Arg(2), Arg(3));
  end
  else
  begin
    CliErr(Format(_('Không hiểu tham số: %s (xem --help)'), [a]));
    Result := 2;
  end;
end;

end.
