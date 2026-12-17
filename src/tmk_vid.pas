{ tMediaKit – tVid · Dựng video.
  - Timeline: hàng clip (video / ảnh nối tiếp), hàng chữ, hàng phụ đề, hàng nhạc nền; bấm để đặt đầu đọc, lăn chuột để phóng to.
  - Khung xem trước: khung hình tại đầu đọc (ffmpeg) + chữ / phụ đề vẽ đè gần đúng; "Xem thử" dựng 8 giây thật rồi phát.
  - Thao tác: thêm clip, tách tại đầu đọc (S), xóa (Delete), đổi chỗ, tốc độ, âm lượng clip, chữ, phụ đề tự động
    (whisper.cpp), nhạc nền, khung 16:9 / 9:16 / 1:1 / 4:5 có nền mờ; lưu / mở project .tmkv, nhập EDL; xuất MP4 (GPU NVENC
    nếu chọn, lỗi thì đề nghị xuất lại bằng CPU). }
unit tmk_vid;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType, Types,
  tmk_ui, tmk_modes, tmk_view, tmk_media, tmk_vidcore;

type
  PVidProject = ^TVidProject;

  TTlHit = (thNone, thClip, thText, thSub);

  { TTimeline }

  TTimeline = class(TCustomControl)
  private
    FProj: PVidProject;
    FHead: Double;
    FSelKind: TTlHit;
    FSelIdx: Integer;
    FPxPerSec: Double;
    FViewA: Double;
    FOnChange, FOnEdit: TNotifyEvent;
    function XOf(T: Double): Integer;
    function TOf(X: Integer): Double;
    procedure Fit;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Changed;
    procedure SetHead(T: Double);
    property Proj: PVidProject read FProj write FProj;
    property Head: Double read FHead;
    property SelKind: TTlHit read FSelKind;
    property SelIdx: Integer read FSelIdx;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnEdit: TNotifyEvent read FOnEdit write FOnEdit;
  end;

  { TVidView }

  TVidView = class(TModeView)
  private
    Opts: TPanel;
    Prev: TPaintBox;
    Tl: TTimeline;
    CbAspect, CbSpeed, CbVol, CbMusic, CbTextPos: TComboBox;
    ChkBlur, ChkGpu: TCheckBox;
    FProj: TVidProject;
    FProjFile: string;
    FPic: TPicture;
    FFrameTimer: TTimer;
    FPending: TStringList;     // file chờ thêm (sau khi tải ffmpeg)
    FLock: Boolean;
    FSubsTmp: TVidTexts;
    FOut, FPreview: string;
    FGpuUsed: Boolean;
    procedure BuildOpts;
    function OptCombo(const Cap: string; var X: Integer; W: Integer; const Items: array of string): TComboBox;
    procedure Changed;
    procedure SyncOpts;
    procedure TlChange(Sender: TObject);
    procedure TlEdit(Sender: TObject);
    procedure FrameTick(Sender: TObject);
    procedure PaintPrev(Sender: TObject);
    procedure OptChange(Sender: TObject);
    procedure AddFiles(Files: TStrings);
    procedure AddPending(Sender: TObject);
    procedure AddClipClick(Sender: TObject);
    procedure OpenProjClick(Sender: TObject);
    procedure SaveProjClick(Sender: TObject);
    procedure EdlClick(Sender: TObject);
    procedure LoadEdl(const FN: string);
    procedure SplitClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure LeftClick(Sender: TObject);
    procedure RightClick(Sender: TObject);
    procedure TextClick(Sender: TObject);
    procedure SubsClick(Sender: TObject);
    procedure SubsAfterFF(Sender: TObject);
    procedure SubsAfterWhisper(Sender: TObject);
    procedure SubsWork;
    procedure SubsDone(Ok: Boolean; const Err: string);
    procedure MusicClick(Sender: TObject);
    procedure PreviewClick(Sender: TObject);
    procedure PreviewDone(Ok: Boolean; const Err: string);
    procedure ExportClick(Sender: TObject);
    procedure StartExport;
    procedure ExportDone(Ok: Boolean; const Err: string);
    function MakeArgs(const Dst: string; Small, Gpu: Boolean; FromT, Len: Double): TStringArray;
    function NeedClips: Boolean;
  public
    constructor Create(AOwner: TComponent; AMode: TMode); override;
    destructor Destroy; override;
    procedure OpenFile(const FN: string); override;
    function Accepts(const FN: string): Boolean; override;
    procedure OpenFiles(Files: TStrings); override;
    function HandleKey(Key: Word; Shift: TShiftState): Boolean; override;
  end;

implementation

uses
  StrUtils, tmk_brand, tmk_i18n, tmk_tools, tmk_sys, tmk_assets;

const
  SPEEDS: array[0..6] of Double = (0.25, 0.5, 0.75, 1, 1.25, 1.5, 2);
  VOLS: array[0..4] of Double = (0, 0.5, 1, 1.5, 2);
  MUSICVOLS: array[0..5] of Double = (0.1, 0.2, 0.3, 0.5, 0.8, 1);
  ROW_RULER = 22;

{ TTimeline }

constructor TTimeline.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  DoubleBuffered := True;
  Color := clWhite;
  FSelIdx := -1;
  FPxPerSec := 20;
end;

procedure TTimeline.Fit;
var
  d: Double;
