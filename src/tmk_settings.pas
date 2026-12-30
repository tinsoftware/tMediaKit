{ tMediaKit – cài đặt chung (settings.ini trong thư mục dữ liệu) + hộp thoại Cài đặt và Giới thiệu theo tGKIT
  (docs/tGKIT.md mục 7, giống tVideoAuto / tFolderAudit): thanh đầu · nội dung cuộn được · chân cố định.
  Cài đặt có các trang bên trái: Chung · Công cụ · Ứng dụng liên kết (tKit Link) · Bản quyền & cập nhật. }
unit tmk_settings;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

{ ngôn ngữ: 'auto' | 'vi' | 'en' }
function CfgLang: string;
procedure SetCfgLang(const V: string);
{ cỡ chữ & giao diện (%) }
function CfgZoom: Integer;
procedure SetCfgZoom(V: Integer);
{ ô giới thiệu app ở thanh trạng thái }
function CfgPromoHidden: Boolean;
procedure SetCfgPromoHidden(V: Boolean);

const
  SP_GENERAL = 0;
  SP_TOOLS = 1;
  SP_LINK = 2;
  SP_PRO = 3;
  SP_AI = 4;
  SP_MENU = 5;
  SP_LAST = 5;

{ OnCheckUpdate: kiểm tra bản mới (cửa sổ chính báo kết quả) · OnRelaunch: ngôn ngữ / cỡ chữ vừa đổi – hộp tự đóng, cửa sổ
  chính áp dụng ngay (dựng lại giao diện, không mở lại app) rồi mở lại Cài đặt }
procedure ShowSettings(AOwner: TComponent; Page: Integer; OnCheckUpdate, OnRelaunch: TNotifyEvent);

var
  { Bản quyền & cập nhật › Di chuyển… chính tMediaKit – cửa sổ chính gán (chép sang chỗ mới, mở bản mới, thoát) }
  SettingsMoveSelf: TNotifyEvent = nil;
procedure ShowAbout(AOwner: TComponent; OnUpdate, OnGuide: TNotifyEvent);

implementation

uses
  IniFiles, Math, StrUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, Dialogs, LCLIntf, LCLType, Clipbrd,
  tkit_link, tmk_brand, tmk_ui, tmk_sys, tmk_i18n, tmk_tools, tmk_media, tmk_update, tmk_license, tmk_proform,
  tmk_kitlink, tmk_mcp, tmk_mcpclients, tmk_cli, tmk_xmenu, tmk_guideform, tkit_browser;

{ ───────── settings.ini ───────── }

function IniName: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'settings.ini';
end;

function ReadS(const Key, Def: string): string;
var
  ini: TIniFile;
begin
  Result := Def;
  try
    ini := TIniFile.Create(IniName);
    try
      Result := ini.ReadString('app', Key, Def);   {noi18n}
    finally
      ini.Free;
    end;
  except
  end;
end;

procedure WriteS(const Key, V: string);
var
  ini: TMemIniFile;
  sl: TStringList;
begin
  try
    ForceDirectories(DataDir);
    ini := TMemIniFile.Create(IniName);
    sl := TStringList.Create;
    try
      if ini.ReadString('app', Key, #1) = V then   {noi18n}
        Exit;
      ini.WriteString('app', Key, V);   {noi18n}
      // ghi nguyên tử (.tmp rồi đổi tên) – TIniFile ghi đè thẳng, mất điện giữa chừng là mất hết cài đặt
      ini.GetStrings(sl);
      SaveStringsAtomic(sl, IniName);
    finally
      sl.Free;
      ini.Free;
    end;
  except
  end;
end;

function CfgLang: string;
begin
  Result := ReadS('lang', 'auto');
  if (Result <> 'vi') and (Result <> 'en') then
    Result := 'auto';
end;

procedure SetCfgLang(const V: string);
begin
  WriteS('lang', V);
end;

function CfgZoom: Integer;
var
  i, z: Integer;
begin
  z := StrToIntDef(ReadS('zoom', IntToStr(UI_ZOOM_DEFAULT)), UI_ZOOM_DEFAULT);
  Result := UI_ZOOM_DEFAULT;
  for i := 0 to High(UI_ZOOMS) do
    if UI_ZOOMS[i] = z then
      Result := z;
end;

procedure SetCfgZoom(V: Integer);
begin
  WriteS('zoom', IntToStr(V));
end;

function CfgPromoHidden: Boolean;
begin
  Result := ReadS('promoHidden', '0') = '1';
end;

procedure SetCfgPromoHidden(V: Boolean);
begin
  WriteS('promoHidden', IfThen(V, '1', '0'));
end;

{ ───────── đo chữ (nhãn chưa hiện thì AutoSize chưa tính được – tGKIT mục 7) ───────── }

function TextW(const Txt: string; AFont: TFont): Integer;
var
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Assign(AFont);
    if b.Canvas.Font.Size = 0 then
      b.Canvas.Font.Size := FS(9);
    Result := b.Canvas.TextWidth(Txt);
  finally
    b.Free;
  end;
end;

function WrapH(const Txt: string; AFont: TFont; W: Integer): Integer;
var
  b: TBitmap;
  i, lines, lh, k: Integer;
  line, t, wd, para: string;
  sl: TStringList;
begin
  b := TBitmap.Create;
  sl := TStringList.Create;
  try
    b.Canvas.Font.Assign(AFont);
    if b.Canvas.Font.Size = 0 then
      b.Canvas.Font.Size := FS(9);
    lh := b.Canvas.TextHeight('ÁgỹQ') + S(1);   {noi18n}
    sl.Text := Txt;
    lines := 0;
    for k := 0 to Max(0, sl.Count - 1) do
    begin
      if sl.Count = 0 then
        para := ''
      else
        para := sl[k];
      Inc(lines);
      line := '';
      for i := 1 to WordCount(para, [' ']) do
      begin
        wd := ExtractWord(i, para, [' ']);
        if line = '' then
          t := wd
        else
          t := line + ' ' + wd;
        if (line <> '') and (b.Canvas.TextWidth(t) > W - S(4)) then
        begin
          Inc(lines);
          line := wd;
        end
        else
          line := t;
      end;
    end;
    Result := lines * lh + S(2);
  finally
    sl.Free;
    b.Free;
  end;
end;

{ ───────── khung hộp thoại chung: thanh đầu · cuộn · chân ───────── }

type
  TShellDlg = class(TForm)
  protected
    FHd: TTmkHeader;
    FFoot: TPanel;
    FClose: TTmkButton;
    procedure CloseClick(Sender: TObject);
    procedure FootResize(Sender: TObject);
    procedure DlgKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    function FootBtn(const Cap, AIcon: string; X: Integer; Ev: TNotifyEvent): TTmkButton;
  public
    constructor CreateShell(AOwner: TComponent; const ACaption, ASub: string; W: Integer);
  end;

constructor TShellDlg.CreateShell(AOwner: TComponent; const ACaption, ASub: string; W: Integer);
var
  ln: TPanel;
begin
  inherited CreateNew(AOwner, 1);
  Caption := ACaption;
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu];
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  ClientWidth := Min(W, Screen.WorkAreaWidth - S(40));
  FHd := TTmkHeader.Create(Self);
  FHd.Parent := Self;
  FHd.Align := alTop;
  FHd.Height := S(60);
  FHd.SubTitle := ASub;
  FFoot := TPanel.Create(Self);
  FFoot.Parent := Self;
  FFoot.Align := alBottom;
  FFoot.SetBounds(0, 0, ClientWidth, S(60));
  FFoot.BevelOuter := bvNone;
  FFoot.Color := ClrSoft;
  FFoot.ParentColor := False;
  ln := TPanel.Create(Self);
  ln.Parent := FFoot;
  ln.Align := alTop;
  ln.Height := 1;
  ln.BevelOuter := bvNone;
  ln.Color := ClrLine;
  ln.ParentColor := False;
  FClose := TTmkButton.Create(Self);
  FClose.Parent := FFoot;
  FClose.Kind := bkPrimary;
  FClose.Upper := True;
  FClose.Caption := _('Đóng');
  FClose.SetBounds(ClientWidth - S(24) - S(110), S(12), S(110), S(36));
  FClose.OnClick := @CloseClick;
  FFoot.OnResize := @FootResize;
  KeyPreview := True;
  OnKeyDown := @DlgKeyDown;   // Esc = Đóng (tGKIT mục 7)
