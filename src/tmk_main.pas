{ tMediaKit – cửa sổ chính: thanh đầu tGKIT (Ngôn ngữ · Cỡ chữ · Hướng dẫn F1 · Giới thiệu · Cài đặt Ctrl+, · Cập nhật) +
  thanh trạng thái (trạng thái trái · ô giới thiệu app tinsoftware phải) + màn hình chính 4 thẻ chế độ; bấm thẻ / kéo thả file → mở chế độ
  (TModeView: tmk_pix, tmk_aud, tmk_kar, tmk_vid) – mỗi chế độ tạo một lần, giữ trạng thái khi về Trang chính.
  Kéo thả file (hoặc mở bằng "tMediaKit <file>") → nhận chế độ theo đuôi file (tmk_modes).
  Giao diện dựng bằng code, không .lfm; mọi kích thước qua S() / FS() (tGKIT mục 3). }
unit tmk_main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, Dialogs, LCLType, Types, Menus, ComCtrls,
  tmk_ui, tmk_menu, tmk_modes, tmk_view, tmk_update, tmk_recent;

type
  { TModeCard – thẻ chọn chế độ: biểu tượng, tên (tVid…), tiêu đề, mô tả; rê chuột viền xanh }

  TModeCard = class(TCustomControl)
  private
    FMode: TMode;
    FHot: Boolean;
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
  public
    constructor Create(AOwner: TComponent; AMode: TMode); reintroduce;
    { chiều cao đủ hiện hết mô tả khi thẻ rộng W }
    function NeededHeight(W: Integer): Integer;
    property Mode: TMode read FMode;
    property OnClick;
  end;

  TModePick = procedure(M: TMode) of object;

  { TModeSwitch – thanh chuyển chế độ trên thanh đầu (chỉ hiện khi đang ở một chế độ): chế độ đang mở tô xanh, ghi rõ
    "tVid · Dựng video"; các chế độ khác chỉ biểu tượng + tên ngắn – bấm để chuyển thẳng (Ctrl+1…4) }
  TModeSwitch = class(TCustomControl)
  private
    FActive: TMode;
    FHot: Integer;            // -1 = không
    FCompact: Boolean;        // chật: chế độ đang mở cũng chỉ ghi tên ngắn
    FOnPick: TModePick;
    function SegText(M: TMode): string;
    function SegWidth(M: TMode): Integer;
    function SegAt(X: Integer): Integer;
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    function NeededWidth(Compact: Boolean): Integer;
    procedure SetActive(M: TMode);
    property Compact: Boolean read FCompact write FCompact;
    property OnPick: TModePick read FOnPick write FOnPick;
  end;

  TRecentPick = procedure(Idx: Integer) of object;

  { TRecentList – file / project mở gần đây ở màn hình chính: biểu tượng chế độ · tên file · thư mục · thời gian }
  TRecentList = class(TCustomControl)
  private
    FItems: TRecentItems;
    FHot: Integer;
    FOnPick: TRecentPick;
    function RowH: Integer;
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetItems(const A: TRecentItems);
    property Items: TRecentItems read FItems;
    property OnPick: TRecentPick read FOnPick write FOnPick;
  end;

  { TMainForm }

  TMainForm = class(TForm)
  private
    { ===== TRƯỜNG GIAO DIỆN: mọi trường trỏ tới component do BuildUI tạo – CHỈ khai báo giữa FUiFirst và FUiLast, và CHỈ
      kiểu lớp TComponent (hoặc mảng tĩnh của chúng). Không string / mảng động / số / record / luồng ở đây. DestroyUi (đổi
      ngôn ngữ / cỡ chữ) chỉ quét khối này, gán nil ô trỏ vào component vừa huỷ; CheckUiFields (chạy thử) kiểm tra. ===== }
    FUiFirst: Pointer;
    Header: TTmkHeader;
    Body: TPanel;
    LblAsk: TLabel;
    LblDrop: TLabel;
    Cards: array[TMode] of TModeCard;
    Switch: TModeSwitch;
    LblRecent, LblRecentClear: TLabel;
    Recent: TRecentList;
    HdrBar: TPanel;
    BtnVer, BtnCheck: TTmkButton;   // BtnVer: nút phiên bản cố định (tGKIT mục 5) – xanh mới nhất · cam có bản mới · đỏ đã cũ
    BtnLang, BtnZoom, BtnHelp, BtnAbout, BtnSettings: TTmkButton;
    LangMenu, ZoomMenu: TTmkPopup;
    StatusBar: TPanel;
    LblStatus: TLabel;
    Promo: TTmkPromo;
    FUiLast: Pointer;
    // ===== hết khối trường giao diện – dưới đây giữ nguyên khi dựng lại giao diện =====
    { 4 chế độ: KHÔNG huỷ khi dựng lại – mỗi chế độ tự dựng lại giao diện của nó (TModeView.Relive), project / hoàn tác /
      việc nền / xem trước giữ nguyên }
    Views: array[TMode] of TModeView;
    ActiveView: TModeView;
    // tự cập nhật (quy tắc chung tKit – tmk_update)
    FVerFull, FVerShort: string;
    MovedTimer: TTimer;
    InboxTimer: TTimer;
    FInboxQueue: TStringArray;   // tham số đã nhận (phiên gửi đã thoát), chờ lúc không có hộp thoại để mở
    FInboxBusy: Boolean;   // hộp thư một cửa sổ (tmk_single) – mở file từ menu chuột phải khi app đang chạy
    FInboxLater: TStringArray;   // "Để sau": tham số chờ chế độ đích xong việc / hết thay đổi chưa lưu
    DlgTimer: TTimer;   // TMK_DLG – mở sẵn một hộp thoại để chụp ảnh (tGKIT mục 7)
    UpdTimer: TTimer;
    UpdThread: TThread;
    UpdSilent: Boolean;
    UpdInfo: TUpdateInfo;
    UpdZip: string;
    // đổi ngôn ngữ / cỡ chữ áp dụng ngay: dựng lại giao diện trong cùng cửa sổ (RebuildUI), việc của các chế độ chạy tiếp
    FBuilt: Boolean;              // đã dựng giao diện lần đầu (BuildUI lần sau không đặt lại vị trí / kích thước / OnShow / đồng hồ)
    FRebuilding, FReliveQueued, FReopenSettings: Boolean;
    FReliveSteps: TStringList;    // chạy thử: TMK_RELANG / TMK_REZOOM – mỗi dòng "ngôn ngữ|cỡ chữ"
    FReliveAt: QWord;
    FReliveLog: string;
    ReliveTimer: TTimer;          // chạy thử (chỉ khi đặt biến TMK_RELANG / TMK_REZOOM)
    ReliveWait: TTimer;           // đang mở hộp thoại: chờ đóng rồi mới dựng lại
    procedure ReliveWaitTick(Sender: TObject);
    procedure QueueRelive;
    procedure ReliveAsync(Data: PtrInt);
    function CanRebuild: Boolean;
    procedure RebuildUI;
    procedure DestroyUi;
    function CheckUiFields: string;
    procedure ReliveTestTick(Sender: TObject);
    procedure SettingsLangZoom(Sender: TObject);
    procedure BuildUI;
    procedure GoHome(Sender: TObject);
    procedure FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure LayoutHeader;
    procedure RefreshVerBtn;
    procedure VerClick(Sender: TObject);
    procedure MoveSelf(Sender: TObject);
    procedure MovedTick(Sender: TObject);
    { mọi chế độ đã mở (không chỉ chế độ đang xem) đồng ý rời đi – chế độ còn việc / thay đổi chưa lưu được mở ra để hỏi }
    function AllCanLeave: Boolean;
    function AnyJobRunning: Boolean;
    procedure InboxTick(Sender: TObject);
    { chế độ sẽ nhận các tham số A (không dò ffprobe) và chế độ đó có đang bận / có thay đổi sẽ bị thay không }
    function InboxTarget(const A: TStringArray; out V: TModeView; out Replace: Boolean): Boolean;
    function InboxPending(const A: TStringArray): Boolean;
    procedure DlgTick(Sender: TObject);
    { tham số mở app (file / thư mục, --mode tvid|tkar|taud|tpix) – lần đầu và khi lần mở sau chuyển sang (tmk_single) }
    procedure HandleArgs(const A: TStringArray);
    procedure HeaderResize(Sender: TObject);
    procedure SwitchPick(M: TMode);
    procedure RecentPick(Idx: Integer);
    procedure RecentClearClick(Sender: TObject);
    procedure RefreshRecent;
    procedure StartCheck(Silent: Boolean);
    procedure CheckClick(Sender: TObject);
    procedure UpdClick(Sender: TObject);
    procedure UpdTick(Sender: TObject);
    procedure OfferUpdate;
    procedure ApplyDownloaded;
    procedure BodyResize(Sender: TObject);
    procedure CardClick(Sender: TObject);
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure OpenDropped(Files: TStrings);
    procedure FormShowFirst(Sender: TObject);
    procedure OpenMode(AMode: TMode; const FileName: string);
    function HdrBtn(const Cap, AIcon, AHint: string; Ev: TNotifyEvent): TTmkButton;
    procedure LangClick(Sender: TObject);
    procedure LangPick(Sender: TObject);
    procedure ZoomClick(Sender: TObject);
    procedure ZoomPick(Sender: TObject);
    procedure HelpClick(Sender: TObject);
    procedure AboutClick(Sender: TObject);
    procedure SettingsClick(Sender: TObject);
    procedure RelaunchApp(Sender: TObject);
    procedure PromoHide(Sender: TObject);
    procedure LayoutStatus(Sender: TObject);
    procedure AppException(Sender: TObject; E: Exception);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

var
  MainForm: TMainForm;

implementation

uses
  StrUtils, Process, tmk_proform, tmk_kitlink, tmk_single, tmk_xmenu, tmk_mcpclients, tmk_cli, tmk_brand, tmk_i18n, tmk_sys, tmk_media, tmk_pix, tmk_aud, tmk_kar, tmk_vid, tmk_upddlg, tmk_settings, tmk_guideform, tmk_tools,
  tkit_link, tkit_browser;

type
  { hỏi máy chủ cập nhật / tải gói cập nhật trong luồng nền – giao diện hỏi Finished theo bộ đếm giờ }
  TUpdCheckThread = class(TThread)
  public
    Info: TUpdateInfo;
    Done: Boolean;
  protected
    procedure Execute; override;
  end;

  TUpdDownloadThread = class(TThread)
  public
    Info: TUpdateInfo;
    Zip, Err: string;
    Ok, Done: Boolean;
  protected
    procedure Execute; override;
  end;

procedure TUpdCheckThread.Execute;
begin
  try
    Info := CheckForUpdate;
  except
    on E: Exception do
      Info.Err := E.Message;
  end;
  Done := True;
end;

procedure TUpdDownloadThread.Execute;
begin
  try
    Ok := DownloadUpdate(Info, Zip, Err);
  except
    on E: Exception do
      Err := E.Message;
  end;
  Done := True;
end;

function ViewClassOf(M: TMode): TModeViewClass;
begin
  case M of
    mdPix: Result := TPixView;
    mdAud: Result := TAudView;
    mdKar: Result := TKarView;
    mdVid: Result := TVidView;
  else
    Result := TVidView;
  end;
