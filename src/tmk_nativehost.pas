{ tMediaKit – chương trình nhận của extension trình duyệt "tKit tinsoftware" (Native Messaging, tkit_browser).
  Trình duyệt chạy tMediaKit-cli với tham số chrome-extension://… (Firefox: <tệp khai báo> tkit@tinsoftware.net)
  → NativeHostRun. Lệnh tmk.* CHỈ mở bản giao diện với tham số có sẵn (skill tkit-link mục 5: `"<file>" [--mode …]`,
  `--mode …` không file) – không đọc nội dung, không sửa / xoá tệp ở đây.
  Hợp đồng: PROTOCOL.md (repo tinsoftware/tKit-extension) · quy tắc chung: skill tkit-link mục 7d. Không LCL. }
unit tmk_nativehost;

{$mode objfpc}{$H+}

interface

const
  { trang tkit.open nhận = 4 chế độ (bản giao diện nhận `--page tvid|tkar|taud|tpix` như `--mode`, không cần file) }
  TMK_PAGES: array[0..3] of string = ('tvid', 'tkar', 'taud', 'tpix');

{ chạy vòng phục vụ tới khi trình duyệt đóng cổng nối }
procedure NativeHostRun;

{ "file:///C:/Nh%E1%BA%A1c/a.mp3" → "C:\Nhạc\a.mp3" · "file://srv/share/a.mp4" → "\\srv\share\a.mp4" (Win = True);
  Win = False: "file:///home/u/a%20b.mp3" → "/home/u/a b.mp3". Không phải URL file → '' }
function FileUrlToPath(const Url: string; Win: Boolean): string;
{ chữ extension gửi (đường dẫn Windows / UNC / URL file, có thể kèm ngoặc kép) → đường dẫn của máy này ('' = không phải đường dẫn) }
function ValueToPath(const V: string): string;

implementation

uses
  Classes, SysUtils, StrUtils, IniFiles, fpjson, tkit_link, tkit_browser, tmk_brand, tmk_i18n, tmk_sys, tmk_modes,
  tmk_recent, tmk_kitlink, tmk_license, tmk_update;

{ ---------------------------------------------------------------- tiện ích }

{ Cài đặt › Chung › Ngôn ngữ (settings.ini [app] lang) – đọc thẳng tệp, tmk_settings có LCL }
function CfgLangNoLcl: string;
var
  ini: TIniFile;
begin
  Result := 'auto';
  try
    ini := TIniFile.Create(IncludeTrailingPathDelimiter(DataDir) + 'settings.ini');
    try
      Result := ini.ReadString('app', 'lang', 'auto');   {noi18n}
    finally
      ini.Free;
    end;
  except
    Result := 'auto';
  end;
  if (Result <> 'vi') and (Result <> 'en') then
    Result := 'auto';
end;

{ chữ theo ngôn ngữ extension gửi (vi / en), không thì theo cài đặt app }
procedure UseLang;
var
  l: string;
begin
  l := KitNativeLang;
  if (l <> 'vi') and (l <> 'en') then
    l := CfgLangNoLcl;
  I18nInit(l);
end;

function ModeLabel(M: TMode): string;
begin
  Result := MODE_NAMES[M] + ' · ' + ModeTitle(M);
end;

function HexVal(C: Char): Integer;
begin
  case C of
    '0'..'9': Result := Ord(C) - Ord('0');
    'a'..'f': Result := Ord(C) - Ord('a') + 10;
    'A'..'F': Result := Ord(C) - Ord('A') + 10;
  else
    Result := -1;
  end;
end;

{ %XX → byte (UTF-8 giữ nguyên dạng byte); "+" không đổi (URL file) }
function PercentDecode(const S: string): string;
var
  i, h, l: Integer;
begin
  Result := '';
  i := 1;
  while i <= Length(S) do
  begin
    if (S[i] = '%') and (i + 2 <= Length(S)) then
    begin
      h := HexVal(S[i + 1]);
      l := HexVal(S[i + 2]);
      if (h >= 0) and (l >= 0) then
      begin
        Result := Result + Chr(h * 16 + l);
        Inc(i, 3);
        Continue;
      end;
    end;
    Result := Result + S[i];
    Inc(i);
  end;
