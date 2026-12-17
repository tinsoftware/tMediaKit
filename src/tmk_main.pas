{ tMediaKit – cửa sổ chính: thanh đầu tGKIT (Ngôn ngữ · Cỡ chữ · Hướng dẫn F1 · Giới thiệu · Cài đặt Ctrl+, · Cập nhật) +
  thanh trạng thái (trạng thái trái · ô giới thiệu app tinsoftware phải) + màn hình chính 4 thẻ chế độ; bấm thẻ / kéo thả file → mở chế độ
  (TModeView: tmk_pix, tmk_aud, tmk_kar, tmk_vid) – mỗi chế độ tạo một lần, giữ trạng thái khi về Trang chính.
  Kéo thả file (hoặc mở bằng "tMediaKit <file>") → nhận chế độ theo đuôi file (tmk_modes).
  Giao diện dựng bằng code, không .lfm; mọi kích thước qua S() / FS() (tGKIT mục 3). }
unit tmk_main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, Dialogs, LCLType, Types, Menus,
  tmk_ui, tmk_menu, tmk_modes, tmk_view, tmk_update;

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
    property Mode: TMode read FMode;
    property OnClick;
  end;

  { TMainForm }

  TMainForm = class(TForm)
  private
    Header: TTmkHeader;
    Body: TPanel;
    LblAsk: TLabel;
    LblDrop: TLabel;
    Cards: array[TMode] of TModeCard;
    Views: array[TMode] of TModeView;
    ActiveView: TModeView;
    // tự cập nhật (quy tắc chung tKit – tmk_update)
    HdrBar: TPanel;
    BtnUpd, BtnCheck: TTmkButton;
    BtnLang, BtnZoom, BtnHelp, BtnAbout, BtnSettings: TTmkButton;
    LangMenu, ZoomMenu: TTmkPopup;
    StatusBar: TPanel;
    LblStatus: TLabel;
    Promo: TTmkPromo;
    UpdTimer: TTimer;
    UpdThread: TThread;
    UpdSilent: Boolean;
    UpdInfo: TUpdateInfo;
    UpdZip: string;
    procedure BuildUI;
    procedure GoHome(Sender: TObject);
    procedure FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure LayoutHeader;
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
    procedure AskRelaunch;
    procedure PromoHide(Sender: TObject);
    procedure LayoutStatus(Sender: TObject);
    procedure AppException(Sender: TObject; E: Exception);
  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  MainForm: TMainForm;

implementation

uses
  StrUtils, tmk_brand, tmk_i18n, tmk_sys, tmk_media, tmk_pix, tmk_aud, tmk_kar, tmk_vid, tmk_upddlg, tmk_settings, tmk_guideform, tmk_tools,
  tkit_link;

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

{ TMainForm }

constructor TMainForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner, 1);
  BuildUI;
end;

procedure TMainForm.BuildUI;
var
  m: TMode;
  i: Integer;
  mi: TMenuItem;
begin
  Caption := AppName + ' – ' + _(AppTagline);
  Width := Min(S(1180), Screen.WorkAreaWidth - 40);
  Height := Min(S(760), Screen.WorkAreaHeight - 60);
  Position := poScreenCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := ClrBg;
  AllowDropFiles := True;
  OnDropFiles := @FormDropFiles;
  OnShow := @FormShowFirst;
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
  BtnUpd := TTmkButton.Create(Self);
  BtnUpd.Parent := HdrBar;
  BtnUpd.Kind := bkWarn;
  BtnUpd.Icon := 'cloud-download';
  BtnUpd.OnClick := @UpdClick;
  BtnUpd.Visible := False;
  UpdTimer := TTimer.Create(Self);
  UpdTimer.Interval := 300;
  UpdTimer.Enabled := False;
  UpdTimer.OnTimer := @UpdTick;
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
  LblStatus.Caption := AppName + ' ' + AppVersion + ' · ' + _('Kéo thả file vào cửa sổ để mở đúng chế độ');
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
end;

{ 4 thẻ một hàng khi đủ rộng, không thì 2 × 2; nội dung canh giữa, rộng tối đa S(1120) }
procedure TMainForm.BodyResize(Sender: TObject);
var
  cols, gap, cw, ch, x0, y0, wide, i: Integer;
  m: TMode;
begin
  if LblDrop = nil then   // BuildUI chưa xong (LblDrop dựng cuối cùng)
    Exit;
  gap := S(16);
  wide := Min(Body.ClientWidth - S(48), S(1120));
  x0 := (Body.ClientWidth - wide) div 2;
  if wide >= S(900) then
    cols := 4
  else
    cols := 2;
  cw := (wide - (cols - 1) * gap) div cols;
  ch := S(250);
  y0 := S(36);
  LblAsk.SetBounds(x0, y0, wide, LblAsk.Height);
  y0 := y0 + LblAsk.Height + S(20);
  i := 0;
  for m := Low(TMode) to High(TMode) do
  begin
    Cards[m].SetBounds(x0 + (i mod cols) * (cw + gap), y0 + (i div cols) * (ch + gap), cw, ch);
    Inc(i);
  end;
  LblDrop.SetBounds(x0, y0 + ((4 + cols - 1) div cols) * (ch + gap) + S(4), wide, LblDrop.Height);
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
  L: TStringList;
  i: Integer;
  m: TMode;
