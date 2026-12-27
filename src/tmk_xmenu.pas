{ tMediaKit – menu chuột phải của Explorer (Windows, HKCU – không cần quyền quản trị, không DLL shell extension).
  Một menu con "t M e d i a K i t ▸" (tên app viết cách chữ – quy tắc chung tKit, KitMenuTitle) trên file, thư mục, ổ đĩa
  và nền thư mục đang mở (skill tkit-link mục 7c; bản gốc tfa_xmenu.pas của tFolderAudit). Mỗi lệnh là một mục tĩnh (MUIVerb + command) dưới <khoá>\shell\NN_tên – Windows 7 → 11
  (Windows 11: trong "Hiện thêm tuỳ chọn"). Mục tắt được trong Cài đặt › Menu chuột phải (danh sách tắt DataDir/xmenu.off –
  dùng chung cho bản giao diện và --explorer-menu của bản dòng lệnh). }
unit tmk_xmenu;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

type
  TXScope = (xsDir, xsFile);
  TXScopes = set of TXScope;

  TXMenuSub = record
    Key, Caption, Args: string;
    Shield, SepBefore: Boolean;   // Shield = biểu tượng khiên (chạy quyền quản trị)
  end;
  TXMenuSubArray = array of TXMenuSub;

  TXMenuItem = record
    Key: string;       // khoá con (thứ tự theo tên): 01scan…
    Caption: string;
    Args: string;      // tham số sau exe: %P = đường dẫn được chọn ('' = menu con Subs)
    Scopes: TXScopes;
    SepBefore: Boolean;
    Subs: TXMenuSubArray;
  end;
  TXMenuItemArray = array of TXMenuItem;

function XMenuItems: TXMenuItemArray;
function XMenuTitle: string;
{ đã cài (menu mới hoặc mục cũ) }
function XMenuInstalled: Boolean;
{ ghi menu; Off = khoá các mục tắt, ngăn cách "," }
function XMenuInstall(const Off: string): Boolean;
function XMenuRemove: Boolean;
{ mở app: đã cài thì ghi lại (đổi đường dẫn exe của bản portable, đổi ngôn ngữ) }
procedure XMenuRefresh(const Off: string);
{ danh sách mục tắt (khoá, ngăn cách ",") – DataDir/xmenu.off }
function XMenuOff: string;
procedure SetXMenuOff(const V: string);
{ menu chuột phải chỉ có trên Windows }
function XMenuSupported: Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows, Registry,{$ENDIF}
  Classes, StrUtils, tmk_brand, tmk_i18n, tmk_sys, tkit_link;

const
  XKEY = 'tMediaKit';   {noi18n}
  {$IFDEF WINDOWS}
  BASES: array[0..3] of string = ('Software\Classes\Directory\shell\', 'Software\Classes\Drive\shell\',
    'Software\Classes\Directory\Background\shell\', 'Software\Classes\*\shell\');
  BASE_SCOPE: array[0..3] of TXScope = (xsDir, xsDir, xsDir, xsFile);
  ECF_SEPARATORBEFORE = $20;
  MENU_REV = 2;   // tăng khi đổi thứ tự / cấu trúc menu → máy đã cài tự ghi lại khi mở app
  {$ENDIF}

function XMenuTitle: string;
begin
  Result := KitMenuTitle(AppName);
end;

procedure S2(var A: TXMenuSubArray; const K, C, Args: string; Shield, Sep: Boolean);
begin
  SetLength(A, Length(A) + 1);
  A[High(A)].Key := K;
  A[High(A)].Caption := C;
  A[High(A)].Args := Args;
  A[High(A)].Shield := Shield;
  A[High(A)].SepBefore := Sep;
end;

function XMenuItems: TXMenuItemArray;

  procedure A(const K, C, Args: string; Sc: TXScopes; Sep: Boolean = False);
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].Key := K;
    Result[High(Result)].Caption := C;
    Result[High(Result)].Args := Args;
    Result[High(Result)].Scopes := Sc;
    Result[High(Result)].SepBefore := Sep;
    Result[High(Result)].Subs := nil;
  end;

