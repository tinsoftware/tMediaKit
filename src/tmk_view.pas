{ tMediaKit – khung chung của 4 chế độ (TModeView): thanh công cụ trên (nút Trang chính + nút của chế độ),
  dòng trạng thái dưới, một việc nền tại một thời điểm (TFFTask hoặc TWorker) – giao diện hỏi trạng thái theo bộ đếm giờ,
  luồng nền không gọi ngược vào giao diện. Hỏi tải ffmpeg / whisper.cpp khi cần. }
unit tmk_view;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType,
  tmk_ui, tmk_modes, tmk_media, tmk_sys;

type
  TWorkProc = procedure of object;

  { TWorker – chạy một thủ tục bất kỳ (tải công cụ, whisper, dạng sóng…) trong luồng nền }

  TWorker = class(TThread)
  private
    FWork: TWorkProc;
    FErr: string;
    FFinished: Boolean;
    FCancel: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(AWork: TWorkProc);
    { dừng tiến trình con đang chạy (whisper, Demucs, curl…) – RunCapture kiểm tra cờ này }
    procedure Cancel;
    property Err: string read FErr;
    property Finished: Boolean read FFinished;
  end;

  TJobDone = procedure(Ok: Boolean; const Err: string) of object;

  { TModeView }

  TModeView = class(TPanel)
  protected
    { ===== TRƯỜNG GIAO DIỆN của khung chung: CHỈ kiểu lớp TComponent giữa FUiFirst và FUiLast (Relive gán nil ô trỏ vào
      component vừa huỷ; CheckUi kiểm tra mọi ô là nil hoặc component còn sống). Lớp con có khối riêng – UiBlock. ===== }
    FUiFirst: Pointer;
    FStatus: TPanel;
    FStopBtn: TTmkButton;   // dòng trạng thái: Dừng việc đang chạy
    Bar: TPanel;
    Work: TPanel;              // vùng làm việc (alClient) – chế độ tự dựng bên trong
    FUiLast: Pointer;
    // ===== hết khối – dưới đây là trạng thái, giữ nguyên khi dựng lại giao diện =====
  private
    FStatusText: string;
    FHintText: string;        // gợi ý mặc định của chế độ (SetIdleHint) – dựng lại mà dòng trạng thái vẫn là gợi ý thì đổi theo ngôn ngữ mới
    FReliving: Boolean;
    FJob: TThread;
    FJobMsg: string;
    FJobDone: TJobDone;
    FJobOut: string;          // file kết quả của lệnh ffmpeg đang chạy (tham số cuối) – xoá khi dừng / lỗi (file cụt trông như xong)
    FJobStart: TDateTime;
    FTimer: TTimer;
    FOnHome: TNotifyEvent;
    FAfterTools: TNotifyEvent;
    FToolErr: string;
    procedure BuildFrame;
    procedure StopClick(Sender: TObject);
    procedure Tick(Sender: TObject);
    procedure HomeClick(Sender: TObject);
    procedure StatusPaint(Sender: TObject);
    procedure WorkInstallFF;
    procedure WorkInstallWhisper;
    procedure ToolsDone(Ok: Boolean; const Err: string);
    procedure BarResize(Sender: TObject);
    procedure DropPartialOut;
  protected
    FStopping: Boolean;       // đang gọi …Done sau khi người dùng bấm Dừng: Fail không hiện hộp lỗi
    FMode: TMode;
    FDirty: Boolean;
    { ----- dựng lại giao diện (đổi ngôn ngữ / cỡ chữ ngay) – lớp con ghi đè -----
      BuildView: dựng nút + vùng làm việc của chế độ (constructor gọi sau khi khởi tạo dữ liệu; Relive gọi lại).
      Không tạo đồng hồ / control giữ trạng thái đã có (KeepOnRelive) – chỉ gắn lại Parent / Align / cỡ.
      UiBlock: khối trường giao diện của lớp con (@FUi0, @FUi1) – chỉ trường kiểu component do BuildView tạo.
      KeepOnRelive: thêm component KHÔNG huỷ (đồng hồ, dạng sóng / timeline / trình sửa câu giữ khung nhìn, vùng chọn).
      ReliveSave / ReliveSync / ReliveDone: trước khi huỷ · sau BuildView (dữ liệu → ô) · sau khi khôi phục ô đã chọn / gõ. }
    procedure BuildView; virtual;
    procedure UiBlock(out First, Last: PPointer); virtual;
    procedure KeepOnRelive(L: TFPList); virtual;
    procedure ReliveSave; virtual;
    procedure ReliveSync; virtual;
    procedure ReliveDone; virtual;
    { SetStatus + nhớ đây là gợi ý mặc định (dựng lại thì gợi ý đổi theo ngôn ngữ mới) }
    procedure SetIdleHint(const S: string);
    property Reliving: Boolean read FReliving;
    function AddBtn(const Cap, AIcon: string; K: TBtnKind; Ev: TNotifyEvent; IconOnly: Boolean = False): TTmkButton;
    procedure AddGap;
    procedure SetStatus(const S: string);
    { chạy việc nền; Done gọi trên luồng giao diện khi xong }
    function RunFF(const Args: array of string; TotalSec: Double; const Msg: string; Done: TJobDone): Boolean;
    function RunWork(W: TWorkProc; const Msg: string; Done: TJobDone): Boolean;
    function Busy: Boolean;
    procedure CancelJob;
    { có ffmpeg thì gọi Next ngay; chưa có → hỏi tải về rồi gọi Next }
    procedure NeedFF(Next: TNotifyEvent);
    { có whisper.cpp + mô hình thì gọi Next ngay; chưa có → hỏi tải }
    procedure NeedWhisper(Next: TNotifyEvent);
    function AskSave(const DefName, Filter: string; out FN: string): Boolean;
    function AskOpen(const Filter: string; out FN: string): Boolean;
    procedure Info(const Msg: string);
    procedure Fail(const Msg: string);
  public
    constructor Create(AOwner: TComponent; AMode: TMode); reintroduce; virtual;
    destructor Destroy; override;
    { có việc nền (ffmpeg, whisper, tải công cụ) đang chạy – cửa sổ chính hỏi trước khi Di chuyển… / thoát }
    function JobRunning: Boolean;
    { có việc đang chạy hoặc thay đổi chưa lưu – CanLeave sẽ hỏi }
    function HasPending: Boolean;
    { mở file được kéo thả / chọn từ màn hình chính }
    procedure OpenFile(const FN: string); virtual;
    { kéo thả: chế độ này dùng được file FN không (đang ở chế độ này thì thả vào là dùng luôn, không chuyển chế độ) }
    function Accepts(const FN: string): Boolean; virtual;
    { kéo thả / mở nhiều file cùng lúc (mặc định: mở file đầu) }
    procedure OpenFiles(Files: TStrings); virtual;
    { phím tắt khi chế độ đang hiện; True = đã xử lý }
    function HandleKey(Key: Word; Shift: TShiftState): Boolean; virtual;
    { rời chế độ / đóng app: hỏi lưu nếu có thay đổi }
    function CanLeave: Boolean; virtual;
    { có thay đổi chưa lưu }
    function Dirty: Boolean;
    { mở file mới từ menu chuột phải / lần mở sau khi chế độ đang bận (tMediaKit đang chạy): người dùng chọn
      "Dừng & làm việc mới" → dừng việc nền (Done(False…) như bấm Dừng); DropChanges = bỏ đánh dấu thay đổi chưa lưu }
    procedure StopJob;
    procedure DropChanges;
    { ghi một dòng ở thanh trạng thái của chế độ (cửa sổ chính dùng – VD "file sẽ mở khi xong việc") }
    procedure ShowNote(const Msg: string);
    { dựng lại giao diện của chế độ theo ngôn ngữ / cỡ chữ hiện tại, GIỮ đối tượng chế độ (project, lịch sử hoàn tác,
      file đang mở, việc nền ffmpeg / whisper đang chạy + …Done, xem trước) – TMainForm.RebuildUI gọi }
    procedure Relive;
    { kiểm tra khối trường giao diện (chạy thử): '' nếu mọi ô là nil hoặc component còn sống của chế độ }
    function CheckUi: string;
    property Mode: TMode read FMode;
    property OnHome: TNotifyEvent read FOnHome write FOnHome;
  end;

  TModeViewClass = class of TModeView;