end;

function FileUrlToPath(const Url: string; Win: Boolean): string;
var
  s, host: string;
  p: Integer;
begin
  Result := '';
  s := Trim(Url);
  if not AnsiStartsText('file:', s) then
    Exit;
  Delete(s, 1, 5);
  p := Pos('#', s);
  if p > 0 then
    s := Copy(s, 1, p - 1);
  p := Pos('?', s);
  if p > 0 then
    s := Copy(s, 1, p - 1);
  if Copy(s, 1, 2) = '//' then
  begin
    Delete(s, 1, 2);
    p := Pos('/', s);
    if p = 0 then
    begin
      host := s;
      s := '/';
    end
    else
    begin
      host := Copy(s, 1, p - 1);
      s := Copy(s, p, MaxInt);
    end;
    if (host <> '') and not SameText(host, 'localhost') then
      s := '//' + host + s;   // file://máy/chia sẻ/… = đường dẫn UNC
  end;
  s := PercentDecode(s);
  // "/C:/…" hoặc "/C|/…" (kiểu cũ) → "C:/…"
  if (Length(s) >= 3) and (s[1] = '/') and (s[2] in ['A'..'Z', 'a'..'z']) and (s[3] in [':', '|']) then
  begin
    Delete(s, 1, 1);
    s[2] := ':';
  end;
  if Win then
  begin
    s := StringReplace(s, '/', '\', [rfReplaceAll]);
    if (Length(s) = 2) and (s[2] = ':') then
      s := s + '\';
  end;
  Result := s;
end;

function ValueToPath(const V: string): string;
var
  s: string;
begin
  Result := '';
  s := Trim(V);
  // chữ chọn trên trang hay có ngoặc kép / ngoặc nhọn quanh đường dẫn
  while (Length(s) >= 2) and (((s[1] = '"') and (s[Length(s)] = '"')) or ((s[1] = '''') and (s[Length(s)] = '''')) or
    ((s[1] = '<') and (s[Length(s)] = '>'))) do
    s := Trim(Copy(s, 2, Length(s) - 2));
  if s = '' then
    Exit;
  if AnsiStartsText('file:', s) then
    Exit(FileUrlToPath(s, {$IFDEF WINDOWS}True{$ELSE}False{$ENDIF}));
  if Pos('://', s) > 0 then
    Exit;   // http(s)://… – không phải tệp trên máy
  {$IFDEF WINDOWS}
  if (Length(s) >= 3) and (s[2] = ':') then
    s := StringReplace(s, '/', '\', [rfReplaceAll]);
  if (Length(s) >= 2) and (s[1] = '/') and (s[2] = '/') then
    s := StringReplace(s, '/', '\', [rfReplaceAll]);   // //máy/chia-sẻ/… → UNC
  {$ENDIF}
  Result := s;
end;

{ đường dẫn tuyệt đối trên ổ đĩa của chính máy này: Windows "X:\…"; Unix "/…". Từ chối đường dẫn mạng (\\máy\…, //máy/…,
  file://máy/…), đường dẫn thiết bị (\\?\…, \\.\…), luồng NTFS phụ ("a.mp3:x"), đường dẫn tương đối và chữ bắt đầu bằng "-"
  (bị hiểu là tham số dòng lệnh). Trang web chọn được đường dẫn → không cho trỏ app tới máy chủ lạ (lộ thông tin đăng nhập
  Windows khi chạm tới \\máy\…) – kiểm tra TRƯỚC mọi thao tác đọc đĩa (FileExists) }
function LocalAbsPath(const P: string): Boolean;
begin
  Result := False;
  if (P = '') or (P[1] = '-') or (Pos(#0, P) > 0) then
    Exit;
  {$IFDEF WINDOWS}
  if (Length(P) < 3) or not (P[1] in ['A'..'Z', 'a'..'z']) or (P[2] <> ':') or not (P[3] in ['\', '/']) then
    Exit;
  if Pos(':', Copy(P, 3, MaxInt)) > 0 then
    Exit;
  {$ELSE}
  if (P[1] <> '/') or (Copy(P, 1, 2) = '//') then
    Exit;
  {$ENDIF}
  Result := True;
end;

{ mở bản giao diện tMediaKit với tham số (đã KitQuote) }
function LaunchGui(const Args: array of string; out ErrCode, ErrMsg: string): Boolean;
var
  f: TKitFound;
begin
  Result := False;
  f := KitFind('tmk');
  {$IFDEF TMK_CONSOLE}
  // bản dòng lệnh không mở được cửa sổ – thiếu tMediaKit.exe bên cạnh thì báo
  if f.Ok and SameText(ExpandFileName(f.Path), SelfExe) then
    f.Ok := False;
  {$ENDIF}
  if not f.Ok then
  begin
    ErrCode := 'not_found';
    ErrMsg := _('Không thấy bản giao diện tMediaKit trên máy này (tMediaKit.exe cạnh tMediaKit-cli.exe).');
    Exit;
  end;
  Result := KitNativeLaunch(f, Args);   // tkit_browser: tách khỏi Job của trình duyệt (Windows)
  if not Result then
  begin
    ErrCode := 'internal';
    ErrMsg := _('Không mở được tMediaKit.');
  end;
end;

{ ---------------------------------------------------------------- lệnh }

{ tmk.open (value, mode?) – mở tệp media trong tMediaKit (app chọn chế độ theo đuôi tệp, hoặc chế độ được chỉ định) }
function DoOpen(P: TJSONObject; out ErrCode, ErrMsg: string): TJSONData;
var
  v, path, mk: string;
  m, forced: TMode;
  hasMode: Boolean;
  r: TJSONObject;
begin
  Result := nil;
  v := P.Get('value', '');
  path := ValueToPath(v);
  if path = '' then
  begin
    ErrCode := 'bad_params';
    if Trim(v) = '' then
      ErrMsg := _('Chưa có đường dẫn tệp media.')
    else
      ErrMsg := Format(_('"%s" không phải đường dẫn tệp trên máy này (C:\…, /home/… hoặc file:///…).'), [Trim(v)]);
    Exit;
  end;
  if not LocalAbsPath(path) then
  begin
    ErrCode := 'bad_params';
    ErrMsg := Format(_('Chỉ mở được tệp trên ổ đĩa của máy này (C:\…, /home/… hoặc file:///…) – không mở đường dẫn mạng, đường dẫn thiết bị hay đường dẫn tương đối: %s'),
      [path]);
    Exit;
  end;
  mk := LowerCase(Trim(P.Get('mode', '')));
  hasMode := mk <> '';
  forced := mdVid;
  if hasMode and not ModeOfKey(mk, forced) then
  begin
    ErrCode := 'bad_params';
    ErrMsg := 'mode: ' + mk + ' (tvid | tkar | taud | tpix)';   {noi18n}
    Exit;
  end;
  if DirectoryExists(path) then
  begin
    ErrCode := 'bad_params';
    ErrMsg := Format(_('%s là thư mục – chọn một tệp video, nhạc, lời karaoke hoặc ảnh.'), [path]);
    Exit;
  end;
  if not FileExists(path) then
  begin
    ErrCode := 'not_found';
    ErrMsg := Format(_('Không thấy tệp %s (đã xoá, ổ / máy chủ chưa kết nối hoặc không có quyền).'), [path]);
    Exit;
  end;
  if not ModeOfFile(path, m) then
  begin
    ErrCode := 'bad_params';
    ErrMsg := Format(_('tMediaKit không mở được loại tệp này (%s).'), [ExtractFileExt(path)]);
    Exit;
  end;
  if hasMode then
    m := forced;
  if hasMode then
  begin
    if not LaunchGui([KitQuote(path), '--mode', MODE_KEYS[m]], ErrCode, ErrMsg) then
      Exit;
  end
  else if not LaunchGui([KitQuote(path)], ErrCode, ErrMsg) then
    Exit;
  r := KitResult('tMediaKit – ' + ExtractFileName(path), _('Đã mở trong tMediaKit') + ' · ' + ModeLabel(m), 'ok');
  KitResultRow(r, _('Tệp'), path);
  KitResultRow(r, _('Chế độ'), ModeLabel(m));
  KitResultText(r, _('tMediaKit đang chạy thì tệp mở trong cửa sổ đang mở. Mọi chỉnh sửa / xuất làm trong cửa sổ tMediaKit – tệp gốc không bị sửa.'));
  Result := r;
end;

{ nút popup "Mở tMediaKit" – Trang chính (4 chế độ + Mở gần đây) }
function DoHome(out ErrCode, ErrMsg: string): TJSONData;
var
  r: TJSONObject;
  m: TMode;
begin
  Result := nil;
  if not LaunchGui([], ErrCode, ErrMsg) then
    Exit;
  r := KitResult('tMediaKit', _('Đã mở tMediaKit'), 'ok');
  for m := Low(TMode) to High(TMode) do
    KitResultButton(r, ModeLabel(m), 'tkit.open', TJSONObject.Create(['page', MODE_KEYS[m]]));
  Result := r;
end;

{ popup: tệp mở gần nhất (danh sách Mở gần đây – chỉ đọc recent.txt, không mở tệp) }
function DoStatus: TJSONData;
var
  lines: TJSONArray;
  rec: TRecentItems;
begin
  lines := TJSONArray.Create;
  rec := RecentList;
  if Length(rec) > 0 then
    lines.Add(TJSONObject.Create(['icon', 'clock', 'level', 'info',
      'text', Format(_('Mở gần đây: %s · %s'), [ExtractFileName(rec[0].Path), MODE_NAMES[rec[0].Mode]])]))
  else
    lines.Add(TJSONObject.Create(['icon', 'film', 'level', 'info', 'text', _('Chưa mở tệp nào gần đây.')]));
  Result := TJSONObject.Create(['lines', lines, 'badge', '']);
end;

procedure Hello(H: TJSONObject);
var
  pg, ac: TJSONArray;
  m: TMode;
  latest: string;
begin
  UseLang;
  pg := TJSONArray.Create;
  for m := Low(TMode) to High(TMode) do
    pg.Add(TJSONObject.Create(['id', MODE_KEYS[m], 'label', ModeLabel(m)]));
  H.Add('pages', pg);
  ac := TJSONArray.Create;
  ac.Add(KitAction('tmk.open', _('Mở trong tMediaKit'), 'film', 'selection,link,page', 'path', 'action'));
  ac.Add(KitAction('tmk.home', _('Mở tMediaKit'), 'external-link', 'popup', 'any', 'action'));
  H.Add('actions', ac);
  H.Add('pro', ProState in [psTrial, psLicensed]);
  latest := UpdLatestKnown;
  H.Add('update', IfThen(KitCompareVersions(latest, AppVersion) > 0, latest, ''));
  H.Add('page', AppPageUrl);
end;

function Handler(const Method: string; Params: TJSONObject; out ErrCode, ErrMsg: string): TJSONData;
begin
  UseLang;
  ErrCode := '';
  ErrMsg := '';
  if Method = 'tmk.open' then
    Result := DoOpen(Params, ErrCode, ErrMsg)
  else if Method = 'tmk.home' then
    Result := DoHome(ErrCode, ErrMsg)
  else if Method = 'tkit.status' then
    Result := DoStatus
  else
  begin
    Result := nil;
    ErrCode := 'unknown_method';
  end;
end;

procedure NativeHostRun;
begin
  UseLang;
  KitLinkInit;   // nối dịch / ghi danh – tkit.open & tmk.* cần KitFind('tmk')
  KitNativeHostRun('tmk', AppVersion, TMK_CAPS, TMK_PAGES, @Hello, @Handler);
end;

end.