end;

procedure TShellDlg.DlgKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and (Shift = []) then
  begin
    Key := 0;
    Close;
  end
  else if (Key = VK_F1) and (Shift = []) then
  begin
    Key := 0;
    ShowGuide(gkUser, '2');   // tGKIT mục 8: F1 trong hộp thoại → hướng dẫn dạng hộp thoại (mục Màn hình chính / Cài đặt)
  end;
end;

procedure TShellDlg.CloseClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TShellDlg.FootResize(Sender: TObject);
begin
  FClose.Left := FFoot.ClientWidth - FClose.Width - S(24);
end;

function TShellDlg.FootBtn(const Cap, AIcon: string; X: Integer; Ev: TNotifyEvent): TTmkButton;
begin
  Result := TTmkButton.Create(Self);
  Result.Parent := FFoot;
  Result.Caption := Cap;
  Result.Icon := AIcon;
  Result.Height := S(36);
  Result.FitWidth;
  Result.SetBounds(X, S(12), Result.Width, S(36));
  Result.OnClick := Ev;
end;

{ ───────── Cài đặt ───────── }

type
  TSettingsForm = class(TShellDlg)
  private
    FNav: TPanel;
    FNavBtn: array[0..SP_LAST] of TTmkButton;
    FPages: array[0..SP_LAST] of TScrollBox;
    LblMcp: array of TLabel;              // Trợ lý AI (MCP): trạng thái từng trợ lý
    XMenuOn: TCheckBox;                   // Menu chuột phải: bật / tắt
    XMenuItemChk: array of TCheckBox;     // từng lệnh (khoá theo XMenuItems)
    FCur: TScrollBox;
    FY, FW: Integer;
    FOnCheck, FOnRelaunch: TNotifyEvent;
    CLang, CZoom: TComboBox;
    XPromo, XUpd: TCheckBox;
    LblTools, LblPro, LblClean, LblTmp: TLabel;
    LblLink: array of TLabel;
    LnkMove, LnkAbout: array of TTmkButton;   // Di chuyển… chỉ hiện khi app đã có; Giới thiệu dời sang trái khi ẩn
    LblInstDir: TLabel;                     // Bản quyền & cập nhật › Thư mục cài
    LblBrowser: TLabel;                     // Ứng dụng liên kết › Trình duyệt (extension tKit tinsoftware – tkit_browser)
    FLoading: Boolean;
    procedure NavClick(Sender: TObject);
    procedure ShowPage(I: Integer);
    procedure NewPage(I: Integer; const Cap, AIcon: string);
    procedure EndPage;
    procedure Sec(const Cap: string);
    function Note(const Txt: string; Clr: TColor = clDefault): TLabel;
    function Btn(const Cap, AIcon: string; K: TBtnKind; X: Integer; Ev: TNotifyEvent): TTmkButton;
    function Combo(const Cap: string; const Items: array of string): TComboBox;
    function Check(const Cap: string): TCheckBox;
    procedure LangChange(Sender: TObject);
    procedure ZoomChange(Sender: TObject);
    procedure PromoChange(Sender: TObject);
    procedure UpdChange(Sender: TObject);
    procedure DataClick(Sender: TObject);
    procedure ToolsDirClick(Sender: TObject);
    procedure TempClick(Sender: TObject);
    procedure LinkClick(Sender: TObject);
    procedure ProClick(Sender: TObject);
    procedure BuyClick(Sender: TObject);
    procedure CheckClick(Sender: TObject);
    procedure CleanClick(Sender: TObject);
    procedure RefreshTools;
    procedure RefreshLinks;
    procedure RefreshClean;
    procedure AskRelaunch;
    function InstDirText: string;
    procedure InstOpenClick(Sender: TObject);
    procedure MoveSelfClick(Sender: TObject);
    function Memo(const Txt: string; H: Integer): TMemo;
    procedure McpAllClick(Sender: TObject);
    procedure McpRowClick(Sender: TObject);
    procedure McpLogClick(Sender: TObject);
    procedure CopyMemoClick(Sender: TObject);
    procedure RefreshMcp;
    procedure XMenuChange(Sender: TObject);
    procedure RefreshXMenu;
    procedure BrowserConnectClick(Sender: TObject);
    procedure BrowserRemoveClick(Sender: TObject);
    procedure RefreshBrowser;
  public
    constructor CreateDlg(AOwner: TComponent; OnCheck, OnRelaunch: TNotifyEvent);
  end;

constructor TSettingsForm.CreateDlg(AOwner: TComponent; OnCheck, OnRelaunch: TNotifyEvent);
const
  PAGE_ICONS: array[0..SP_LAST] of string = ('sliders-horizontal', 'wrench', 'link', 'badge-check', 'bot', 'mouse-pointer-click');
var
  i: Integer;
  b: TTmkButton;
  ka: TKitAction;