{ ô nhập số / chữ nhanh: True nếu người dùng bấm OK }
function AskText(const Caption, Prompt: string; var Value: string): Boolean;

{ thanh nút co giãn (dùng cho thanh nút chính và hàng nút phụ của chế độ): nút phụ thu còn biểu tượng từ phải sang khi chật }
procedure FitButtonBar(ABar: TPanel; X0: Integer);

{ dựng lại giao diện: gán nil mọi ô trong [First+1, Last) trỏ vào component thuộc Freed }
procedure ClearUiBlock(First, Last: PPointer; Freed: TFPList);
{ '' nếu mọi ô trong [First+1, Last) là nil hoặc thuộc Live; không thì mô tả ô sai đầu tiên }
function CheckUiBlock(First, Last: PPointer; Live: TFPList): string;
{ thêm Root + mọi component nó sở hữu (đệ quy) + mục menu (cả mục tạo bằng NewItem không Owner) vào L }
procedure CollectOwned(L: TFPList; Root: TComponent);

{ hỏi xác nhận theo tGKIT mục 7: nút chính ghi đúng hành động (VD "Lưu đè", "Bỏ thay đổi") + nút Huỷ; Esc = Huỷ }
function AskAction(const Msg, Action: string): Boolean;
{ như AskAction nhưng thêm nút phụ: 1 = Action (mặc định), 2 = Second, 0 = Huỷ / Esc }
function AskAction3(const Msg, Action, Second: string): Integer;