end;

{ TModeCard }

constructor TModeCard.Create(AOwner: TComponent; AMode: TMode);
begin
  inherited Create(AOwner);
  FMode := AMode;
  DoubleBuffered := True;
  Cursor := crHandPoint;
  Color := clWhite;
end;

procedure TModeCard.MouseEnter;
begin
  inherited MouseEnter;
  FHot := True;
  Invalidate;
end;

procedure TModeCard.MouseLeave;
begin
  inherited MouseLeave;
  FHot := False;
  Invalidate;
end;

procedure TModeCard.Paint;
var
  r: TRect;
  pad, ico, y: Integer;
  ts: TTextStyle;
begin
  // nền trang (góc bo lộ ra) rồi thẻ trắng bo góc
  Canvas.Brush.Color := ClrBg;
  Canvas.FillRect(ClientRect);
  Canvas.Brush.Color := clWhite;
  if FHot then
  begin
    Canvas.Pen.Color := ClrPrimary;
    Canvas.Pen.Width := Max(1, S(2));
  end
  else
  begin
    Canvas.Pen.Color := ClrLine;
    Canvas.Pen.Width := 1;
  end;
  Canvas.RoundRect(0, 0, Width - 1, Height - 1, S(16), S(16));
  Canvas.Pen.Width := 1;

  pad := S(20);
  ico := S(40);
  if FHot then
    DrawIcon(Canvas, MODE_ICONS[FMode], 'B', pad, pad, ico)
  else
    DrawIcon(Canvas, MODE_ICONS[FMode], 'D', pad, pad, ico);

  Canvas.Brush.Style := bsClear;
  // tên chế độ (tVid…) – phông tiêu đề; màu chữ giao diện, không dùng màu logo (tGKIT mục 2)
  y := pad + ico + S(14);
  Canvas.Font.Name := UIFontHead;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Size := FS(16);
  Canvas.Font.Color := ClrInk;
  Canvas.TextOut(pad, y, MODE_NAMES[FMode]);
  y := y + Canvas.TextHeight('Ag') + S(2);
  Canvas.Font.Size := FS(11);
  Canvas.Font.Color := ClrPrimary;
  Canvas.TextOut(pad, y, ModeTitle(FMode));
  y := y + Canvas.TextHeight('Ag') + S(10);

  // mô tả – tự xuống dòng trong khung
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Style := [];
  Canvas.Font.Size := FS(9);
  Canvas.Font.Color := ClrMuted;
  ts := Canvas.TextStyle;
  ts.Wordbreak := True;
  ts.SingleLine := False;
  ts.Clipping := True;
  r := Types.Rect(pad, y, Width - pad, Height - pad);
  Canvas.TextRect(r, r.Left, r.Top, ModeDesc(FMode), ts);
  Canvas.Brush.Style := bsSolid;
end;

function TModeCard.NeededHeight(W: Integer): Integer;
var
  words: TStringArray;
  i, lines, lw, sp: Integer;
  h1, h2, h3: Integer;
begin
  Canvas.Font.Name := UIFontHead;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Size := FS(16);
  h1 := Canvas.TextHeight('Ag');
  Canvas.Font.Size := FS(11);
  h2 := Canvas.TextHeight('Ag');
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Style := [];
  Canvas.Font.Size := FS(9);
  h3 := Canvas.TextHeight('Ag');
  // ngắt dòng như TextRect (Wordbreak) trong khung rộng W - 2 lề
  words := ModeDesc(FMode).Split([' ']);
  sp := Canvas.TextWidth(' ');
  lines := 1;
  lw := 0;
  for i := 0 to High(words) do
  begin
    if (lw > 0) and (lw + sp + Canvas.TextWidth(words[i]) > W - S(40)) then
    begin
      Inc(lines);
      lw := Canvas.TextWidth(words[i]);
    end
    else
      lw := lw + IfThen(lw > 0, sp, 0) + Canvas.TextWidth(words[i]);
  end;
  Result := S(20) + S(40) + S(14) + h1 + S(2) + h2 + S(10) + lines * h3 + S(24);
end;

{ KitOnMoved của tMediaKit (skill tkit-link mục 6c): lối tắt đã được KitHandleMoved sửa; ở đây sửa menu chuột phải Explorer,
  đường dẫn tMediaKit-cli trong cấu hình các trợ lý AI đã thêm tmediakit và ở các trình duyệt đã kết nối extension tKit. Dữ liệu portable đi theo thư mục cài, danh sách
  Mở gần đây trỏ tới file của người dùng nên không đổi. }
procedure TmkAfterMove(const OldDir, NewDir: string);
var
  i: Integer;
  msg: string;
begin
  XMenuRefresh(XMenuOff);
  for i := 0 to High(MCP_CLIENTS) do
    if McpClientState(i).Configured then
      McpClientInstall(i, McpCliExe, McpExtraArgs, msg);
  KitBrowserRefresh('tmk', McpCliExe);   // extension trình duyệt: ghi lại đường dẫn tMediaKit-cli mới   {noi18n}
end;

{ TModeSwitch }

constructor TModeSwitch.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHot := -1;
  DoubleBuffered := True;
  Cursor := crHandPoint;
  Visible := False;
end;

function TModeSwitch.SegText(M: TMode): string;
begin
  if (M = FActive) and not FCompact then
    Result := MODE_NAMES[M] + ' · ' + ModeTitle(M)
  else
    Result := MODE_NAMES[M];
end;

function TModeSwitch.SegWidth(M: TMode): Integer;
begin
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Size := FS(9);
  Canvas.Font.Style := [fsBold];
  Result := S(12) + S(18) + S(8) + Canvas.TextWidth(SegText(M)) + S(14);
end;

function TModeSwitch.NeededWidth(Compact: Boolean): Integer;
var
  m: TMode;
  old: Boolean;
begin
  old := FCompact;
  FCompact := Compact;
  Result := S(8);
  for m := Low(TMode) to High(TMode) do
    Result := Result + SegWidth(m) + S(4);
  FCompact := old;
end;

function TModeSwitch.SegAt(X: Integer): Integer;
var
  m: TMode;
  x0: Integer;
begin
  Result := -1;
  x0 := S(4);
  for m := Low(TMode) to High(TMode) do
  begin
    if (X >= x0) and (X < x0 + SegWidth(m)) then
      Exit(Ord(m));
    x0 := x0 + SegWidth(m) + S(4);
  end;
end;

procedure TModeSwitch.SetActive(M: TMode);
begin
  FActive := M;
  Invalidate;
end;

procedure TModeSwitch.Paint;
var
  m: TMode;
  x0, w, h, y0: Integer;
  t: string;
begin
  Canvas.Brush.Color := ClrNavy;
  Canvas.FillRect(ClientRect);
  h := Height - S(8);
  y0 := S(4);
  // khung chung bo góc
  Canvas.Brush.Color := ClrNavy2;
  Canvas.Pen.Color := HexToColor('#334155');
  Canvas.RoundRect(0, 0, Width - 1, Height - 1, S(12), S(12));
  x0 := S(4);
  for m := Low(TMode) to High(TMode) do
  begin
    w := SegWidth(m);
    if m = FActive then
    begin
      Canvas.Brush.Color := ClrPrimary;
      Canvas.Pen.Color := ClrPrimary;
      Canvas.RoundRect(x0, y0, x0 + w, y0 + h, S(9), S(9));
    end
    else if FHot = Ord(m) then
    begin
      Canvas.Brush.Color := HexToColor('#334155');
      Canvas.Pen.Color := HexToColor('#334155');
      Canvas.RoundRect(x0, y0, x0 + w, y0 + h, S(9), S(9));
    end;
    DrawIcon(Canvas, MODE_ICONS[m], 'W', x0 + S(12), y0 + (h - S(18)) div 2, S(18));
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Name := UIFontBody;
    Canvas.Font.Size := FS(9);
    Canvas.Font.Style := [fsBold];
    if m = FActive then
      Canvas.Font.Color := clWhite
    else
      Canvas.Font.Color := HexToColor('#CBD5E1');
    t := SegText(m);
    Canvas.TextOut(x0 + S(12) + S(18) + S(8), y0 + (h - Canvas.TextHeight(t)) div 2, t);
    Canvas.Brush.Style := bsSolid;
    x0 := x0 + w + S(4);
  end;
end;

procedure TModeSwitch.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  k := SegAt(X);
  if k <> FHot then
  begin
    FHot := k;
    if k >= 0 then
    begin
      Hint := MODE_NAMES[TMode(k)] + ' · ' + ModeTitle(TMode(k)) + ' (Ctrl+' + IntToStr(k + 1) + ')';   {noi18n}
      ShowHint := True;
    end;
    Invalidate;
  end;
end;

procedure TModeSwitch.MouseLeave;
begin
  inherited MouseLeave;
  FHot := -1;
  Invalidate;
end;

procedure TModeSwitch.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  k := SegAt(X);
  if (Button = mbLeft) and (k >= 0) and (TMode(k) <> FActive) and Assigned(FOnPick) then
    FOnPick(TMode(k));
end;

{ TRecentList }

constructor TRecentList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHot := -1;
  DoubleBuffered := True;
  Color := ClrBg;
end;

function TRecentList.RowH: Integer;
begin
  Result := S(36);
end;

procedure TRecentList.SetItems(const A: TRecentItems);
begin
  FItems := A;
  FHot := -1;
  Invalidate;
end;

procedure TRecentList.Paint;
var
  i, y, x, tw, n: Integer;
  nm, dir, tm: string;
  r: TRect;
  ts: TTextStyle;
begin
  Canvas.Brush.Color := ClrBg;
  Canvas.FillRect(ClientRect);
  n := Min(Length(FItems), Height div RowH);
  ts := Canvas.TextStyle;
  ts.Clipping := True;
  ts.EndEllipsis := True;
  ts.SingleLine := True;
  ts.Layout := tlCenter;
  for i := 0 to n - 1 do
  begin
    y := i * RowH;
    Canvas.Pen.Color := ClrLine;
    if i = FHot then
      Canvas.Brush.Color := HexToColor('#EFF6FF')
    else
      Canvas.Brush.Color := clWhite;
    Canvas.RoundRect(0, y, Width - 1, y + RowH - S(4), S(8), S(8));
    DrawIcon(Canvas, MODE_ICONS[FItems[i].Mode], 'D', S(12), y + (RowH - S(4) - S(18)) div 2, S(18));
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Name := UIFontBody;
    Canvas.Font.Size := FS(9);
    // chế độ · tên file (đậm) · thư mục (mờ) · thời gian bên phải
    x := S(40);
    Canvas.Font.Style := [fsBold];
    Canvas.Font.Color := ClrPrimary;
    Canvas.TextOut(x, y + (RowH - S(4) - Canvas.TextHeight('Ag')) div 2, MODE_NAMES[FItems[i].Mode]);
    x := x + S(46);
    Canvas.Font.Color := ClrInk;
    nm := ExtractFileName(FItems[i].Path);
    dir := ExtractFileDir(FItems[i].Path);
    tm := FormatDateTime('dd/mm/yyyy hh:nn', FItems[i].When);   {noi18n}
    Canvas.Font.Style := [];
    tw := Canvas.TextWidth(tm);
    Canvas.Font.Style := [fsBold];
    r := Types.Rect(x, y, Min(x + Canvas.TextWidth(nm), Width - tw - S(40)), y + RowH - S(4));
    Canvas.TextRect(r, r.Left, r.Top, nm, ts);
    Canvas.Font.Style := [];
    Canvas.Font.Color := ClrMuted;
    r := Types.Rect(r.Right + S(12), y, Width - tw - S(28), y + RowH - S(4));
    if r.Right > r.Left + S(40) then
      Canvas.TextRect(r, r.Left, r.Top, dir, ts);
    Canvas.TextOut(Width - tw - S(14), y + (RowH - S(4) - Canvas.TextHeight('Ag')) div 2, tm);
    Canvas.Brush.Style := bsSolid;
  end;
