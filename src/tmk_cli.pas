{ tMediaKit – bản dòng lệnh (tMediaKit-cli, và tMediaKit.exe khi có tham số dòng lệnh).
  Không phụ thuộc LCL. Giai đoạn khung: --version, --help, --detect. Lệnh xử lý thật (--process, --karaoke…)
  thêm dần theo PRD, mỗi lệnh có mục kiểm thử trong tests/. }
unit tmk_cli;

{$mode objfpc}{$H+}

interface

{ có tham số dòng lệnh cần chạy kiểu CLI (không mở cửa sổ)? Đường dẫn file trần → không (mở app vào đúng chế độ) }
function IsCliMode: Boolean;
{ chạy lệnh, trả về mã thoát: 0 được · 1 có file không nhận ra · 2 sai tham số }
function RunCli: Integer;

implementation

uses
  SysUtils, StrUtils, tmk_brand, tmk_sys, tmk_i18n, tmk_modes, tmk_karcore, tmk_vidcore, tmk_vidimport, tmk_karproj, tmk_media, tmk_tools, tkit_link, tmk_kitlink;

function KarProject(const Lyr, Audio, Dst: string): Integer;
var
  p: TKarProject;
  meta: TKarMeta;
  err: string;
begin
  p := NewKarProject;
  if not KarLoadEx(Lyr, p.Lines, meta, err) then
  begin
    WriteLn(StdErr, Format(_('Không đọc được lời: %s (%s)'), [Lyr, err]));
    Exit(1);
  end;
  p.Audio := ExpandFileName(Audio);
  p.Duration := Probe(p.Audio).Duration;
  p.Title := meta.Title;
  p.Artist := meta.Artist;
  KarFillTimes(p.Lines, p.Duration);
  if not KarSaveProject(Dst, p) then
  begin
    WriteLn(StdErr, _('Không ghi được: ') + Dst);
    Exit(1);
  end;
  WriteLn(Format(_('%d dòng, nhạc %s giây → %s'), [Length(p.Lines), FormatFloat('0.0', p.Duration, DotFS), Dst]));
  Result := 0;
end;

function KarRender(const Src, Dst: string): Integer;
var
  p: TKarProject;
  err, ass, e, cdg, aud: string;
begin
  // CD+G / gói MP3+G (.zip) → MP4
  e := LowerCase(ExtractFileExt(Src));
  if (e = '.cdg') or (e = '.zip') then
  begin
    if e = '.zip' then
    begin
      if not KarMp3gUnzip(Src, TempName(''), cdg, aud) then
      begin
        WriteLn(StdErr, Format(_('Gói không có file .cdg: %s'), [Src]));
        Exit(1);
      end;
    end
    else
    begin
      cdg := Src;
      aud := KarCdgAudio(Src);
    end;
    if (FFmpegExe = '') or not FFRun(KarCdgArgs(cdg, aud, Dst), err) then
    begin
      WriteLn(StdErr, IfThen(FFmpegExe = '', _('Chưa có ffmpeg.'), err));
      Exit(1);
    end;
    WriteLn(Dst);
    Exit(0);
  end;
  if not KarLoadProject(Src, p, err) then
  begin
    WriteLn(StdErr, Format(_('Không đọc được project: %s (%s)'), [Src, err]));
    Exit(1);
  end;
  if FFmpegExe = '' then
  begin
    WriteLn(StdErr, _('Chưa có ffmpeg.'));
    Exit(1);
  end;
  e := LowerCase(ExtractFileExt(Dst));
  if (e = '.mp3') or (e = '.m4a') or (e = '.wav') or (e = '.flac') then
  begin
    if not FFRun(KarBeatArgs(p, Dst), err) then
    begin
      WriteLn(StdErr, err);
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
        WriteLn(StdErr, err);
        Exit(1);
      end;
    finally
      DeleteFile(ass);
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
    WriteLn(StdErr, Format(_('Không đọc được lời: %s (%s)'), [Src, err]));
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
    WriteLn(StdErr, _('Không ghi được: ') + Dst);
    Exit(1);
  end;
  WriteLn(Format(_('%d dòng, %d dòng có thời gian → %s'), [total, timed, Dst]));
  Result := 0;
end;

function IsCliMode: Boolean;
var
  a: string;