implementation

uses
  Menus, tmk_brand, tmk_i18n, tmk_tools, tmk_uistate;

function AskAction(const Msg, Action: string): Boolean;
begin
  // "&" trong chữ nút là phím tắt của LCL ("Dừng & rời đi" hiện thành "Dừng _rời đi") → viết đôi để hiện đúng
  Result := QuestionDlg(AppName, Msg, mtConfirmation, [mrYes, StringReplace(Action, '&', '&&', [rfReplaceAll]), 'IsDefault',
    mrCancel, _('Hủy'), 'IsCancel'], 0) = mrYes;
end;

function AskAction3(const Msg, Action, Second: string): Integer;
begin
  case QuestionDlg(AppName, Msg, mtConfirmation, [mrYes, StringReplace(Action, '&', '&&', [rfReplaceAll]), 'IsDefault',
    mrNo, StringReplace(Second, '&', '&&', [rfReplaceAll]), mrCancel, _('Hủy'), 'IsCancel'], 0) of
    mrYes: Result := 1;
    mrNo: Result := 2;
  else
    Result := 0;
  end;
end;

function AskText(const Caption, Prompt: string; var Value: string): Boolean;
begin
  Result := InputQuery(Caption, Prompt, Value);
end;

{ TWorker }

constructor TWorker.Create(AWork: TWorkProc);
begin
  FWork := AWork;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TWorker.Cancel;
begin
  FCancel := True;
end;

procedure TWorker.Execute;
begin
  CaptureCancel := @FCancel;
  try
    FWork();
  except
    on E: Exception do
      FErr := E.Message;
  end;
  FFinished := True;
end;

{ TModeView }

constructor TModeView.Create(AOwner: TComponent; AMode: TMode);
begin
  inherited Create(AOwner);
  FMode := AMode;
  // gắn vào cửa sổ chính ngay (ẩn) trước khi dựng nút: FitWidth / TextWidth cần Canvas – control chưa có cửa sổ cha thì lỗi
  Visible := False;
  if AOwner is TWinControl then
    Parent := TWinControl(AOwner);
  BevelOuter := bvNone;
  Color := ClrBg;
  BuildFrame;
  // đồng hồ hỏi việc nền – giữ nguyên khi dựng lại giao diện
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 150;
  FTimer.OnTimer := @Tick;
  FTimer.Enabled := True;
  FStatusText := MODE_NAMES[AMode] + ' · ' + ModeTitle(AMode);
end;

{ khung chung: thanh nút (Trang chính), dòng trạng thái (+ Dừng), vùng làm việc }
procedure TModeView.BuildFrame;
var
  b: TTmkButton;