begin
  if FProj = nil then
    Exit;
  d := Max(10, ProjDur(FProj^));
  FPxPerSec := (Width - S(24)) / d;
  FViewA := 0;
end;

procedure TTimeline.Resize;
begin
  inherited Resize;
  Fit;
end;

procedure TTimeline.Changed;
begin
  if FProj <> nil then
  begin
    if (FSelKind = thClip) and (FSelIdx > High(FProj^.Clips)) then FSelKind := thNone;
    if (FSelKind = thText) and (FSelIdx > High(FProj^.Texts)) then FSelKind := thNone;
    if (FSelKind = thSub) and (FSelIdx > High(FProj^.Subs)) then FSelKind := thNone;
    if FSelKind = thNone then FSelIdx := -1;
  end;
  Fit;
  Invalidate;
end;

procedure TTimeline.SetHead(T: Double);
begin
  if FProj = nil then
    Exit;
  FHead := EnsureRange(T, 0, ProjDur(FProj^));
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TTimeline.XOf(T: Double): Integer;
begin
  Result := S(12) + Round((T - FViewA) * FPxPerSec);
end;

function TTimeline.TOf(X: Integer): Double;
begin
  Result := Max(0, FViewA + (X - S(12)) / Max(0.001, FPxPerSec));
end;

procedure TTimeline.Paint;
var
  c: TCanvas;
  i, x0, x1, rv0, rv1, rt0, rt1, rs0, rs1, rm0, rm1: Integer;
  t, stp, a: Double;
  lbl: string;
  ts: TTextStyle;

  procedure Box(XA, XB, YA, YB: Integer; Fill, Line: TColor; const Txt: string; Sel: Boolean);
  var
    r: TRect;
  begin
    if XB <= XA then
      XB := XA + 2;
    c.Brush.Color := Fill;
    if Sel then
    begin
      c.Pen.Color := ClrInk;
      c.Pen.Width := 2;
    end
    else
    begin
      c.Pen.Color := Line;
      c.Pen.Width := 1;
    end;
    c.RoundRect(XA, YA, XB, YB, S(8), S(8));
    c.Pen.Width := 1;
    r := Types.Rect(XA + S(6), YA + S(3), XB - S(4), YB - S(3));
    c.Brush.Style := bsClear;
    c.TextRect(r, r.Left, r.Top, Txt, ts);
    c.Brush.Style := bsSolid;
  end;

begin
  c := Canvas;
  c.Brush.Color := clWhite;
  c.FillRect(ClientRect);
  c.Font.Name := UIFontBody;
  c.Font.Size := FS(7);
  ts := c.TextStyle;
  ts.Clipping := True;
  ts.SingleLine := True;
  ts.EndEllipsis := True;
  rv0 := S(ROW_RULER + 6);
  rv1 := rv0 + S(58);
  rt0 := rv1 + S(6);
  rt1 := rt0 + S(26);
  rs0 := rt1 + S(4);
  rs1 := rs0 + S(24);
  rm0 := rs1 + S(4);
  rm1 := rm0 + S(14);
  // thước
  c.Brush.Color := ClrSoft;
  c.FillRect(Types.Rect(0, 0, Width, S(ROW_RULER)));
  c.Font.Color := ClrMuted;
  stp := 1;
  while stp * FPxPerSec < S(70) do
    if stp < 5 then stp := stp * 2 else if stp < 30 then stp := stp * 3 else stp := stp * 2;
  t := Ceil(FViewA / stp) * stp;
  c.Pen.Color := ClrLine;
  while XOf(t) < Width do
  begin
    c.Line(XOf(t), S(ROW_RULER) - S(5), XOf(t), Height);
    c.Brush.Style := bsClear;
    c.TextOut(XOf(t) + S(3), S(4), TimeStr(t));
    c.Brush.Style := bsSolid;
    t := t + stp;
  end;
  if FProj = nil then
    Exit;
  // clip
  a := 0;
  c.Font.Color := ClrInk;
  for i := 0 to High(FProj^.Clips) do
  begin
    x0 := XOf(a);
    a := a + ClipLen(FProj^.Clips[i]);
    x1 := XOf(a);
    if FProj^.Clips[i].IsImage then
      Box(x0 + 1, x1 - 1, rv0, rv1, HexToColor('#DCFCE7'), HexToColor('#86EFAC'),
        ExtractFileName(FProj^.Clips[i].Src), (FSelKind = thClip) and (FSelIdx = i))
    else
    begin
      lbl := ExtractFileName(FProj^.Clips[i].Src);
      if FProj^.Clips[i].Speed <> 1 then
        lbl := lbl + ' ×' + FNum(FProj^.Clips[i].Speed);
      Box(x0 + 1, x1 - 1, rv0, rv1, HexToColor('#DBEAFE'), HexToColor('#93C5FD'), lbl, (FSelKind = thClip) and (FSelIdx = i));
    end;
  end;
  if Length(FProj^.Clips) = 0 then
  begin
    c.Font.Color := ClrMuted;
    c.Brush.Style := bsClear;
    c.TextOut(S(16), rv0 + S(20), _('Kéo thả video / ảnh vào đây hoặc bấm Thêm clip'));
    c.Brush.Style := bsSolid;
  end;
  // chữ + phụ đề
  for i := 0 to High(FProj^.Texts) do
    Box(XOf(FProj^.Texts[i].T0), XOf(FProj^.Texts[i].T1), rt0, rt1, HexToColor('#FEF3C7'), HexToColor('#FCD34D'),
      FProj^.Texts[i].Text, (FSelKind = thText) and (FSelIdx = i));
  for i := 0 to High(FProj^.Subs) do
    Box(XOf(FProj^.Subs[i].T0), XOf(FProj^.Subs[i].T1), rs0, rs1, HexToColor('#F3E8FF'), HexToColor('#D8B4FE'),
      FProj^.Subs[i].Text, (FSelKind = thSub) and (FSelIdx = i));
  // nhạc nền
  if FProj^.Music <> '' then
    Box(XOf(0), XOf(ProjDur(FProj^)), rm0, rm1, HexToColor('#FCE7F3'), HexToColor('#F9A8D4'), '', False);
  // đầu đọc
  c.Pen.Color := ClrDanger;
  c.Pen.Width := 2;
  x0 := XOf(FHead);
  c.Line(x0, 0, x0, Height);
  c.Pen.Width := 1;