begin
  Result := nil;
  // thứ tự: mở (app tự chọn chế độ) → mở thẳng từng chế độ → lệnh nhanh (chạy riêng, không mở cửa sổ chính).
  // Key giữ cố định (danh sách tắt xmenu.off, --off); thứ tự trong Explorer = thứ tự ở đây (XRegName)
  A('01open', _('Mở bằng tMediaKit'), '"%P"', [xsDir, xsFile]);
  A('02tvid', _('Dựng video (tVid)'), '--mode tvid "%P"', [xsFile], True);
  A('03tkar', _('Làm karaoke (tKar)'), '--mode tkar "%P"', [xsFile]);
  A('04taud', _('Sửa audio (tAud)'), '--mode taud "%P"', [xsFile]);
  A('05tpix', _('Xem & sửa ảnh (tPix)'), '--mode tpix "%P"', [xsFile]);
  // Chuyển nhanh ▸ – chạy riêng một cửa sổ nhỏ có tiến độ, ghi file mới cạnh file gốc (không ghi đè)
  A('06quick', _('Chuyển nhanh'), '', [xsFile], True);
  with Result[High(Result)] do
  begin
    S2(Subs, '1mp3', _('Sang MP3 (âm thanh)'), '--quick mp3 "%P"', False, False);
    S2(Subs, '2wav', _('Sang WAV (âm thanh gốc)'), '--quick wav "%P"', False, False);
    S2(Subs, '3mp4', _('Sang MP4 (H.264 – mở được mọi nơi)'), '--quick mp4 "%P"', False, True);
    S2(Subs, '4gif', _('Sang GIF (10 giây đầu)'), '--quick gif "%P"', False, False);
    S2(Subs, '5jpg', _('Sang JPG (ảnh)'), '--quick jpg "%P"', False, True);
    S2(Subs, '6png', _('Sang PNG (ảnh)'), '--quick png "%P"', False, False);
    S2(Subs, '7sheet', _('Ảnh tổng hợp khung hình (video)'), '--quick sheet "%P"', False, True);
  end;
  A('07info', _('Thông tin media…'), '--media-info "%P"', [xsFile]);
  A('08clean', _('Xóa dữ liệu riêng tư (GPS, EXIF)'), '--quick clean "%P"', [xsFile]);
end;

{ tên khoá trong registry: số thứ tự hiện + mã (Explorer xếp mục con theo tên khoá) – VD 04open }
function XRegName(I: Integer; const Key: string): string;
var
  k: string;
begin
  k := Key;
  while (k <> '') and (k[1] in ['0'..'9']) do
    Delete(k, 1, 1);
  Result := Format('%.2d', [I + 1]) + k;
end;

function XOffFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'xmenu.off';
end;

function XMenuOff: string;
var
  sl: TStringList;
begin
  Result := '';
  if not FileExists(XOffFile) then
    Exit;
  sl := TStringList.Create;
  try
    sl.LoadFromFile(XOffFile);
    Result := Trim(sl.Text);
  finally
    sl.Free;
  end;
end;

procedure SetXMenuOff(const V: string);
var
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    sl.Text := V;
    try
      sl.SaveToFile(XOffFile);
    except
      // thư mục dữ liệu chỉ đọc – bỏ qua
    end;
  finally
    sl.Free;
  end;
end;

function XMenuSupported: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := True;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

{$IFDEF WINDOWS}
function XSHDeleteKeyW(hkey: HKEY; pszSubKey: PWideChar): LONG; stdcall; external 'shlwapi.dll' name 'SHDeleteKeyW';

procedure DelTree(const Sub: string);
begin
  XSHDeleteKeyW(HKEY_CURRENT_USER, PWideChar(UnicodeString(Sub)));
end;

function ExePath: string;
var
  g: string;
begin
  Result := SelfExe;   // bản Unicode – thư mục có dấu không làm hỏng lệnh trong sổ đăng ký
  // gọi từ bản dòng lệnh (tMediaKit-cli.exe --explorer-menu on) → menu trỏ tới bản giao diện cạnh đó
  if Pos('-cli', LowerCase(ExtractFileName(Result))) > 0 then
  begin
    g := ExtractFilePath(Result) + 'tMediaKit.exe';   {noi18n}
    if FileExists(g) then
      Result := g;
  end;
end;

function XMenuInstalled: Boolean;
var
  r: TRegistry;
begin
  r := TRegistry.Create(KEY_READ);
  try
    r.RootKey := HKEY_CURRENT_USER;
    Result := r.KeyExists(BASES[0] + XKEY) or r.KeyExists(BASES[3] + XKEY);   // mục thư mục có thể đã tắt
  finally
    r.Free;
  end;
end;

function XMenuRemove: Boolean;
var
  i: Integer;
begin
  for i := 0 to High(BASES) do
    DelTree(BASES[i] + XKEY);
  Result := not XMenuInstalled;
end;

function XMenuStamp: string;
begin
  Result := ExePath + '|' + IntToStr(MENU_REV) + '|' + XMenuTitle;
end;

function XMenuInstall(const Off: string): Boolean;
var
  r: TRegistry;
  it: TXMenuItemArray;
  b, i, k: Integer;
  offs, arg, rk: string;
  shown: Boolean;