begin
  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alTop;
  Bar.Height := S(52);
  Bar.BevelOuter := bvNone;
  Bar.Color := clWhite;
  Bar.ChildSizing.LeftRightSpacing := S(10);
  Bar.ChildSizing.HorizontalSpacing := S(6);
  Bar.OnResize := @BarResize;

  b := AddBtn(_('Trang chính'), 'arrow-left', bkGhost, @HomeClick);
  b.Hint := _('Về màn hình chính (Esc)');
  b.ShowHint := True;
  AddGap;

  FStatus := TPanel.Create(Self);
  FStatus.Parent := Self;
  FStatus.Align := alBottom;
  FStatus.Height := S(28);
  FStatus.BevelOuter := bvNone;
  FStatus.Color := ClrSoft;
  FStatus.OnPaint := @StatusPaint;
  // Dừng việc đang chạy (ffmpeg, whisper, Demucs, tải công cụ) – chỉ hiện khi có việc
  FStopBtn := TTmkButton.Create(Self);
  FStopBtn.Parent := FStatus;
  FStopBtn.Kind := bkLight;
  FStopBtn.Caption := _('Dừng');
  FStopBtn.Icon := 'square';
  FStopBtn.Height := S(24);
  FStopBtn.FitWidth;
  FStopBtn.Align := alRight;
  FStopBtn.BorderSpacing.Around := S(2);
  FStopBtn.BorderSpacing.Right := S(8);
  FStopBtn.OnClick := @StopClick;
  FStopBtn.Visible := FJob <> nil;

  Work := TPanel.Create(Self);
  Work.Parent := Self;
  Work.Align := alClient;
  Work.BevelOuter := bvNone;
  Work.Color := ClrBg;
end;

procedure TModeView.BuildView;
begin
end;

procedure TModeView.UiBlock(out First, Last: PPointer);
begin
  First := nil;
  Last := nil;
end;

procedure TModeView.KeepOnRelive(L: TFPList);
begin
end;

procedure TModeView.ReliveSave;
begin
end;

procedure TModeView.ReliveSync;
begin
end;

procedure TModeView.ReliveDone;
begin
end;

procedure TModeView.SetIdleHint(const S: string);
begin
  SetStatus(S);
  FHintText := S;
end;

procedure CollectOwned(L: TFPList; Root: TComponent);

  procedure AddMenu(M: TMenuItem);
  var
    j: Integer;
  begin
    for j := 0 to M.Count - 1 do
    begin
      if L.IndexOf(M.Items[j]) < 0 then
        L.Add(M.Items[j]);
      AddMenu(M.Items[j]);
    end;
  end;

var
  j: Integer;
begin
  L.Add(Root);
  for j := 0 to Root.ComponentCount - 1 do
    CollectOwned(L, Root.Components[j]);
  if Root is TMenu then
    AddMenu(TMenu(Root).Items);
end;

procedure ClearUiBlock(First, Last: PPointer; Freed: TFPList);
var
  p: PPointer;
begin
  if (First = nil) or (Last = nil) then
    Exit;
  p := First;
  Inc(p);
  while PtrUInt(p) < PtrUInt(Last) do
  begin
    if (p^ <> nil) and (Freed.IndexOf(p^) >= 0) then
      p^ := nil;
    Inc(p);
  end;
end;

function CheckUiBlock(First, Last: PPointer; Live: TFPList): string;
var
  p: PPointer;
  n: Integer;
begin
  Result := '';
  if (First = nil) or (Last = nil) then
    Exit;
  if PtrUInt(Last) <= PtrUInt(First) then
    Exit('FUiLast <= FUiFirst');  {noi18n}
  p := First;
  Inc(p);
  n := 0;
  while PtrUInt(p) < PtrUInt(Last) do
  begin
    if (p^ <> nil) and (Live.IndexOf(p^) < 0) then
      Exit(Format('slot %d: %p not a live component', [n, p^]));  {noi18n}
    Inc(p);
    Inc(n);
  end;
end;

function TModeView.CheckUi: string;
var
  live: TFPList;
  a, b: PPointer;
begin
  live := TFPList.Create;
  try
    CollectOwned(live, Self);
    Result := CheckUiBlock(@FUiFirst, @FUiLast, live);
    if Result = '' then
    begin
      UiBlock(a, b);
      Result := CheckUiBlock(a, b, live);
    end;
    if Result <> '' then
      Result := ClassName + ' ' + Result;
  finally
    live.Free;
  end;
end;

{ dựng lại giao diện của chế độ: chụp ô đã chọn / gõ → huỷ mọi component của chế độ trừ đồng hồ và control giữ trạng thái
  (KeepOnRelive) → BuildFrame + BuildView theo ngôn ngữ / cỡ chữ mới → dữ liệu → ô (ReliveSync) → khôi phục ô → ReliveDone.
  Đối tượng chế độ KHÔNG bị huỷ: project, lịch sử hoàn tác, file làm việc, việc nền (FJob – ffmpeg / whisper / tải công cụ)
  cùng …Done của nó, xem trước (ffplay toàn cục) chạy tiếp như không có gì xảy ra. }