begin
  inherited CreateShell(AOwner, _('Cài đặt') + ' – ' + AppName, _('Cài đặt'), S(860));
  FOnCheck := OnCheck;
  FOnRelaunch := OnRelaunch;
  FLoading := True;
  FNav := TPanel.Create(Self);
  FNav.Parent := Self;
  FNav.Align := alLeft;
  FNav.Width := S(220);
  FNav.BevelOuter := bvNone;
  FNav.Color := ClrSoft;
  FNav.ParentColor := False;
  FW := ClientWidth - FNav.Width - S(48) - S(16);

  // ── Chung
  NewPage(SP_GENERAL, _('Chung'), PAGE_ICONS[0]);
  Sec(_('Ngôn ngữ & giao diện'));
  CLang := Combo(_('Ngôn ngữ'), [_('Theo hệ thống'), 'Tiếng Việt', 'English']);   {noi18n}
  case CfgLang of
    'vi': CLang.ItemIndex := 1;
    'en': CLang.ItemIndex := 2;
  else
    CLang.ItemIndex := 0;
  end;
  CLang.OnChange := @LangChange;
  CZoom := Combo(_('Cỡ chữ & giao diện'), []);
  for i := 0 to High(UI_ZOOMS) do
  begin
    CZoom.Items.Add(IntToStr(UI_ZOOMS[i]) + '%');
    if UI_ZOOMS[i] = CfgZoom then
      CZoom.ItemIndex := i;
  end;
  CZoom.OnChange := @ZoomChange;
  Note(_('Đổi nhanh bằng nút trên thanh đầu. Áp dụng ngay, không cần mở lại app.'), ClrMuted);
  XPromo := Check(_('Hiện ô giới thiệu app tinsoftware ở thanh trạng thái'));
  XPromo.Checked := not CfgPromoHidden;
  XPromo.OnChange := @PromoChange;
  Sec(_('Dữ liệu'));
  Note(_('Dữ liệu lưu tại: ') + DataDir + IfThen(IsPortable, _('  (portable – cạnh file exe)'), ''), ClrMuted);
  b := Btn(_('Mở thư mục dữ liệu'), 'folder-open', bkLight, S(24), @DataClick);
  LblTmp := TLabel.Create(Self);
  LblTmp.Parent := FCur;
  LblTmp.ShowAccelChar := False;
  LblTmp.Font.Color := ClrMuted;
  Btn(_('Dọn file tạm'), 'trash-2', bkLight, b.Left + b.Width + S(10), @TempClick);
  Inc(FY, S(48));
  EndPage;

  // ── Công cụ
  NewPage(SP_TOOLS, _('Công cụ'), PAGE_ICONS[1]);
  Sec(_('Công cụ xử lý (tự tải khi cần)'));
  Note(_('tMediaKit dùng các công cụ mã nguồn mở chạy ngay trên máy. App tự tải ffmpeg, whisper.cpp, FluidSynth lần đầu cần dùng.'),
    ClrText);
  LblTools := Note('', ClrText);
  LblTools.Height := S(110);
  Inc(FY, S(90));
  Btn(_('Mở thư mục công cụ'), 'folder-open', bkLight, S(24), @ToolsDirClick);
  Inc(FY, S(48));
  Note(_('Tách giọng bằng AI dùng Demucs (cài bằng Python: pip install demucs). Không có Demucs thì tKar khử giọng bằng bộ lọc.'),
    ClrMuted);
  RefreshTools;
  EndPage;

  // ── Ứng dụng liên kết (tKit Link – skill tkit-link mục 6a: chữ & biểu tượng lấy từ tkit_link)
  NewPage(SP_LINK, KitLinkTitle, PAGE_ICONS[2]);
  Sec(KitLinkTitle);
  Note(KitLinkIntro, ClrText);
  SetLength(LblLink, Length(KIT_APPS));
  SetLength(LnkMove, Length(KIT_APPS));
  SetLength(LnkAbout, Length(KIT_APPS));
  for i := 0 to High(KIT_APPS) do
  begin
    LblLink[i] := nil;
    LnkMove[i] := nil;
    LnkAbout[i] := nil;
    if KIT_APPS[i].Key = 'tmk' then
      Continue;   // chính tMediaKit – di chuyển ở trang Bản quyền & cập nhật
    Sec(KIT_APPS[i].Name);
    Note(KitAppDesc(KIT_APPS[i].Key), ClrText);
    LblLink[i] := Note(' ', ClrMuted);
    b := nil;
    for ka := Low(TKitAction) to High(TKitAction) do
    begin
      if b = nil then
        b := Btn(KitActionCaption(ka), KIT_ACTION_ICON[ka], bkPrimary, S(24), @LinkClick)
      else
        b := Btn(KitActionCaption(ka), KIT_ACTION_ICON[ka], bkLight, b.Left + b.Width + S(10), @LinkClick);
      b.Tag := i * 10 + Ord(ka);
      if ka = kaMove then
        LnkMove[i] := b
      else if ka = kaAbout then
        LnkAbout[i] := b;
    end;
    Inc(FY, S(48));
  end;
  RefreshLinks;
  { extension trình duyệt tKit tinsoftware (Native Messaging – tkit_browser, giống hệt mọi app tKit, skill tkit-link mục 7d) }
  Sec(_('Trình duyệt – extension tKit tinsoftware'));
  Note(_('Kết nối để extension tKit tinsoftware (Chrome, Edge, Brave, Cốc Cốc, Firefox) gọi được tMediaKit trên máy này.') + ' ' +
    _('Chuột phải lên đường dẫn tệp video / nhạc / ảnh (C:\…, \\máy\…, file:///…) › Mở trong tMediaKit – app tự chọn đúng chế độ; popup mở thẳng tVid, tKar, tAud, tPix.') + ' ' +
    _('Không mở cổng mạng; extension không đọc lịch sử duyệt web, không tải tệp lên.'), ClrText);
  LblBrowser := Note(' ', ClrMuted);
  b := Btn(_('Kết nối trình duyệt'), 'link', bkPrimary, S(24), @BrowserConnectClick);
  b.Upper := True;
  Btn(_('Gỡ kết nối'), 'trash-2', bkLight, b.Left + b.Width + S(10), @BrowserRemoveClick);
  Inc(FY, S(48));
  RefreshBrowser;
  EndPage;

  // ── Bản quyền & cập nhật
  NewPage(SP_PRO, _('Bản quyền & cập nhật'), PAGE_ICONS[3]);
  Sec(_('Bản quyền Pro'));
  LblPro := Note(ProSettingsText, ClrText);
  LblPro.Height := S(44);
  Inc(FY, S(20));
  b := Btn(_('Kích hoạt Pro…'), 'key-round', bkPrimary, S(24), @ProClick);
  Btn(_('Mua bản quyền'), 'shopping-cart', bkLight, b.Left + b.Width + S(10), @BuyClick);
  Inc(FY, S(48));
  Note(_('Tính năng PRO:') + ' ' + ProFeatureList + '. ' +
    _('Máy không có Internet: Kích hoạt Pro hiện "Mã máy này" – lấy mã cho máy đó ở tbox.tinsoftware.net/activate bằng điện thoại hoặc máy khác.'),
    ClrMuted);
  Sec(_('Cập nhật tMediaKit'));
  XUpd := Check(_('Tự kiểm tra bản mới khi mở app (tối đa 1 lần / ngày)'));
  XUpd.Checked := UpdateAutoCheck;
  XUpd.OnChange := @UpdChange;
  Note(Format(_('Đang dùng bản %s. Bản mới lấy từ trang phát hành chính thức (GitHub Releases), có kiểm tra mã SHA-256 trước khi cài.'),
    [AppVersion]), ClrMuted);
  Btn(_('Kiểm tra bản mới'), 'cloud-download', bkLight, S(24), @CheckClick);
  Inc(FY, S(48));
  Btn(_('Dọn dẹp bản cũ'), 'trash-2', bkLight, S(24), @CleanClick);
  LblClean := TLabel.Create(Self);
  LblClean.Parent := FCur;
  LblClean.ShowAccelChar := False;
  LblClean.AutoSize := False;
  LblClean.WordWrap := True;
  LblClean.Font.Color := ClrMuted;
  LblClean.SetBounds(S(24) + S(190), FY + S(8), FW - S(190), S(40));
  RefreshClean;
  Inc(FY, S(52));
  // Chuẩn tKit 12/2026 (skill tkit-link mục 6c): thư mục cài + Mở thư mục · Di chuyển…
  Sec(_('Thư mục cài'));
  LblInstDir := Note(InstDirText, ClrMuted);
  LblInstDir.Height := S(40);
  Inc(FY, S(16));
  b := Btn(_('Mở thư mục'), 'folder-open', bkLight, S(24), @InstOpenClick);
  Btn(_('Di chuyển…'), 'folder-input', bkLight, b.Left + b.Width + S(10), @MoveSelfClick);
  Inc(FY, S(48));
  Note(_('Di chuyển… chép cả thư mục cài sang chỗ mới (giữ cấu hình, giấy phép, dữ liệu portable), mở lại app ở chỗ mới rồi xoá chỗ cũ; tự sửa lối tắt Desktop / Start menu.'),
    ClrMuted);
  EndPage;

  // ── Trợ lý AI (MCP) – skill tkit-link mục 7a (bố cục như tFolderAudit)
  NewPage(SP_AI, _('Trợ lý AI (MCP)'), PAGE_ICONS[4]);
  Sec(_('Kết nối trợ lý AI'));
  Note(_('Cho Claude, VS Code Copilot, Cursor… dùng tMediaKit bằng lời: "làm video karaoke từ bài này và file lời", "cắt 30 giây đầu bài hát thành MP3", "đổi các ảnh HEIC trong thư mục sang JPG".') + ' ' + _('Trợ lý AI tự chạy tMediaKit-cli --mcp – không cần mở app.'), ClrText);
  Note(_('tMediaKit chỉ tạo file mới: không ghi đè file có sẵn (trừ khi bạn đồng ý), không xoá gì. Thêm "--mcp-roots", "D:\Media" vào args để giới hạn thư mục được đọc / ghi.'), ClrMuted);
  Sec(_('Thêm nhanh vào trợ lý AI trên máy này'));
  Note(_('tMediaKit tự ghi đúng tệp cấu hình (cả bản Claude Desktop cài từ Microsoft Store): sao lưu tệp cũ, giữ nguyên các mục khác.') + ' ' + _('Tự sửa tệp lỗi do dán thêm khối { } hoặc dán nhầm vào "preferences". Xong thì thoát hẳn trợ lý AI rồi mở lại.'), ClrMuted);
  Btn(_('Thêm vào mọi trợ lý AI có trên máy'), 'plug', bkPrimary, S(24), @McpAllClick);
  Inc(FY, S(50));
  SetLength(LblMcp, Length(MCP_CLIENTS));
  for i := 0 to High(MCP_CLIENTS) do
  begin
    b := Btn(_('Thêm / sửa'), 'plus', bkLight, S(24) + FW - S(230), @McpRowClick);
    b.Tag := i * 10;
    b := Btn(_('Gỡ'), 'trash-2', bkLight, b.Left + b.Width + S(8), @McpRowClick);
    b.Tag := i * 10 + 1;
    LblMcp[i] := Note(MCP_CLIENTS[i].Name, ClrText);
    LblMcp[i].Width := FW - S(240);
    LblMcp[i].Height := S(40);
    Inc(FY, S(20));
  end;
  RefreshMcp;
  Sec(_('Hoặc tự sửa tay – Claude Desktop từng bước'));
  Note(_('1. Mở Claude Desktop › Settings › Developer › Edit Config (mở đúng tệp claude_desktop_config.json đang dùng – đừng tự tìm trong AppData).'), ClrText);
  Note(_('2. Tệp trống hoặc chỉ có {} → thay toàn bộ bằng đoạn dưới. Tệp đã có nội dung → chỉ chép phần "mcpServers": {…} vào bên trong cặp { } ngoài cùng, không dán thêm khối { } thứ hai ở cuối.'), ClrText);
  Note(_('3. Lưu, thoát hẳn Claude (chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại. Settings › Developer thấy tmediakit · running là xong.'), ClrText);
  Memo(McpConfigSnippet(McpCliExe), S(130));
  Sec(_('Claude Code'));
  Memo('claude mcp add --scope user tmediakit -- "' + McpCliExe + '" --mcp' + LineEnding + 'claude mcp list', S(60));   {noi18n}
  Sec(_('Kết nối xong – dùng thế nào?'));
  Note(_('Cứ hỏi bằng lời trong khung chat và nêu rõ đường dẫn file / thư mục – trợ lý AI tự gọi tMediaKit.') + ' ' + _('Lần đầu Claude hỏi quyền chạy công cụ: chọn Allow / Always allow. Chưa có ffmpeg thì trợ lý AI sẽ hỏi rồi tải về.'), ClrText);
  Memo(_('Trong D:\Karaoke có những file nào? File nào là lời bài hát?') + LineEnding +
    _('Làm video karaoke từ D:\Karaoke\bai-hat.mp3 và lời D:\Karaoke\bai-hat.lrc, lưu thành bai-hat.mp4.') + LineEnding +
    _('Cắt từ giây 30 tới giây 60 của D:\Nhac\song.mp3 thành MP3 mới.') + LineEnding +
    _('Đổi ảnh D:\Anh\IMG_0001.HEIC sang JPG rộng tối đa 1920 px.') + LineEnding +
    _('Nhập project Premiere D:\Dung\phim.xml rồi xuất MP4.'), S(120));
  Note(_('Dữ liệu trả cho trợ lý AI (tên file, thời lượng, lời bài hát khi bạn hỏi) được gửi tới nhà cung cấp AI đó; video, nhạc, ảnh không được gửi đi. Mỗi lần gọi ghi vào mcp-log.csv.'), ClrMuted);
  Btn(_('Mở nhật ký MCP'), 'file-text', bkLight, S(24), @McpLogClick);
  Inc(FY, S(48));
  EndPage;

  // ── Menu chuột phải Explorer – skill tkit-link mục 7c
  NewPage(SP_MENU, _('Menu chuột phải'), PAGE_ICONS[5]);
  Sec(_('Menu chuột phải của Explorer'));
  Note(Format(_('Thêm menu "%s" vào menu chuột phải của file và thư mục: mở thẳng đúng chế độ, chuyển nhanh sang MP3 / MP4 / GIF / JPG, xem thông tin media.') + ' ' + _('Ghi vào HKCU – không cần quyền quản trị, gỡ sạch được. Windows 11: nằm trong "Hiện thêm tuỳ chọn".'),
    [XMenuTitle]), ClrText);
  if not XMenuSupported then
    Note(_('Chỉ có trên Windows.'), ClrWarn);
  XMenuOn := Check(_('Bật menu chuột phải tMediaKit'));
  XMenuOn.Enabled := XMenuSupported;
  XMenuOn.OnChange := @XMenuChange;
  Sec(_('Các lệnh trong menu'));
  SetLength(XMenuItemChk, Length(XMenuItems));
  for i := 0 to High(XMenuItems) do
  begin
    XMenuItemChk[i] := Check(StringReplace(XMenuItems[i].Caption, '&', '&&', [rfReplaceAll]));   // & không thành phím tắt
    XMenuItemChk[i].Left := S(44);
    XMenuItemChk[i].Tag := i;
    XMenuItemChk[i].OnChange := @XMenuChange;
  end;
  RefreshXMenu;
  Sec(_('Một cửa sổ'));
  Note(_('Mở file khi tMediaKit đang chạy (menu chuột phải, nhấp đúp, app tKit khác gọi): file được chuyển sang cửa sổ đang mở, không mở thêm cửa sổ.') + ' ' + _('Chọn nhiều file cùng lúc được mở một lần. Lệnh Chuyển nhanh / Thông tin media chạy riêng trong cửa sổ nhỏ.'), ClrText);
  Note(_('IT triển khai hàng loạt: tMediaKit-cli --explorer-menu on|off [--off 06quick,07info]'), ClrMuted);
  EndPage;

  for i := 0 to SP_LAST do
    FNavBtn[i].Tag := i;
  ClientHeight := Min(S(640), Screen.WorkAreaHeight * 85 div 100 - S(40));
  FLoading := False;