end;

procedure TRecentList.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  k := Y div RowH;
  if (k >= Length(FItems)) or (k >= Height div RowH) then
    k := -1;
  if k <> FHot then
  begin
    FHot := k;
    if k >= 0 then
    begin
      Cursor := crHandPoint;
      Hint := FItems[k].Path;
      ShowHint := True;
    end
    else
      Cursor := crDefault;
    Invalidate;
  end;
end;

procedure TRecentList.MouseLeave;
begin
  inherited MouseLeave;
  FHot := -1;
  Invalidate;
end;

procedure TRecentList.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  k: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  k := Y div RowH;
  if (Button = mbLeft) and (k >= 0) and (k < Length(FItems)) and Assigned(FOnPick) then
    FOnPick(k);
end;

{ TMainForm }

constructor TMainForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner, 1);
  BuildUI;
  FBuilt := True;
  // chạy thử đổi ngôn ngữ / cỡ chữ ngay (TMK_RELANG / TMK_REZOOM) – không đặt biến thì không có đồng hồ này
  if (GetEnvironmentVariable('TMK_RELANG') <> '') or (GetEnvironmentVariable('TMK_REZOOM') <> '') then
  begin
    ReliveTimer := TTimer.Create(Self);
    ReliveTimer.Interval := 200;
    ReliveTimer.OnTimer := @ReliveTestTick;
    ReliveTimer.Enabled := True;
  end;
end;

destructor TMainForm.Destroy;
begin
  Application.RemoveAsyncCalls(Self);
  FReliveSteps.Free;
  inherited Destroy;
end;

procedure TMainForm.BuildUI;
var
  m: TMode;
  i: Integer;
  mi: TMenuItem;
begin
  Caption := AppName + ' – ' + _(AppTagline);
  if not FBuilt then   // dựng lại (đổi ngôn ngữ / cỡ chữ): giữ vị trí, kích thước, trạng thái cửa sổ
  begin
    Width := Min(S(1180), Screen.WorkAreaWidth - S(40));
    Height := Min(S(760), Screen.WorkAreaHeight - S(60));
    Position := poScreenCenter;
    OnShow := @FormShowFirst;
  end;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := ClrBg;
  AllowDropFiles := True;
  OnDropFiles := @FormDropFiles;
  Application.OnException := @AppException;
  KeyPreview := True;
  OnKeyDown := @FormKey;
  OnCloseQuery := @FormCloseQuery;

  Header := TTmkHeader.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;
  HdrBar := TPanel.Create(Self);
  HdrBar.Parent := Header;
  HdrBar.Align := alRight;
  HdrBar.BevelOuter := bvNone;
  HdrBar.Color := ClrNavy;
  Switch := TModeSwitch.Create(Self);
  Switch.Parent := Header;
  Switch.OnPick := @SwitchPick;
  Header.OnResize := @HeaderResize;
  // tGKIT mục 5: nút nền tối chỉ có biểu tượng (rê chuột xem tên) – Ngôn ngữ · Cỡ chữ · Hướng dẫn · Giới thiệu · Cài đặt
  BtnLang := HdrBtn(IfThen(IsVi, 'VI', 'EN'), 'languages', 'Ngôn ngữ / Language', @LangClick);   {noi18n}
  BtnLang.IconOnly := False;
  BtnLang.FitWidth;
  BtnZoom := HdrBtn('', 'a-large-small', _('Cỡ chữ & giao diện') + ' (' + IntToStr(UiZoom) + '%)', @ZoomClick);
  BtnHelp := HdrBtn('', 'book-open', _('Hướng dẫn sử dụng (F1)'), @HelpClick);
  BtnAbout := HdrBtn('', 'info', _('Giới thiệu, kiểm tra bản mới, phím tắt'), @AboutClick);
  BtnSettings := HdrBtn('', 'settings-2', _('Cài đặt (Ctrl+,)'), @SettingsClick);
  BtnCheck := nil;
  LangMenu := TTmkPopup.Create(Self);
  for i := 0 to 2 do
  begin
    mi := TMenuItem.Create(LangMenu);
    case i of
      0: mi.Caption := 'Tiếng Việt';   {noi18n}
      1: mi.Caption := 'English';   {noi18n}
    else
      mi.Caption := _('Theo hệ thống');
    end;
    mi.Tag := i;
    mi.OnClick := @LangPick;
    LangMenu.Items.Add(mi);
  end;
  ZoomMenu := TTmkPopup.Create(Self);
  for i := 0 to High(UI_ZOOMS) do
  begin
    mi := TMenuItem.Create(ZoomMenu);
    mi.Caption := IntToStr(UI_ZOOMS[i]) + '%';
    mi.Tag := UI_ZOOMS[i];
    mi.Checked := UI_ZOOMS[i] = UiZoom;
    mi.OnClick := @ZoomPick;
    ZoomMenu.Items.Add(mi);
  end;
  // nút phiên bản – ĐẦU dãy nút bên phải, luôn hiện (Chuẩn tKit 12/2026, tGKIT mục 5)
  BtnVer := TTmkButton.Create(Self);
  BtnVer.Parent := HdrBar;
  BtnVer.Kind := bkGhost;
  BtnVer.ShowHint := True;
  BtnVer.OnClick := @VerClick;
  Header.OnLogoClick := @AboutClick;   // bấm logo = Giới thiệu
  Header.Hint := Format(_('Giới thiệu %s'), [AppName]);
  Header.ShowHint := True;
  SettingsMoveSelf := @MoveSelf;
  KitOnMoved := @TmkAfterMove;
  if not FBuilt then   // đồng hồ giữ nguyên khi dựng lại giao diện
  begin
    // vừa được Di chuyển… tới đây: xoá thư mục cũ & sửa lối tắt sau khi cửa sổ đã hiện (bản cũ còn đang thoát)
    MovedTimer := TTimer.Create(Self);
    MovedTimer.Interval := 1500;
    MovedTimer.OnTimer := @MovedTick;
    MovedTimer.Enabled := True;
    UpdTimer := TTimer.Create(Self);
    UpdTimer.Interval := 300;
    UpdTimer.Enabled := False;
    UpdTimer.OnTimer := @UpdTick;
  end;
  LayoutHeader;

  // thanh trạng thái (tGKIT mục 9): trái = trạng thái · phải = ô giới thiệu app tinsoftware (chuột phải để ẩn)
  StatusBar := TPanel.Create(Self);
  StatusBar.Parent := Self;
  StatusBar.Align := alBottom;
  StatusBar.Height := S(30);
  StatusBar.BevelOuter := bvNone;
  StatusBar.Color := ClrSoft;
  StatusBar.ParentColor := False;
  StatusBar.OnResize := @LayoutStatus;
  LblStatus := TLabel.Create(Self);
  LblStatus.Parent := StatusBar;
  LblStatus.ShowAccelChar := False;
  LblStatus.Font.Color := ClrMuted;
  LblStatus.Caption := AppName + ' · ' + _('Kéo thả file vào cửa sổ để mở đúng chế độ');
  Promo := TTmkPromo.Create(Self);
  Promo.Parent := StatusBar;
  Promo.AddApp('TVA_LOGO_64', 'tVideoAuto', _('Tải, ghi live, xử lý & đăng video tự động'), TvaUrl);
  Promo.AddApp('TFA_LOGO_64', 'tFolderAudit', _('Dung lượng & phân quyền thư mục'), TfaUrl);
  Promo.AddApp('TNK_LOGO_64', 'tNetKit', _('Quét mạng & kiểm kê thiết bị cho IT'), TnkUrl);
  Promo.AddApp('TCK_LOGO_64', 'tCleanKit', _('Dọn rác máy tính, rác AI & ứng dụng an toàn'), TckUrl);
  Promo.OnHideRequest := @PromoHide;
  Promo.OnChange := @LayoutStatus;
  Promo.Visible := not CfgPromoHidden;

  Body := TPanel.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.BevelOuter := bvNone;
  Body.Color := ClrBg;
  Body.OnResize := @BodyResize;

  LblAsk := TLabel.Create(Self);

  LblAsk.ShowAccelChar := False;
  LblAsk.Parent := Body;
  LblAsk.Caption := _('Bạn muốn làm gì?');
  LblAsk.Font.Name := UIFontHead;
  LblAsk.Font.Style := [fsBold];
  LblAsk.Font.Size := FS(15);
  LblAsk.Font.Color := ClrInk;

  for m := Low(TMode) to High(TMode) do
  begin
    Cards[m] := TModeCard.Create(Self, m);
    Cards[m].Parent := Body;
    Cards[m].OnClick := @CardClick;
  end;

  LblDrop := TLabel.Create(Self);

  LblDrop.ShowAccelChar := False;
  LblDrop.Parent := Body;
  LblDrop.Caption := _('Hoặc kéo thả video, nhạc, ảnh, file karaoke hay project vào cửa sổ – tMediaKit tự mở đúng chế độ.');
  LblDrop.Font.Color := ClrMuted;
  LblDrop.Font.Size := FS(9);

  LblRecent := TLabel.Create(Self);
  LblRecent.ShowAccelChar := False;
  LblRecent.Parent := Body;
  LblRecent.Caption := _('Mở gần đây');
  LblRecent.Font.Name := UIFontHead;
  LblRecent.Font.Style := [fsBold];
  LblRecent.Font.Size := FS(11);
  LblRecent.Font.Color := ClrInk;
  LblRecentClear := TLabel.Create(Self);
  LblRecentClear.ShowAccelChar := False;
  LblRecentClear.Parent := Body;
  LblRecentClear.Caption := _('Xóa danh sách');
  LblRecentClear.Font.Color := ClrPrimary;
  LblRecentClear.Font.Size := FS(9);
  LblRecentClear.Cursor := crHandPoint;
  LblRecentClear.OnClick := @RecentClearClick;
  Recent := TRecentList.Create(Self);
  Recent.Parent := Body;
  Recent.OnPick := @RecentPick;
  RefreshRecent;
end;

procedure TMainForm.RefreshRecent;
var
  a: TRecentItems;
begin
  if Recent = nil then
    Exit;
  a := RecentList;
  Recent.SetItems(a);
  LblRecent.Visible := Length(a) > 0;
  LblRecentClear.Visible := Length(a) > 0;
  Recent.Visible := Length(a) > 0;
  BodyResize(nil);
end;

procedure TMainForm.RecentPick(Idx: Integer);
var
  it: TRecentItem;