procedure TModeView.Relive;
var
  snap: TUiSnap;
  keep, freed: TFPList;
  oldStatus, oldHint: string;
  i: Integer;
  c: TComponent;
  a, b: PPointer;
begin
  if FReliving then
    Exit;
  FReliving := True;
  oldStatus := FStatusText;
  oldHint := FHintText;
  snap := TUiSnap.Create;
  keep := TFPList.Create;
  freed := TFPList.Create;
  try
    snap.Capture(Self);
    ReliveSave;
    keep.Add(FTimer);
    KeepOnRelive(keep);
    // control giữ lại: rời cha cũ trước khi cha bị huỷ – BuildView gắn lại
    for i := 0 to keep.Count - 1 do
      if (TObject(keep[i]) is TControl) and (TControl(keep[i]).Parent <> nil) then
        TControl(keep[i]).Parent := nil;
    DisableAutoSizing;
    try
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
      for i := ControlCount - 1 downto 0 do
        if keep.IndexOf(Controls[i]) < 0 then
          Controls[i].Free;
      // con trỏ cũ trỏ vào component vừa huỷ → nil (chỉ trong khối trường giao diện)
      ClearUiBlock(@FUiFirst, @FUiLast, freed);
      UiBlock(a, b);
      ClearUiBlock(a, b, freed);
      FHintText := '';
      BuildFrame;
      BuildView;
    finally
      EnableAutoSizing;
    end;
    // dòng trạng thái: còn là gợi ý mặc định → gợi ý mới (BuildView đã ghi); khác (kết quả việc vừa xong…) → giữ,
    // ReliveDone có thể ghi lại theo ngôn ngữ mới
    if (oldStatus <> oldHint) or (FHintText = '') then
      SetStatus(oldStatus);
    ReliveSync;
    snap.Restore(Self);
    ReliveDone;
    if FJob <> nil then
      Tick(nil);   // việc nền đang chạy: dòng trạng thái + nút Dừng ngay, không chờ nhịp đồng hồ
  finally
    freed.Free;
    keep.Free;
    snap.Free;
    FReliving := False;
  end;
end;

destructor TModeView.Destroy;
begin
  Application.RemoveAsyncCalls(Self);   // việc xếp hàng sau dựng lại giao diện (ReliveRows…)
  FTimer.Enabled := False;
  // đang huỷ chế độ (trường của lớp con đã giải phóng): dừng việc nhưng không gọi …Done
  FJobDone := nil;
  CancelJob;
  inherited Destroy;
end;

function TModeView.AddBtn(const Cap, AIcon: string; K: TBtnKind; Ev: TNotifyEvent; IconOnly: Boolean = False): TTmkButton;
var
  i, x: Integer;
begin
  Result := TTmkButton.Create(Self);
  Result.Parent := Bar;
  Result.Kind := K;
  Result.Icon := AIcon;
  Result.Caption := Cap;
  Result.IconOnly := IconOnly;
  if IconOnly then
    Result.Tag := 1;           // nút chỉ biểu tượng do chế độ chọn – BarResize không hiện chữ
  Result.Hint := Cap;
  Result.ShowHint := IconOnly;
  Result.OnClick := Ev;
  Result.FitWidth;
  // xếp từ trái sang theo thứ tự thêm
  x := S(10);
  for i := 0 to Bar.ControlCount - 1 do
    if (Bar.Controls[i] <> Result) and Bar.Controls[i].Visible then
      x := Max(x, Bar.Controls[i].Left + Bar.Controls[i].Width + S(6));
  Result.SetBounds(x, (Bar.Height - Result.Height) div 2, Result.Width, Result.Height);
end;

{ thanh nút co giãn: cửa sổ hẹp (1280 px, cỡ chữ lớn) thì nút phụ chỉ còn biểu tượng (chữ chuyển thành gợi ý),
  từ phải sang trái; vẫn chật mới thu nút chính (Mở, Xuất…). Nút luôn theo thứ tự thêm. }
procedure TModeView.BarResize(Sender: TObject);
begin
  FitButtonBar(TPanel(Sender), S(10));
end;