end;

procedure TTimeline.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  t, st: Double;
  i, rv0, rv1, rt0, rt1, rs0, rs1: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (FProj = nil) or (Button <> mbLeft) then
    Exit;
  rv0 := S(ROW_RULER + 6);
  rv1 := rv0 + S(58);
  rt0 := rv1 + S(6);
  rt1 := rt0 + S(26);
  rs0 := rt1 + S(4);
  rs1 := rs0 + S(24);
  t := TOf(X);
  FSelKind := thNone;
  FSelIdx := -1;
  if (Y >= rv0) and (Y < rv1) then
  begin
    i := ClipAt(FProj^, t, st);
    if i >= 0 then
    begin
      FSelKind := thClip;
      FSelIdx := i;
    end;
  end
  else if (Y >= rt0) and (Y < rt1) then
  begin
    for i := 0 to High(FProj^.Texts) do
      if (t >= FProj^.Texts[i].T0) and (t <= FProj^.Texts[i].T1) then
      begin
        FSelKind := thText;
        FSelIdx := i;
      end;
  end
  else if (Y >= rs0) and (Y < rs1) then
  begin
    for i := 0 to High(FProj^.Subs) do
      if (t >= FProj^.Subs[i].T0) and (t <= FProj^.Subs[i].T1) then
      begin
        FSelKind := thSub;
        FSelIdx := i;
      end;
  end;
  SetHead(t);
end;

procedure TTimeline.DblClick;
begin
  inherited DblClick;
  if (FSelKind in [thText, thSub]) and Assigned(FOnEdit) then
    FOnEdit(Self);
end;

function TTimeline.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
var
  t: Double;
begin
  Result := True;
  t := TOf(MousePos.X);
  if WheelDelta > 0 then
    FPxPerSec := Min(400, FPxPerSec * 1.4)
  else
    FPxPerSec := Max(0.5, FPxPerSec / 1.4);
  FViewA := Max(0, t - (MousePos.X - S(12)) / FPxPerSec);
  Invalidate;
end;

{ TVidView }

constructor TVidView.Create(AOwner: TComponent; AMode: TMode);
begin
  inherited Create(AOwner, AMode);
  FProj := NewProject;
  FPic := TPicture.Create;
  FPending := TStringList.Create;

  AddBtn(_('Thêm clip'), 'plus', bkPrimary, @AddClipClick);
  AddBtn(_('Mở project'), 'folder-open', bkLight, @OpenProjClick, True);
  AddBtn(_('Lưu project'), 'save', bkLight, @SaveProjClick, True);
  AddBtn(_('Nhập EDL (Premiere, DaVinci, Vegas)'), 'file-down', bkLight, @EdlClick, True);
  AddGap;
  AddBtn(_('Tách (S)'), 'scissors', bkLight, @SplitClick);
  AddBtn(_('Xóa (Delete)'), 'trash-2', bkLight, @DeleteClick, True);
  AddBtn(_('Đưa clip sang trái'), 'arrow-left', bkLight, @LeftClick, True);
  AddBtn(_('Đưa clip sang phải'), 'arrow-right', bkLight, @RightClick, True);
  AddGap;
  AddBtn(_('Chữ'), 'text-cursor-input', bkLight, @TextClick);
  AddBtn(_('Phụ đề tự động'), 'wand-sparkles', bkLight, @SubsClick);
  AddBtn(_('Nhạc nền'), 'radio', bkLight, @MusicClick);
  AddGap;
  AddBtn(_('Xem thử'), 'play', bkLight, @PreviewClick);
  AddBtn(_('Xuất MP4'), 'download', bkOk, @ExportClick);

  BuildOpts;

  Tl := TTimeline.Create(Self);
  Tl.Parent := Work;
  Tl.Align := alBottom;
  Tl.Height := S(190);
  Tl.Proj := @FProj;
  Tl.OnChange := @TlChange;
  Tl.OnEdit := @TlEdit;

  Prev := TPaintBox.Create(Self);
  Prev.Parent := Work;
  Prev.Align := alClient;
  Prev.OnPaint := @PaintPrev;

  FFrameTimer := TTimer.Create(Self);
  FFrameTimer.Enabled := False;
  FFrameTimer.Interval := 220;
  FFrameTimer.OnTimer := @FrameTick;
  SyncOpts;
  SetStatus(_('tVid · Thêm clip hoặc kéo thả video / ảnh. Bấm timeline đặt đầu đọc, S tách, Delete xóa, Space phát thử, lăn chuột phóng to.'));
end;