end;

procedure TSettingsForm.NewPage(I: Integer; const Cap, AIcon: string);
var
  b: TTmkButton;
begin
  b := TTmkButton.Create(Self);
  b.Parent := FNav;
  b.Kind := bkGhost;
  b.Caption := Cap;
  b.Icon := AIcon;
  b.SetBounds(S(10), S(14) + I * S(44), FNav.Width - S(20), S(38));
  b.OnClick := @NavClick;
  FNavBtn[I] := b;
  FCur := TScrollBox.Create(Self);
  FCur.Parent := Self;
  FCur.Align := alClient;
  FCur.BorderStyle := bsNone;
  FCur.Color := clWhite;
  FCur.HorzScrollBar.Visible := False;
  FCur.VertScrollBar.Tracking := True;
  FCur.VertScrollBar.Increment := S(24);
  FCur.Visible := False;
  FPages[I] := FCur;
  FY := S(8);
end;

procedure TSettingsForm.EndPage;
var
  p: TPanel;
begin
  // chừa đáy trang để cuộn hết
  p := TPanel.Create(Self);
  p.Parent := FCur;
  p.BevelOuter := bvNone;
  p.SetBounds(0, FY, 1, S(16));
end;

procedure TSettingsForm.Sec(const Cap: string);
var
  l: TLabel;