begin
  Result := False;
  if ArgCount < 1 then
    Exit;
  a := Arg(1);
  Result := (a = '--version') or (a = '--help') or (a = '-h') or (a = '--detect') or (a = '--kar-convert') or (a = '--vid-args') or (a = '--kar-project') or (a = '--kar-render') or (a = '--vid-import') or (a = '--vid-render') or (a = '--capabilities') or (a = '--find-app');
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
  WriteLn('  tMediaKit-cli --kar-convert <lời.lrc|ass|ssa|srt|txt|ksc|kar|mid> <kết quả.ass|lrc>');   {noi18n}
  WriteLn('      ', _('đổi lời karaoke: đọc thời gian từng chữ / từng dòng, ghi ASS karaoke 2 dòng hoặc LRC nâng cao'));
  WriteLn('  tMediaKit-cli --kar-project <lời> <nhạc> <project.tmkk>');   {noi18n}
  WriteLn('      ', _('tạo project karaoke từ file lời (có thời gian) và file nhạc'));
  WriteLn('  tMediaKit-cli --kar-render <project.tmkk|bài.cdg|bài.zip> <kết quả.mp4|mp3|m4a|wav>');   {noi18n}
  WriteLn('      ', _('dựng video karaoke (MP4) hoặc xuất beat (âm thanh) bằng ffmpeg'));
  WriteLn('  tMediaKit-cli --vid-import <project.xml|fcpxml|otio|edl|draft_content.json> <kết quả.tmkv>');   {noi18n}
  WriteLn('      ', _('nhập project Premiere / DaVinci (XML), Final Cut (FCPXML), OTIO, EDL, CapCut thành project tVid'));
  WriteLn('  tMediaKit-cli --vid-render <project> <kết quả.mp4|gif|mp3>');   {noi18n}
  WriteLn('      ', _('dựng project tVid (hoặc project nhập được) thành video MP4, GIF hoặc âm thanh MP3'));
  WriteLn('  tMediaKit-cli --vid-args <project.tmkv|edl> <kết quả.mp4>');   {noi18n}
  WriteLn('      ', _('in lệnh ffmpeg mà tVid dùng để xuất project (kiểm tra, chạy trên máy chủ)'));
  WriteLn('  tMediaKit-cli --capabilities');   {noi18n}
  WriteLn('      ', _('khả năng tMediaKit nhận khi app tKit khác gọi (JSON một dòng)'));
  WriteLn('  tMediaKit-cli --find-app <tfa|tnk|tva|tck|tmk>');   {noi18n}
  WriteLn('      ', _('tìm app tKit khác trên máy: đường dẫn, phiên bản, nơi tìm thấy (mã thoát 1 = chưa có)'));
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
      WriteLn(StdErr, Format(_('Không nhập được project: %s (%s)'), [Src, err]))
    else if missing <> '' then
      WriteLn(StdErr, _('Không tìm thấy file nguồn:') + ' ' + StringReplace(Trim(missing), LineEnding, ', ', [rfReplaceAll]));
  end
  else
  begin
    Result := LoadProject(Src, P, err);
    if not Result then
      WriteLn(StdErr, Format(_('Không đọc được project: %s (%s)'), [Src, err]));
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
    WriteLn(StdErr, _('Không ghi được: ') + Dst);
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
  if FFmpegExe = '' then
  begin
    WriteLn(StdErr, _('Chưa có ffmpeg.'));
    Exit(1);
  end;
  ProbeClips(p);
  e := LowerCase(ExtractFileExt(Dst));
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
      WriteLn(StdErr, err);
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
  WriteLn(StdErr, Format(_('%d clip, dài %s giây'), [Length(p.Clips), FormatFloat('0.0', ProjDur(p), DotFS)]));
  Result := 0;
end;

function RunCli: Integer;
var
  i: Integer;
  m: TMode;
  a: string;
begin
  I18nInit('auto');
  KitLinkInit;   // ghi danh tMediaKit (bản dòng lệnh cũng ghi – skill tkit-link mục 3)
  Result := 0;
  a := '';
  if ArgCount >= 1 then
    a := Arg(1);
  if a = '--version' then
    WriteLn(AppName, ' ', AppVersion)
  else if a = '--capabilities' then
    WriteLn(KitCapabilitiesJson('tmk', AppVersion, TMK_CAPS))   {noi18n}
  else if a = '--find-app' then
  begin
    if ArgCount < 2 then
    begin
      WriteLn(StdErr, _('Thiếu khoá app sau --find-app.'));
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
      WriteLn(StdErr, _('Thiếu đường dẫn file sau --detect.'));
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
      WriteLn(StdErr, _('Cần 2 tham số: file lời nguồn và file kết quả.'));
      Exit(2);
    end;
    Result := KarConvert(Arg(2), Arg(3));
  end
  else if (a = '--kar-project') or (a = '--kar-render') then
  begin
    if (a = '--kar-project') and (ArgCount < 4) then
    begin
      WriteLn(StdErr, _('Cần 3 tham số: file lời, file nhạc, file project.'));
      Exit(2);
    end;
    if (a = '--kar-render') and (ArgCount < 3) then
    begin
      WriteLn(StdErr, _('Cần 2 tham số: file project và file kết quả.'));
      Exit(2);
    end;
    if a = '--kar-project' then
      Result := KarProject(Arg(2), Arg(3), Arg(4))
    else
      Result := KarRender(Arg(2), Arg(3));
  end
  else if (a = '--vid-import') or (a = '--vid-render') then
  begin
    if ArgCount < 3 then
    begin
      WriteLn(StdErr, _('Cần 2 tham số: file project và file kết quả.'));
      Exit(2);
    end;
    if a = '--vid-import' then
      Result := VidImport(Arg(2), Arg(3))
    else
      Result := VidRender(Arg(2), Arg(3));
  end
  else if a = '--vid-args' then
  begin
    if ArgCount < 3 then
    begin
      WriteLn(StdErr, _('Cần 2 tham số: file project và file kết quả.'));
      Exit(2);
    end;
    Result := VidArgs(Arg(2), Arg(3));
  end
  else
  begin
    WriteLn(StdErr, Format(_('Không hiểu tham số: %s (xem --help)'), [a]));
    Result := 2;
  end;
end;

end.