procedure FitButtonBar(ABar: TPanel; X0: Integer);
var
  Bar: TPanel;
  i, pass: Integer;
  b: TTmkButton;

  function Layout: Integer;
  var
    j, x: Integer;
    c: TControl;
  begin
    x := X0;
    for j := 0 to Bar.ControlCount - 1 do
    begin
      c := Bar.Controls[j];
      if not c.Visible then
        Continue;
      if c is TTmkButton then
      begin
        c.Left := x;
        x := x + c.Width + S(6);
      end
      else
      begin
        c.Left := x + S(4);
        x := c.Left + c.Width + S(6);
      end;
    end;
    Result := x + S(4);
  end;

  procedure SetIcon(Btn: TTmkButton; On: Boolean);
  begin
    if Btn.IconOnly = On then
      Exit;
    Btn.IconOnly := On;
    Btn.ShowHint := On;
    Btn.FitWidth;
    Btn.Invalidate;
  end;

begin
  Bar := ABar;
  if Bar.ClientWidth <= 0 then
    Exit;
  for i := 0 to Bar.ControlCount - 1 do
    if (Bar.Controls[i] is TTmkButton) and (Bar.Controls[i].Tag = 0) then
      SetIcon(TTmkButton(Bar.Controls[i]), False);
  if Layout <= Bar.ClientWidth then
    Exit;
  for pass := 0 to 1 do
    for i := Bar.ControlCount - 1 downto 1 do      // 0 = Trang chính – thu cuối cùng
      if Bar.Controls[i] is TTmkButton then
      begin
        b := TTmkButton(Bar.Controls[i]);
        if (b.Tag <> 0) or b.IconOnly then
          Continue;
        if (pass = 0) and (b.Kind in [bkPrimary, bkOk]) then
          Continue;
        SetIcon(b, True);
        if Layout <= Bar.ClientWidth then
          Exit;
      end;
  if Bar.Controls[0] is TTmkButton then
    SetIcon(TTmkButton(Bar.Controls[0]), True);
  Layout;
end;

procedure TModeView.AddGap;
var
  p: TPanel;
  i, x: Integer;
begin
  x := S(10);
  for i := 0 to Bar.ControlCount - 1 do
    x := Max(x, Bar.Controls[i].Left + Bar.Controls[i].Width + S(6));
  p := TPanel.Create(Self);
  p.Parent := Bar;
  p.BevelOuter := bvNone;
  p.Color := ClrLine;
  p.SetBounds(x + S(4), S(12), 1, Bar.Height - S(24));
end;

procedure TModeView.StatusPaint(Sender: TObject);
var
  c: TCanvas;
begin
  c := FStatus.Canvas;
  c.Brush.Color := ClrSoft;
  c.FillRect(FStatus.ClientRect);
  c.Pen.Color := ClrLine;
  c.Line(0, 0, FStatus.Width, 0);
  c.Brush.Style := bsClear;
  c.Font.Name := UIFontBody;
  c.Font.Size := FS(8);
  c.Font.Color := ClrText;
  c.TextOut(S(12), (FStatus.Height - c.TextHeight('Ag')) div 2, FStatusText);
  c.Brush.Style := bsSolid;
end;

procedure TModeView.SetStatus(const S: string);
begin
  FStatusText := S;
  if FStatus <> nil then
    FStatus.Invalidate;
end;

procedure TModeView.HomeClick(Sender: TObject);
begin
  if Assigned(FOnHome) then
    FOnHome(Self);
end;

function TModeView.JobRunning: Boolean;
begin
  Result := Busy;
end;

function TModeView.Busy: Boolean;
begin
  Result := FJob <> nil;
end;

function TModeView.RunFF(const Args: array of string; TotalSec: Double; const Msg: string; Done: TJobDone): Boolean;
begin
  Result := not Busy;
  if not Result then
  begin
    Info(_('Đang có việc chạy – chờ xong rồi thử lại.'));
    Exit;
  end;
  FJobMsg := Msg;
  FJobDone := Done;
  // ffmpeg: tham số cuối là file kết quả (đường dẫn đầy đủ – bỏ qua pipe:1, -f null -)
  FJobOut := '';
  if (Length(Args) > 0) and (Args[High(Args)] <> '') and (Args[High(Args)][1] <> '-') and
    (ExtractFilePath(Args[High(Args)]) <> '') then
    FJobOut := Args[High(Args)];
  FJobStart := Now;
  FJob := TFFTask.Create(FFmpegExe, Args, TotalSec);
  FStopBtn.Visible := True;
  SetStatus(Msg);
end;