begin
  Inc(FY, S(12));
  l := TLabel.Create(Self);
  l.Parent := FCur;
  l.ShowAccelChar := False;
  l.Caption := Cap;
  l.Font.Name := UIFontHead;
  l.Font.Style := [fsBold];
  l.Font.Size := FS(11);
  l.Font.Color := ClrInk;
  l.SetBounds(S(24), FY, FW, S(24));
  Inc(FY, S(30));
end;

function TSettingsForm.Note(const Txt: string; Clr: TColor): TLabel;
var
  h: Integer;
begin
  Result := TLabel.Create(Self);
  Result.Parent := FCur;
  Result.ShowAccelChar := False;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.Caption := Txt;
  if Clr <> clDefault then
    Result.Font.Color := Clr
  else
    Result.Font.Color := ClrText;
  h := Max(S(20), WrapH(Txt, Result.Font, FW));
  Result.SetBounds(S(24), FY, FW, h);
  Inc(FY, h + S(6));
end;

function TSettingsForm.Btn(const Cap, AIcon: string; K: TBtnKind; X: Integer; Ev: TNotifyEvent): TTmkButton;
begin
  Result := TTmkButton.Create(Self);
  Result.Parent := FCur;
  Result.Kind := K;
  Result.Caption := Cap;
  Result.Icon := AIcon;
  Result.Height := S(36);
  Result.FitWidth;
  Result.SetBounds(X, FY, Result.Width, S(36));
  Result.OnClick := Ev;
end;

function TSettingsForm.Combo(const Cap: string; const Items: array of string): TComboBox;
var
  l: TLabel;
  s_: string;
begin
  l := TLabel.Create(Self);
  l.Parent := FCur;
  l.ShowAccelChar := False;
  l.Caption := Cap;
  l.Font.Color := ClrText;
  l.SetBounds(S(24), FY + S(5), S(190), S(20));
  Result := TComboBox.Create(Self);
  Result.Parent := FCur;
  Result.Style := csDropDownList;
  for s_ in Items do
    Result.Items.Add(s_);
  Result.SetBounds(S(24) + S(200), FY, S(240), S(28));
  Inc(FY, S(38));
end;

function TSettingsForm.Check(const Cap: string): TCheckBox;
begin
  Result := TCheckBox.Create(Self);
  Result.Parent := FCur;
  Result.Caption := Cap;
  Result.SetBounds(S(24), FY, FW, S(24));
  Inc(FY, S(30));
end;

procedure TSettingsForm.NavClick(Sender: TObject);
begin
  ShowPage(TComponent(Sender).Tag);
end;

procedure TSettingsForm.ShowPage(I: Integer);
var
  k: Integer;
begin
  I := EnsureRange(I, 0, SP_LAST);
  for k := 0 to SP_LAST do
  begin
    FPages[k].Visible := k = I;
    if k = I then
      FNavBtn[k].Kind := bkPrimary
    else
      FNavBtn[k].Kind := bkGhost;
  end;
  if I = SP_TOOLS then
    RefreshTools
  else if I = SP_LINK then
    RefreshLinks
  else if I = SP_AI then
    RefreshMcp
  else if I = SP_MENU then
    RefreshXMenu;
end;

{ đổi ngôn ngữ / cỡ chữ áp dụng ngay: đóng Cài đặt, báo cửa sổ chính (dựng lại giao diện rồi mở lại Cài đặt) – không mở lại app }
procedure TSettingsForm.AskRelaunch;
begin
  if Assigned(FOnRelaunch) then
  begin
    FOnRelaunch(Self);
    ModalResult := mrOk;
  end;
end;

procedure TSettingsForm.LangChange(Sender: TObject);
begin
  if FLoading then
    Exit;
  case CLang.ItemIndex of
    1: SetCfgLang('vi');
    2: SetCfgLang('en');
  else
    SetCfgLang('auto');
  end;
  AskRelaunch;
end;

procedure TSettingsForm.ZoomChange(Sender: TObject);
begin
  if FLoading or (CZoom.ItemIndex < 0) then
    Exit;
  SetCfgZoom(UI_ZOOMS[CZoom.ItemIndex]);
  AskRelaunch;
end;

procedure TSettingsForm.PromoChange(Sender: TObject);
begin
  if not FLoading then
    SetCfgPromoHidden(not XPromo.Checked);
end;

procedure TSettingsForm.UpdChange(Sender: TObject);
begin
  if not FLoading then
    SetUpdateAutoCheck(XUpd.Checked);
end;

procedure TSettingsForm.DataClick(Sender: TObject);
begin
  ForceDirectories(DataDir);
  OpenInShell(DataDir);
end;

procedure TSettingsForm.ToolsDirClick(Sender: TObject);
begin
  ForceDirectories(ToolsDir);
  OpenInShell(ToolsDir);
end;

procedure TSettingsForm.TempClick(Sender: TObject);
begin
  CleanTemp;
  MessageDlg(AppName, _('Đã dọn file tạm.'), mtInformation, [mbOK], 0);
end;

procedure TSettingsForm.RefreshTools;

  function St(Ok: Boolean; const Path: string): string;
  begin
    if Ok then
      Result := _('có') + IfThen(Path <> '', ' – ' + Path, '')
    else
      Result := _('chưa có');
  end;

begin
  LblTools.Caption :=
    'ffmpeg: ' + St(FFmpegReady, FFmpegExe) + LineEnding +   {noi18n}
    'whisper.cpp: ' + St((WhisperExe <> '') and (WhisperModelAny >= 0), WhisperExe) + LineEnding +   {noi18n}
    'FluidSynth + GeneralUser GS: ' + St(MidiReady, FluidSynthExe) + LineEnding +   {noi18n}
    'Demucs: ' + St(SeparatorExe <> '', SeparatorExe);   {noi18n}
end;

procedure TSettingsForm.RefreshLinks;
var
  i: Integer;