destructor TVidView.Destroy;
begin
  FPic.Free;
  FPending.Free;
  inherited Destroy;
end;

function TVidView.OptCombo(const Cap: string; var X: Integer; W: Integer; const Items: array of string): TComboBox;
var
  l: TLabel;
  s_: string;
begin
  l := TLabel.Create(Self);
  l.Parent := Opts;
  l.Caption := Cap;
  l.Font.Color := ClrText;
  l.Left := X;
  l.Top := S(17);
  X := X + l.Canvas.TextWidth(Cap) + S(8);
  Result := TComboBox.Create(Self);
  Result.Parent := Opts;
  Result.Style := csDropDownList;
  for s_ in Items do
    Result.Items.Add(s_);
  Result.SetBounds(X, S(11), W, S(28));
  Result.OnChange := @OptChange;
  X := X + W + S(16);
end;

procedure TVidView.BuildOpts;
var
  x: Integer;
begin
  Opts := TPanel.Create(Self);
  Opts.Parent := Work;
  Opts.Align := alTop;
  Opts.Height := S(50);
  Opts.BevelOuter := bvNone;
  Opts.Color := ClrBg;
  x := S(12);
  CbAspect := OptCombo(_('Khung'), x, S(80), ASPECTS);
  ChkBlur := TCheckBox.Create(Self);
  ChkBlur.Parent := Opts;
  ChkBlur.Caption := _('Nền mờ');
  ChkBlur.SetBounds(x, S(14), S(90), S(24));
  ChkBlur.OnChange := @OptChange;
  x := x + S(100);
  CbSpeed := OptCombo(_('Tốc độ clip'), x, S(76), ['×0.25', '×0.5', '×0.75', '×1', '×1.25', '×1.5', '×2']);
  CbVol := OptCombo(_('Âm lượng clip'), x, S(76), ['0%', '50%', '100%', '150%', '200%']);
  CbMusic := OptCombo(_('Nhạc nền'), x, S(76), ['10%', '20%', '30%', '50%', '80%', '100%']);
  CbTextPos := OptCombo(_('Chữ mới ở'), x, S(90), [_('dưới'), _('giữa'), _('trên')]);
  CbTextPos.OnChange := nil;
  CbTextPos.ItemIndex := 0;
  ChkGpu := TCheckBox.Create(Self);
  ChkGpu.Parent := Opts;
  ChkGpu.Caption := _('Xuất bằng GPU (NVIDIA)');
  ChkGpu.SetBounds(x, S(14), S(200), S(24));
end;

{ đưa giá trị project / clip đang chọn lên các ô chọn }
procedure TVidView.SyncOpts;
var
  i, c: Integer;
begin
  FLock := True;
  try
    CbAspect.ItemIndex := Max(0, CbAspect.Items.IndexOf(FProj.Aspect));
    ChkBlur.Checked := FProj.BlurBg;
    for i := 0 to High(MUSICVOLS) do
      if Abs(MUSICVOLS[i] - FProj.MusicVol) < 0.01 then
        CbMusic.ItemIndex := i;
    c := -1;
    if Tl.SelKind = thClip then
      c := Tl.SelIdx;
    CbSpeed.Enabled := c >= 0;
    CbVol.Enabled := c >= 0;
    CbSpeed.ItemIndex := 3;
    CbVol.ItemIndex := 2;
    if c >= 0 then
    begin
      for i := 0 to High(SPEEDS) do
        if Abs(SPEEDS[i] - FProj.Clips[c].Speed) < 0.01 then
          CbSpeed.ItemIndex := i;
      for i := 0 to High(VOLS) do
        if Abs(VOLS[i] - FProj.Clips[c].Vol) < 0.01 then
          CbVol.ItemIndex := i;
    end;
  finally
    FLock := False;
  end;
end;

procedure TVidView.OptChange(Sender: TObject);
var
  c: Integer;
begin
  if FLock then
    Exit;
  FProj.Aspect := ASPECTS[Max(0, CbAspect.ItemIndex)];
  FProj.BlurBg := ChkBlur.Checked;
  FProj.MusicVol := MUSICVOLS[Max(0, CbMusic.ItemIndex)];
  if Tl.SelKind = thClip then
  begin
    c := Tl.SelIdx;
    if FProj.Clips[c].IsImage then
    begin
      // ảnh: tốc độ đổi thời lượng hiển thị
      if Sender = CbSpeed then
        FProj.Clips[c].OutT := IMAGE_SEC / SPEEDS[Max(0, CbSpeed.ItemIndex)];
    end
    else
      FProj.Clips[c].Speed := SPEEDS[Max(0, CbSpeed.ItemIndex)];
    FProj.Clips[c].Vol := VOLS[Max(0, CbVol.ItemIndex)];
  end;
  Changed;
end;

procedure TVidView.Changed;
begin
  FDirty := True;
  Tl.Changed;
  FFrameTimer.Enabled := False;
  FFrameTimer.Enabled := True;
end;

procedure TVidView.TlChange(Sender: TObject);
begin
  SyncOpts;
  SetStatus(Format(_('%d clip · dài %s · đầu đọc %s'), [Length(FProj.Clips), TimeStr(ProjDur(FProj)), TimeStr(Tl.Head)]));
  FFrameTimer.Enabled := False;
  FFrameTimer.Enabled := True;
end;

procedure TVidView.FrameTick(Sender: TObject);
var
  i: Integer;
  st: Double;
  png, err: string;