begin
  if (Idx < 0) or (Idx > High(Recent.Items)) then
    Exit;
  it := Recent.Items[Idx];
  if not (FileExists(it.Path) or DirectoryExists(it.Path)) then
  begin
    RefreshRecent;
    Exit;
  end;
  OpenMode(it.Mode, it.Path);
end;

procedure TMainForm.RecentClearClick(Sender: TObject);
begin
  RecentClear;
  RefreshRecent;
end;

procedure TMainForm.SwitchPick(M: TMode);
begin
  OpenMode(M, '');
end;

procedure TMainForm.HeaderResize(Sender: TObject);
begin
  LayoutHeader;
end;

{ 4 thẻ một hàng (thẻ hẹp tới S(190) vẫn 4 cột), không thì 2 × 2; nội dung canh giữa, rộng tối đa S(1120);
  bên dưới: Mở gần đây (file / project) tới hết chiều cao }
procedure TMainForm.BodyResize(Sender: TObject);
var
  cols, gap, cw, ch, x0, y0, wide, i, rows, need, minH: Integer;
  m: TMode;
begin
  if (LblDrop = nil) or (Recent = nil) then   // BuildUI chưa xong
    Exit;
  gap := S(16);
  wide := Min(Body.ClientWidth - S(48), S(1120));
  x0 := (Body.ClientWidth - wide) div 2;
  if (wide - 3 * gap) div 4 >= S(190) then
    cols := 4
  else
    cols := 2;
  cw := (wide - (cols - 1) * gap) div cols;
  ch := S(150);
  for m := Low(TMode) to High(TMode) do
    ch := Max(ch, Cards[m].NeededHeight(cw));
  y0 := S(24);
  LblAsk.SetBounds(x0, y0, wide, LblAsk.Height);
  y0 := y0 + LblAsk.Height + S(16);
  // cửa sổ thấp: thẻ thấp lại (mô tả bị cắt bớt) để Mở gần đây còn ít nhất 3 dòng
  rows := (4 + cols - 1) div cols;
  minH := S(150);
  need := LblDrop.Height + S(24);
  if Recent.Visible then
    need := need + S(22) + LblRecent.Height + S(8) + Min(3, Length(Recent.Items)) * S(36) + S(12);
  if y0 + rows * (ch + gap) + need > Body.ClientHeight then
    ch := Max(minH, (Body.ClientHeight - y0 - need) div rows - gap);
  i := 0;
  for m := Low(TMode) to High(TMode) do
  begin
    Cards[m].SetBounds(x0 + (i mod cols) * (cw + gap), y0 + (i div cols) * (ch + gap), cw, ch);
    Inc(i);
  end;
  y0 := y0 + ((4 + cols - 1) div cols) * (ch + gap) + S(2);
  LblDrop.SetBounds(x0, y0, wide, LblDrop.Height);
  y0 := y0 + LblDrop.Height + S(22);
  LblRecent.SetBounds(x0, y0, LblRecent.Width, LblRecent.Height);
  LblRecentClear.SetBounds(x0 + wide - LblRecentClear.Width, y0 + (LblRecent.Height - LblRecentClear.Height) div 2,
    LblRecentClear.Width, LblRecentClear.Height);
  y0 := y0 + LblRecent.Height + S(8);
  Recent.SetBounds(x0, y0, wide, Max(0, Body.ClientHeight - y0 - S(12)));
end;

procedure TMainForm.CardClick(Sender: TObject);
begin
  OpenMode((Sender as TModeCard).Mode, '');
end;

{ kéo thả (cả thư mục, nhiều file): đang ở một chế độ dùng được hết các file → đưa vào chế độ đó (VD tVid nhận nhạc làm
  track âm thanh, tKar nhận nhạc + lời cùng lúc); không thì chọn chế độ hợp với đa số file (project được ưu tiên),
  đuôi lạ thì hỏi ffprobe (có hình → tVid, chỉ có tiếng → tAud) }
procedure TMainForm.FormDropFiles(Sender: TObject; const FileNames: array of string);
var
  L: TStringList;
  i: Integer;
begin
  L := TStringList.Create;
  try
    for i := 0 to High(FileNames) do
      L.Add(FileNames[i]);
    OpenDropped(L);
  finally
    L.Free;
  end;
end;

procedure TMainForm.OpenDropped(Files: TStrings);
var
  L, use: TStringList;
  i, best: Integer;
  m, pick: TMode;
  score: array[TMode] of Integer;
  sr: TSearchRec;
  d, skipped: string;
  all: Boolean;
  v: TModeView;
  minf: TMediaInfo;

  function GuessMode(const FN: string; out AMode: TMode): Boolean;
  begin
    Result := ModeOfFile(FN, AMode);
    if Result or not FFmpegReady then
      Exit;
    minf := Probe(FN);
    if minf.HasVideo and (minf.Duration > 0) then
    begin
      AMode := mdVid;
      Result := True;
    end
    else if minf.HasAudio then
    begin
      AMode := mdAud;
      Result := True;
    end;
  end;

begin
  L := TStringList.Create;
  use := TStringList.Create;
  try
    // thư mục → các file trong đó (không đi sâu), theo tên
    for i := 0 to Files.Count - 1 do
      if DirectoryExists(Files[i]) then
      begin
        d := IncludeTrailingPathDelimiter(Files[i]);
        if FindFirst(d + '*', faAnyFile, sr) = 0 then
        try
          repeat
            if (sr.Attr and faDirectory) = 0 then
              L.Add(d + sr.Name);
          until FindNext(sr) <> 0;
        finally
          FindClose(sr);
        end;
      end
      else if FileExists(Files[i]) then
        L.Add(Files[i]);
    if L.Count = 0 then
      Exit;
    L.Sort;
    // 1. chế độ đang mở dùng được hết → không chuyển chế độ
    if ActiveView <> nil then
    begin
      all := True;
      for i := 0 to L.Count - 1 do
        if not ActiveView.Accepts(L[i]) then
          all := False;
      if all then
      begin
        ActiveView.OpenFiles(L);
        Exit;
      end;
    end;
    // 2. chế độ hợp với đa số file; project quyết định luôn
    for m := Low(TMode) to High(TMode) do
      score[m] := 0;
    for i := 0 to L.Count - 1 do
      if GuessMode(L[i], m) then
      begin
        if FileKindOf(L[i]) in [fkVidProject, fkKarProject] then
          Inc(score[m], 1000)
        else
          Inc(score[m]);
      end;
    best := 0;
    pick := mdVid;
    for m := Low(TMode) to High(TMode) do
      if score[m] > best then
      begin
        best := score[m];
        pick := m;
      end;
    if best = 0 then
    begin
      MessageDlg(AppName, Format(_('Chưa nhận ra loại file: %s'), [ExtractFileName(L[0])]), mtWarning, [mbOK], 0);
      Exit;
    end;
    OpenMode(pick, '');
    v := ActiveView;
    if v = nil then
      Exit;
    skipped := '';
    for i := 0 to L.Count - 1 do
      if v.Accepts(L[i]) or (GuessMode(L[i], m) and (m = pick)) then
        use.Add(L[i])
      else
        skipped := skipped + ExtractFileName(L[i]) + LineEnding;
    if use.Count > 0 then
      v.OpenFiles(use);
    if skipped <> '' then
      MessageDlg(AppName, Format(_('Đã mở bằng %s. Các file không hợp chế độ này được bỏ qua:'), [MODE_NAMES[pick]]) +
        LineEnding + skipped, mtInformation, [mbOK], 0);
  finally
    use.Free;
    L.Free;
  end;
end;

{ mở bằng "tMediaKit <file>" (Explorer › Mở bằng) → vào đúng chế độ sau khi cửa sổ hiện }
procedure TMainForm.FormShowFirst(Sender: TObject);
var
  a: TStringArray;
  i: Integer;
  m: TMode;
begin
  OnShow := nil;
  CleanTemp;
  RefreshVerBtn;
  // tự kiểm tra bản mới khi mở app – tối đa 1 lần / ngày, im lặng nếu lỗi mạng
  if UpdateCheckDue and (GetEnvironmentVariable('TMK_OPEN') = '') and (GetEnvironmentVariable('TMK_DLG') = '') then
    StartCheck(True);
  // ảnh chụp hộp thoại (CI): TMK_DLG=about|settings|pro|update|guide – mở sau khi cửa sổ chính đã vẽ xong
  if GetEnvironmentVariable('TMK_DLG') <> '' then
  begin
    DlgTimer := TTimer.Create(Self);
    DlgTimer.Interval := 800;
    DlgTimer.OnTimer := @DlgTick;
    DlgTimer.Enabled := True;
  end;
  // kiểm thử / ảnh chụp: TMK_OPEN=tvid|tkar|taud|tpix mở sẵn chế độ đó
  if ModeOfKey(GetEnvironmentVariable('TMK_OPEN'), m) then
    OpenMode(m, '');
  a := nil;
  for i := 1 to ArgCount do
  begin
    SetLength(a, Length(a) + 1);
    a[High(a)] := Arg(i);
  end;
  HandleArgs(a);
  // một cửa sổ: lần mở sau (menu chuột phải, tKit Link) chuyển file sang đây
  SingleRegister;
  InboxTimer := TTimer.Create(Self);
  InboxTimer.Interval := 500;
  InboxTimer.OnTimer := @InboxTick;
  InboxTimer.Enabled := True;
  // menu chuột phải Explorer đã bật: exe dời chỗ / đổi ngôn ngữ → ghi lại (Windows)
  XMenuRefresh(XMenuOff);
end;

procedure TMainForm.HandleArgs(const A: TStringArray);
var
  L: TStringList;
  i: Integer;
  m, forced: TMode;
  hasForced: Boolean;
begin
  // tKit Link / menu chuột phải: "tMediaKit --mode tvid|tkar|taud|tpix [file]" mở thẳng chế độ (cap "mode");
  // "--page <chế độ>" như "--mode" – extension trình duyệt (tkit.open, PROTOCOL mục 3) mở trang bằng --page
  hasForced := False;
  forced := mdVid;
  for i := 0 to High(A) - 1 do
    if ((A[i] = '--mode') or (A[i] = '--page')) and ModeOfKey(A[i + 1], m) then
    begin
      forced := m;
      hasForced := True;
    end;
  L := TStringList.Create;
  try
    for i := 0 to High(A) do
      if ((i = 0) or ((A[i - 1] <> '--moved-from') and (A[i - 1] <> '--mode') and (A[i - 1] <> '--page'))) and (FileExists(A[i]) or DirectoryExists(A[i])) then
        L.Add(A[i]);   // bỏ thư mục cũ sau --moved-from (Di chuyển… – chưa xoá kịp)
    if hasForced then
    begin
      if (L.Count > 0) and FileExists(L[0]) then
        OpenMode(forced, L[0])
      else
        OpenMode(forced, '');
    end
    else if L.Count > 0 then
      OpenDropped(L);
  finally
    L.Free;
  end;
end;

function TMainForm.InboxTarget(const A: TStringArray; out V: TModeView; out Replace: Boolean): Boolean;
var
  i: Integer;
  m, pick: TMode;
  files: TStringList;
  score: array[TMode] of Integer;
  all: Boolean;
  hasForced: Boolean;