begin
  for i := 0 to High(LblLink) do
    if LblLink[i] <> nil then
    begin
      LblLink[i].Caption := KitStatusText(KIT_APPS[i].Key);
      // Di chuyển… chỉ hiện khi app đã có; ẩn thì Giới thiệu dời vào chỗ đó
      if (LnkMove[i] <> nil) and (LnkAbout[i] <> nil) then
      begin
        LnkMove[i].Visible := KitInstalledDir(KIT_APPS[i].Key) <> '';
        if LnkMove[i].Visible then
          LnkAbout[i].Left := LnkMove[i].Left + LnkMove[i].Width + S(10)
        else
          LnkAbout[i].Left := LnkMove[i].Left;
      end;
    end;
end;

function TSettingsForm.InstDirText: string;
begin
  Result := ExcludeTrailingPathDelimiter(ExtractFilePath(SelfExe)) + '  ·  ' +
    IfThen(IsPortable, _('bản portable – dữ liệu nằm trong thư mục này, đi theo khi di chuyển'),
      Format(_('dữ liệu ở %s (không di chuyển)'), [ExcludeTrailingPathDelimiter(DataDir)]));
end;

procedure TSettingsForm.InstOpenClick(Sender: TObject);
begin
  OpenDocument(ExtractFilePath(SelfExe));
end;

procedure TSettingsForm.MoveSelfClick(Sender: TObject);
begin
  if Assigned(SettingsMoveSelf) then
    SettingsMoveSelf(Self);
end;

procedure TSettingsForm.RefreshClean;
var
  L: TStringList;
  n: Int64;
begin
  L := TStringList.Create;
  try
    n := UpdateLeftovers(L);
    if L.Count = 0 then
      LblClean.Caption := _('Không có bản cũ / file tạm của lần cập nhật trước.')
    else
      LblClean.Caption := Format(_('Bản cũ & file tạm của lần cập nhật trước: %d mục · %s MB (tự dọn khi mở app).'),
        [L.Count, FormatFloat('0.0', n / 1048576)]);
  finally
    L.Free;
  end;
end;

function TSettingsForm.Memo(const Txt: string; H: Integer): TMemo;
var
  b: TTmkButton;
begin
  Result := TMemo.Create(Self);
  Result.Parent := FCur;
  Result.ReadOnly := True;
  Result.ScrollBars := ssAutoBoth;
  Result.WordWrap := False;
  Result.Text := Txt;
  Result.SetBounds(S(24), FY, FW - S(110), H);
  b := Btn(_('Sao chép'), 'copy', bkLight, S(24) + FW - S(100), @CopyMemoClick);
  b.Tag := PtrInt(Result);
  Inc(FY, H + S(10));
end;

procedure TSettingsForm.CopyMemoClick(Sender: TObject);
begin
  Clipboard.AsText := TMemo(TComponent(Sender).Tag).Text;
end;

procedure TSettingsForm.RefreshMcp;
var
  i: Integer;
  st: TMcpClientState;
  t: string;
begin
  for i := 0 to High(LblMcp) do
  begin
    if LblMcp[i] = nil then
      Continue;
    st := McpClientState(i);
    if st.Broken then
      t := _('tệp lỗi – bấm Thêm / sửa để sửa')
    else if st.Configured then
      t := _('đã thêm')
    else if st.Installed then
      t := _('có trên máy – chưa thêm')
    else
      t := _('chưa cài');
    LblMcp[i].Caption := MCP_CLIENTS[i].Name + ' · ' + t;
    if st.Configured and not st.Broken then
      LblMcp[i].Font.Color := ClrOk
    else if st.Broken then
      LblMcp[i].Font.Color := ClrWarn
    else
      LblMcp[i].Font.Color := ClrText;
  end;
end;

procedure TSettingsForm.McpAllClick(Sender: TObject);
var
  i: Integer;
  st: TMcpClientState;
  msg, res: string;
  any: Boolean;
begin
  res := '';
  any := False;
  Screen.Cursor := crHourGlass;
  try
    for i := 0 to High(MCP_CLIENTS) do
    begin
      st := McpClientState(i);
      if not st.Installed then
        Continue;
      any := True;
      if McpClientInstall(i, McpCliExe, McpExtraArgs, msg) then
        res := res + '✓ ' + MCP_CLIENTS[i].Name + LineEnding
      else
        res := res + '✗ ' + MCP_CLIENTS[i].Name + ': ' + msg + LineEnding;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  RefreshMcp;
  if not any then
    MessageDlg(AppName, _('Không thấy trợ lý AI nào trên máy. Cài Claude Desktop (claude.ai/download) hoặc bấm Thêm / sửa ở từng dòng.'),
      mtInformation, [mbOK], 0)
  else
    MessageDlg(AppName, res + LineEnding + _('Bước cuối: thoát hẳn trợ lý AI (Claude Desktop: chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại.') +
      LineEnding + LineEnding + _('Hỏi thử: "Trong thư mục D:\Karaoke có những file nào?"'), mtInformation, [mbOK], 0);
end;

procedure TSettingsForm.McpRowClick(Sender: TObject);
var
  i: Integer;
  ok: Boolean;
  msg: string;
begin
  i := TComponent(Sender).Tag div 10;
  if TComponent(Sender).Tag mod 10 = 1 then
    ok := McpClientUninstall(i, msg)
  else
    ok := McpClientInstall(i, McpCliExe, McpExtraArgs, msg);
  RefreshMcp;
  if ok then
    MessageDlg(AppName, MCP_CLIENTS[i].Name + ': ' + IfThen(TComponent(Sender).Tag mod 10 = 1, _('đã gỡ'), _('đã thêm')) +
      IfThen(msg <> '', LineEnding + msg, ''), mtInformation, [mbOK], 0)
  else
    MessageDlg(AppName, MCP_CLIENTS[i].Name + ': ' + msg, mtWarning, [mbOK], 0);
end;

procedure TSettingsForm.McpLogClick(Sender: TObject);
var
  fn: string;
begin
  fn := IncludeTrailingPathDelimiter(DataDir) + 'mcp-log.csv';
  if FileExists(fn) then
    OpenDocument(fn)
  else
    MessageDlg(AppName, _('Chưa có lần gọi nào từ trợ lý AI.'), mtInformation, [mbOK], 0);
end;

procedure TSettingsForm.RefreshXMenu;
var
  i: Integer;
  offs: string;
begin
  if XMenuOn = nil then
    Exit;
  FLoading := True;
  try
    XMenuOn.Checked := XMenuInstalled;
    offs := ',' + LowerCase(XMenuOff) + ',';
    for i := 0 to High(XMenuItemChk) do
    begin
      XMenuItemChk[i].Checked := Pos(',' + LowerCase(XMenuItems[i].Key) + ',', offs) = 0;
      XMenuItemChk[i].Enabled := XMenuSupported and XMenuOn.Checked;
    end;
  finally
    FLoading := False;
  end;
end;

procedure TSettingsForm.XMenuChange(Sender: TObject);
var
  i: Integer;
  offs: string;
  it: TXMenuItemArray;
begin
  if FLoading then
    Exit;
  it := XMenuItems;
  offs := '';
  for i := 0 to High(XMenuItemChk) do
    if not XMenuItemChk[i].Checked then
      offs := offs + IfThen(offs <> '', ',', '') + it[i].Key;
  SetXMenuOff(offs);
  if XMenuOn.Checked then
  begin
    if not XMenuInstall(offs) then
      MessageDlg(AppName, _('Không ghi được menu chuột phải vào registry.'), mtWarning, [mbOK], 0);
  end
  else
    XMenuRemove;
  RefreshXMenu;