begin
  FFrameTimer.Enabled := False;
  i := ClipAt(FProj, Min(Tl.Head, Max(0, ProjDur(FProj) - 0.05)), st);
  if (i < 0) or not FFmpegReady then
  begin
    FPic.Clear;
    Prev.Invalidate;
    Exit;
  end;
  png := TempName('.png');
  try
    if FProj.Clips[i].IsImage then
      st := 0;
    if GrabFrame(FProj.Clips[i].Src, st, '', 960, 540, png, err) then
      FPic.LoadFromFile(png)
    else
      FPic.Clear;
  except
    FPic.Clear;
  end;
  DeleteFile(png);
  Prev.Invalidate;
end;

procedure TVidView.PaintPrev(Sender: TObject);
var
  c: TCanvas;
  w, h, fw, fh, bw, bh, i, y: Integer;
  k: Double;
  ow, oh: Integer;
  r, fr: TRect;
  ts: TTextStyle;
  t: Double;

  procedure DrawTxt(const Txt: string; APos: TTextPos; Size: Integer; Sub: Boolean);
  var
    rr: TRect;
    th: Integer;
  begin
    c.Font.Name := UIFontBody;
    c.Font.Style := [fsBold];
    c.Font.Height := -Max(8, Round(Size * fh / 1080));
    th := c.TextHeight('Ag') * (1 + WordCount(Txt, [#10]) - 1);
    case APos of
      tpTop: y := fr.Top + Round(fh * 0.06);
      tpCenter: y := fr.Top + (fh - th) div 2;
    else
      y := fr.Bottom - th - Round(fh * 0.07);
    end;
    rr := Types.Rect(fr.Left + S(8), y, fr.Right - S(8), y + th + S(4));
    if Sub then
    begin
      c.Brush.Color := clBlack;
      c.FillRect(Types.Rect((fr.Left + fr.Right) div 2 - c.TextWidth(Txt) div 2 - S(6), y - S(2),
        (fr.Left + fr.Right) div 2 + c.TextWidth(Txt) div 2 + S(6), y + th + S(2)));
    end;
    c.Brush.Style := bsClear;
    c.Font.Color := clWhite;
    c.TextRect(rr, rr.Left, rr.Top, Txt, ts);
    c.Brush.Style := bsSolid;
  end;

begin
  c := Prev.Canvas;
  bw := Prev.Width;
  bh := Prev.Height;
  c.Brush.Color := HexToColor('#1E293B');
  c.FillRect(Types.Rect(0, 0, bw, bh));
  OutSize(FProj.Aspect, False, ow, oh);
  k := Min((bw - S(24)) / ow, (bh - S(24)) / oh);
  fw := Round(ow * k);
  fh := Round(oh * k);
  fr := Types.Rect((bw - fw) div 2, (bh - fh) div 2, (bw - fw) div 2 + fw, (bh - fh) div 2 + fh);
  c.Brush.Color := clBlack;
  c.FillRect(fr);
  if (FPic.Graphic <> nil) and not FPic.Graphic.Empty then
  begin
    w := FPic.Width;
    h := FPic.Height;
    k := Min(fw / Max(1, w), fh / Max(1, h));
    r := Types.Rect(0, 0, Round(w * k), Round(h * k));
    Types.OffsetRect(r, fr.Left + (fw - r.Right) div 2, fr.Top + (fh - r.Bottom) div 2);
    c.StretchDraw(r, FPic.Graphic);
  end;
  ts := c.TextStyle;
  ts.Alignment := taCenter;
  ts.Wordbreak := True;
  ts.SingleLine := False;
  ts.Clipping := False;
  t := Tl.Head;
  for i := 0 to High(FProj.Subs) do
    if (t >= FProj.Subs[i].T0) and (t < FProj.Subs[i].T1) then
      DrawTxt(FProj.Subs[i].Text, tpBottom, 52, True);
  for i := 0 to High(FProj.Texts) do
    if (t >= FProj.Texts[i].T0) and (t < FProj.Texts[i].T1) then
      DrawTxt(FProj.Texts[i].Text, FProj.Texts[i].Pos, FProj.Texts[i].Size, False);
end;

function TVidView.NeedClips: Boolean;
begin
  Result := Length(FProj.Clips) > 0;
  if not Result then
    Info(_('Timeline chưa có clip nào – bấm Thêm clip.'));
end;

{ ───────── thêm / mở ───────── }

procedure TVidView.AddFiles(Files: TStrings);
var
  i, j: Integer;
  c: TVidClip;
  minf: TMediaInfo;
  bad: string;
  k: TFileKind;
  au: TVidAudio;
  subs: TVidTexts;
begin
  bad := '';
  for i := 0 to Files.Count - 1 do
  begin
    k := FileKindOf(Files[i]);
    // phụ đề SRT → hàng phụ đề (thêm vào phụ đề đang có)
    if k = fkSubtitle then
    begin
      subs := ParseSrtTexts(Files[i]);
      if Length(subs) = 0 then
        bad := bad + ExtractFileName(Files[i]) + LineEnding;
      for j := 0 to High(subs) do
        AddText(FProj.Subs, subs[j].Text, subs[j].T0, subs[j].T1, tpBottom);
      Continue;
    end;
    // nhạc / tiếng → track âm thanh tại đầu đọc
    if k = fkAudio then
    begin
      minf := Probe(Files[i]);
      if (not minf.HasAudio) or (minf.Duration <= 0) then
      begin
        bad := bad + ExtractFileName(Files[i]) + LineEnding;
        Continue;
      end;
      au := Default(TVidAudio);
      au.Src := ExpandFileName(Files[i]);
      au.At := Tl.Head;
      au.InT := 0;
      au.OutT := minf.Duration;
      au.Vol := 1;
      au.Fade := True;
      AddAudio(FProj, au);
      Continue;
    end;
    c := NewClip;
    c.Src := ExpandFileName(Files[i]);
    if k = fkImage then
    begin
      c.IsImage := True;
      c.InT := 0;
      c.OutT := IMAGE_SEC;
    end
    else
    begin
      minf := Probe(c.Src);
      if (not minf.HasVideo) or (minf.Duration <= 0) then
      begin
        bad := bad + ExtractFileName(c.Src) + LineEnding;
        Continue;
      end;
      c.SrcDur := minf.Duration;
      c.InT := 0;
      c.OutT := minf.Duration;
      c.HasAudio := minf.HasAudio;
    end;
    AddClip(FProj, c);
  end;
  Changed;
  Tl.SetHead(Tl.Head);
  if bad <> '' then
    Fail(_('Không dùng được các file sau:') + LineEnding + bad);
end;

procedure TVidView.AddPending(Sender: TObject);
begin
  if FPending.Count > 0 then
    AddFiles(FPending);
  FPending.Clear;
end;

procedure TVidView.AddClipClick(Sender: TObject);
var
  d: TOpenDialog;
begin
  d := TOpenDialog.Create(nil);
  try
    d.Filter := _('Video / ảnh') + '|*.mp4;*.mov;*.mkv;*.avi;*.webm;*.m4v;*.wmv;*.ts;*.mts;*.jpg;*.jpeg;*.png;*.webp;*.heic|' +
      _('Mọi file') + '|*.*';
    d.Options := d.Options + [ofAllowMultiSelect];
    if not d.Execute then
      Exit;
    FPending.Assign(d.Files);
  finally
    d.Free;
  end;
  NeedFF(@AddPending);
end;

{ video, ảnh (clip), nhạc / tiếng (track âm thanh), phụ đề SRT, project (tMediaKit, EDL, XML, FCPXML, OTIO, CapCut) }
function TVidView.Accepts(const FN: string): Boolean;
begin
  Result := (FileKindOf(FN) in [fkVideo, fkImage, fkAudio, fkVidProject]) or SameText(ExtractFileExt(FN), '.srt');
end;

procedure TVidView.OpenFiles(Files: TStrings);
var
  i: Integer;
begin
  for i := 0 to Files.Count - 1 do
    if FileKindOf(Files[i]) = fkVidProject then
    begin
      OpenFile(Files[i]);
      Exit;
    end;
  FPending.Assign(Files);
  NeedFF(@AddPending);
end;

procedure TVidView.OpenFile(const FN: string);
var
  e, err: string;
  p: TVidProject;
begin
  if not FileExists(FN) then
    Exit;
  e := LowerCase(ExtractFileExt(FN));
  if e = '.tmkv' then
  begin
    if not CanLeave then
      Exit;
    if not LoadProject(FN, p, err) then
    begin
      Fail(_('Không mở được project: ') + err);
      Exit;
    end;
    FProj := p;
    FProjFile := FN;
    FDirty := False;
    SyncOpts;
    Changed;
    FDirty := False;
    Tl.SetHead(0);
  end
  else if e = '.edl' then
    LoadEdl(FN)
  else
  begin
    FPending.Clear;
    FPending.Add(FN);
    NeedFF(@AddPending);
  end;
end;

procedure TVidView.OpenProjClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen(_('Project tVid') + '|*.tmkv', fn) then
    OpenFile(fn);
end;

procedure TVidView.SaveProjClick(Sender: TObject);
var
  fn, def: string;
begin
  def := FProjFile;
  if def = '' then
    def := 'project.tmkv';   {noi18n}
  if not AskSave(def, _('Project tVid') + '|*.tmkv', fn) then
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.tmkv';
  if SaveProject(fn, FProj) then
  begin
    FProjFile := fn;
    FDirty := False;
    SetStatus(_('Đã lưu project: ') + fn);
  end
  else
    Fail(_('Không ghi được: ') + fn);
end;

procedure TVidView.EdlClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen('EDL (CMX 3600)|*.edl', fn) then   {noi18n}
    LoadEdl(fn);
end;

procedure TVidView.LoadEdl(const FN: string);
var
  fps, missing: string;
  p: TVidProject;
  i: Integer;
  minf: TMediaInfo;
begin
  fps := '25';
  if not AskText(_('Nhập EDL'), _('Số khung hình / giây của timeline gốc (VD 25, 30, 29.97, 24):'), fps) then
    Exit;
  if not ImportEdl(FN, StrToFloatDef(StringReplace(fps, ',', '.', []), 25, DotFS), p, missing) then
  begin
    Fail(_('EDL không có clip hình nào.'));
    Exit;
  end;
  if FFmpegReady then
    for i := 0 to High(p.Clips) do
      if FileExists(p.Clips[i].Src) then
      begin
        minf := Probe(p.Clips[i].Src);
        p.Clips[i].HasAudio := minf.HasAudio;
        p.Clips[i].SrcDur := minf.Duration;
      end;
  FProj := p;
  FProjFile := '';
  SyncOpts;
  Changed;
  Tl.SetHead(0);
  if missing <> '' then
    Info(_('Đã nhập EDL. Không tìm thấy các file nguồn sau (đặt cạnh file EDL rồi nhập lại):') + LineEnding + missing)
  else
    Info(Format(_('Đã nhập %d clip từ EDL. Hiệu ứng, chuyển cảnh và chữ của phần mềm gốc không chuyển sang.'), [Length(p.Clips)]));
end;

{ ───────── sửa ───────── }

procedure TVidView.SplitClick(Sender: TObject);
begin
  if not NeedClips then
    Exit;
  if SplitAt(FProj, Tl.Head) then
    Changed
  else
    SetStatus(_('Không tách được: đầu đọc phải nằm trong một clip, cách mép clip ít nhất 0,1 giây.'));
end;

procedure TVidView.DeleteClick(Sender: TObject);
begin
  case Tl.SelKind of
    thClip: DeleteClip(FProj, Tl.SelIdx);
    thText: DeleteText(FProj.Texts, Tl.SelIdx);
    thSub: DeleteText(FProj.Subs, Tl.SelIdx);
  else
    Info(_('Bấm chọn một clip, chữ hoặc phụ đề trên timeline trước.'));
    Exit;
  end;
  Changed;
  TlChange(nil);
end;

procedure TVidView.LeftClick(Sender: TObject);
begin
  if (Tl.SelKind = thClip) and (Tl.SelIdx > 0) then
  begin
    MoveClip(FProj, Tl.SelIdx, -1);
    Tl.SetHead(ClipStart(FProj, Tl.SelIdx - 1));
    Changed;
  end;
end;

procedure TVidView.RightClick(Sender: TObject);
begin
  if (Tl.SelKind = thClip) and (Tl.SelIdx < High(FProj.Clips)) then
  begin
    MoveClip(FProj, Tl.SelIdx, 1);
    Tl.SetHead(ClipStart(FProj, Tl.SelIdx + 1));
    Changed;
  end;
end;

procedure TVidView.TextClick(Sender: TObject);
var
  txt, dur: string;
  d: Double;
begin
  if not NeedClips then
    Exit;
  txt := '';
  if not AskText(_('Thêm chữ'), _('Nội dung chữ (hiện tại đầu đọc):'), txt) or (Trim(txt) = '') then
    Exit;
  dur := '3';
  if not AskText(_('Thêm chữ'), _('Hiện trong bao nhiêu giây?'), dur) then
    Exit;
  d := StrToFloatDef(StringReplace(dur, ',', '.', []), 3, DotFS);
  AddText(FProj.Texts, Trim(txt), Tl.Head, Tl.Head + Max(0.3, d), TTextPos(Max(0, CbTextPos.ItemIndex)));
  Changed;
end;

procedure TVidView.TlEdit(Sender: TObject);
var
  txt: string;
  i: Integer;
begin
  i := Tl.SelIdx;
  if Tl.SelKind = thText then
  begin
    txt := FProj.Texts[i].Text;
    if AskText(_('Sửa chữ'), _('Nội dung (để trống = xóa):'), txt) then
    begin
      if Trim(txt) = '' then
        DeleteText(FProj.Texts, i)
      else
        FProj.Texts[i].Text := Trim(txt);
      Changed;
    end;
  end
  else if Tl.SelKind = thSub then
  begin
    txt := FProj.Subs[i].Text;
    if AskText(_('Sửa phụ đề'), _('Nội dung (để trống = xóa):'), txt) then
    begin
      if Trim(txt) = '' then
        DeleteText(FProj.Subs, i)
      else
        FProj.Subs[i].Text := Trim(txt);
      Changed;
    end;
  end;
end;

{ ───────── phụ đề tự động ───────── }

procedure TVidView.SubsClick(Sender: TObject);
begin
  if not NeedClips then
    Exit;
  if (Length(FProj.Subs) > 0) and (MessageDlg(AppName, _('Thay phụ đề hiện có bằng phụ đề nhận dạng mới?'),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  NeedFF(@SubsAfterFF);
end;

procedure TVidView.SubsAfterFF(Sender: TObject);
begin
  NeedWhisper(@SubsAfterWhisper);
end;

procedure TVidView.SubsAfterWhisper(Sender: TObject);
begin
  RunWork(@SubsWork, _('Đang nhận dạng giọng nói để làm phụ đề (có thể mất vài phút)'), @SubsDone);
end;

procedure TVidView.SubsWork;
var
  base, wav, err, o: string;
  mi, thr: Integer;
begin
  base := TempName('');
  wav := base + '.wav';
  try
    if not FFRun(ExportArgs(FProj, wav, '', '', False, False, True, 0, 0), err) then
      raise Exception.Create(_('Không tách được tiếng: ') + err);
    mi := WhisperModelAny;
    if mi < 0 then
      mi := 1;
    thr := Max(2, Min(8, TThread.ProcessorCount));
    if RunCapture(WhisperExe, ['-m', WhisperModelPath(mi), '-f', wav, '-l', 'auto', '-t', IntToStr(thr), '-ml', '42',
      '-osrt', '-of', base], o, 0) <> 0 then
      raise Exception.Create(_('whisper.cpp lỗi: ') + RightStr(Trim(o), 300));
    FSubsTmp := ParseSrtTexts(base + '.srt');
    if Length(FSubsTmp) = 0 then
      raise Exception.Create(_('Không nhận ra lời nói nào.'));
  finally
    DeleteFile(wav);
    DeleteFile(base + '.srt');
  end;
end;

procedure TVidView.SubsDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(Err);
    Exit;
  end;
  FProj.Subs := FSubsTmp;
  Changed;
  Info(Format(_('Đã tạo %d dòng phụ đề. Bấm đúp vào phụ đề trên timeline để sửa chữ.'), [Length(FProj.Subs)]));
end;

procedure TVidView.MusicClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen(_('Nhạc') + '|*.mp3;*.m4a;*.wav;*.flac;*.ogg;*.opus|' + _('Mọi file') + '|*.*', fn) then
  begin
    FProj.Music := fn;
    Changed;
  end
  else if (FProj.Music <> '') and (MessageDlg(AppName, _('Bỏ nhạc nền?'), mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
  begin
    FProj.Music := '';
    Changed;
  end;
end;

{ ───────── xem thử / xuất ───────── }

function TVidView.MakeArgs(const Dst: string; Small, Gpu: Boolean; FromT, Len: Double): TStringArray;
var
  ass, fontF: string;
  w, h: Integer;
begin
  ass := '';
  if (Length(FProj.Texts) > 0) or (Length(FProj.Subs) > 0) then
  begin
    OutSize(FProj.Aspect, Small, w, h);
    ass := TempName('.ass');
    SaveTextsAss(ass, FProj, w, h);
    ass := FilterPath(ass);
  end;
  fontF := AssetFile(ResFontBodyBold, 'Exo2-Bold.ttf');   {noi18n}
  if fontF <> '' then
    fontF := FilterPath(ExtractFileDir(fontF));
  Result := ExportArgs(FProj, Dst, ass, fontF, Small, Gpu, False, FromT, Len);
end;

procedure TVidView.PreviewClick(Sender: TObject);
var
  t: Double;
begin
  if not NeedClips then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@PreviewClick);
    Exit;
  end;
  StopPlay;
  t := Min(Tl.Head, Max(0, ProjDur(FProj) - 1));
  FPreview := TempName('.mp4');
  RunFF(MakeArgs(FPreview, True, False, t, 8), t + 8, _('Đang dựng bản xem thử 8 giây'), @PreviewDone);
end;

procedure TVidView.PreviewDone(Ok: Boolean; const Err: string);
var
  e: string;
begin
  if not Ok then
  begin
    Fail(_('Không dựng được bản xem thử: ') + Err);
    Exit;
  end;
  if not PlayFile(FPreview, 0, 0, False, e) then
    Fail(e);
end;

procedure TVidView.ExportClick(Sender: TObject);
var
  fn, def: string;
begin
  if not NeedClips then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@ExportClick);
    Exit;
  end;
  if FProjFile <> '' then
    def := ChangeFileExt(FProjFile, '.mp4')
  else
    def := ChangeFileExt(FProj.Clips[0].Src, '') + ' (tVid).mp4';
  if not AskSave(def, 'MP4|*.mp4', fn) then   {noi18n}
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.mp4';
  FOut := fn;
  FGpuUsed := ChkGpu.Checked;
  StartExport;
end;

procedure TVidView.StartExport;
begin
  RunFF(MakeArgs(FOut, False, FGpuUsed, 0, 0), ProjDur(FProj), _('Đang xuất video'), @ExportDone);
end;

procedure TVidView.ExportDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    if FGpuUsed and (MessageDlg(AppName, _('Xuất bằng GPU không thành công (máy có thể không có card NVIDIA). Xuất lại bằng CPU?'),
      mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    begin
      FGpuUsed := False;
      StartExport;
      Exit;
    end;
    Fail(_('Không xuất được video: ') + Err);
    Exit;
  end;
  if MessageDlg(AppName, _('Đã xuất: ') + FOut + LineEnding + _('Mở thư mục chứa file?'), mtInformation, [mbYes, mbNo], 0) = mrYes then
    OpenInShell(ExtractFilePath(FOut));
end;

function TVidView.HandleKey(Key: Word; Shift: TShiftState): Boolean;
var
  st, stp: Double;
  i: Integer;
  e: string;
begin
  Result := True;
  stp := 1;
  if ssShift in Shift then
    stp := 0.1;
  if (Key = VK_S) and (Shift = []) then
    SplitClick(nil)
  else if (Key = VK_DELETE) and (Shift = []) then
    DeleteClick(nil)
  else if Key = VK_LEFT then
    Tl.SetHead(Tl.Head - stp)
  else if Key = VK_RIGHT then
    Tl.SetHead(Tl.Head + stp)
  else if (Key = VK_HOME) and (Shift = []) then
    Tl.SetHead(0)
  else if (Key = VK_SPACE) and (Shift = []) then
  begin
    // phát thử nhanh file gốc của clip tại đầu đọc (chưa có chữ / hiệu ứng – dùng Xem thử để xem đúng kết quả)
    if Playing then
      StopPlay
    else
    begin
      i := ClipAt(FProj, Tl.Head, st);
      if i >= 0 then
        if not PlayFile(FProj.Clips[i].Src, st, (FProj.Clips[i].OutT - st), False, e) then
          Fail(e);
    end;
  end
  else if (Key = VK_S) and (Shift = [ssCtrl]) then
    SaveProjClick(nil)
  else
    Result := inherited HandleKey(Key, Shift);
end;

end.