begin
  V := nil;
  Replace := False;
  hasForced := False;
  pick := mdVid;
  files := TStringList.Create;
  try
    for i := 0 to High(A) do
      if ((A[i] = '--mode') or (A[i] = '--page')) and (i < High(A)) and ModeOfKey(A[i + 1], m) then
      begin
        pick := m;
        hasForced := True;
      end
      else if (A[i] <> '') and (A[i][1] <> '-') and FileExists(A[i]) then
        files.Add(A[i]);
    if files.Count = 0 then
      Exit(False);   // chỉ chuyển chế độ / đưa cửa sổ lên – không mất gì, không hỏi
    if not hasForced then
    begin
      // như OpenDropped: chế độ đang mở nhận hết → ở lại; không thì chế độ hợp với đa số file (không dò ffprobe ở đây)
      all := ActiveView <> nil;
      if all then
        for i := 0 to files.Count - 1 do
          if not ActiveView.Accepts(files[i]) then
            all := False;
      if all then
        pick := ActiveView.Mode
      else
      begin
        for m := Low(TMode) to High(TMode) do
          score[m] := 0;
        for i := 0 to files.Count - 1 do
          if ModeOfFile(files[i], m) then
            Inc(score[m], IfThen(FileKindOf(files[i]) in [fkVidProject, fkKarProject], 1000, 1));
        i := 0;
        for m := Low(TMode) to High(TMode) do
          if score[m] > i then
          begin
            i := score[m];
            pick := m;
          end;
        if i = 0 then
          Exit(False);
      end;
    end;
    V := Views[pick];
    if V = nil then
      Exit(False);
    // tVid: thả clip là THÊM vào dòng thời gian (không mất gì); chỉ project .tmkv mới thay project đang mở
    Replace := pick <> mdVid;
    if not Replace then
      for i := 0 to files.Count - 1 do
        if FileKindOf(files[i]) = fkVidProject then
          Replace := True;
    Result := V.JobRunning or (Replace and V.Dirty);
  finally
    files.Free;
  end;
end;

function TMainForm.InboxPending(const A: TStringArray): Boolean;
var
  v: TModeView;
  r: Boolean;
begin
  Result := InboxTarget(A, v, r);
end;

procedure TMainForm.InboxTick(Sender: TObject);
var
  a: TStringArray;
  i: Integer;
  v: TModeView;
  replace: Boolean;
  msg: string;
begin
  // nhận ngay (phiên gửi chỉ chờ 10 giây) rồi xếp hàng; đang có hộp thoại (lưu, Cài đặt, hỏi…) thì để sau – không mở lồng
  a := SingleTake;
  for i := 0 to High(a) do
  begin
    SetLength(FInboxQueue, Length(FInboxQueue) + 1);
    FInboxQueue[High(FInboxQueue)] := a[i];
  end;
  if FInboxBusy or (Application.ModalLevel > 0) then
    Exit;
  // "Để sau": chế độ đích đã xong việc / đã lưu → mở các file đang chờ
  if (Length(FInboxLater) > 0) and not InboxPending(FInboxLater) then
  begin
    a := FInboxLater;
    FInboxLater := nil;
    FInboxBusy := True;
    try
      HandleArgs(a);
    finally
      FInboxBusy := False;
    end;
  end;
  if Length(FInboxQueue) = 0 then
    Exit;
  a := FInboxQueue;
  FInboxQueue := nil;
  // đưa cửa sổ lên trước rồi mở (gom mọi lần gọi trong ~0,5 giây – chọn nhiều file trong Explorer)
  if WindowState = wsMinimized then
    WindowState := wsNormal;
  Application.Restore;
  Application.BringToFront;
  BringToFront;
  FInboxBusy := True;
  try
    // chế độ đích đang chạy việc / có thay đổi sẽ bị thay → hỏi, không lặng lẽ thay (skill tkit-link mục 7c).
    // Không có "Mở cửa sổ mới": mỗi thư mục dữ liệu chỉ một phiên (khoá running.lock) → "Để sau" giữ việc đang làm
    if InboxTarget(a, v, replace) then
    begin
      if v.JobRunning and replace and v.Dirty then
        // đang chạy việc VÀ có thay đổi chưa lưu: nói rõ cả hai – bấm nút đầu là mất cả thay đổi
        msg := Format(_('%s đang có việc chạy và có thay đổi chưa lưu. Dừng việc đó và bỏ thay đổi để mở file mới?'),
          [MODE_NAMES[v.Mode]])
      else if v.JobRunning then
        msg := Format(_('%s đang có việc chạy. Dừng việc đó để mở file mới?'), [MODE_NAMES[v.Mode]])
      else
        msg := Format(_('%s có thay đổi chưa lưu. Bỏ thay đổi để mở file mới?'), [MODE_NAMES[v.Mode]]);
      case AskAction3(msg, IfThen(v.JobRunning, IfThen(replace and v.Dirty, _('Dừng, bỏ thay đổi & mở file mới'),
        _('Dừng & làm việc mới')), _('Bỏ thay đổi & mở file mới')),
        _('Để sau (giữ việc đang làm)')) of
        1:
          begin
            if v.JobRunning then
              v.StopJob;
            if replace then
              v.DropChanges;
          end;
        2:
          begin
            for i := 0 to High(a) do
            begin
              SetLength(FInboxLater, Length(FInboxLater) + 1);
              FInboxLater[High(FInboxLater)] := a[i];
            end;
            v.ShowNote(_('File mới sẽ được mở khi việc đang làm xong (hoặc sau khi lưu).'));
            Exit;
          end;
      else
        Exit;
      end;
    end;
    HandleArgs(a);
  finally
    FInboxBusy := False;
  end;
end;

{ TMK_DLG (ảnh chụp CI, tGKIT mục 7): mở sẵn một hộp thoại – bản mới dùng dữ liệu giả, không tải gì }
procedure TMainForm.DlgTick(Sender: TObject);
var
  u: TUpdateInfo;
  k: string;
begin
  DlgTimer.Enabled := False;
  k := LowerCase(GetEnvironmentVariable('TMK_DLG'));
  if k = 'about' then
    ShowAbout(Self, @CheckClick, @HelpClick)
  else if k = 'settings' then
    SettingsClick(nil)
  else if k = 'pro' then
    ShowProActivate(Self)
  else if k = 'guide' then
    ShowGuide(gkUser)
  else if k = 'update' then
  begin
    u := Default(TUpdateInfo);
    u.Ok := True;
    u.Newer := True;
    u.Version := '9.9.9';
    u.Published := FormatDateTime('yyyy-mm-dd', Date);
    u.AssetName := 'tMediaKit-win64.zip';   {noi18n}
    u.AssetUrl := 'https://example.invalid/tMediaKit-win64.zip';   {noi18n}
    u.AssetSize := 21 * 1024 * 1024;
    u.Notes := '## Mới' + LineEnding + '- Kiểm tra SHA-256 mọi công cụ tải về (ffmpeg, whisper.cpp, mô hình, FluidSynth)' + LineEnding +   {noi18n}
      '- Mở file từ menu chuột phải khi đang bận: hỏi Dừng & làm việc mới / Để sau' + LineEnding +   {noi18n}
      '## Sửa lỗi' + LineEnding + '- Tải tiếp mô hình nhận dạng giọng nói không còn hỏng khi tệp cũ sai' + LineEnding + LineEnding +   {noi18n}
      '## English' + LineEnding + '- SHA-256 check for every downloaded tool' + LineEnding +   {noi18n}
      '- Files sent from the Explorer menu while busy: Stop & start new / Later';   {noi18n}
    UpdateDialog(u, True);   // chỉ để chụp – bỏ qua lựa chọn
  end;
end;

procedure TMainForm.OpenMode(AMode: TMode; const FileName: string);
var
  v: TModeView;
begin
  // chuyển chế độ không mất việc đang làm (mỗi chế độ giữ nguyên tới khi đóng app) → không hỏi lưu
  if (ActiveView <> nil) and (ActiveView.Mode <> AMode) then
  begin
    StopPlay;
    ActiveView.Visible := False;
    ActiveView := nil;
  end;
  v := Views[AMode];
  if v = nil then
  begin
    v := ViewClassOf(AMode).Create(Self, AMode);
    v.Parent := Self;
    v.Align := alClient;
    v.OnHome := @GoHome;
    Views[AMode] := v;
  end;
  Body.Visible := False;
  v.Visible := True;
  v.BringToFront;
  ActiveView := v;
  Caption := AppName + ' – ' + MODE_NAMES[AMode] + ' · ' + ModeTitle(AMode);
  Switch.SetActive(AMode);
  Switch.Visible := True;
  LayoutHeader;
  if FileName <> '' then
    v.OpenFile(FileName);
end;

procedure TMainForm.GoHome(Sender: TObject);
begin
  if ActiveView = nil then
    Exit;
  StopPlay;
  ActiveView.Visible := False;
  ActiveView := nil;
  Body.Visible := True;
  Caption := AppName + ' – ' + _(AppTagline);
  Switch.Visible := False;
  RefreshRecent;
end;

{ phím tắt của chế độ – trừ khi đang gõ chữ trong ô nhập (chỉ Esc và Ctrl+… đi tiếp) }
procedure TMainForm.FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  typing: Boolean;
begin
  if (Key = VK_F1) and (Shift = []) then
  begin
    Key := 0;
    HelpClick(nil);
    Exit;
  end;
  if (Key = VK_OEM_COMMA) and (Shift = [ssCtrl]) then
  begin
    Key := 0;
    SettingsClick(nil);
    Exit;
  end;
  // Ctrl+1…4: chuyển thẳng sang tVid / tKar / tAud / tPix
  if (Key >= VK_1) and (Key <= VK_4) and (Shift = [ssCtrl]) then
  begin
    OpenMode(TMode(Key - VK_1), '');
    Key := 0;
    Exit;
  end;
  if ActiveView = nil then
    Exit;
  typing := (ActiveControl is TCustomEdit) or (ActiveControl is TCustomComboBox);
  // ô chọn dạng danh sách (không gõ chữ được): chỉ phím điều hướng thuộc về nó – phím chữ (R xoay ảnh…) vẫn là phím tắt
  if (ActiveControl is TCustomComboBox) and (TComboBox(ActiveControl).Style in [csDropDownList, csOwnerDrawFixed, csOwnerDrawVariable])
    and not TCustomComboBox(ActiveControl).DroppedDown then
    typing := Key in [VK_UP, VK_DOWN, VK_HOME, VK_END, VK_PRIOR, VK_NEXT, VK_RETURN, VK_F4];
  // thanh trượt / ô tích đang giữ tiêu điểm: ← → (và Space) là của control đó, không chuyển ảnh / phát nhạc
  if (ActiveControl is TCustomTrackBar) and (Key in [VK_LEFT, VK_RIGHT, VK_UP, VK_DOWN, VK_HOME, VK_END, VK_PRIOR, VK_NEXT]) then
    typing := True;
  if (ActiveControl is TCustomCheckBox) and (Key = VK_SPACE) then
    typing := True;
  if typing and (Key <> VK_ESCAPE) and not (ssCtrl in Shift) then
    Exit;
  if ActiveView.HandleKey(Key, Shift) then
    Key := 0;
end;

{ ───────── tự cập nhật ───────── }

procedure TMainForm.LayoutHeader;
var
  x, k, left0: Integer;
  b: TTmkButton;
  bs: array[0..4] of TTmkButton;
  pass: Integer;