end;

procedure TSettingsForm.LinkClick(Sender: TObject);
var
  k, a: Integer;
  f: TKitFound;
begin
  // Tag = chỉ số app × 10 + thao tác (0 mở · 1 cài / cài lại · 2 chọn đường dẫn · 3 trang giới thiệu)
  k := TComponent(Sender).Tag div 10;
  a := TComponent(Sender).Tag mod 10;
  if (k < 0) or (k > High(KIT_APPS)) then
    Exit;
  case TKitAction(a) of
    kaOpen: KitOpenApp(KIT_APPS[k].Key, [], '');
    kaInstall: KitInstallDialog(KIT_APPS[k].Key, '', f);
    kaChoose: KitChooseExe(KIT_APPS[k].Key, f);
    kaMove: KitMoveDialog(KIT_APPS[k].Key);
    kaAbout: OpenURL(KIT_APPS[k].Page);
  end;
  RefreshLinks;
end;

procedure TSettingsForm.ProClick(Sender: TObject);
begin
  ShowProActivate(Self);
  LblPro.Caption := ProSettingsText;
end;

procedure TSettingsForm.BuyClick(Sender: TObject);
begin
  OpenURL(LICENSE_BUY_URL);
end;

procedure TSettingsForm.CheckClick(Sender: TObject);
begin
  if Assigned(FOnCheck) then
    FOnCheck(Self);
end;

procedure TSettingsForm.CleanClick(Sender: TObject);
begin
  CleanUpdateLeftovers;
  RefreshClean;
end;

procedure ShowSettings(AOwner: TComponent; Page: Integer; OnCheckUpdate, OnRelaunch: TNotifyEvent);
var
  f: TSettingsForm;
begin
  f := TSettingsForm.CreateDlg(AOwner, OnCheckUpdate, OnRelaunch);
  try
    f.ShowPage(Page);
    f.ShowModal;
  finally
    f.Free;
  end;
end;

{ ───────── Giới thiệu (tGKIT mục 7 – thứ tự mục cố định) ───────── }

type
  TAboutForm = class(TShellDlg)
  private
    FOnUpdate, FOnGuide: TNotifyEvent;
    LblPro: TLabel;
    procedure UpdClick(Sender: TObject);
    procedure GuideClick(Sender: TObject);
    procedure LinkClick(Sender: TObject);
    procedure MailClick(Sender: TObject);
    procedure ProClick(Sender: TObject);
    procedure DonateClick(Sender: TObject);
    procedure CliGuideClick(Sender: TObject);
    procedure PolicyClick(Sender: TObject);
    procedure TermsClick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent);
  end;

constructor TAboutForm.CreateDlg(AOwner: TComponent);
var
  sb: TScrollBox;
  x, y, y0, tw: Integer;
  b: TTmkButton;
  box, bar: TShape;
  lbl: TLabel;

  function L(const Cap: string; Bold: Boolean; Clr: TColor; H: Integer): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := sb;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.ShowAccelChar := False;
    Result.Caption := Cap;
    Result.Font.Color := Clr;
    if Bold then
    begin
      Result.Font.Name := UIFontHead;
      Result.Font.Style := [fsBold];
    end;
    H := Max(H, WrapH(Cap, Result.Font, tw));
    Result.SetBounds(S(24), y, tw, H);
    Inc(y, H + S(4));
  end;

  function R(const Cap: string; Bold: Boolean; Clr: TColor; Click: TNotifyEvent): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := sb;
    Result.ShowAccelChar := False;
    Result.Caption := Cap;
    Result.Font.Color := Clr;
    if Bold then
    begin
      Result.Font.Name := UIFontHead;
      Result.Font.Style := [fsBold];
    end;
    if Assigned(Click) then
    begin
      Result.Cursor := crHandPoint;
      Result.Font.Style := Result.Font.Style + [fsUnderline];
      Result.OnClick := Click;
    end;
    Result.AutoSize := False;
    Result.SetBounds(x, y, TextW(Cap, Result.Font) + S(10), S(22));
    Inc(x, Result.Width);
  end;

  procedure Sep;
  begin
    R(' · ', False, ClrMuted, nil);
  end;

  procedure Gap;
  begin
    Inc(y, S(10));
  end;

  { biểu tượng Lucide 16px đầu dòng, chữ bắt đầu sau đó (như tfa_aboutform) }
  procedure Ico(const Name: string; C: Char);
  var
    im: TImage;
    pg: TPortableNetworkGraphic;
  begin
    im := TImage.Create(Self);
    im.Parent := sb;
    im.SetBounds(x, y + S(3), S(16), S(16));
    im.Stretch := True;
    pg := LoadIcon(Name, C, S(16));
    if pg <> nil then
      im.Picture.Assign(pg);
    Inc(x, S(24));
  end;