begin
  OnShow := nil;
  CleanTemp;
  // tự kiểm tra bản mới khi mở app – tối đa 1 lần / ngày, im lặng nếu lỗi mạng
  if UpdateCheckDue and (GetEnvironmentVariable('TMK_OPEN') = '') then
    StartCheck(True);
  // kiểm thử / ảnh chụp: TMK_OPEN=tvid|tkar|taud|tpix mở sẵn chế độ đó
  if ModeOfKey(GetEnvironmentVariable('TMK_OPEN'), m) then
    OpenMode(m, '');
  // tKit Link: "tMediaKit --mode tvid|tkar|taud|tpix" mở thẳng chế độ (cap "mode")
  for i := 1 to ArgCount - 1 do
    if (Arg(i) = '--mode') and ModeOfKey(Arg(i + 1), m) then
      OpenMode(m, '');
  if ArgCount >= 1 then
  begin
    L := TStringList.Create;
    try
      for i := 1 to ArgCount do
        if FileExists(Arg(i)) or DirectoryExists(Arg(i)) then
          L.Add(Arg(i));
      if L.Count > 0 then
        OpenDropped(L);
    finally
      L.Free;
    end;
  end;
end;

procedure TMainForm.OpenMode(AMode: TMode; const FileName: string);
var
  v: TModeView;
begin
  if (ActiveView <> nil) and (ActiveView.Mode <> AMode) then
  begin
    if not ActiveView.CanLeave then
      Exit;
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
  if ActiveView = nil then
    Exit;
  typing := (ActiveControl is TCustomEdit) or (ActiveControl is TCustomComboBox);
  if typing and (Key <> VK_ESCAPE) and not (ssCtrl in Shift) then
    Exit;
  if ActiveView.HandleKey(Key, Shift) then
    Key := 0;
end;

{ ───────── tự cập nhật ───────── }

procedure TMainForm.LayoutHeader;
var
  x, k: Integer;
  b: TTmkButton;
  bs: array[0..4] of TTmkButton;
begin
  x := S(12);
  if BtnUpd.Visible then
  begin
    BtnUpd.FitWidth;
    BtnUpd.SetBounds(x, (Header.Height - BtnUpd.Height) div 2, BtnUpd.Width, BtnUpd.Height);
    x := x + BtnUpd.Width + S(8);
  end;
  bs[0] := BtnLang;
  bs[1] := BtnZoom;
  bs[2] := BtnHelp;
  bs[3] := BtnAbout;
  bs[4] := BtnSettings;   // Cài đặt ngoài cùng bên phải
  for k := 0 to 4 do
  begin
    b := bs[k];
    b.SetBounds(x, (Header.Height - b.Height) div 2, b.Width, b.Height);
    x := x + b.Width + S(4);
  end;
  HdrBar.Width := x + S(8);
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
  AskRelaunch;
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
  AskRelaunch;
end;

procedure TMainForm.AskRelaunch;
begin
  if MessageDlg(AppName, _('Mở lại tMediaKit ngay để áp dụng?'), mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    RelaunchApp(Self);
end;

procedure TMainForm.RelaunchApp(Sender: TObject);
begin
  if (ActiveView <> nil) and not ActiveView.CanLeave then
    Exit;
  StopPlay;
  RelaunchSelf;
  Application.Terminate;
end;

procedure TMainForm.HelpClick(Sender: TObject);
begin
  ShowGuide(gkUser);
end;

procedure TMainForm.AboutClick(Sender: TObject);
begin
  ShowAbout(Self, @CheckClick, @HelpClick);
end;

procedure TMainForm.SettingsClick(Sender: TObject);
begin
  ShowSettings(Self, SP_GENERAL, @CheckClick, @RelaunchApp);
  Promo.Visible := not CfgPromoHidden;
  LayoutStatus(nil);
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
      MarkUpdateChecked;
    if not UpdInfo.Ok then
    begin
      if not UpdSilent then
        MessageDlg(AppName, _('Không kiểm tra được bản mới: ') + UpdInfo.Err, mtWarning, [mbOK], 0);
      Exit;
    end;
    if not UpdInfo.Newer then
    begin
      if not UpdSilent then
        MessageDlg(AppName, Format(_('Bạn đang dùng bản mới nhất (%s).'), [AppVersion]), mtInformation, [mbOK], 0);
      Exit;
    end;
    BtnUpd.Caption := Format(_('Có bản %s'), [UpdInfo.Version]);
    BtnUpd.Visible := True;
    LayoutHeader;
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
end;

{ đã tải xong: hỏi lưu việc đang làm, thay file app, mở lại }
procedure TMainForm.ApplyDownloaded;
var
  err: string;
begin
  if (ActiveView <> nil) and not ActiveView.CanLeave then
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
  CanClose := (ActiveView = nil) or ActiveView.CanLeave;
  if CanClose then
  begin
    StopPlay;
    CleanTemp;
  end;
end;

end.