begin
  // vùng bên trái thuộc logo (+ thanh chuyển chế độ nếu đang ở một chế độ)
  Header.Canvas.Font.Name := UIFontBody;
  Header.Canvas.Font.Size := FS(8);
  left0 := S(66) + Max(S(130), Header.Canvas.TextWidth(Header.SubTitle)) + S(24);
  bs[0] := BtnLang;
  bs[1] := BtnZoom;
  bs[2] := BtnHelp;
  bs[3] := BtnAbout;
  bs[4] := BtnSettings;   // Cài đặt ngoài cùng bên phải
  // nút phiên bản đầu dãy, đủ chữ; thiếu chỗ (chạm logo / thanh chuyển chế độ) → còn biểu tượng + số phiên bản, không bao giờ ẩn
  for pass := 0 to 1 do
  begin
    if pass = 0 then
      BtnVer.Caption := FVerFull
    else
      BtnVer.Caption := FVerShort;
    BtnVer.FitWidth;
    x := S(12);
    BtnVer.SetBounds(x, (Header.Height - BtnVer.Height) div 2, BtnVer.Width, BtnVer.Height);
    x := x + BtnVer.Width + S(8);
    for k := 0 to 4 do
    begin
      b := bs[k];
      b.SetBounds(x, (Header.Height - b.Height) div 2, b.Width, b.Height);
      x := x + b.Width + S(4);
    end;
    HdrBar.Width := x + S(8);
    k := Header.ClientWidth - HdrBar.Width - S(16) - left0;   // chỗ còn lại giữa logo và dãy nút
    if (Switch <> nil) and Switch.Visible then
    begin
      if k >= Switch.NeededWidth(True) then
        Break;
    end
    else if Header.ClientWidth - HdrBar.Width >= Header.LogoWidth + S(12) then
      Break;
  end;
  // thanh chuyển chế độ: giữa phần logo và nhóm nút bên phải; chật thì chỉ ghi tên ngắn
  if (Switch <> nil) and Switch.Visible then
  begin
    Switch.Compact := Switch.NeededWidth(False) > k;
    Switch.SetBounds(left0 + Max(0, (k - Switch.NeededWidth(Switch.Compact)) div 2), (Header.Height - S(44)) div 2,
      Max(0, Min(k, Switch.NeededWidth(Switch.Compact))), S(44));
  end;
end;

function TMainForm.HdrBtn(const Cap, AIcon, AHint: string; Ev: TNotifyEvent): TTmkButton;
begin
  Result := TTmkButton.Create(Self);
  Result.Parent := HdrBar;
  Result.Kind := bkGhost;
  Result.Icon := AIcon;
  Result.Caption := Cap;
  Result.IconOnly := Cap = '';
  Result.Hint := AHint;
  Result.ShowHint := True;
  Result.OnClick := Ev;
  Result.FitWidth;
end;

procedure TMainForm.LangClick(Sender: TObject);
var
  p: TPoint;
  i: Integer;
begin
  for i := 0 to LangMenu.Items.Count - 1 do
    LangMenu.Items[i].Checked := False;
  case CfgLang of
    'vi': LangMenu.Items[0].Checked := True;
    'en': LangMenu.Items[1].Checked := True;
  else
    LangMenu.Items[2].Checked := True;
  end;
  p := BtnLang.ClientToScreen(Point(0, BtnLang.Height));
  LangMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.LangPick(Sender: TObject);
var
  v: string;
begin
  case (Sender as TMenuItem).Tag of
    0: v := 'vi';
    1: v := 'en';
  else
    v := 'auto';
  end;
  if v = CfgLang then
    Exit;
  SetCfgLang(v);
  QueueRelive;   // áp dụng ngay – dựng lại giao diện sau khi menu đóng
end;

procedure TMainForm.ZoomClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnZoom.ClientToScreen(Point(0, BtnZoom.Height));
  ZoomMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.ZoomPick(Sender: TObject);
var
  z, i: Integer;
begin
  z := (Sender as TMenuItem).Tag;
  for i := 0 to ZoomMenu.Items.Count - 1 do
    ZoomMenu.Items[i].Checked := ZoomMenu.Items[i].Tag = z;
  if z = CfgZoom then
    Exit;
  SetCfgZoom(z);
  QueueRelive;
end;

{ ---------- đổi ngôn ngữ / cỡ chữ áp dụng ngay (dựng lại giao diện, không mở lại app) ----------
  Giao diện dựng bằng mã một lần theo ngôn ngữ (_()) và cỡ chữ (S() / FS()) → đổi thì dựng lại TOÀN BỘ giao diện trong
  CÙNG cửa sổ (giữ vị trí, kích thước, phóng to, Application.MainForm):
    1. huỷ mọi component của cửa sổ trừ đồng hồ (Di chuyển…, hộp thư một cửa sổ, cập nhật, TMK_DLG) và 4 chế độ;
    2. xoá con trỏ cũ (chỉ khối trường giao diện FUiFirst … FUiLast), BuildUI lại (FBuilt: không đặt lại vị trí / OnShow /
       đồng hồ);
    3. mỗi chế độ đã mở tự dựng lại giao diện của nó (TModeView.Relive) – ĐỐI TƯỢNG chế độ giữ nguyên: project chưa lưu,
       lịch sử hoàn tác, bản làm việc, việc nền (ffmpeg dựng / xuất video, karaoke, audio, ảnh hàng loạt, whisper, tải công
       cụ) cùng tiến độ và …Done, xem trước (ffplay), khung xem trước đang lấy;
    4. khôi phục chế độ đang xem, nút phiên bản, tiêu đề.
  Kiểm tra / tải bản mới (UpdThread), hộp thư một cửa sổ (FInboxQueue / FInboxLater) là trường của form – chạy tiếp.
  Việc thoát app (FormCloseQuery: hỏi lưu, dừng phát, dọn tạm) không chạy vì form không bị huỷ. }

procedure TMainForm.QueueRelive;
begin
  if FReliveQueued then
    Exit;
  FReliveQueued := True;
  // chạy sau khi menu / nút gọi đã xong – huỷ chính menu đang bấm trong lúc xử lý sự kiện của nó là lỗi
  Application.QueueAsyncCall(@ReliveAsync, 0);
end;

{ hộp thoại modal đang mở (lưu file, hỏi, Cài đặt…) – không thể huỷ chủ / nút gọi nó → dùng cách cũ }
function TMainForm.CanRebuild: Boolean;
var
  i: Integer;
begin
  Result := not FRebuilding;
  if not Result then
    Exit;
  if Application.ModalLevel > 0 then
    Exit(False);
  for i := 0 to Screen.FormCount - 1 do
    if (Screen.Forms[i] <> Self) and (fsModal in Screen.Forms[i].FormState) then
      Exit(False);
end;

procedure TMainForm.ReliveAsync(Data: PtrInt);
var
  reopen: Boolean;
begin
  FReliveQueued := False;
  reopen := FReopenSettings;
  FReopenSettings := False;
  if not CanRebuild then
  begin
    // hộp thoại đang mở: hoãn tới khi đóng rồi tự áp dụng – không hỏi mở lại (project chưa lưu / việc đang xuất giữ nguyên)
    if ReliveWait = nil then
    begin
      ReliveWait := TTimer.Create(Self);
      ReliveWait.Interval := 400;
      ReliveWait.OnTimer := @ReliveWaitTick;
    end;
    ReliveWait.Enabled := True;
    FReopenSettings := reopen;
    if LblStatus <> nil then
      LblStatus.Caption := AppName + ' · ' + _('Ngôn ngữ / cỡ chữ mới sẽ áp dụng khi đóng hộp thoại.');
    Exit;
  end;
  try
    I18nInit(CfgLang);
    TranslateLclStrings;
    UiZoom := CfgZoom;
    RebuildUI;
  except
    on E: Exception do
    begin
      // giao diện có thể đã hỏng giữa chừng – báo rồi mở lại app (vẫn hỏi lưu project / dừng việc của từng chế độ)
      MessageDlg(AppName, _('Không áp dụng ngay được ngôn ngữ / cỡ chữ mới: ') + E.Message + LineEnding + LineEnding +
        _('tMediaKit sẽ mở lại để áp dụng.'), mtWarning, [mbOK], 0);
      RelaunchApp(Self);
      Exit;
    end;
  end;
  if reopen then
    SettingsClick(nil);   // đổi trong Cài đặt: mở lại Cài đặt ở ngôn ngữ / cỡ chữ mới
end;

procedure TMainForm.ReliveWaitTick(Sender: TObject);
begin
  if not CanRebuild then
    Exit;
  ReliveWait.Enabled := False;
  QueueRelive;
end;

{ huỷ mọi component của cửa sổ trừ đồng hồ và 4 chế độ; xong gán nil trường giao diện còn trỏ vào cái đã huỷ }
procedure TMainForm.DestroyUi;
var
  freed, keep: TFPList;
  i: Integer;
  m: TMode;
  c: TComponent;
  p: PPointer;
begin
  freed := TFPList.Create;
  keep := TFPList.Create;
  try
    keep.Add(MovedTimer);
    keep.Add(UpdTimer);
    if InboxTimer <> nil then
      keep.Add(InboxTimer);
    if DlgTimer <> nil then
      keep.Add(DlgTimer);
    if ReliveTimer <> nil then
      keep.Add(ReliveTimer);
    if ReliveWait <> nil then
      keep.Add(ReliveWait);
    for m := Low(TMode) to High(TMode) do
      if Views[m] <> nil then
        keep.Add(Views[m]);
    for i := 0 to ComponentCount - 1 do
      if keep.IndexOf(Components[i]) < 0 then
        CollectOwned(freed, Components[i]);
    // huỷ từ cuối – component huỷ thì tự rời danh sách của chủ (và có thể kéo theo con), nên tìm lại mỗi lượt
    repeat
      c := nil;
      for i := ComponentCount - 1 downto 0 do
        if keep.IndexOf(Components[i]) < 0 then
        begin
          c := Components[i];
          Break;
        end;
      if c <> nil then
        c.Free;
    until c = nil;
    // control còn gắn vào form mà không thuộc form (hiếm) cũng huỷ – trừ chế độ
    for i := ControlCount - 1 downto 0 do
      if keep.IndexOf(Controls[i]) < 0 then
        Controls[i].Free;
    { xoá con trỏ cũ: chỉ trong khối FUiFirst…FUiLast (chỉ trường kiểu component) – BuildUI gán lại cái nó tạo; trường số /
      chuỗi / mảng động ngoài khối không bao giờ bị ghi đè }
    p := PPointer(@FUiFirst);
    Inc(p);
    while PtrUInt(p) < PtrUInt(@FUiLast) do
    begin
      if (p^ <> nil) and (freed.IndexOf(p^) >= 0) then
        p^ := nil;
      Inc(p);
    end;
  finally
    keep.Free;
    freed.Free;
  end;
end;

{ chạy thử (TMK_RELIVE_LOG): khối trường giao diện của form và của từng chế độ – mọi ô là nil hoặc component còn sống.
  '' nếu ổn, không thì mô tả ô sai đầu tiên }
function TMainForm.CheckUiFields: string;
var
  live: TFPList;
  m: TMode;