begin
  Result := True;
  XMenuRemove;   // ghi lại từ đầu – bỏ mục cũ / mục đã tắt
  it := XMenuItems;
  offs := ',' + LowerCase(Off) + ',';
  r := TRegistry.Create(KEY_ALL_ACCESS);
  try
    r.RootKey := HKEY_CURRENT_USER;
    for b := 0 to High(BASES) do
      try
        // nền nào không có mục nào (VD mọi mục file đã tắt) → không tạo menu rỗng
        shown := False;
        for i := 0 to High(it) do
          if (BASE_SCOPE[b] in it[i].Scopes) and (Pos(',' + LowerCase(it[i].Key) + ',', offs) = 0) then
            shown := True;
        if not shown then
          Continue;
        if not r.OpenKey(BASES[b] + XKEY, True) then
        begin
          Result := False;
          Continue;
        end;
        r.WriteString('MUIVerb', XMenuTitle);
        r.WriteString('Icon', '"' + ExePath + '",0');
        r.WriteString('SubCommands', '');
        r.WriteInteger('tmkMenuRev', MENU_REV);
        r.CloseKey;
        shown := False;
        for i := 0 to High(it) do
        begin
          if not (BASE_SCOPE[b] in it[i].Scopes) or (Pos(',' + LowerCase(it[i].Key) + ',', offs) > 0) then
            Continue;
          rk := XRegName(i, it[i].Key);
          if not r.OpenKey(BASES[b] + XKEY + '\shell\' + rk, True) then
            Continue;
          r.WriteString('MUIVerb', it[i].Caption);
          // vạch ngăn chỉ khi phía trên đã có mục (menu file ít mục hơn menu thư mục)
          if it[i].SepBefore and shown then
            r.WriteInteger('CommandFlags', ECF_SEPARATORBEFORE);
          shown := True;
          if Length(it[i].Subs) > 0 then
          begin
            // menu con lồng: SubCommands = "" + shell\<lệnh con>
            r.WriteString('SubCommands', '');
            r.CloseKey;
            for k := 0 to High(it[i].Subs) do
            begin
              if not r.OpenKey(BASES[b] + XKEY + '\shell\' + rk + '\shell\' + it[i].Subs[k].Key, True) then
                Continue;
              r.WriteString('MUIVerb', it[i].Subs[k].Caption);
              if it[i].Subs[k].Shield then
                r.WriteString('HasLUAShield', '');
              if it[i].Subs[k].SepBefore then
                r.WriteInteger('CommandFlags', ECF_SEPARATORBEFORE);
              r.CloseKey;
              arg := StringReplace(it[i].Subs[k].Args, '%P', IfThen(b = 2, '%V', '%1'), [rfReplaceAll]);
              if r.OpenKey(BASES[b] + XKEY + '\shell\' + rk + '\shell\' + it[i].Subs[k].Key + '\command', True) then
              begin
                r.WriteString('', '"' + ExePath + '" ' + arg);
                r.CloseKey;
              end;
            end;
            Continue;
          end;
          r.CloseKey;
          // nền thư mục đang mở: %V · thư mục / ổ / file: %1
          arg := StringReplace(it[i].Args, '%P', IfThen(b = 2, '%V', '%1'), [rfReplaceAll]);
          if r.OpenKey(BASES[b] + XKEY + '\shell\' + rk + '\command', True) then
          begin
            r.WriteString('', '"' + ExePath + '" ' + arg);
            r.CloseKey;
          end;
        end;
      except
        Result := False;
      end;
  finally
    r.Free;
  end;
  // dấu: exe + bản menu + tiêu đề lúc ghi – XMenuRefresh so với dấu này (không phụ thuộc mục nào đang bật)
  if Result then
    with TStringList.Create do
    try
      Text := XMenuStamp;
      try
        SaveToFile(DataDir + 'xmenu.stamp');
      except
      end;
    finally
      Free;
    end;
end;

procedure XMenuRefresh(const Off: string);
var
  r: TRegistry;
  old, cur, want, stamp: string;
  newStyle: Boolean;
begin
  if not XMenuInstalled then
    Exit;
  r := TRegistry.Create(KEY_READ);
  try
    r.RootKey := HKEY_CURRENT_USER;
    old := '';
    cur := '';
    newStyle := False;
    if r.OpenKeyReadOnly(BASES[3] + XKEY) then
    begin
      newStyle := r.ValueExists('SubCommands') and r.ValueExists('tmkMenuRev') and (r.ReadInteger('tmkMenuRev') = MENU_REV);
      cur := r.ReadString('MUIVerb');
      r.CloseKey;
    end;
    if r.OpenKeyReadOnly(BASES[3] + XKEY + '\shell\01open\command') then
    begin
      old := r.ReadString('');
      r.CloseKey;
    end;
  finally
    r.Free;
  end;
  want := '"' + ExePath + '" "%1"';
  stamp := '';
  if FileExists(DataDir + 'xmenu.stamp') then
    with TStringList.Create do
    try
      LoadFromFile(DataDir + 'xmenu.stamp');
      stamp := Trim(Text);
    finally
      Free;
    end;
  // exe dời chỗ (portable / Di chuyển…), đổi ngôn ngữ / tên menu, đổi cấu trúc menu → ghi lại.
  // Có dấu thì tin dấu (đúng cả khi mục "Mở" hoặc mọi mục file bị tắt); bản cũ chưa có dấu → so như trước
  if stamp <> '' then
  begin
    if stamp <> XMenuStamp then
      XMenuInstall(Off);
  end
  else if not newStyle or (cur <> XMenuTitle) or ((old <> '') and (old <> want)) then
    XMenuInstall(Off);
end;
{$ELSE}
function XMenuInstalled: Boolean;
begin
  Result := False;
end;

function XMenuInstall(const Off: string): Boolean;
begin
  Result := False;
end;

function XMenuRemove: Boolean;
begin
  Result := True;
end;

procedure XMenuRefresh(const Off: string);
begin
end;
{$ENDIF}

end.