function TModeView.RunWork(W: TWorkProc; const Msg: string; Done: TJobDone): Boolean;
begin
  Result := not Busy;
  if not Result then
  begin
    Info(_('Đang có việc chạy – chờ xong rồi thử lại.'));
    Exit;
  end;
  FJobMsg := Msg;
  FJobDone := Done;
  FJobOut := '';
  FJob := TWorker.Create(W);
  FStopBtn.Visible := True;
  SetStatus(Msg);
end;

procedure TModeView.CancelJob;
var
  d: TJobDone;
begin
  if FJob = nil then
    Exit;
  if FJob is TFFTask then
    TFFTask(FJob).Cancel
  else if FJob is TWorker then
    TWorker(FJob).Cancel;   // whisper / Demucs / tải công cụ: dừng tiến trình con ngay, không chờ hết việc
  FJob.WaitFor;
  if (FJob is TFFTask) and TFFTask(FJob).Ok then
    FJobOut := '';   // xong trọn vẹn ngay trước khi bấm Dừng / đóng – giữ file
  FreeAndNil(FJob);
  DropPartialOut;   // dừng giữa chừng: không để lại video / ảnh dở (mở ra lỗi, tưởng là bản đã xuất)
  if FStopBtn <> nil then
    FStopBtn.Visible := False;
  SetStatus(FJobMsg + ' – ' + _('đã dừng'));
  // gọi …Done với lỗi để chế độ trả trạng thái về như trước (file đang mở, dạng sóng, nút…) – không hiện hộp lỗi
  d := FJobDone;
  FJobDone := nil;
  if Assigned(d) then
  begin
    FStopping := True;
    try
      d(False, _('đã dừng'));
    finally
      FStopping := False;
    end;
    SetStatus(FJobMsg + ' – ' + _('đã dừng'));
  end;
end;

procedure TModeView.DropPartialOut;
var
  dt: TDateTime;
begin
  // chỉ xoá file do chính lệnh này vừa ghi (sửa sau lúc bắt đầu) – file có sẵn mà ffmpeg chưa kịp mở thì giữ
  if (FJobOut <> '') and FileAge(FJobOut, dt) and (dt >= FJobStart - 3 / 86400) then
    DeleteFile(FJobOut);
  FJobOut := '';
end;

procedure TModeView.StopClick(Sender: TObject);
begin
  if FJob = nil then
    Exit;
  CancelJob;
end;

procedure TModeView.Tick(Sender: TObject);
var
  fin, ok: Boolean;
  err: string;
  d: TJobDone;
begin
  if FJob = nil then
    Exit;
  if FJob is TFFTask then
  begin
    fin := TFFTask(FJob).Finished;
    if not fin then
    begin
      SetStatus(Format('%s  %d%%', [FJobMsg, Round(TFFTask(FJob).Pct)]));
      Exit;
    end;
    ok := TFFTask(FJob).Ok;
    err := TFFTask(FJob).Err;
  end
  else
  begin
    fin := TWorker(FJob).Finished;
    if not fin then
      Exit;
    err := TWorker(FJob).Err;
    ok := err = '';
  end;
  FJob.WaitFor;
  FreeAndNil(FJob);
  if ok then
    FJobOut := ''
  else
    DropPartialOut;
  FStopBtn.Visible := False;
  d := FJobDone;
  FJobDone := nil;
  if ok then
    SetStatus(FJobMsg + ' – ' + _('xong'))
  else
    SetStatus(FJobMsg + ' – ' + _('lỗi'));
  if Assigned(d) then
    d(ok, err);
end;

{ ───────── công cụ ngoài ───────── }

procedure TModeView.WorkInstallFF;
var
  e: string;
begin
  if not InstallFFmpeg(nil, e) then
    FToolErr := e;
end;

procedure TModeView.WorkInstallWhisper;
var
  e: string;
begin
  if not InstallWhisper(nil, e) then
  begin
    FToolErr := e;
    Exit;
  end;
  if (GetEnvironmentVariable('TMK_WHISPER') = '') and (WhisperModelAny < 0) then
    if not DownloadWhisperModel(1, nil, e) then
      FToolErr := e;
end;

procedure TModeView.ToolsDone(Ok: Boolean; const Err: string);
var
  n: TNotifyEvent;
  e: string;
begin
  e := Err;
  if e = '' then
    e := FToolErr;
  n := FAfterTools;
  FAfterTools := nil;
  if (e = '') and Assigned(n) then
    n(Self)
  else if e <> '' then
    Fail(e);