begin
  live := TFPList.Create;
  try
    CollectOwned(live, Self);
    Result := CheckUiBlock(@FUiFirst, @FUiLast, live);
  finally
    live.Free;
  end;
  if Result <> '' then
    Exit('TMainForm ' + Result);  {noi18n}
  for m := Low(TMode) to High(TMode) do
    if Views[m] <> nil then
    begin
      Result := Views[m].CheckUi;
      if Result <> '' then
        Exit;
    end;
end;

procedure TMainForm.RebuildUI;
var
  ws: TWindowState;
  m: TMode;
  av: TModeView;
begin
  FRebuilding := True;
  ws := WindowState;
  av := ActiveView;
  DisableAutoSizing;
  try
    DestroyUi;
    BuildUI;
    // chế độ: đưa lên trên (thứ tự canh lề: thanh đầu / thanh trạng thái mới tạo sau – chế độ alClient chiếm phần còn lại)
    for m := Low(TMode) to High(TMode) do
      if Views[m] <> nil then
        Views[m].Relive;
  finally
    EnableAutoSizing;
  end;
  if av <> nil then
  begin
    Body.Visible := False;
    av.Visible := True;
    av.BringToFront;
    Caption := AppName + ' – ' + MODE_NAMES[av.Mode] + ' · ' + ModeTitle(av.Mode);
    Switch.SetActive(av.Mode);
    Switch.Visible := True;
  end;
  if UpdThread is TUpdDownloadThread then
    Caption := AppName + ' – ' + Format(_('Đang tải bản %s…'), [UpdInfo.Version]);
  RefreshVerBtn;
  LayoutHeader;
  LayoutStatus(nil);
  if av = nil then
    LblStatus.Caption := AppName + ' · ' + _('Đã áp dụng ngôn ngữ và cỡ chữ mới.');
  if WindowState <> ws then
    WindowState := ws;
  FRebuilding := False;
end;

{ chạy thử (chỉ khi đặt biến môi trường): TMK_RELANG=en,vi,en · TMK_REZOOM=125,100 (lượt thứ i dùng mục thứ i của mỗi danh
  sách) · TMK_RELIVE_EVERY=<ms> (mặc định 2000) · TMK_RELIVE_START=<ms> lượt đầu (mặc định EVERY + 3000) · TMK_RELIVE_LOG=<tệp> ghi mỗi lượt: thời gian dựng,
  RSS, việc nền đang chạy, uifields · TMK_RELIVE_QUIT=<ms> đóng app sau lượt cuối (đo rò bộ nhớ bằng bản -gh).
  Ngôn ngữ / cỡ chữ chỉ đổi trong bộ nhớ – không ghi cấu hình của người dùng }
procedure TMainForm.ReliveTestTick(Sender: TObject);
var
  ln, lg, zm, rss, jobs: string;
  p, k: Integer;
  t0: QWord;
  sl: TStringList;
  f: TextFile;
  m: TMode;

  procedure LogLine(const L: string);
  begin
    if FReliveLog = '' then
      Exit;
    AssignFile(f, FReliveLog);
    try
      if FileExists(FReliveLog) then
        Append(f)
      else
        Rewrite(f);
      WriteLn(f, L);
      CloseFile(f);
    except
    end;
  end;

begin
  if FReliveSteps = nil then
  begin
    FReliveSteps := TStringList.Create;
    sl := TStringList.Create;
    try
      sl.CommaText := EnvUtf8('TMK_RELANG');
      for k := 0 to sl.Count - 1 do
        FReliveSteps.Add(sl[k] + '|');
      sl.CommaText := EnvUtf8('TMK_REZOOM');
      for k := 0 to sl.Count - 1 do
        if k < FReliveSteps.Count then
          FReliveSteps[k] := FReliveSteps[k] + sl[k]
        else
          FReliveSteps.Add('|' + sl[k]);
    finally
      sl.Free;
    end;
    FReliveLog := EnvUtf8('TMK_RELIVE_LOG');
    if FReliveLog <> '' then
      DeleteFile(FReliveLog);
    LogLine('start uifields=' + IfThen(CheckUiFields = '', 'ok', CheckUiFields));  {noi18n}
    FReliveAt := GetTickCount64 + QWord(StrToIntDef(EnvUtf8('TMK_RELIVE_START'),
      StrToIntDef(EnvUtf8('TMK_RELIVE_EVERY'), 2000) + 3000));
    Exit;
  end;
  if (FReliveSteps.Count = 0) or (GetTickCount64 < FReliveAt) then
  begin
    if (FReliveSteps.Count = 0) and (FReliveAt > 0) and (EnvUtf8('TMK_RELIVE_QUIT') <> '') and
      (GetTickCount64 > FReliveAt + QWord(StrToIntDef(EnvUtf8('TMK_RELIVE_QUIT'), 3000))) then
    begin
      FReliveAt := 0;
      ReliveTimer.Enabled := False;
      for m := Low(TMode) to High(TMode) do
        if Views[m] <> nil then
        begin
          Views[m].StopJob;
          Views[m].DropChanges;
        end;
      Close;
    end;
    Exit;
  end;
  if not CanRebuild then
    Exit;   // hộp thoại đang mở – chờ
  ln := FReliveSteps[0];
  FReliveSteps.Delete(0);
  p := Pos('|', ln);
  lg := Copy(ln, 1, p - 1);
  zm := Copy(ln, p + 1, MaxInt);
  t0 := GetTickCount64;
  I18nInit(IfThen(lg <> '', lg, CurLang));
  TranslateLclStrings;
  if zm <> '' then
    UiZoom := StrToIntDef(zm, UiZoom);
  RebuildUI;
  rss := '';
  {$IFDEF LINUX}
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile('/proc/self/status');  {noi18n}
      for k := 0 to sl.Count - 1 do
        if Copy(sl[k], 1, 6) = 'VmRSS:' then  {noi18n}
          rss := Trim(Copy(sl[k], 7, MaxInt));
    except
    end;
  finally
    sl.Free;
  end;
  {$ENDIF}
  jobs := '';
  for m := Low(TMode) to High(TMode) do
    if (Views[m] <> nil) and Views[m].JobRunning then
      jobs := jobs + MODE_NAMES[m] + ' ';
  LogLine(Format('step lang=%s zoom=%d ms=%d rss=%s jobs=%s comps=%d uifields=%s',  {noi18n}
    [CurLang, UiZoom, GetTickCount64 - t0, rss, IfThen(jobs = '', '-', Trim(jobs)), ComponentCount,
    IfThen(CheckUiFields = '', 'ok', CheckUiFields)]));
  FReliveAt := GetTickCount64 + QWord(StrToIntDef(EnvUtf8('TMK_RELIVE_EVERY'), 2000));
end;

function TMainForm.AllCanLeave: Boolean;
var
  m: TMode;
begin
  Result := True;
  if (ActiveView <> nil) and not ActiveView.CanLeave then
    Exit(False);
  for m := Low(TMode) to High(TMode) do
    if (Views[m] <> nil) and (Views[m] <> ActiveView) and Views[m].HasPending then
    begin
      OpenMode(m, '');   // cho người dùng thấy việc / project đang hỏi tới
      if not Views[m].CanLeave then
        Exit(False);
    end;
end;

function TMainForm.AnyJobRunning: Boolean;
var
  m: TMode;
begin
  Result := False;
  for m := Low(TMode) to High(TMode) do
    if (Views[m] <> nil) and Views[m].JobRunning then
      Exit(True);
end;

procedure TMainForm.RelaunchApp(Sender: TObject);
begin
  if not AllCanLeave then
    Exit;
  StopPlay;
  RelaunchSelf;
  Application.Terminate;
end;

procedure TMainForm.HelpClick(Sender: TObject);
const
  SEC: array[TMode] of string = ('6', '5', '4', '3');   // mục hướng dẫn của tVid / tKar / tAud / tPix {noi18n}
begin
  // F1 / nút Hướng dẫn mở đúng mục của chế độ đang dùng (tGKIT mục 8); ở Trang chính → đầu trang
  if ActiveView <> nil then
    ShowGuide(gkUser, SEC[ActiveView.Mode])
  else
    ShowGuide(gkUser);
end;

procedure TMainForm.AboutClick(Sender: TObject);
begin
  ShowAbout(Self, @CheckClick, @HelpClick);
  RefreshVerBtn;   // Giới thiệu có nút Kiểm tra bản mới
end;

procedure TMainForm.SettingsClick(Sender: TObject);
begin
  FReopenSettings := False;
  ShowSettings(Self, SP_GENERAL, @CheckClick, @SettingsLangZoom);
  if FReopenSettings then
  begin
    QueueRelive;   // đổi ngôn ngữ / cỡ chữ trong Cài đặt: hộp đã đóng → dựng lại rồi mở lại Cài đặt ở ngôn ngữ / cỡ mới
    Exit;
  end;
  Promo.Visible := not CfgPromoHidden;
  LayoutStatus(nil);
end;

{ Cài đặt › Chung › Ngôn ngữ / Cỡ chữ vừa đổi (hộp Cài đặt tự đóng) }
procedure TMainForm.SettingsLangZoom(Sender: TObject);
begin
  FReopenSettings := True;
end;

{ lỗi chưa bắt: ghi DataDir/crash.log (lớp lỗi, nội dung, vị trí – có số dòng) rồi báo người dùng; không thoát app }
procedure TMainForm.AppException(Sender: TObject; E: Exception);
var
  sl: TStringList;
  fn, txt: string;
  i: Integer;
  fr: PCodePointer;
begin
  txt := FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' ' + AppName + ' ' + AppVersion + LineEnding +
    E.ClassName + ': ' + E.Message + LineEnding + BackTraceStrFunc(ExceptAddr) + LineEnding;
  fr := ExceptFrames;
  for i := 0 to ExceptFrameCount - 1 do
    txt := txt + BackTraceStrFunc(fr[i]) + LineEnding;
  fn := IncludeTrailingPathDelimiter(DataDir) + 'crash.log';
  sl := TStringList.Create;
  try
    try
      ForceDirectories(DataDir);
      if FileExists(fn) then
        sl.LoadFromFile(fn);
      sl.Add(txt);
      while sl.Count > 400 do
        sl.Delete(0);
      sl.SaveToFile(fn);
    except
    end;
  finally
    sl.Free;
  end;
  MessageDlg(AppName, _('Có lỗi xảy ra: ') + E.Message + LineEnding + LineEnding +
    _('Chi tiết đã ghi vào: ') + fn + LineEnding + _('Gửi file này cho tinsoftware để sửa nhanh.'), mtError, [mbOK], 0);
end;

procedure TMainForm.PromoHide(Sender: TObject);
begin
  SetCfgPromoHidden(True);
  Promo.Visible := False;
  LayoutStatus(nil);
end;

procedure TMainForm.LayoutStatus(Sender: TObject);
var
  pw: Integer;
begin
  if (StatusBar = nil) or (LblStatus = nil) or (Promo = nil) then
    Exit;
  pw := 0;
  if Promo.Visible then
  begin
    pw := Promo.PreferredWidth(StatusBar.ClientWidth div 2);
    Promo.SetBounds(StatusBar.ClientWidth - pw, 0, pw, StatusBar.ClientHeight);
  end;
  LblStatus.SetBounds(S(12), (StatusBar.ClientHeight - LblStatus.Height) div 2, StatusBar.ClientWidth - pw - S(24),
    LblStatus.Height);