begin
  inherited CreateShell(AOwner, _('Giới thiệu ') + AppName, '', S(640));   // tGKIT mục 7: Giới thiệu rộng 640px (CreateShell tự co theo màn hình hẹp)
  BorderStyle := bsDialog;
  tw := ClientWidth - S(48) - S(16);
  b := FootBtn(_('Kiểm tra bản mới'), 'refresh-cw', S(24), @UpdClick);
  FootBtn(_('Kích hoạt Pro'), 'key-round', b.Left + b.Width + S(8), @ProClick);

  sb := TScrollBox.Create(Self);
  sb.Parent := Self;
  sb.Align := alClient;
  sb.BorderStyle := bsNone;
  sb.Color := clWhite;
  sb.HorzScrollBar.Visible := False;
  sb.VertScrollBar.Tracking := True;
  sb.VertScrollBar.Increment := S(24);

  y := S(14);
  L(_('Phiên bản ') + AppVersion + ' · ' + OSName, True, ClrInk, S(20));
  LblPro := L(ProStatusText, False, ClrPrimary, S(20));
  L(_('Một app gọn cho 4 việc: tVid dựng video, tKar làm karaoke, tAud sửa audio, tPix xem & sửa ảnh. Mở được project của phần mềm quen thuộc.'),
    False, ClrText, S(20));
  // khối tác giả + Ủng hộ (Chuẩn tKit 12/2026 – tGKIT mục 7): nền nhạt, vạch màu thương hiệu bên trái; TShape tạo trước để nằm dưới chữ
  Inc(y, S(4));
  box := TShape.Create(Self);
  box.Parent := sb;
  box.Shape := stRoundRect;
  box.Brush.Color := ClrSoft;
  box.Pen.Color := ClrLine;
  bar := TShape.Create(Self);
  bar.Parent := sb;
  bar.Brush.Color := ClrPrimary;
  bar.Pen.Style := psClear;
  y0 := y;
  Inc(y, S(8));
  x := S(40);
  Ico('code-xml', 'B');
  R(_('Phát triển bởi ') + Developer, True, ClrInk, nil);
  Sep;
  R(StringReplace(DeveloperUrl, 'https://', '', []), False, ClrPrimary, @LinkClick);
  Sep;
  R(DeveloperEmail, False, ClrPrimary, @MailClick);
  Inc(y, S(26));
  // Ủng hộ: đúng một dòng – không số tài khoản trong app, không nút / hộp nhắc, không liên quan Pro
  x := S(40);
  Ico('heart', 'R');
  R(_('Thấy app hữu ích?'), False, ClrText, nil);
  R(_('Ủng hộ tinsoftware'), True, ClrPrimary, @DonateClick);
  lbl := R(_('(cà phê giúp code chạy nhanh hơn)'), False, ClrMuted, nil);
  if lbl.Left + lbl.Width > S(24) + tw - S(8) then
  begin
    // không vừa dòng (cỡ chữ lớn, tiếng Anh…) → xuống dòng, thẳng hàng chữ sau biểu tượng
    Inc(y, S(22));
    lbl.SetBounds(S(40) + S(24), y, lbl.Width, lbl.Height);
  end;
  Inc(y, S(22) + S(8));
  box.SetBounds(S(24), y0, tw, y - y0);
  bar.SetBounds(S(24), y0 + S(6), S(3), y - y0 - S(12));
  Inc(y, S(10));
  // Hướng dẫn: tiêu đề riêng, hai link cùng một dòng (tGKIT mục 7 – bản mẫu tfa_aboutform)
  L(_('Hướng dẫn'), True, ClrInk, S(20));
  x := S(24);
  Ico('book-open', 'D');
  R(_('Hướng dẫn sử dụng (F1)'), False, ClrPrimary, @GuideClick);
  Inc(x, S(20));
  Ico('square-terminal', 'D');
  R(_('Hướng dẫn dòng lệnh'), False, ClrPrimary, @CliGuideClick);
  Inc(y, S(24));
  Gap;
  L(_('Quyền riêng tư'), True, ClrInk, S(20));
  L(_(PrivacyNote), False, ClrText, S(20));
  L(_('Dữ liệu lưu tại: ') + DataDir + IfThen(IsPortable, _('  (portable – cạnh file exe)'), ''), False, ClrMuted, S(20));
  x := S(24);
  R(_('Chính sách quyền riêng tư'), False, ClrPrimary, @PolicyClick);
  Sep;
  R(_('Điều khoản sử dụng'), False, ClrPrimary, @TermsClick);
  Inc(y, S(24));
  Gap;
  L(_('Bản quyền nội dung'), True, ClrInk, S(20));
  L(_(RightsNote), False, ClrWarn, S(20));
  Gap;
  L(_('Phím tắt'), True, ClrInk, S(20));
  L(_('F1 hướng dẫn · Ctrl+, cài đặt · Ctrl+1…4 chuyển chế độ · Esc về màn hình chính · Ctrl+S lưu · Ctrl+Z hoàn tác · Space phát / dừng (tVid, tAud, tPix) · S tách clip (tVid)'),
    False, ClrText, S(20));
  Gap;
  L(_('Dòng lệnh: tMediaKit-cli --help · Công cụ: ffmpeg, whisper.cpp, FluidSynth (tự tải khi cần), Demucs (tùy chọn).'), False,
    ClrMuted, S(18));
  L(_('Phông Chakra Petch, Exo 2 (SIL OFL) · biểu tượng Lucide (ISC) · soundfont GeneralUser GS (S. Christian Collins).'), False,
    ClrMuted, S(18));
  L(_('Mô hình làm sạch giọng nói RNNoise © Mozilla, Jean-Marc Valin, Xiph.Org Foundation (BSD-3-Clause).'), False, ClrMuted, S(18));
  Inc(y, S(6));
  ClientHeight := Min(FHd.Height + y + FFoot.Height, Screen.WorkAreaHeight * 85 div 100 - S(40));
end;

{ trang Liên hệ & Ủng hộ chung của tinsoftware – tài khoản soạn ở Quản trị › Giới thiệu, đổi không cần phát hành lại app }
procedure TAboutForm.DonateClick(Sender: TObject);
begin
  OpenURL(IfThen(CurLang = 'en', 'https://tinsoftware.net/en/about#lien-he', 'https://tinsoftware.net/gioi-thieu#lien-he'));  {noi18n}
end;

{ mục Dòng lệnh của hướng dẫn sử dụng trên kho phát hành }
procedure TAboutForm.CliGuideClick(Sender: TObject);
begin
  if CurLang = 'en' then
    OpenURL(GuideUrlEn + '#8-command-line')   {noi18n}
  else
    OpenURL(GuideUrlVi + '#8-dòng-lệnh');     {noi18n}
end;

procedure TAboutForm.PolicyClick(Sender: TObject);
begin
  OpenURL(AppPageUrl + '/privacy' + IfThen(CurLang = 'en', '#en', ''));  {noi18n}
end;

procedure TAboutForm.TermsClick(Sender: TObject);
begin
  OpenURL(AppPageUrl + '/terms' + IfThen(CurLang = 'en', '#en', ''));  {noi18n}
end;

procedure TAboutForm.UpdClick(Sender: TObject);
begin
  if Assigned(FOnUpdate) then
    FOnUpdate(Self);
end;

procedure TAboutForm.GuideClick(Sender: TObject);
begin
  if Assigned(FOnGuide) then
    FOnGuide(Self);
end;

procedure TAboutForm.LinkClick(Sender: TObject);
begin
  OpenURL(DeveloperUrl);
end;

procedure TAboutForm.MailClick(Sender: TObject);
begin
  OpenURL('mailto:' + DeveloperEmail + '?subject=' + AppName + '%20' + AppVersion);
end;

procedure TAboutForm.ProClick(Sender: TObject);
begin
  ShowProActivate(Self);
  LblPro.Caption := ProStatusText;
end;

procedure ShowAbout(AOwner: TComponent; OnUpdate, OnGuide: TNotifyEvent);
var
  f: TAboutForm;
begin
  f := TAboutForm.CreateDlg(AOwner);
  f.FOnUpdate := OnUpdate;
  f.FOnGuide := OnGuide;
  try
    f.ShowModal;
  finally
    f.Free;
  end;
end;

procedure TSettingsForm.RefreshBrowser;
begin
  if LblBrowser <> nil then
    LblBrowser.Caption := KitBrowserSummary('tmk');   {noi18n}
end;

procedure TSettingsForm.BrowserConnectClick(Sender: TObject);
var
  msg: string;
  n: Integer;
begin
  n := KitBrowserInstallAll('tmk', McpCliExe, msg);   {noi18n}
  RefreshBrowser;
  if n > 0 then
    MessageDlg(AppName, Format(_('Đã kết nối %d trình duyệt. Cài extension tKit tinsoftware rồi bấm Làm mới trong extension.'), [n]) +
      LineEnding + LineEnding + Trim(msg), mtInformation, [mbOK], 0)
  else
    MessageDlg(AppName, Trim(msg), mtWarning, [mbOK], 0);
end;

procedure TSettingsForm.BrowserRemoveClick(Sender: TObject);
var
  b: TKitBrowser;
  m, all: string;
begin
  all := '';
  for b := Low(TKitBrowser) to High(TKitBrowser) do
    if KitBrowserState('tmk', b).Registered then   {noi18n}
    begin
      KitBrowserUninstall('tmk', b, m);   {noi18n}
      all := all + m + LineEnding;
    end;
  RefreshBrowser;
  MessageDlg(AppName, IfThen(all <> '', Trim(all), _('Chưa kết nối trình duyệt nào.')), mtInformation, [mbOK], 0);
end;

end.