end;

procedure TModeView.NeedFF(Next: TNotifyEvent);
begin
  if FFmpegReady then
  begin
    Next(Self);
    Exit;
  end;
  {$IFDEF LINUX}
  Fail(_('Linux: cài ffmpeg bằng trình quản lý gói (VD: sudo apt install ffmpeg) rồi mở lại.'));
  {$ELSE}
  if not AskAction(_('tMediaKit dùng ffmpeg để đọc và xuất media. Máy này chưa có – tải về ngay (khoảng 130 MB, một lần)?'), _('Tải ffmpeg')) then
    Exit;
  FToolErr := '';
  FAfterTools := Next;
  RunWork(@WorkInstallFF, _('Đang tải ffmpeg'), @ToolsDone);
  {$ENDIF}
end;

procedure TModeView.NeedWhisper(Next: TNotifyEvent);
begin
  if (WhisperExe <> '') and ((GetEnvironmentVariable('TMK_WHISPER') <> '') or (WhisperModelAny >= 0)) then
  begin
    Next(Self);
    Exit;
  end;
  if not AskAction(Format(_('Nhận dạng giọng nói chạy ngay trên máy bằng whisper.cpp. Cần tải whisper.cpp và mô hình %s (khoảng %d MB, một lần) – tải ngay?'),
    [WHISPER_MODELS[1], WHISPER_MB[1]]), _('Tải về')) then
    Exit;
  FToolErr := '';
  FAfterTools := Next;
  RunWork(@WorkInstallWhisper, _('Đang tải whisper.cpp và mô hình'), @ToolsDone);
end;

{ ───────── hộp thoại ───────── }

function TModeView.AskSave(const DefName, Filter: string; out FN: string): Boolean;
var
  d: TSaveDialog;
begin
  d := TSaveDialog.Create(nil);
  try
    d.Filter := Filter;
    d.FileName := DefName;
    d.InitialDir := ExtractFilePath(DefName);
    d.Options := d.Options + [ofOverwritePrompt];
    Result := d.Execute;
    FN := d.FileName;
  finally
    d.Free;
  end;
end;

function TModeView.AskOpen(const Filter: string; out FN: string): Boolean;
var
  d: TOpenDialog;
begin
  d := TOpenDialog.Create(nil);
  try
    d.Filter := Filter;
    Result := d.Execute;
    FN := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TModeView.Info(const Msg: string);
begin
  MessageDlg(AppName, Msg, mtInformation, [mbOK], 0);
end;

procedure TModeView.Fail(const Msg: string);
begin
  if FStopping then
    Exit;   // người dùng vừa bấm Dừng – dòng trạng thái đã ghi "đã dừng"
  MessageDlg(AppName, Msg, mtError, [mbOK], 0);
end;

procedure TModeView.OpenFile(const FN: string);
begin
end;

function TModeView.Accepts(const FN: string): Boolean;
var
  m: TMode;
begin
  Result := ModeOfFile(FN, m) and (m = FMode);
end;

procedure TModeView.OpenFiles(Files: TStrings);
begin
  if Files.Count > 0 then
    OpenFile(Files[0]);
end;

function TModeView.HandleKey(Key: Word; Shift: TShiftState): Boolean;
begin
  Result := False;
  if (Key = VK_ESCAPE) and (Shift = []) and Assigned(FOnHome) then
  begin
    FOnHome(Self);
    Result := True;
  end;
end;

function TModeView.HasPending: Boolean;
begin
  Result := Busy or FDirty;
end;

function TModeView.Dirty: Boolean;
begin
  Result := FDirty;
end;

procedure TModeView.StopJob;
begin
  CancelJob;
end;

procedure TModeView.DropChanges;
begin
  FDirty := False;
end;

procedure TModeView.ShowNote(const Msg: string);
begin
  SetStatus(Msg);
end;

function TModeView.CanLeave: Boolean;
begin
  Result := True;
  if Busy then
  begin
    if not AskAction(_('Đang có việc chạy. Dừng việc đó và rời chế độ này?'), _('Dừng & rời đi')) then
      Exit(False);
    CancelJob;
  end;
  if FDirty then
    Result := AskAction(_('Có thay đổi chưa lưu. Vẫn rời đi (bỏ thay đổi)?'), _('Bỏ thay đổi'));
end;

end.