end;

procedure TMainForm.StartCheck(Silent: Boolean);
begin
  if UpdThread <> nil then
    Exit;
  UpdSilent := Silent;
  UpdThread := TUpdCheckThread.Create(False);
  UpdTimer.Enabled := True;
  if not Silent then
    Screen.Cursor := crAppStart;
end;

procedure TMainForm.CheckClick(Sender: TObject);
begin
  StartCheck(False);
end;

procedure TMainForm.UpdClick(Sender: TObject);
begin
  OfferUpdate;
end;

procedure TMainForm.UpdTick(Sender: TObject);
var
  ok: Boolean;
begin
  if UpdThread = nil then
  begin
    UpdTimer.Enabled := False;
    Exit;
  end;
  if UpdThread is TUpdCheckThread then
  begin
    if not TUpdCheckThread(UpdThread).Done then
      Exit;
    UpdThread.WaitFor;
    UpdInfo := TUpdCheckThread(UpdThread).Info;
    FreeAndNil(UpdThread);
    UpdTimer.Enabled := False;
    Screen.Cursor := crDefault;
    if UpdInfo.Ok then
    begin
      MarkUpdateChecked;
      RememberLatest(UpdInfo);
    end;
    RefreshVerBtn;
    if not UpdInfo.Ok then
    begin
      if not UpdSilent then
        MessageDlg(AppName, _('Không kiểm tra được bản mới: ') + UpdInfo.Err, mtWarning, [mbOK], 0)
      else
        BtnVer.Hint := BtnVer.Hint + LineEnding + _('Không kiểm tra được bản mới: ') + UpdInfo.Err;
      Exit;
    end;
    if not UpdInfo.Newer then
    begin
      if not UpdSilent then
        MessageDlg(AppName, Format(_('Bạn đang dùng bản mới nhất (%s).'), [AppVersion]), mtInformation, [mbOK], 0);
      Exit;
    end;
    // tự kiểm tra: bản người dùng đã chọn "Bỏ qua" thì chỉ hiện nút, không bật hộp thoại
    if UpdSilent and (UpdInfo.Version = UpdateSkipped) then
      Exit;
    OfferUpdate;
  end
  else if UpdThread is TUpdDownloadThread then
  begin
    if not TUpdDownloadThread(UpdThread).Done then
      Exit;
    UpdThread.WaitFor;
    ok := TUpdDownloadThread(UpdThread).Ok;
    UpdZip := TUpdDownloadThread(UpdThread).Zip;
    if not ok then
      MessageDlg(AppName, _('Không tải được bản cập nhật: ') + TUpdDownloadThread(UpdThread).Err, mtError, [mbOK], 0);
    FreeAndNil(UpdThread);
    UpdTimer.Enabled := False;
    Screen.Cursor := crDefault;
    Caption := AppName + ' – ' + _(AppTagline);
    if not ok then
      UpdZip := '';
    RefreshVerBtn;
    if ok then
      ApplyDownloaded;
  end;
end;

procedure TMainForm.OfferUpdate;
var
  c: TUpdChoice;
  can: Boolean;
  th: TUpdDownloadThread;
begin
  if (UpdThread <> nil) or not UpdInfo.Newer then
    Exit;
  can := CanSelfUpdate and (UpdInfo.AssetUrl <> '');
  c := UpdateDialog(UpdInfo, can);
  case c of
    ucSkip:
      begin
        SkipUpdateVersion(UpdInfo.Version);
        Exit;
      end;
    ucLater:
      Exit;
  end;
  if not can then
  begin
    if UpdInfo.PageUrl <> '' then
      OpenInShell(UpdInfo.PageUrl)
    else
      OpenInShell(ReleasesUrl);
    Exit;
  end;
  th := TUpdDownloadThread.Create(True);
  th.Info := UpdInfo;
  UpdThread := th;
  th.Start;
  UpdTimer.Enabled := True;
  Screen.Cursor := crAppStart;
  Caption := AppName + ' – ' + Format(_('Đang tải bản %s…'), [UpdInfo.Version]);
  RefreshVerBtn;
end;

{ nút phiên bản (tGKIT mục 5) – chữ, màu, gợi ý theo tình trạng cập nhật }
procedure TMainForm.RefreshVerBtn;
var
  lv, chk: string;
begin
  if BtnVer = nil then
    Exit;
  lv := UpdLatestKnown;
  chk := UpdLastCheckText;
  FVerShort := AppVersion;
  if UpdZip <> '' then
  begin
    BtnVer.Kind := bkWarn;
    BtnVer.Icon := 'rotate-cw';
    FVerFull := _('Khởi động lại để cập nhật');
    BtnVer.Hint := Format(_('Đã tải bản %s – bấm để khởi động lại và dùng bản mới (đang dùng %s).'), [UpdInfo.Version, AppVersion]);
  end
  else if UpdThread is TUpdDownloadThread then
  begin
    BtnVer.Kind := bkWarn;
    BtnVer.Icon := 'cloud-download';
    FVerFull := Format(_('Đang tải %s…'), [UpdInfo.Version]);
    BtnVer.Hint := Format(_('Đang tải bản %s ở nền (đang dùng %s).'), [UpdInfo.Version, AppVersion]);
  end
  else
    case UpdState of
      usLatest:
        begin
          BtnVer.Kind := bkOk;
          BtnVer.Icon := 'check';
          FVerFull := AppVersion;
          BtnVer.Hint := Format(_('Đang dùng bản mới nhất (%s) · kiểm tra lúc %s – bấm để xem Giới thiệu.'), [AppVersion, chk]);
        end;
      usNew:
        begin
          BtnVer.Kind := bkWarn;
          BtnVer.Icon := 'cloud-download';
          FVerFull := Format(_('Có bản %s'), [lv]);
          FVerShort := lv;
          BtnVer.Hint := Format(_('Có bản mới %s (đang dùng %s) – bấm để xem có gì mới và cập nhật.'), [lv, AppVersion]);
        end;
      usOld:
        begin
          BtnVer.Kind := bkErr;
          BtnVer.Icon := 'triangle-alert';
          FVerFull := Format(_('%s · đã cũ'), [AppVersion]);
          BtnVer.Hint := UpdOldReason + ' ' + _('Bấm để cập nhật.');
        end;
    else
      begin
        BtnVer.Kind := bkGhost;
        BtnVer.Icon := 'refresh-cw';
        FVerFull := AppVersion;
        BtnVer.Hint := Format(_('Phiên bản %s · chưa kiểm tra bản mới – bấm để kiểm tra ngay.'), [AppVersion]);
      end;
    end;
  LayoutHeader;
  BtnVer.Invalidate;
end;

procedure TMainForm.VerClick(Sender: TObject);
begin
  if UpdZip <> '' then
  begin
    ApplyDownloaded;
    Exit;
  end;
  if UpdThread is TUpdDownloadThread then
    Exit;
  case UpdState of
    usLatest:
      AboutClick(Self);
    usNew, usOld:
      if UpdInfo.Ok and UpdInfo.Newer then
        OfferUpdate
      else
        StartCheck(False);
  else
    StartCheck(False);
  end;
end;

{ Di chuyển… chính tMediaKit (skill tkit-link mục 6c): chép sang chỗ mới → mở bản ở chỗ mới (--moved-from) → thoát;
  bản mới xoá thư mục cũ & sửa lối tắt (MovedTick → KitHandleMoved → TmkAfterMove) }
procedure TMainForm.MoveSelf(Sender: TObject);
var
  dst, exe, err, old: string;
  p: TProcess;
begin
  if AnyJobRunning then
  begin
    MessageDlg(AppName, _('Đang có việc chạy nền – đợi xong rồi di chuyển.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  old := ExcludeTrailingPathDelimiter(ExtractFilePath(SelfExe));
  dst := KitPickDir('tmk', ExtractFilePath(old) + AppName, Format(_('Di chuyển %s'), [AppName]), False);
  if dst = '' then
    Exit;
  if KitDirKind('tmk', dst) <> kdEmpty then
    dst := IncludeTrailingPathDelimiter(dst) + AppName;
  if MessageDlg(Format(_('Di chuyển %s'), [AppName]),
    Format(_('Từ: %s'), [old]) + LineEnding + Format(_('Tới: %s'), [dst]) + LineEnding + LineEnding +
    _('App sẽ chép cả thư mục cài sang chỗ mới, mở lại ở đó rồi xoá chỗ cũ. Lối tắt Desktop / Start menu được sửa theo.'),
    mtConfirmation, [mbOK, mbCancel], 0) <> mrOK then
    Exit;
  if not AllCanLeave then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    if not KitMoveSelfPrepare('tmk', dst, nil, exe, err) then
    begin
      Screen.Cursor := crDefault;
      MessageDlg(AppName, Format(_('Không chuyển được %s: %s'), [AppName, err]), mtError, [mbOK], 0);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  p := TProcess.Create(nil);
  try
    p.Executable := exe;
    p.Parameters.Add('--moved-from');
    p.Parameters.Add(old);
    p.Options := [];
    // nhả khoá một phiên trước: bản ở chỗ mới (cùng thư mục dữ liệu khi không portable) phải lấy được khoá, không chuyển tham số
    // ngược về cửa sổ sắp đóng này
    ReleaseInstanceLock;
    try
      p.Execute;
    except
      on E: Exception do
      begin
        AcquireInstanceLock;
        MessageDlg(AppName, Format(_('Đã chép sang %s nhưng không mở được app ở đó: %s'), [dst, E.Message]), mtWarning, [mbOK], 0);
        Exit;
      end;
    end;
  finally
    p.Free;
  end;
  Application.Terminate;
end;

procedure TMainForm.MovedTick(Sender: TObject);
var
  old: string;
begin
  MovedTimer.Enabled := False;
  Screen.Cursor := crHourGlass;
  try
    old := KitHandleMoved('tmk');
  finally
    Screen.Cursor := crDefault;
  end;
  if old <> '' then
    MessageDlg(AppName, Format(_('Đã chuyển %s từ %s tới %s.'), [AppName, old,
      ExcludeTrailingPathDelimiter(ExtractFilePath(SelfExe))]) + LineEnding + LineEnding +
      _('Đã sửa lối tắt Desktop / Start menu. Danh sách Mở gần đây và cấu hình được giữ nguyên.'), mtInformation, [mbOK], 0);
end;

{ đã tải xong: hỏi lưu việc đang làm, thay file app, mở lại }
procedure TMainForm.ApplyDownloaded;
var
  err: string;
begin
  if not AllCanLeave then
  begin
    MessageDlg(AppName, _('Đã tải bản mới – bản cập nhật sẽ được cài khi bạn bấm lại nút Có bản mới.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  StopPlay;
  if not ApplyUpdate(UpdZip, err) then
  begin
    MessageDlg(AppName, _('Không cài được bản cập nhật: ') + err, mtError, [mbOK], 0);
    Exit;
  end;
  RelaunchSelf;
  Application.Terminate;
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := AllCanLeave;
  if CanClose then
  begin
    StopPlay;
    CleanTemp;
  end;
end;

end.
