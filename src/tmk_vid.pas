{ tMediaKit – tVid · Dựng video.
  - Timeline: hàng clip (video / ảnh nối tiếp, dấu chuyển cảnh), hàng lớp phủ (logo, hình trong hình), hàng chữ, hàng phụ đề,
    hàng âm thanh (lồng tiếng, hiệu ứng + nhạc nền). Bấm đặt đầu đọc / chọn mục, kéo mép clip để cắt đầu / đuôi, kéo chữ /
    lớp phủ / âm thanh để dời, kéo mép để đổi độ dài; lăn chuột phóng to.
  - Thanh tùy chọn 2 hàng: hàng trên cho cả project (khung, nền mờ, độ phân giải, FPS, nhạc nền), hàng dưới theo mục đang chọn
    (clip: tốc độ, âm lượng, chuyển cảnh, sáng, tương phản, màu, xoay, lật, zoom ảnh · chữ: vị trí, cỡ, màu, nền, hiệu ứng ·
    lớp phủ: vị trí, cỡ · âm thanh: âm lượng, fade).
  - Khung xem trước: khung hình tại đầu đọc (ffmpeg, có màu / xoay của clip) + lớp phủ + chữ / phụ đề vẽ đè gần đúng;
    "Xem thử" dựng 8 giây thật rồi phát.
  - Mở / lưu project .tmkv, nhập project Premiere / DaVinci (XML), Final Cut (FCPXML), OTIO, EDL, CapCut (tmk_vidimport);
    phụ đề tự động (whisper.cpp, song ngữ: thêm dòng tiếng Anh bằng chế độ dịch của whisper); xuất MP4 (GPU NVENC nếu chọn), GIF, MP3.
  - Công cụ video (nút cờ lê / chuột phải clip): chống rung (vidstab 2 bước, không có thì deshake), bỏ khoảng lặng / tiếng đệm
    (silencedetect + whisper từng từ → tách clip, một bước hoàn tác), ảnh tổng hợp khung hình, gợi ý ảnh bìa, lưu phụ đề SRT. }
unit tmk_vid;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType, Types, Menus,
  tmk_ui, tmk_modes, tmk_view, tmk_media, tmk_vidcore, tmk_menu;

type
  PVidProject = ^TVidProject;

  TTlHit = (thNone, thClip, thText, thSub, thOverlay, thAudio);
  TTlDrag = (tdNone, tdClipIn, tdClipOut, tdMove, tdT0, tdT1);

  { TTimeline }

  TTimeline = class(TCustomControl)
  private
    FProj: PVidProject;
    FHead: Double;
    FSelKind: TTlHit;
    FSelIdx: Integer;
    FPxPerSec: Double;
    FViewA: Double;
    FUserZoom: Boolean;   // người dùng đã lăn chuột phóng to – sửa timeline không đặt lại khung nhìn
    FDrag: TTlDrag;
    FDragX: Integer;
    FOrigA, FOrigB, FOrigC: Double;
    FMoved: Boolean;
    FStabClamp: Boolean;  // vừa kéo clip đã chống rung ra ngoài đoạn có bản chống rung (đã kẹp lại)
    FOnChange, FOnEdit, FOnEdited, FOnContext: TNotifyEvent;
    function XOf(T: Double): Integer;
    function TOf(X: Integer): Double;
    procedure Fit;
    procedure RowY(K: TTlHit; out Y0, Y1: Integer);
    function RowAt(Y: Integer): TTlHit;
    procedure ItemSpan(K: TTlHit; I: Integer; out T0, T1: Double);
    function ItemCount(K: TTlHit): Integer;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Changed;
    { project mới mở / nhập: vừa khung cả timeline (bỏ mức phóng to cũ) }
    procedure ResetView;
    procedure SetHead(T: Double);
    procedure Select(K: TTlHit; I: Integer);
    property Proj: PVidProject read FProj write FProj;
    property Head: Double read FHead;
    property SelKind: TTlHit read FSelKind;
    property SelIdx: Integer read FSelIdx;
    property StabClamp: Boolean read FStabClamp;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnEdit: TNotifyEvent read FOnEdit write FOnEdit;
    { đã kéo xong (cắt clip / dời / đổi độ dài) }
    property OnEdited: TNotifyEvent read FOnEdited write FOnEdited;
    { chuột phải vào clip (đã chọn clip đó) – menu Công cụ video }
    property OnContext: TNotifyEvent read FOnContext write FOnContext;
  end;

  { TVidView }

  TVidView = class(TModeView)
  private
    { ===== trường giao diện (BuildView tạo) – CHỈ kiểu component giữa FUi0 và FUi1 (TModeView.Relive / UiBlock) ===== }
    FUi0: Pointer;
    Opts, PnlClip, PnlText, PnlOver, PnlAudio, PnlNone: TPanel;
    Prev: TPaintBox;
    CbAspect, CbRes, CbFps, CbMusic: TComboBox;
    CbSpeed, CbVol, CbTrans, CbTransDur, CbBright, CbContrast, CbSat, CbRotate: TComboBox;
    CbTextPos, CbTextSize, CbTextColor, CbTextAnim: TComboBox;
    CbOverPos, CbOverSize: TComboBox;
    CbAudVol: TComboBox;
    ChkBlur, ChkGpu, ChkMusicFade, ChkDuck, ChkFlip, ChkZoom, ChkTextBox, ChkAudFade: TCheckBox;
    FToolsBtn: TTmkButton;
    FToolsMenu: TTmkPopup;
    FUi1: Pointer;
    // ===== giữ qua dựng lại giao diện: timeline (đầu đọc, mục đang chọn, phóng to) + đồng hồ lấy khung xem trước =====
    Tl: TTimeline;
    FHist: TStringList;     // lịch sử project (file .tmkv tạm) – hoàn tác / làm lại
    FHistPos: Integer;
    FRestoring: Boolean;
    FProj: TVidProject;
    FProjFile: string;
    FPic: TPicture;
    FOverPics: TStringList;    // ảnh lớp phủ đã nạp (vẽ xem trước)
    FFrameTimer: TTimer;
    FGrab: TGrabTask;          // khung xem trước đang lấy trong luồng nền
    FShownTag: string;         // khung đang hiện ứng với yêu cầu nào (clip + thời điểm + bộ lọc)
    FPending: TStringList;     // file chờ thêm (sau khi tải ffmpeg)
    FLock: Boolean;
    FSubsTmp: TVidTexts;
    FSubsBase: string;            // phụ đề tự động: tên tạm + lệnh tách tiếng dựng sẵn trên luồng giao diện
    FSubsArgs: TStringArray;
    FOut, FPreview, FImportFile: string;
    FGpuUsed: Boolean;
    FFmt: TExportFmt;
    // phụ đề song ngữ
    FSubsBi: Boolean;
    FSubsModel: Integer;
    FSubsNote: string;
    // công cụ video
    FStabSrc, FStabOut, FStabTrf: string;
    FStabFrom, FStabLen: Double;
    FSilSrc, FSilWords, FSilNote: string;
    FSilIn, FSilOut, FSilDb, FSilMin, FSilPad: Double;
    FSilFill: Boolean;
    FSilIdx, FTrIdx: Integer;     // chỉ số clip lúc bắt đầu công cụ (ưu tiên khi tìm lại clip)
    FSilRemoves: TTimeRanges;
    FSheetSrc, FSheetOut, FSheetHdr: string;
    FSheetGrid: Integer;
    FCoverSrc, FCoverFiles: string;
    FTrSrc: string;               // sửa bằng bản chữ: file của clip (bản chống rung nếu có – cùng hệ thời gian InT..OutT)
    FTrIn, FTrOut: Double;
    FTrItems: TCutItems;
    FTrGaps: Boolean;
    procedure BuildOpts;
    procedure ClearHist;
    procedure Snap;
    procedure RestoreHist;
    procedure UndoClick(Sender: TObject);
    procedure RedoClick(Sender: TObject);
    procedure DupClick(Sender: TObject);
    procedure FrameShotClick(Sender: TObject);
    procedure WorkResize(Sender: TObject);
    function MkPanel(ATop: Integer): TPanel;
    function OptCombo(AParent: TPanel; const Cap: string; var X: Integer; W: Integer; const Items: array of string): TComboBox;
    function OptCheck(AParent: TPanel; const Cap: string; var X: Integer; W: Integer): TCheckBox;
    procedure Changed;
    procedure SyncOpts;
    procedure TlChange(Sender: TObject);
    procedure TlEdit(Sender: TObject);
    procedure TlEdited(Sender: TObject);
    procedure FrameTick(Sender: TObject);
    procedure PaintPrev(Sender: TObject);
    procedure OptChange(Sender: TObject);
    procedure SelChange(Sender: TObject);
    procedure AddFiles(Files: TStrings);
    procedure AddPending(Sender: TObject);
    procedure AddClipClick(Sender: TObject);
    procedure OpenProjClick(Sender: TObject);
    procedure SaveProjClick(Sender: TObject);
    procedure ImportClick(Sender: TObject);
    procedure LoadImport(const FN: string);
    procedure ImportAfterFF(Sender: TObject);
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
    procedure OverlayClick(Sender: TObject);
    procedure AddOverlayFile(const FN: string);
    procedure AddPendingOverlay(Sender: TObject);
    procedure AudioClick(Sender: TObject);
    procedure MusicClick(Sender: TObject);
    procedure PreviewClick(Sender: TObject);
    procedure PreviewDone(Ok: Boolean; const Err: string);
    procedure ExportClick(Sender: TObject);
    procedure StartExport;
    procedure ExportDone(Ok: Boolean; const Err: string);
    function MakeArgs(const Dst: string; Small, Gpu: Boolean; Fmt: TExportFmt; FromT, Len: Double): TStringArray;
    function NeedClips: Boolean;
    function OverPic(const FN: string): TPicture;
    procedure SubsModelDone(Ok: Boolean; const Err: string);
    procedure WorkDlSmall;
    { công cụ video }
    function ToolClip(NeedAudio: Boolean): Integer;
    procedure ToolsClick(Sender: TObject);
    procedure TlContext(Sender: TObject);
    procedure ShowTools(X, Y: Integer);
    procedure ToolItem(Sender: TObject);
    procedure StabClick;
    procedure StabStart(Sender: TObject);
    procedure StabDetectDone(Ok: Boolean; const Err: string);
    procedure StabDone(Ok: Boolean; const Err: string);
    procedure UnstabClick;
    procedure SilClick;
    procedure SilAfterFF(Sender: TObject);
    procedure SilStart(Sender: TObject);
    procedure SilWork;
    procedure SilDone(Ok: Boolean; const Err: string);
    procedure SheetClick;
    procedure SheetStart(Sender: TObject);
    procedure SheetDone(Ok: Boolean; const Err: string);
    procedure CoverClick;
    procedure CoverStart(Sender: TObject);
    procedure CoverWork;
    procedure CoverDone(Ok: Boolean; const Err: string);
    procedure SaveSrtClick;
    function CutClip(Idx: Integer; const Parts: TTimeRanges): Integer;
    function FindToolClip(const Src: string; InT, OutT: Double; PrefIdx: Integer): Integer;
    procedure TrClick;
    procedure TrAfterFF(Sender: TObject);
    procedure TrStart(Sender: TObject);
    procedure TrWork;
    procedure TrDone(Ok: Boolean; const Err: string);
  protected
    procedure BuildView; override;
    procedure UiBlock(out First, Last: PPointer); override;
    procedure KeepOnRelive(L: TFPList); override;
    procedure ReliveSync; override;
    procedure ReliveDone; override;
    procedure ReliveRows(Data: PtrInt);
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
  StrUtils, tmk_brand, tmk_i18n, tmk_tools, tmk_sys, tmk_assets, tmk_vidimport, tmk_recent, tmk_proform, tmk_karcore;

const
  SPEEDS: array[0..6] of Double = (0.25, 0.5, 0.75, 1, 1.25, 1.5, 2);
  VOLS: array[0..4] of Double = (0, 0.5, 1, 1.5, 2);
  MUSICVOLS: array[0..5] of Double = (0.1, 0.2, 0.3, 0.5, 0.8, 1);
  RESS: array[0..3] of Integer = (720, 1080, 1440, 2160);
  FPSS: array[0..3] of Integer = (24, 25, 30, 60);
  TRANSDURS: array[0..5] of Double = (0.3, 0.5, 0.8, 1, 1.5, 2);
  BRIGHTS: array[0..6] of Double = (-0.3, -0.2, -0.1, 0, 0.1, 0.2, 0.3);
  CONTRASTS: array[0..5] of Double = (0.7, 0.85, 1, 1.15, 1.3, 1.5);
  SATS: array[0..5] of Double = (0, 0.5, 1, 1.3, 1.6, 2);
  ROTATES: array[0..3] of Integer = (0, 90, 180, 270);
  TEXTSIZES: array[0..5] of Integer = (40, 52, 64, 80, 100, 130);
  TEXTCOLORS: array[0..5] of string = ('#FFFFFF', '#FDE047', '#F87171', '#4ADE80', '#60A5FA', '#000000');
  OVERSIZES: array[0..6] of Double = (0.1, 0.15, 0.2, 0.3, 0.4, 0.5, 1);
  // vị trí lớp phủ (tâm): trên trái · trên phải · dưới trái · dưới phải · giữa
  OVERXS: array[0..4] of Double = (0.15, 0.85, 0.15, 0.85, 0.5);
  OVERYS: array[0..4] of Double = (0.15, 0.15, 0.85, 0.85, 0.5);
  ROW_RULER = 22;
  EDGE = 6;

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
  FUserZoom := False;
end;

procedure TTimeline.Resize;
begin
  inherited Resize;
  Fit;
end;

procedure TTimeline.RowY(K: TTlHit; out Y0, Y1: Integer);
begin
  Y0 := S(ROW_RULER + 6);
  case K of
    thClip: Y1 := Y0 + S(54);
    thOverlay:
      begin
        Y0 := Y0 + S(58);
        Y1 := Y0 + S(22);
      end;
    thText:
      begin
        Y0 := Y0 + S(84);
        Y1 := Y0 + S(24);
      end;
    thSub:
      begin
        Y0 := Y0 + S(112);
        Y1 := Y0 + S(22);
      end;
    thAudio:
      begin
        Y0 := Y0 + S(138);
        Y1 := Y0 + S(22);
      end;
  else
    Y1 := Y0;
  end;
end;

function TTimeline.RowAt(Y: Integer): TTlHit;
var
  k: TTlHit;
  a, b: Integer;
begin
  Result := thNone;
  for k := thClip to thAudio do
  begin
    RowY(k, a, b);
    if (Y >= a - S(2)) and (Y < b + S(2)) then
      Exit(k);
  end;
end;

function TTimeline.ItemCount(K: TTlHit): Integer;
begin
  case K of
    thClip: Result := Length(FProj^.Clips);
    thText: Result := Length(FProj^.Texts);
    thSub: Result := Length(FProj^.Subs);
    thOverlay: Result := Length(FProj^.Overlays);
    thAudio: Result := Length(FProj^.Audios);
  else
    Result := 0;
  end;
end;

procedure TTimeline.ItemSpan(K: TTlHit; I: Integer; out T0, T1: Double);
begin
  T0 := 0;
  T1 := 0;
  case K of
    thClip:
      begin
        T0 := ClipStart(FProj^, I);
        T1 := T0 + ClipLen(FProj^.Clips[I]);
      end;
    thText:
      begin
        T0 := FProj^.Texts[I].T0;
        T1 := FProj^.Texts[I].T1;
      end;
    thSub:
      begin
        T0 := FProj^.Subs[I].T0;
        T1 := FProj^.Subs[I].T1;
      end;
    thOverlay:
      begin
        T0 := FProj^.Overlays[I].T0;
        T1 := FProj^.Overlays[I].T1;
      end;
    thAudio:
      begin
        T0 := FProj^.Audios[I].At;
        T1 := T0 + AudioLen(FProj^.Audios[I]);
      end;
  end;
end;

procedure TTimeline.ResetView;
begin
  Fit;
  Invalidate;
end;

procedure TTimeline.Changed;
begin
  if FProj <> nil then
  begin
    if (FSelKind <> thNone) and (FSelIdx >= ItemCount(FSelKind)) then
      FSelKind := thNone;
    if FSelKind = thNone then
      FSelIdx := -1;
  end;
  // giữ mức phóng to của người dùng khi sửa (kéo mép, đổi tùy chọn); chỉ vừa khung lại khi chưa phóng to
  if not FUserZoom then
    Fit;
  Invalidate;
end;

procedure TTimeline.SetHead(T: Double);
begin
  if FProj = nil then
    Exit;
  FHead := EnsureRange(T, 0, Max(ProjDur(FProj^), 0));
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TTimeline.Select(K: TTlHit; I: Integer);
begin
  FSelKind := K;
  FSelIdx := I;
  if K = thNone then
    FSelIdx := -1;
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
  cv: TCanvas;
  i, x0, x1, y0, y1, tw: Integer;
  t, stp, a, b: Double;
  lbl: string;
  ts: TTextStyle;
  k: TTlHit;

  procedure Box(XA, XB, YA, YB: Integer; Fill, Line: TColor; const Txt: string; Sel: Boolean);
  var
    r: TRect;
  begin
    if XB <= XA then
      XB := XA + 2;
    cv.Brush.Color := Fill;
    if Sel then
    begin
      cv.Pen.Color := ClrInk;
      cv.Pen.Width := 2;
    end
    else
    begin
      cv.Pen.Color := Line;
      cv.Pen.Width := 1;
    end;
    cv.RoundRect(XA, YA, XB, YB, S(8), S(8));
    cv.Pen.Width := 1;
    r := Types.Rect(XA + S(6), YA + S(3), XB - S(4), YB - S(3));
    cv.Brush.Style := bsClear;
    cv.TextRect(r, r.Left, r.Top, Txt, ts);
    cv.Brush.Style := bsSolid;
  end;

  procedure RowLabel(K2: TTlHit; const Txt: string);
  var
    ya, yb: Integer;
  begin
    RowY(K2, ya, yb);
    cv.Font.Color := ClrMuted;
    cv.Brush.Style := bsClear;
    cv.TextOut(S(14), ya + (yb - ya - cv.TextHeight('Ag')) div 2, Txt);
    cv.Brush.Style := bsSolid;
  end;

begin
  cv := Canvas;
  cv.Brush.Color := clWhite;
  cv.FillRect(ClientRect);
  cv.Font.Name := UIFontBody;
  cv.Font.Size := FS(7);
  ts := cv.TextStyle;
  ts.Clipping := True;
  ts.SingleLine := True;
  ts.EndEllipsis := True;
  // nền các hàng
  for k := thClip to thAudio do
  begin
    RowY(k, y0, y1);
    cv.Brush.Color := HexToColor('#F8FAFC');
    cv.FillRect(Types.Rect(0, y0, Width, y1));
  end;
  // thước
  cv.Brush.Color := ClrSoft;
  cv.FillRect(Types.Rect(0, 0, Width, S(ROW_RULER)));
  cv.Font.Color := ClrMuted;
  stp := 1;
  while stp * FPxPerSec < S(70) do
    if stp < 5 then stp := stp * 2 else if stp < 30 then stp := stp * 3 else stp := stp * 2;
  t := Ceil(FViewA / stp) * stp;
  cv.Pen.Color := ClrLine;
  while XOf(t) < Width do
  begin
    cv.Line(XOf(t), S(ROW_RULER) - S(5), XOf(t), Height);
    cv.Brush.Style := bsClear;
    cv.TextOut(XOf(t) + S(3), S(4), TimeStr(t));
    cv.Brush.Style := bsSolid;
    t := t + stp;
  end;
  if FProj = nil then
    Exit;
  // tên hàng (mờ) khi hàng trống
  if Length(FProj^.Overlays) = 0 then RowLabel(thOverlay, _('Lớp phủ (logo, hình trong hình)'));
  if Length(FProj^.Texts) = 0 then RowLabel(thText, _('Chữ'));
  if Length(FProj^.Subs) = 0 then RowLabel(thSub, _('Phụ đề'));
  if (Length(FProj^.Audios) = 0) and (FProj^.Music = '') then RowLabel(thAudio, _('Âm thanh & nhạc nền'));
  // clip
  cv.Font.Color := ClrInk;
  RowY(thClip, y0, y1);
  for i := 0 to High(FProj^.Clips) do
  begin
    ItemSpan(thClip, i, a, b);
    x0 := XOf(a);
    x1 := XOf(b);
    if FProj^.Clips[i].OrigSrc <> '' then
      lbl := ExtractFileName(FProj^.Clips[i].OrigSrc) + ' · ' + _('chống rung')
    else
      lbl := ExtractFileName(FProj^.Clips[i].Src);
    if FProj^.Clips[i].Speed <> 1 then
      lbl := lbl + ' ×' + FNum(FProj^.Clips[i].Speed);
    if FProj^.Clips[i].IsImage then
      Box(x0 + 1, x1 - 1, y0, y1, HexToColor('#DCFCE7'), HexToColor('#86EFAC'), lbl, (FSelKind = thClip) and (FSelIdx = i))
    else
      Box(x0 + 1, x1 - 1, y0, y1, HexToColor('#DBEAFE'), HexToColor('#93C5FD'), lbl, (FSelKind = thClip) and (FSelIdx = i));
    // chuyển cảnh: dải chéo ở vùng chồng với clip trước
    if TransEff(FProj^, i) > 0 then
    begin
      tw := Max(S(6), XOf(a + TransEff(FProj^, i)) - x0);
      cv.Brush.Color := HexToColor('#FDE68A');
      cv.Pen.Color := HexToColor('#D97706');
      cv.Polygon([Point(x0, y1 - S(4)), Point(x0 + tw, y0 + S(4)), Point(x0 + tw, y1 - S(4))]);
    end;
  end;
  if Length(FProj^.Clips) = 0 then
  begin
    cv.Font.Color := ClrMuted;
    cv.Brush.Style := bsClear;
    cv.TextOut(S(16), y0 + S(18), _('Kéo thả video / ảnh vào đây hoặc bấm Thêm clip'));
    cv.Brush.Style := bsSolid;
  end;
  cv.Font.Color := ClrInk;
  // lớp phủ
  RowY(thOverlay, y0, y1);
  for i := 0 to High(FProj^.Overlays) do
    Box(XOf(FProj^.Overlays[i].T0), XOf(FProj^.Overlays[i].T1), y0, y1, HexToColor('#E0E7FF'), HexToColor('#A5B4FC'),
      ExtractFileName(FProj^.Overlays[i].Src), (FSelKind = thOverlay) and (FSelIdx = i));
  // chữ + phụ đề
  RowY(thText, y0, y1);
  for i := 0 to High(FProj^.Texts) do
    Box(XOf(FProj^.Texts[i].T0), XOf(FProj^.Texts[i].T1), y0, y1, HexToColor('#FEF3C7'), HexToColor('#FCD34D'),
      FProj^.Texts[i].Text, (FSelKind = thText) and (FSelIdx = i));
  RowY(thSub, y0, y1);
  for i := 0 to High(FProj^.Subs) do
    Box(XOf(FProj^.Subs[i].T0), XOf(FProj^.Subs[i].T1), y0, y1, HexToColor('#F3E8FF'), HexToColor('#D8B4FE'),
      FProj^.Subs[i].Text, (FSelKind = thSub) and (FSelIdx = i));
  // âm thanh: nhạc nền (dải mảnh dưới đáy) + các đoạn âm thanh
  RowY(thAudio, y0, y1);
  if FProj^.Music <> '' then
  begin
    cv.Brush.Color := HexToColor('#FBCFE8');
    cv.FillRect(Types.Rect(XOf(0), y1 - S(5), XOf(ProjDur(FProj^)), y1));
  end;
  for i := 0 to High(FProj^.Audios) do
  begin
    ItemSpan(thAudio, i, a, b);
    Box(XOf(a), XOf(b), y0, y1 - S(6), HexToColor('#FCE7F3'), HexToColor('#F9A8D4'), ExtractFileName(FProj^.Audios[i].Src),
      (FSelKind = thAudio) and (FSelIdx = i));
  end;
  // đầu đọc
  cv.Pen.Color := ClrDanger;
  cv.Pen.Width := 2;
  x0 := XOf(FHead);
  cv.Line(x0, 0, x0, Height);
  cv.Pen.Width := 1;
end;

procedure TTimeline.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  t, a, b, st: Double;
  i: Integer;
  k: TTlHit;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (FProj <> nil) and (Button = mbRight) and (RowAt(Y) = thClip) then
  begin
    // chuột phải vào clip: chọn clip rồi mở menu Công cụ video
    i := ClipAt(FProj^, TOf(X), st);
    if i >= 0 then
    begin
      FDrag := tdNone;
      Select(thClip, i);
      if Assigned(FOnContext) then
        FOnContext(Self);
    end;
    Exit;
  end;
  if (FProj = nil) or (Button <> mbLeft) then
    Exit;
  t := TOf(X);
  FDrag := tdNone;
  FMoved := False;
  FStabClamp := False;
  FDragX := X;
  k := RowAt(Y);
  FSelKind := thNone;
  FSelIdx := -1;
  if k = thClip then
  begin
    // mép clip: kéo để cắt đầu / đuôi
    for i := 0 to High(FProj^.Clips) do
    begin
      ItemSpan(thClip, i, a, b);
      // chỗ hai clip giáp nhau: bên trái mép → đuôi clip trước, bên phải → đầu clip sau (trước đây chỉ cắt được đầu clip 1)
      if (Abs(X - XOf(b)) <= S(EDGE)) and ((X <= XOf(b)) or (i = High(FProj^.Clips))) then
      begin
        FSelKind := thClip;
        FSelIdx := i;
        FDrag := tdClipOut;
      end
      else if (Abs(X - XOf(a)) <= S(EDGE)) and ((X >= XOf(a)) or (i = 0)) then
      begin
        FSelKind := thClip;
        FSelIdx := i;
        FDrag := tdClipIn;
      end;
    end;
    if FDrag = tdNone then
    begin
      i := ClipAt(FProj^, t, st);
      if i >= 0 then
      begin
        FSelKind := thClip;
        FSelIdx := i;
      end;
    end
    else
    begin
      FOrigA := FProj^.Clips[FSelIdx].InT;
      FOrigB := FProj^.Clips[FSelIdx].OutT;
    end;
  end
  else if k <> thNone then
  begin
    for i := 0 to ItemCount(k) - 1 do
    begin
      ItemSpan(k, i, a, b);
      if (X >= XOf(a) - S(EDGE)) and (X <= XOf(b) + S(EDGE)) then
      begin
        FSelKind := k;
        FSelIdx := i;
        if Abs(X - XOf(a)) <= S(EDGE) then
          FDrag := tdT0
        else if Abs(X - XOf(b)) <= S(EDGE) then
          FDrag := tdT1
        else
          FDrag := tdMove;
        FOrigA := a;
        FOrigB := b;
        if k = thAudio then
          FOrigC := FProj^.Audios[i].InT;
      end;
    end;
  end;
  if FSelKind = thNone then
    FDrag := tdNone;
  SetHead(t);
end;

procedure TTimeline.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  dt, a, b, v: Double;
  i: Integer;
  c: ^TVidClip;
  k: TTlHit;
begin
  inherited MouseMove(Shift, X, Y);
  if FProj = nil then
    Exit;
  if (FDrag = tdNone) or not (ssLeft in Shift) then
  begin
    // con trỏ ↔ ở mép có thể kéo
    k := RowAt(Y);
    Cursor := crDefault;
    if k <> thNone then
      for i := 0 to ItemCount(k) - 1 do
      begin
        ItemSpan(k, i, a, b);
        if (Abs(X - XOf(a)) <= S(EDGE)) or (Abs(X - XOf(b)) <= S(EDGE)) then
          Cursor := crSizeWE;
      end;
    Exit;
  end;
  if Abs(X - FDragX) < 2 then
    Exit;
  FMoved := True;
  dt := (X - FDragX) / Max(0.001, FPxPerSec);
  i := FSelIdx;
  case FSelKind of
    thClip:
      begin
        c := @FProj^.Clips[i];
        if c^.IsImage then
        begin
          // ảnh: kéo mép nào cũng là đổi thời lượng hiển thị
          if FDrag = tdClipOut then
            c^.OutT := Max(c^.InT + 0.2, FOrigB + dt)
          else
            c^.OutT := Max(c^.InT + 0.2, FOrigB - dt);   // ảnh đã tách có InT > 0
        end
        else if FDrag = tdClipOut then
        begin
          v := FOrigB + dt * c^.Speed;
          // clip đã chống rung: chỉ kéo được trong bản chống rung (kẹp lại, không để khung đen) – báo khi thả chuột
          if (c^.OrigSrc <> '') and (c^.SrcDur > 0) and (v > c^.SrcDur + 0.02) and
            ((c^.OrigDur <= 0) or (c^.StabOff + c^.SrcDur < c^.OrigDur - 0.1)) then
            FStabClamp := True;
          if c^.SrcDur > 0 then
            v := Min(v, c^.SrcDur);
          c^.OutT := Max(c^.InT + 0.1, v);
        end
        else if FDrag = tdClipIn then
        begin
          v := FOrigA + dt * c^.Speed;
          if (c^.OrigSrc <> '') and (v < -0.02) and (c^.StabOff > 0.05) then
            FStabClamp := True;
          c^.InT := EnsureRange(v, 0, c^.OutT - 0.1);
        end;
      end;
    thText, thSub, thOverlay:
      begin
        a := FOrigA;
        b := FOrigB;
        case FDrag of
          tdMove:
            begin
              dt := Max(dt, -a);
              a := a + dt;
              b := b + dt;
            end;
          tdT0: a := EnsureRange(a + dt, 0, b - 0.2);
          tdT1: b := Max(a + 0.2, b + dt);
        end;
        case FSelKind of
          thText:
            begin
              FProj^.Texts[i].T0 := a;
              FProj^.Texts[i].T1 := b;
            end;
          thSub:
            begin
              FProj^.Subs[i].T0 := a;
              FProj^.Subs[i].T1 := b;
            end;
          thOverlay:
            begin
              FProj^.Overlays[i].T0 := a;
              FProj^.Overlays[i].T1 := b;
            end;
        end;
      end;
    thAudio:
      case FDrag of
        tdMove: FProj^.Audios[i].At := Max(0, FOrigA + dt);
        tdT0:
          begin
            // cắt đầu đoạn âm thanh: dời điểm vào trong file, giữ chỗ kết thúc
            dt := EnsureRange(dt, -FOrigC, (FOrigB - FOrigA) - 0.2);
            FProj^.Audios[i].At := FOrigA + dt;
            FProj^.Audios[i].InT := FOrigC + dt;
          end;
        tdT1: FProj^.Audios[i].OutT := Max(FProj^.Audios[i].InT + 0.2, FOrigC + (FOrigB - FOrigA) + dt);
      end;
  end;
  Invalidate;
end;

procedure TTimeline.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (FDrag <> tdNone) and FMoved and Assigned(FOnEdited) then
    FOnEdited(Self);
  FDrag := tdNone;
  FMoved := False;
end;

procedure TTimeline.DblClick;
begin
  inherited DblClick;
  if (FSelKind in [thText, thSub, thOverlay]) and Assigned(FOnEdit) then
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
  FUserZoom := True;
  FViewA := Max(0, t - (MousePos.X - S(12)) / FPxPerSec);
  Invalidate;
end;

{ TVidView }

constructor TVidView.Create(AOwner: TComponent; AMode: TMode);
begin
  inherited Create(AOwner, AMode);
  FProj := NewProject;
  FHist := TStringList.Create;
  FHistPos := -1;
  Snap;
  FPic := TPicture.Create;
  FPending := TStringList.Create;
  FOverPics := TStringList.Create;
  FOverPics.OwnsObjects := True;
  FSilDb := -35;
  FSilMin := 0.6;
  FSilPad := 0.15;
  FSilWords := 'ờ, ơ, à, ừ, ừm, ừ m, hmm, ậm, uh, um, erm';   {noi18n}
  FSheetGrid := 4;
  FFrameTimer := TTimer.Create(Self);
  FFrameTimer.Enabled := False;
  FFrameTimer.Interval := 220;
  FFrameTimer.OnTimer := @FrameTick;
  BuildView;
  SyncOpts;
end;

{ nút + tùy chọn + timeline + khung xem trước – dựng lại khi đổi ngôn ngữ / cỡ chữ (project, lịch sử hoàn tác, khung xem
  trước đang hiện, việc xuất / dựng đang chạy giữ nguyên) }
procedure TVidView.BuildView;
begin
  AddBtn(_('Thêm clip'), 'plus', bkPrimary, @AddClipClick);
  AddBtn(_('Mở project'), 'folder-open', bkLight, @OpenProjClick, True);
  AddBtn(_('Lưu project (Ctrl+S)'), 'save', bkLight, @SaveProjClick, True);
  AddBtn(_('Nhập project (Premiere, DaVinci, Final Cut, CapCut, OTIO, EDL)'), 'file-down', bkLight, @ImportClick, True);
  AddBtn(_('Hoàn tác (Ctrl+Z)'), 'rotate-ccw', bkLight, @UndoClick, True);
  AddBtn(_('Làm lại (Ctrl+Y)'), 'redo-2', bkLight, @RedoClick, True);
  AddGap;
  AddBtn(_('Tách (S)'), 'scissors', bkLight, @SplitClick);
  AddBtn(_('Xóa (Delete)'), 'trash-2', bkLight, @DeleteClick, True);
  AddBtn(_('Đưa clip sang trái'), 'arrow-left', bkLight, @LeftClick, True);
  AddBtn(_('Đưa clip sang phải'), 'arrow-right', bkLight, @RightClick, True);
  AddBtn(_('Nhân đôi clip (Ctrl+D)'), 'copy', bkLight, @DupClick, True);
  AddBtn(_('Lưu khung hình tại đầu đọc thành ảnh'), 'image-plus', bkLight, @FrameShotClick, True);
  FToolsBtn := AddBtn(_('Công cụ video (chống rung, bỏ khoảng lặng, ảnh tổng hợp…)'), 'wrench', bkLight, @ToolsClick, True);
  AddGap;
  AddBtn(_('Chữ'), 'text-cursor-input', bkLight, @TextClick);
  AddBtn(_('Lớp phủ'), 'layers', bkLight, @OverlayClick);
  AddBtn(_('Âm thanh'), 'audio-waveform', bkLight, @AudioClick);
  AddBtn(_('Phụ đề tự động'), 'wand-sparkles', bkLight, @SubsClick, True);
  AddBtn(_('Nhạc nền'), 'radio', bkLight, @MusicClick, True);
  AddGap;
  AddBtn(_('Xem thử'), 'play', bkLight, @PreviewClick);
  AddBtn(_('Xuất'), 'download', bkOk, @ExportClick);

  BuildOpts;

  if Tl = nil then   // dựng lại: giữ timeline cũ (đầu đọc, mục đang chọn, mức phóng to)
  begin
    Tl := TTimeline.Create(Self);
    Tl.Proj := @FProj;
    Tl.OnChange := @TlChange;
    Tl.OnEdit := @TlEdit;
    Tl.OnEdited := @TlEdited;
    Tl.OnContext := @TlContext;
  end;
  Tl.Parent := Work;
  Tl.Align := alBottom;
  Tl.Height := S(200);

  Prev := TPaintBox.Create(Self);
  Prev.Parent := Work;
  Prev.Align := alClient;
  Prev.OnPaint := @PaintPrev;
  Work.OnResize := @WorkResize;
  SetIdleHint(_('tVid · Thêm clip hoặc kéo thả video / ảnh / nhạc. Bấm timeline đặt đầu đọc, kéo mép clip để cắt, S tách, Delete xóa, lăn chuột phóng to.'));
end;

procedure TVidView.UiBlock(out First, Last: PPointer);
begin
  First := @FUi0;
  Last := @FUi1;
end;

procedure TVidView.KeepOnRelive(L: TFPList);
begin
  L.Add(FFrameTimer);
  L.Add(Tl);
end;

{ GTK2: các hàng tùy chọn chồng nhau (chỉ một hàng hiện) tạo lại khi cửa sổ đang hiện – đổi Visible trong lúc dựng thì
  widget có thể không hiện dù LCL ghi Visible = True → ẩn hết rồi hiện lại đúng hàng sau khi bố cục xong }
procedure TVidView.ReliveRows(Data: PtrInt);
begin
  if PnlClip = nil then
    Exit;
  PnlNone.Visible := False;
  PnlClip.Visible := False;
  PnlText.Visible := False;
  PnlOver.Visible := False;
  PnlAudio.Visible := False;
  SyncOpts;
end;

{ project + mục đang chọn trên timeline → ô tùy chọn (hiện đúng hàng tùy chọn) }
procedure TVidView.ReliveSync;
begin
  SyncOpts;
end;

procedure TVidView.ReliveDone;
begin
  WorkResize(nil);
  Application.QueueAsyncCall(@ReliveRows, 0);
  Tl.Invalidate;
  Prev.Invalidate;
  if (Length(FProj.Clips) > 0) and not Busy then
    SetStatus(Format(_('%d clip · dài %s · đầu đọc %s'), [Length(FProj.Clips), TimeStr(ProjDur(FProj)), TimeStr(Tl.Head)]));
end;

destructor TVidView.Destroy;
begin
  if FGrab <> nil then
  begin
    FGrab.WaitFor;
    DeleteFile(FGrab.Dst);
    FreeAndNil(FGrab);
  end;
  FPic.Free;
  FPending.Free;
  FOverPics.Free;
  ClearHist;
  FHist.Free;
  inherited Destroy;
end;

function TVidView.MkPanel(ATop: Integer): TPanel;
begin
  Result := TPanel.Create(Self);
  Result.Parent := Opts;
  Result.BevelOuter := bvNone;
  Result.Color := ClrBg;
  Result.SetBounds(0, ATop, S(2400), S(44));
end;

function TVidView.OptCombo(AParent: TPanel; const Cap: string; var X: Integer; W: Integer; const Items: array of string): TComboBox;
var
  l: TLabel;
  s_: string;
begin
  l := TLabel.Create(Self);
  l.ShowAccelChar := False;
  l.Parent := AParent;
  l.Caption := Cap;
  l.Font.Color := ClrText;
  l.Left := X;
  l.Top := S(13);
  X := X + l.Canvas.TextWidth(Cap) + S(6);
  Result := TComboBox.Create(Self);
  Result.Parent := AParent;
  Result.Style := csDropDownList;
  for s_ in Items do
    Result.Items.Add(s_);
  Result.SetBounds(X, S(7), W, S(28));
  Result.OnChange := @SelChange;
  X := X + W + S(12);
end;

{ cửa sổ thấp (1280×620): timeline co lại để khung xem trước còn chỗ }
procedure TVidView.WorkResize(Sender: TObject);
var
  h: Integer;
begin
  h := Work.ClientHeight - Opts.Height - S(200);
  h := Max(S(150), Min(S(200), h));
  if Tl.Height <> h then
    Tl.Height := h;
end;

function TVidView.OptCheck(AParent: TPanel; const Cap: string; var X: Integer; W: Integer): TCheckBox;
begin
  Result := TCheckBox.Create(Self);
  Result.Parent := AParent;
  Result.Caption := Cap;
  // dịch sang ngôn ngữ khác / cỡ chữ lớn: đủ rộng cho chữ, không đè ô kế bên
  Canvas.Font.Assign(Result.Font);
  W := Max(W, Canvas.TextWidth(Cap) + S(30));
  Result.SetBounds(X, S(10), W, S(24));
  Result.OnChange := @SelChange;
  X := X + W + S(8);
end;

procedure TVidView.BuildOpts;
var
  x: Integer;
  row: TPanel;
  l: TLabel;
  tr: array of string;
begin
  Opts := TPanel.Create(Self);
  Opts.Parent := Work;
  Opts.Align := alTop;
  Opts.Height := S(90);
  Opts.BevelOuter := bvNone;
  Opts.Color := ClrBg;

  // hàng 1 – cả project
  row := MkPanel(0);
  x := S(12);
  CbAspect := OptCombo(row, _('Khung'), x, S(76), ASPECTS);
  CbAspect.OnChange := @OptChange;
  ChkBlur := OptCheck(row, _('Nền mờ'), x, S(86));
  ChkBlur.OnChange := @OptChange;
  CbRes := OptCombo(row, _('Chất lượng'), x, S(80), ['720p', '1080p', '1440p (2K)', '2160p (4K)']);   {noi18n}
  CbRes.OnChange := @OptChange;
  CbFps := OptCombo(row, 'FPS', x, S(56), ['24', '25', '30', '60']);   {noi18n}
  CbFps.OnChange := @OptChange;
  CbMusic := OptCombo(row, _('Nhạc nền'), x, S(68), ['10%', '20%', '30%', '50%', '80%', '100%']);   {noi18n}
  CbMusic.OnChange := @OptChange;
  ChkMusicFade := OptCheck(row, _('Fade nhạc'), x, S(96));
  ChkMusicFade.OnChange := @OptChange;
  ChkDuck := OptCheck(row, _('Nhỏ nhạc khi có tiếng'), x, S(170));
  ChkDuck.OnChange := @OptChange;
  ChkGpu := OptCheck(row, _('Xuất bằng GPU (NVIDIA)'), x, S(190));
  ChkGpu.OnChange := nil;

  // hàng 2 – theo mục đang chọn
  PnlNone := MkPanel(S(44));
  l := TLabel.Create(Self);
  l.ShowAccelChar := False;
  l.Parent := PnlNone;
  l.Font.Color := ClrMuted;
  l.Caption := _('Bấm chọn một clip, chữ, lớp phủ hoặc âm thanh trên timeline để chỉnh.');
  l.SetBounds(S(12), S(13), S(900), S(20));

  PnlClip := MkPanel(S(44));
  x := S(12);
  CbSpeed := OptCombo(PnlClip, _('Tốc độ'), x, S(70), ['×0.25', '×0.5', '×0.75', '×1', '×1.25', '×1.5', '×2']);   {noi18n}
  CbVol := OptCombo(PnlClip, _('Âm lượng'), x, S(70), ['0%', '50%', '100%', '150%', '200%']);   {noi18n}
  SetLength(tr, Length(TRANS_NAMES));
  tr[0] := _('Không');
  tr[1] := _('Mờ dần');
  tr[2] := _('Hòa tan');
  tr[3] := _('Qua màu đen');
  tr[4] := _('Qua màu trắng');
  tr[5] := _('Trượt trái');
  tr[6] := _('Trượt phải');
  tr[7] := _('Quét ngang');
  tr[8] := _('Quét lên');
  tr[9] := _('Mở tròn');
  tr[10] := _('Mở giữa');
  tr[11] := _('Ô vuông');
  CbTrans := OptCombo(PnlClip, _('Chuyển cảnh vào'), x, S(120), tr);
  CbTransDur := OptCombo(PnlClip, '', x, S(64), ['0,3 s', '0,5 s', '0,8 s', '1 s', '1,5 s', '2 s']);   {noi18n}
  CbBright := OptCombo(PnlClip, _('Sáng'), x, S(64), ['-30', '-20', '-10', '0', '+10', '+20', '+30']);   {noi18n}
  CbContrast := OptCombo(PnlClip, _('Tương phản'), x, S(70), ['70%', '85%', '100%', '115%', '130%', '150%']);   {noi18n}
  CbSat := OptCombo(PnlClip, _('Màu'), x, S(70), ['0%', '50%', '100%', '130%', '160%', '200%']);   {noi18n}
  CbRotate := OptCombo(PnlClip, _('Xoay'), x, S(64), ['0°', '90°', '180°', '270°']);   {noi18n}
  ChkFlip := OptCheck(PnlClip, _('Lật ngang'), x, S(96));
  ChkZoom := OptCheck(PnlClip, _('Zoom chậm (ảnh)'), x, S(150));

  PnlText := MkPanel(S(44));
  x := S(12);
  CbTextPos := OptCombo(PnlText, _('Vị trí'), x, S(80), [_('dưới'), _('giữa'), _('trên')]);
  CbTextSize := OptCombo(PnlText, _('Cỡ'), x, S(64), ['40', '52', '64', '80', '100', '130']);   {noi18n}
  CbTextColor := OptCombo(PnlText, _('Màu chữ'), x, S(100), [_('Trắng'), _('Vàng'), _('Đỏ'), _('Xanh lá'), _('Xanh dương'), _('Đen')]);
  ChkTextBox := OptCheck(PnlText, _('Nền chữ'), x, S(90));
  CbTextAnim := OptCombo(PnlText, _('Hiệu ứng'), x, S(100), [_('Không'), _('Mờ dần'), _('Bật lên')]);
  l := TLabel.Create(Self);
  l.ShowAccelChar := False;
  l.Parent := PnlText;
  l.Font.Color := ClrMuted;
  l.Caption := _('Bấm đúp vào chữ trên timeline để sửa nội dung.');
  l.SetBounds(x, S(13), S(400), S(20));

  PnlOver := MkPanel(S(44));
  x := S(12);
  CbOverPos := OptCombo(PnlOver, _('Vị trí'), x, S(120), [_('Trên trái'), _('Trên phải'), _('Dưới trái'), _('Dưới phải'), _('Giữa')]);
  CbOverSize := OptCombo(PnlOver, _('Cỡ'), x, S(80), ['10%', '15%', '20%', '30%', '40%', '50%', '100%']);   {noi18n}
  l := TLabel.Create(Self);
  l.ShowAccelChar := False;
  l.Parent := PnlOver;
  l.Font.Color := ClrMuted;
  l.Caption := _('Kéo lớp phủ trên timeline để dời, kéo mép để đổi thời gian hiện.');
  l.SetBounds(x, S(13), S(500), S(20));

  PnlAudio := MkPanel(S(44));
  x := S(12);
  CbAudVol := OptCombo(PnlAudio, _('Âm lượng'), x, S(70), ['0%', '50%', '100%', '150%', '200%']);   {noi18n}
  ChkAudFade := OptCheck(PnlAudio, _('Fade vào / ra'), x, S(130));
  l := TLabel.Create(Self);
  l.ShowAccelChar := False;
  l.Parent := PnlAudio;
  l.Font.Color := ClrMuted;
  l.Caption := _('Kéo đoạn âm thanh để dời, kéo mép để cắt đầu / đuôi.');
  l.SetBounds(x, S(13), S(500), S(20));
end;

{ đưa giá trị project / mục đang chọn lên các ô chọn; hiện đúng hàng tùy chọn của mục }
procedure TVidView.SyncOpts;
var
  i, c: Integer;
  k: TTlHit;
begin
  FLock := True;
  try
    CbAspect.ItemIndex := Max(0, CbAspect.Items.IndexOf(FProj.Aspect));
    ChkBlur.Checked := FProj.BlurBg;
    CbRes.ItemIndex := 1;
    for i := 0 to High(RESS) do
      if RESS[i] = FProj.Res then
        CbRes.ItemIndex := i;
    CbFps.ItemIndex := 2;
    for i := 0 to High(FPSS) do
      if FPSS[i] = FProj.Fps then
        CbFps.ItemIndex := i;
    CbMusic.ItemIndex := 2;
    for i := 0 to High(MUSICVOLS) do
      if Abs(MUSICVOLS[i] - FProj.MusicVol) < 0.01 then
        CbMusic.ItemIndex := i;
    ChkMusicFade.Checked := FProj.MusicFade;
    ChkDuck.Checked := FProj.Duck;
    k := Tl.SelKind;
    c := Tl.SelIdx;
    PnlNone.Visible := k = thNone;
    PnlClip.Visible := k = thClip;
    PnlText.Visible := k in [thText, thSub];
    PnlOver.Visible := k = thOverlay;
    PnlAudio.Visible := k = thAudio;
    case k of
      thClip:
        with FProj.Clips[c] do
        begin
          CbSpeed.ItemIndex := 3;
          for i := 0 to High(SPEEDS) do
            if Abs(SPEEDS[i] - Speed) < 0.01 then
              CbSpeed.ItemIndex := i;
          CbVol.ItemIndex := 2;
          for i := 0 to High(VOLS) do
            if Abs(VOLS[i] - Vol) < 0.01 then
              CbVol.ItemIndex := i;
          CbTrans.ItemIndex := 0;
          for i := 0 to High(TRANS_NAMES) do
            if TRANS_NAMES[i] = Trans then
              CbTrans.ItemIndex := i;
          CbTrans.Enabled := c > 0;
          CbTransDur.Enabled := (c > 0) and (Trans <> '');
          CbTransDur.ItemIndex := 2;
          for i := 0 to High(TRANSDURS) do
            if Abs(TRANSDURS[i] - TransDur) < 0.01 then
              CbTransDur.ItemIndex := i;
          CbBright.ItemIndex := 3;
          for i := 0 to High(BRIGHTS) do
            if Abs(BRIGHTS[i] - Bright) < 0.01 then
              CbBright.ItemIndex := i;
          CbContrast.ItemIndex := 2;
          for i := 0 to High(CONTRASTS) do
            if Abs(CONTRASTS[i] - Contrast) < 0.01 then
              CbContrast.ItemIndex := i;
          CbSat.ItemIndex := 2;
          for i := 0 to High(SATS) do
            if Abs(SATS[i] - Sat) < 0.01 then
              CbSat.ItemIndex := i;
          CbRotate.ItemIndex := 0;
          for i := 0 to High(ROTATES) do
            if ROTATES[i] = Rotate then
              CbRotate.ItemIndex := i;
          ChkFlip.Checked := FlipH;
          ChkZoom.Checked := Zoom;
          ChkZoom.Enabled := IsImage;
          CbVol.Enabled := HasAudio and not IsImage;
        end;
      thText, thSub:
        begin
          if k = thText then
            with FProj.Texts[c] do
            begin
              CbTextPos.ItemIndex := Ord(Pos);
              CbTextSize.ItemIndex := 2;
              for i := 0 to High(TEXTSIZES) do
                if TEXTSIZES[i] = Size then
                  CbTextSize.ItemIndex := i;
              CbTextColor.ItemIndex := 0;
              for i := 0 to High(TEXTCOLORS) do
                if SameText(TEXTCOLORS[i], Color) then
                  CbTextColor.ItemIndex := i;
              ChkTextBox.Checked := Box;
              CbTextAnim.ItemIndex := EnsureRange(Anim, 0, 2);
            end;
          // phụ đề dùng kiểu chung – chỉ sửa nội dung (bấm đúp)
          CbTextPos.Enabled := k = thText;
          CbTextSize.Enabled := k = thText;
          CbTextColor.Enabled := k = thText;
          ChkTextBox.Enabled := k = thText;
          CbTextAnim.Enabled := k = thText;
        end;
      thOverlay:
        with FProj.Overlays[c] do
        begin
          CbOverPos.ItemIndex := -1;
          for i := 0 to High(OVERXS) do
            if (Abs(OVERXS[i] - X) < 0.02) and (Abs(OVERYS[i] - Y) < 0.02) then
              CbOverPos.ItemIndex := i;
          CbOverSize.ItemIndex := 2;
          for i := 0 to High(OVERSIZES) do
            if Abs(OVERSIZES[i] - W) < 0.01 then
              CbOverSize.ItemIndex := i;
        end;
      thAudio:
        with FProj.Audios[c] do
        begin
          CbAudVol.ItemIndex := 2;
          for i := 0 to High(VOLS) do
            if Abs(VOLS[i] - Vol) < 0.01 then
              CbAudVol.ItemIndex := i;
          ChkAudFade.Checked := Fade;
        end;
    end;
  finally
    FLock := False;
  end;
end;

{ tùy chọn của cả project }
procedure TVidView.OptChange(Sender: TObject);
begin
  if FLock then
    Exit;
  FProj.Aspect := ASPECTS[Max(0, CbAspect.ItemIndex)];
  FProj.BlurBg := ChkBlur.Checked;
  FProj.Res := RESS[Max(0, CbRes.ItemIndex)];
  FProj.Fps := FPSS[Max(0, CbFps.ItemIndex)];
  FProj.MusicVol := MUSICVOLS[Max(0, CbMusic.ItemIndex)];
  FProj.MusicFade := ChkMusicFade.Checked;
  FProj.Duck := ChkDuck.Checked;
  Changed;
end;

{ tùy chọn của mục đang chọn }
procedure TVidView.SelChange(Sender: TObject);
var
  c, p: Integer;
begin
  if FLock then
    Exit;
  c := Tl.SelIdx;
  case Tl.SelKind of
    thClip:
      with FProj.Clips[c] do
      begin
        // chỉ ghi đúng tùy chọn vừa đổi: giá trị nhập từ project khác (tốc độ ×3, chuyển cảnh 0,4 s, âm lượng 0,7…) không
        // khớp mục nào của ô chọn sẽ không bị đặt lại khi người dùng chỉ đổi một tùy chọn khác
        if Sender = CbSpeed then
        begin
          if IsImage then
            OutT := InT + IMAGE_SEC / SPEEDS[Max(0, CbSpeed.ItemIndex)]   // ảnh: tốc độ đổi thời lượng hiển thị
          else
            Speed := SPEEDS[Max(0, CbSpeed.ItemIndex)];
        end;
        if Sender = CbVol then
          Vol := VOLS[Max(0, CbVol.ItemIndex)];
        if Sender = CbTrans then
          Trans := TRANS_NAMES[Max(0, CbTrans.ItemIndex)];
        if Sender = CbTransDur then
          TransDur := TRANSDURS[Max(0, CbTransDur.ItemIndex)];
        if Sender = CbBright then
          Bright := BRIGHTS[Max(0, CbBright.ItemIndex)];
        if Sender = CbContrast then
          Contrast := CONTRASTS[Max(0, CbContrast.ItemIndex)];
        if Sender = CbSat then
          Sat := SATS[Max(0, CbSat.ItemIndex)];
        if Sender = CbRotate then
          Rotate := ROTATES[Max(0, CbRotate.ItemIndex)];
        if Sender = ChkFlip then
          FlipH := ChkFlip.Checked;
        if Sender = ChkZoom then
          Zoom := ChkZoom.Checked and IsImage;
        CbTransDur.Enabled := (c > 0) and (Trans <> '');
      end;
    thText:
      with FProj.Texts[c] do
      begin
        Pos := TTextPos(Max(0, CbTextPos.ItemIndex));
        Size := TEXTSIZES[Max(0, CbTextSize.ItemIndex)];
        Color := TEXTCOLORS[Max(0, CbTextColor.ItemIndex)];
        Box := ChkTextBox.Checked;
        Anim := Max(0, CbTextAnim.ItemIndex);
      end;
    thOverlay:
      with FProj.Overlays[c] do
      begin
        p := CbOverPos.ItemIndex;
        if (Sender = CbOverPos) and (p >= 0) then
        begin
          X := OVERXS[p];
          Y := OVERYS[p];
        end;
        if Sender = CbOverSize then
          W := OVERSIZES[Max(0, CbOverSize.ItemIndex)];
      end;
    thAudio:
      with FProj.Audios[c] do
      begin
        if Sender = CbAudVol then
          Vol := VOLS[Max(0, CbAudVol.ItemIndex)];
        if Sender = ChkAudFade then
          Fade := ChkAudFade.Checked;
      end;
  else
    Exit;
  end;
  Changed;
end;

procedure TVidView.Changed;
begin
  Snap;
  FDirty := True;
  Tl.Changed;
  FShownTag := '';   // đã sửa project – lấy lại khung dù cùng thời điểm
  FFrameTimer.Enabled := False;
  FFrameTimer.Enabled := True;
  Prev.Invalidate;
end;

procedure TVidView.TlChange(Sender: TObject);
begin
  SyncOpts;
  SetStatus(Format(_('%d clip · dài %s · đầu đọc %s'), [Length(FProj.Clips), TimeStr(ProjDur(FProj)), TimeStr(Tl.Head)]));
  FFrameTimer.Enabled := False;
  FFrameTimer.Enabled := True;
  Prev.Invalidate;
end;

procedure TVidView.TlEdited(Sender: TObject);
begin
  Changed;
  SyncOpts;
  if Tl.StabClamp then
    SetStatus(_('Clip đã chống rung chỉ kéo dài được trong đoạn đã chống rung. Cần dài hơn: Công cụ video › Chống rung clip lần nữa.'));
end;

procedure TVidView.FrameTick(Sender: TObject);
var
  i: Integer;
  st: Double;
  want: string;
begin
  FFrameTimer.Enabled := False;
  // lấy khung bằng ffmpeg trong luồng nền (trước đây chạy ngay trên luồng giao diện – kéo đầu đọc trên file 4K / ổ mạng
  // làm cửa sổ đơ, file hỏng làm treo hẳn); khung trước chưa xong thì hỏi lại sau
  if FGrab <> nil then
  begin
    if not FGrab.Finished then
    begin
      FFrameTimer.Enabled := True;
      Exit;
    end;
    FGrab.WaitFor;
    FShownTag := FGrab.Key;   // lỗi cũng ghi nhận – không lấy lại mãi cùng một khung hỏng
    try
      if FGrab.Ok then
        FPic.LoadFromFile(FGrab.Dst)
      else
        FPic.Clear;
    except
      FPic.Clear;
    end;
    DeleteFile(FGrab.Dst);
    FreeAndNil(FGrab);
    Prev.Invalidate;
  end;
  i := ClipAt(FProj, Min(Tl.Head, Max(0, ProjDur(FProj) - 0.05)), st);
  if (i < 0) or not FFmpegReady then
  begin
    FPic.Clear;
    FShownTag := '';
    Prev.Invalidate;
    Exit;
  end;
  if FProj.Clips[i].IsImage then
    st := 0;
  // màu / xoay / lật của clip – xem trước đúng như khi xuất
  want := FProj.Clips[i].Src + #1 + FNum(st) + #1 + ClipVf(FProj.Clips[i]);
  if want = FShownTag then
    Exit;
  FGrab := TGrabTask.Create(FProj.Clips[i].Src, st, ClipVf(FProj.Clips[i]), 960, 540, TempName('.png'));
  FGrab.Key := want;
  FFrameTimer.Enabled := True;   // hỏi kết quả
end;

function TVidView.OverPic(const FN: string): TPicture;
var
  i: Integer;
  p: TPicture;
begin
  i := FOverPics.IndexOf(FN);
  if i >= 0 then
    Exit(TPicture(FOverPics.Objects[i]));
  p := TPicture.Create;
  try
    p.LoadFromFile(FN);
  except
    p.Clear;
  end;
  FOverPics.AddObject(FN, p);
  Result := p;
end;

procedure TVidView.PaintPrev(Sender: TObject);
var
  cv: TCanvas;
  w, h, fw, fh, bw, bh, i, y, ow, oh, rw, rh: Integer;
  k: Double;
  r, fr: TRect;
  ts: TTextStyle;
  t: Double;
  op: TPicture;

  procedure DrawTxt(const Txt: string; APos: TTextPos; Size: Integer; Sub, Boxed: Boolean; Clr: TColor);
  var
    rr: TRect;
    th, tw: Integer;
  begin
    cv.Font.Name := UIFontBody;
    cv.Font.Style := [fsBold];
    cv.Font.Height := -Max(8, Round(Size * fh / 1080));
    th := cv.TextHeight('Ag') * WordCount(Txt, [#10]);
    if th = 0 then
      th := cv.TextHeight('Ag');
    case APos of
      tpTop: y := fr.Top + Round(fh * 0.06);
      tpCenter: y := fr.Top + (fh - th) div 2;
    else
      y := fr.Bottom - th - Round(fh * 0.07);
    end;
    rr := Types.Rect(fr.Left + S(8), y, fr.Right - S(8), y + th + S(4));
    if Sub or Boxed then
    begin
      tw := cv.TextWidth(Txt);
      cv.Brush.Color := clBlack;
      cv.FillRect(Types.Rect((fr.Left + fr.Right) div 2 - tw div 2 - S(6), y - S(2), (fr.Left + fr.Right) div 2 + tw div 2 + S(6),
        y + th + S(2)));
    end;
    cv.Brush.Style := bsClear;
    cv.Font.Color := Clr;
    cv.TextRect(rr, rr.Left, rr.Top, Txt, ts);
    cv.Brush.Style := bsSolid;
  end;

begin
  cv := Prev.Canvas;
  bw := Prev.Width;
  bh := Prev.Height;
  cv.Brush.Color := HexToColor('#1E293B');
  cv.FillRect(Types.Rect(0, 0, bw, bh));
  OutSize(FProj.Aspect, False, ow, oh);
  k := Min((bw - S(24)) / ow, (bh - S(24)) / oh);
  fw := Round(ow * k);
  fh := Round(oh * k);
  fr := Types.Rect((bw - fw) div 2, (bh - fh) div 2, (bw - fw) div 2 + fw, (bh - fh) div 2 + fh);
  cv.Brush.Color := clBlack;
  cv.FillRect(fr);
  if (FPic.Graphic <> nil) and not FPic.Graphic.Empty then
  begin
    w := FPic.Width;
    h := FPic.Height;
    k := Min(fw / Max(1, w), fh / Max(1, h));
    r := Types.Rect(0, 0, Round(w * k), Round(h * k));
    Types.OffsetRect(r, fr.Left + (fw - r.Right) div 2, fr.Top + (fh - r.Bottom) div 2);
    cv.StretchDraw(r, FPic.Graphic);
  end;
  t := Tl.Head;
  // lớp phủ: ảnh vẽ thật, video vẽ khung có tên
  for i := 0 to High(FProj.Overlays) do
    with FProj.Overlays[i] do
      if (t >= T0) and (t < T1) then
      begin
        rw := Max(8, Round(fw * W));
        rh := rw * 9 div 16;
        op := nil;
        if IsImage and FileExists(Src) then
        begin
          op := OverPic(Src);
          if (op.Graphic <> nil) and not op.Graphic.Empty and (op.Width > 0) then
            rh := Round(rw * op.Height / op.Width)
          else
            op := nil;
        end;
        r := Types.Rect(0, 0, rw, rh);
        Types.OffsetRect(r, fr.Left + Round(fw * X) - rw div 2, fr.Top + Round(fh * Y) - rh div 2);
        if op <> nil then
          cv.StretchDraw(r, op.Graphic)
        else
        begin
          cv.Brush.Color := HexToColor('#334155');
          cv.Pen.Color := HexToColor('#A5B4FC');
          cv.Rectangle(r);
          cv.Font.Color := clWhite;
          cv.Font.Height := -S(11);
          cv.Brush.Style := bsClear;
          cv.TextOut(r.Left + S(4), r.Top + S(4), ExtractFileName(Src));
          cv.Brush.Style := bsSolid;
        end;
      end;
  ts := cv.TextStyle;
  ts.Alignment := taCenter;
  ts.Wordbreak := True;
  ts.SingleLine := False;
  ts.Clipping := False;
  for i := 0 to High(FProj.Subs) do
    if (t >= FProj.Subs[i].T0) and (t < FProj.Subs[i].T1) then
      if FProj.Subs[i].Text2 <> '' then
        DrawTxt(FProj.Subs[i].Text + LineEnding + FProj.Subs[i].Text2, tpBottom, 52, True, False, clWhite)
      else
        DrawTxt(FProj.Subs[i].Text, tpBottom, 52, True, False, clWhite);
  for i := 0 to High(FProj.Texts) do
    if (t >= FProj.Texts[i].T0) and (t < FProj.Texts[i].T1) then
      DrawTxt(FProj.Texts[i].Text, FProj.Texts[i].Pos, FProj.Texts[i].Size, False, FProj.Texts[i].Box,
        HexToColor(IfThen(FProj.Texts[i].Color = '', '#FFFFFF', FProj.Texts[i].Color)));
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
  begin
    RecentAdd(mdVid, FPending[0]);   // ghi file đầu của lượt thêm vào danh sách Mở gần đây
    AddFiles(FPending);
  end;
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
  if not (FileExists(FN) or DirectoryExists(FN)) then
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
    RecentAdd(mdVid, FN);
    ClearHist;
    Tl.ResetView;
    Tl.Select(thNone, -1);
    SyncOpts;
    Changed;
    FDirty := False;
    Tl.SetHead(0);
  end
  else if e = '.prproj' then
    Info(_('File .prproj là project Premiere Pro (định dạng riêng, đổi theo từng phiên bản).') + ' ' +
      _('Trong Premiere: chọn sequence › File › Export › Final Cut Pro XML…, rồi bấm Nhập project và chọn file .xml đó.') + ' ' +
      _('tVid lấy được clip, tốc độ, chuyển cảnh, lớp phủ, âm thanh và chữ.'))
  else if e = '.veg' then
    Info(_('File .veg là project Vegas Pro (định dạng nhị phân riêng, không công bố).') + ' ' +
      _('Trong Vegas: File › Export › Final Cut Pro 7 / DaVinci Resolve (*.xml), rồi bấm Nhập project và chọn file .xml đó.') + ' ' +
      _('tVid lấy được clip, tốc độ, chuyển cảnh, lớp phủ, âm thanh và chữ.'))
  else if IsImportable(FN) then
    LoadImport(FN)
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
    RecentAdd(mdVid, fn);
    FProjFile := fn;
    FDirty := False;
    SetStatus(_('Đã lưu project: ') + fn);
  end
  else
    Fail(_('Không ghi được: ') + fn);
end;

procedure TVidView.ImportClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen(_('Project phần mềm khác') + '|*.xml;*.fcpxml;*.otio;*.edl;draft_content.json;draft_info.json|' +
    'Premiere / DaVinci (FCP 7 XML)|*.xml|Final Cut Pro (FCPXML)|*.fcpxml|OpenTimelineIO|*.otio|EDL (CMX 3600)|*.edl|' +   {noi18n}
    'CapCut (draft_content.json)|draft_content.json;draft_info.json|' + _('Mọi file') + '|*.*', fn) then   {noi18n}
    LoadImport(fn);
end;

procedure TVidView.LoadImport(const FN: string);
begin
  if not CanLeave then
    Exit;
  FImportFile := FN;
  // cần ffprobe để biết clip có tiếng / dài bao nhiêu
  NeedFF(@ImportAfterFF);
end;

procedure TVidView.ImportAfterFF(Sender: TObject);
var
  fps, missing, notes, err: string;
  p: TVidProject;
  i: Integer;
  minf: TMediaInfo;
  f: Double;
begin
  f := 25;
  if SameText(ExtractFileExt(FImportFile), '.edl') then
  begin
    fps := '25';
    if not AskText(_('Nhập EDL'), _('Số khung hình / giây của timeline gốc (VD 25, 30, 29.97, 24):'), fps) then
      Exit;
    f := StrToFloatDef(StringReplace(fps, ',', '.', []), 25, DotFS);
  end;
  if not ImportProject(FImportFile, f, p, missing, notes, err) then
  begin
    if err = 'CapCut' then   {noi18n}
      Fail(_('Không đọc được project CapCut. CapCut bản mới mã hóa file project – hãy dùng bản CapCut cũ hơn, hoặc xuất XML từ CapCut / DaVinci rồi nhập.'))
    else
      Fail(_('Project không có clip hình nào đọc được.') + IfThen(err <> '', LineEnding + err, ''));
    Exit;
  end;
  for i := 0 to High(p.Clips) do
    if (not p.Clips[i].IsImage) and FileExists(p.Clips[i].Src) then
    begin
      minf := Probe(p.Clips[i].Src);
      p.Clips[i].HasAudio := minf.HasAudio;
      p.Clips[i].SrcDur := minf.Duration;
    end;
  FProj := p;
  FProjFile := '';
  RecentAdd(mdVid, FImportFile);
  ClearHist;
  Tl.ResetView;
  Tl.Select(thNone, -1);
  SyncOpts;
  Changed;
  Tl.SetHead(0);
  if missing <> '' then
    Info(_('Đã nhập project. Không tìm thấy các file nguồn sau (đặt cạnh file project rồi nhập lại):') + LineEnding + missing)
  else
    Info(Format(_('Đã nhập %d clip, %d lớp phủ, %d âm thanh, %d chữ. Hiệu ứng màu, keyframe, mặt nạ của phần mềm gốc không chuyển sang.'),
      [Length(p.Clips), Length(p.Overlays), Length(p.Audios), Length(p.Texts)]));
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
    thOverlay: DeleteOverlay(FProj, Tl.SelIdx);
    thAudio: DeleteAudio(FProj, Tl.SelIdx);
  else
    Info(_('Bấm chọn một clip, chữ, lớp phủ, âm thanh hoặc phụ đề trên timeline trước.'));
    Exit;
  end;
  Tl.Select(thNone, -1);
  Changed;
  TlChange(nil);
end;

procedure TVidView.LeftClick(Sender: TObject);
begin
  if (Tl.SelKind = thClip) and (Tl.SelIdx > 0) then
  begin
    MoveClip(FProj, Tl.SelIdx, -1);
    Tl.Select(thClip, Tl.SelIdx - 1);
    Tl.SetHead(ClipStart(FProj, Tl.SelIdx));
    Changed;
  end;
end;

procedure TVidView.RightClick(Sender: TObject);
begin
  if (Tl.SelKind = thClip) and (Tl.SelIdx < High(FProj.Clips)) then
  begin
    MoveClip(FProj, Tl.SelIdx, 1);
    Tl.Select(thClip, Tl.SelIdx + 1);
    Tl.SetHead(ClipStart(FProj, Tl.SelIdx));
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
  AddText(FProj.Texts, Trim(txt), Tl.Head, Tl.Head + Max(0.3, d), tpBottom);
  Changed;
  Tl.Select(thText, High(FProj.Texts));
end;

procedure TVidView.TlEdit(Sender: TObject);
var
  txt: string;
  i: Integer;
  d: Double;
begin
  i := Tl.SelIdx;
  if Tl.SelKind = thText then
  begin
    txt := FProj.Texts[i].Text;
    if AskText(_('Sửa chữ'), _('Nội dung (để trống = xóa):'), txt) then
    begin
      if Trim(txt) = '' then
      begin
        DeleteText(FProj.Texts, i);
        Tl.Select(thNone, -1);
      end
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
      begin
        DeleteText(FProj.Subs, i);
        Tl.Select(thNone, -1);
      end
      else
      begin
        FProj.Subs[i].Text := Trim(txt);
        // phụ đề song ngữ: sửa luôn dòng thứ hai (để trống = bỏ dòng thứ hai)
        if FProj.Subs[i].Text2 <> '' then
        begin
          txt := FProj.Subs[i].Text2;
          if AskText(_('Sửa phụ đề'), _('Dòng thứ hai – bản dịch (để trống = bỏ):'), txt) then
            FProj.Subs[i].Text2 := Trim(txt);
        end;
      end;
      Changed;
    end;
  end
  else if Tl.SelKind = thOverlay then
  begin
    txt := FormatFloat('0.#', FProj.Overlays[i].T1 - FProj.Overlays[i].T0, DotFS);
    if AskText(_('Lớp phủ'), _('Hiện trong bao nhiêu giây?'), txt) then
    begin
      d := StrToFloatDef(StringReplace(txt, ',', '.', []), 3, DotFS);
      FProj.Overlays[i].T1 := FProj.Overlays[i].T0 + Max(0.2, d);
      Changed;
    end;
  end;
end;

{ ───────── lớp phủ / âm thanh ───────── }

procedure TVidView.OverlayClick(Sender: TObject);
var
  fn: string;
begin
  if not NeedClips then
    Exit;
  if AskOpen(_('Logo / ảnh / video') + '|*.png;*.jpg;*.jpeg;*.webp;*.gif;*.mp4;*.mov;*.mkv;*.webm|' + _('Mọi file') + '|*.*', fn) then
  begin
    FPending.Clear;
    FPending.Add(fn);
    NeedFF(@AddPendingOverlay);
  end;
end;

procedure TVidView.AddPendingOverlay(Sender: TObject);
begin
  if FPending.Count > 0 then
    AddOverlayFile(FPending[0]);
  FPending.Clear;
end;

procedure TVidView.AddOverlayFile(const FN: string);
var
  o: TVidOverlay;
  minf: TMediaInfo;
begin
  o := Default(TVidOverlay);
  o.Src := ExpandFileName(FN);
  o.IsImage := FileKindOf(FN) = fkImage;
  o.T0 := Tl.Head;
  if o.IsImage then
  begin
    // logo: góc phải trên, hiện tới hết video
    o.T1 := Max(o.T0 + 1, ProjDur(FProj));
    o.X := OVERXS[1];
    o.Y := OVERYS[1];
    o.W := 0.15;
  end
  else
  begin
    // hình trong hình: góc phải dưới
    minf := Probe(o.Src);
    if (not minf.HasVideo) or (minf.Duration <= 0) then
    begin
      Fail(_('Không dùng được các file sau:') + LineEnding + ExtractFileName(FN));
      Exit;
    end;
    o.T1 := o.T0 + minf.Duration;
    o.X := OVERXS[3];
    o.Y := OVERYS[3];
    o.W := 0.3;
  end;
  AddOverlay(FProj, o);
  Changed;
  Tl.Select(thOverlay, High(FProj.Overlays));
end;

procedure TVidView.AudioClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen(_('Âm thanh') + '|*.mp3;*.m4a;*.wav;*.flac;*.ogg;*.opus;*.aac|' + _('Mọi file') + '|*.*', fn) then
  begin
    FPending.Clear;
    FPending.Add(fn);
    NeedFF(@AddPending);
  end;
end;

{ ───────── phụ đề tự động ───────── }

procedure TVidView.SubsClick(Sender: TObject);
var
  r: TModalResult;
begin
  if not NeedClips then
    Exit;
  if (Length(FProj.Subs) > 0) and (not AskAction(_('Thay phụ đề hiện có bằng phụ đề nhận dạng mới?'), _('Thay phụ đề'))) then
    Exit;
  // song ngữ: chạy whisper 2 lần – lời gốc + bản dịch tiếng Anh (chế độ dịch của whisper, ngay trên máy)
  r := QuestionDlg(AppName, _('Phụ đề tự động – chọn kiểu phụ đề:') + LineEnding + LineEnding +
    _('Song ngữ: dòng lời gốc ở trên, dòng tiếng Anh (whisper dịch ngay trên máy) nhỏ hơn ở dưới – lâu gấp đôi.'),
    mtConfirmation, [mrYes, _('Một ngôn ngữ'), mrAll, _('Song ngữ (thêm dòng tiếng Anh)'), mrCancel, _('Hủy')], 0);
  if (r <> mrYes) and (r <> mrAll) then
    Exit;
  FSubsBi := r = mrAll;
  NeedFF(@SubsAfterFF);
end;

procedure TVidView.SubsAfterFF(Sender: TObject);
begin
  NeedWhisper(@SubsAfterWhisper);
end;

procedure TVidView.WorkDlSmall;
var
  e: string;
begin
  if not DownloadWhisperModel(1, nil, e) then
    raise Exception.Create(e);
end;

procedure TVidView.SubsModelDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(Err);
    Exit;
  end;
  SubsAfterWhisper(nil);
end;

procedure TVidView.SubsAfterWhisper(Sender: TObject);
var
  i: Integer;
begin
  FSubsNote := '';
  FSubsModel := WhisperModelAny;
  if FSubsModel < 0 then
    FSubsModel := 1;
  // mô hình large-v3-turbo không được huấn luyện để dịch → song ngữ dùng mô hình thường (small / base) nếu đã có
  if FSubsBi and (WHISPER_MODELS[FSubsModel] = 'turbo') and (GetEnvironmentVariable('TMK_WHISPER') = '') then   {noi18n}
  begin
    for i := High(WHISPER_FILES) downto 0 do
      if (WHISPER_MODELS[i] <> 'turbo') and WhisperModelReady(i) then   {noi18n}
      begin
        FSubsModel := i;
        Break;
      end;
    if WHISPER_MODELS[FSubsModel] = 'turbo' then   {noi18n}
    begin
      case QuestionDlg(AppName, Format(_('Mô hình %s nhận dạng tốt nhưng không dịch được sang tiếng Anh. Tải thêm mô hình %s (khoảng %d MB, một lần) để làm phụ đề song ngữ?'),
        [WHISPER_MODELS[FSubsModel], WHISPER_MODELS[1], WHISPER_MB[1]]), mtConfirmation,
        [mrYes, _('Tải mô hình'), mrNo, _('Chỉ làm một ngôn ngữ'), mrCancel, _('Hủy')], 0) of
        mrYes:
          begin
            RunWork(@WorkDlSmall, _('Đang tải mô hình nhận dạng giọng nói'), @SubsModelDone);
            Exit;
          end;
        mrNo: FSubsBi := False;
      else
        Exit;
      end;
    end;
  end;
  // dựng lệnh ở đây (luồng giao diện) – luồng nền không đọc FProj trong lúc người dùng có thể đang sửa timeline
  FSubsBase := TempName('');
  FSubsArgs := ExportArgsEx(FProj, FSubsBase + '.wav', '', '', False, False, efWav16k, 0, 0);
  if FSubsBi then
    RunWork(@SubsWork, _('Đang nhận dạng giọng nói và dịch sang tiếng Anh để làm phụ đề song ngữ (có thể mất vài phút)'), @SubsDone)
  else
    RunWork(@SubsWork, _('Đang nhận dạng giọng nói để làm phụ đề (có thể mất vài phút)'), @SubsDone);
end;

{ "auto-detected language: en (p = 0.97)" trong đầu ra whisper-cli → 'en' }
function DetectedLang(const O: string): string;
var
  p, e: Integer;
begin
  Result := '';
  p := Pos('auto-detected language:', O);   {noi18n}
  if p = 0 then
    Exit;
  p := p + Length('auto-detected language:');   {noi18n}
  while (p <= Length(O)) and (O[p] = ' ') do
    Inc(p);
  e := p;
  while (e <= Length(O)) and (O[e] in ['a'..'z', 'A'..'Z']) do
    Inc(e);
  Result := LowerCase(Copy(O, p, e - p));
end;

procedure TVidView.SubsWork;
var
  base, wav, err, o, mdl: string;
  thr: Integer;
  en: TVidTexts;
begin
  base := FSubsBase;
  wav := base + '.wav';
  try
    if not FFRun(FSubsArgs, err) then
      raise Exception.Create(_('Không tách được tiếng: ') + err);
    mdl := WhisperModelPath(FSubsModel);
    thr := Max(2, Min(8, TThread.ProcessorCount));
    if RunCapture(WhisperExe, ['-m', mdl, '-f', wav, '-l', 'auto', '-t', IntToStr(thr), '-ml', '42',
      '-osrt', '-of', base], o, 0) <> 0 then
      raise Exception.Create(_('whisper.cpp lỗi: ') + RightStr(Trim(o), 300));
    FSubsTmp := ParseSrtTexts(base + '.srt');
    if Length(FSubsTmp) = 0 then
      raise Exception.Create(_('Không nhận ra lời nói nào.'));
    if FSubsBi then
    begin
      if DetectedLang(o) = 'en' then   {noi18n}
        FSubsNote := _('Lời nói đã là tiếng Anh – không cần dòng dịch.')
      else
      begin
        // lần 2: cùng tiếng, chế độ dịch (-tr) → tiếng Anh
        if RunCapture(WhisperExe, ['-m', mdl, '-f', wav, '-l', 'auto', '-tr', '-t', IntToStr(thr), '-ml', '42',
          '-osrt', '-of', base + '_en'], o, 0) <> 0 then
          raise Exception.Create(_('whisper.cpp lỗi: ') + RightStr(Trim(o), 300));
        en := ParseSrtTexts(base + '_en.srt');
        if PairBilingual(FSubsTmp, en) = 0 then
          FSubsNote := _('whisper không trả về bản dịch tiếng Anh nào.');
      end;
    end;
  finally
    DeleteFile(wav);
    DeleteFile(base + '.srt');
    DeleteFile(base + '_en.srt');
  end;
end;

procedure TVidView.SubsDone(Ok: Boolean; const Err: string);
var
  m: string;
begin
  if not Ok then
  begin
    Fail(Err);
    Exit;
  end;
  FProj.Subs := FSubsTmp;
  Changed;
  m := Format(_('Đã tạo %d dòng phụ đề. Bấm đúp vào phụ đề trên timeline để sửa chữ.'), [Length(FProj.Subs)]);
  if FSubsNote <> '' then
    m := m + LineEnding + FSubsNote;
  Info(m);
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
  else if (FProj.Music <> '') and (AskAction(_('Bỏ nhạc nền?'), _('Bỏ nhạc nền'))) then
  begin
    FProj.Music := '';
    Changed;
  end;
end;

{ ───────── xem thử / xuất ───────── }

function TVidView.MakeArgs(const Dst: string; Small, Gpu: Boolean; Fmt: TExportFmt; FromT, Len: Double): TStringArray;
var
  ass, fontF: string;
  w, h: Integer;
begin
  ass := '';
  if (Fmt in [efMp4, efGif]) and ((Length(FProj.Texts) > 0) or (Length(FProj.Subs) > 0)) then
  begin
    OutSizeRes(FProj.Aspect, FProj.Res, Small, w, h);
    ass := TempName('.ass');
    SaveTextsAss(ass, FProj, w, h);
    ass := FilterPath(ass);
  end;
  fontF := AssetFile(ResFontBodyBold, 'Exo2-Bold.ttf');   {noi18n}
  if fontF <> '' then
    fontF := FilterPath(ExtractFileDir(fontF));
  Result := ExportArgsEx(FProj, Dst, ass, fontF, Small, Gpu, Fmt, FromT, Len);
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
  RunFF(MakeArgs(FPreview, True, False, efMp4, t, 8), Min(8, Max(0.5, ProjDur(FProj) - t)), _('Đang dựng bản xem thử 8 giây'), @PreviewDone);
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
  fn, def, e: string;
begin
  if not NeedClips then
    Exit;
  // PRO: xuất 2K / 4K (bản miễn phí tới 1080p)
  if (FProj.Res > 1080) and not ProGate(_('Xuất video 2K / 4K')) then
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
  if not AskSave(def, _('Video MP4') + '|*.mp4|' + _('Ảnh động GIF') + '|*.gif|' + _('Âm thanh MP3') + '|*.mp3', fn) then
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.mp4';
  e := LowerCase(ExtractFileExt(fn));
  if e = '.gif' then
    FFmt := efGif
  else if e = '.mp3' then
    FFmt := efMp3
  else
    FFmt := efMp4;
  FOut := fn;
  FGpuUsed := ChkGpu.Checked and (FFmt = efMp4);
  StartExport;
end;

procedure TVidView.StartExport;
begin
  RunFF(MakeArgs(FOut, False, FGpuUsed, FFmt, 0, 0), ProjDur(FProj), _('Đang xuất video'), @ExportDone);
end;

procedure TVidView.ExportDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    if FGpuUsed and not FStopping and (AskAction(_('Xuất bằng GPU không thành công (máy có thể không có card NVIDIA). Xuất lại bằng CPU?'), _('Xuất bằng CPU'))) then
    begin
      FGpuUsed := False;
      StartExport;
      Exit;
    end;
    Fail(_('Không xuất được video: ') + Err);
    Exit;
  end;
  if AskAction(_('Đã xuất: ') + FOut + LineEnding + _('Mở thư mục chứa file?'), _('Mở thư mục')) then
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
  else if (Key = VK_Z) and (Shift = [ssCtrl]) then
    UndoClick(nil)
  else if ((Key = VK_Y) and (Shift = [ssCtrl])) or ((Key = VK_Z) and (Shift = [ssCtrl, ssShift])) then
    RedoClick(nil)
  else if (Key = VK_D) and (Shift = [ssCtrl]) then
    DupClick(nil)
  else
    Result := inherited HandleKey(Key, Shift);
end;

{ ───────── hoàn tác / làm lại: chụp project (.tmkv tạm) sau mỗi thay đổi ───────── }

const
  MAX_HIST = 60;

procedure TVidView.ClearHist;
var
  i: Integer;
begin
  for i := 0 to FHist.Count - 1 do
    DeleteFile(FHist[i]);
  FHist.Clear;
  FHistPos := -1;
end;

function FileText(const FN: string): string;
var
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(FN);
      Result := sl.Text;
    except
      Result := '';
    end;
  finally
    sl.Free;
  end;
end;

procedure TVidView.Snap;
var
  fn: string;
begin
  if FRestoring then
    Exit;
  fn := TempName('.tmkv');
  if not SaveProject(fn, FProj) then
    Exit;
  // giống bản trước (chỉ đổi đầu đọc, chọn mục…) thì bỏ
  if (FHistPos >= 0) and (FileText(fn) = FileText(FHist[FHistPos])) then
  begin
    DeleteFile(fn);
    Exit;
  end;
  while FHist.Count - 1 > FHistPos do
  begin
    DeleteFile(FHist[FHist.Count - 1]);
    FHist.Delete(FHist.Count - 1);
  end;
  FHist.Add(fn);
  while FHist.Count > MAX_HIST do
  begin
    DeleteFile(FHist[0]);
    FHist.Delete(0);
  end;
  FHistPos := FHist.Count - 1;
end;

procedure TVidView.RestoreHist;
var
  p: TVidProject;
  err: string;
begin
  if not LoadProject(FHist[FHistPos], p, err) then
  begin
    Fail(err);
    Exit;
  end;
  FProj := p;
  Tl.Select(thNone, -1);
  FRestoring := True;
  try
    Changed;
  finally
    FRestoring := False;
  end;
  SyncOpts;
  TlChange(nil);
end;

procedure TVidView.UndoClick(Sender: TObject);
begin
  if FHistPos <= 0 then
  begin
    SetStatus(_('Không còn gì để hoàn tác.'));
    Exit;
  end;
  Dec(FHistPos);
  RestoreHist;
end;

procedure TVidView.RedoClick(Sender: TObject);
begin
  if FHistPos >= FHist.Count - 1 then
    Exit;
  Inc(FHistPos);
  RestoreHist;
end;

procedure TVidView.DupClick(Sender: TObject);
begin
  if Tl.SelKind <> thClip then
  begin
    Info(_('Bấm chọn một clip trên timeline trước.'));
    Exit;
  end;
  DuplicateClip(FProj, Tl.SelIdx);
  Tl.Select(thClip, Tl.SelIdx + 1);
  Changed;
  TlChange(nil);
end;

{ ảnh khung hình tại đầu đọc (clip gốc + màu / xoay / lật, chưa gồm chữ và lớp phủ), độ phân giải gốc }
procedure TVidView.FrameShotClick(Sender: TObject);
var
  i: Integer;
  st: Double;
  fn, err: string;
begin
  if not NeedClips or not FFmpegReady then
    Exit;
  i := ClipAt(FProj, Min(Tl.Head, Max(0, ProjDur(FProj) - 0.05)), st);
  if i < 0 then
    Exit;
  if not AskSave(ChangeFileExt(ExtractFileName(FProj.Clips[i].Src), '') + '_' +
    StringReplace(TimeStr(Tl.Head), ':', '-', [rfReplaceAll]) + '.png', 'PNG|*.png|JPEG|*.jpg', fn) then   {noi18n}
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.png';
  Screen.Cursor := crHourGlass;
  try
    if GrabFrame(FProj.Clips[i].Src, st, ClipVf(FProj.Clips[i]), 0, 0, fn, err) then   // 0, 0 = đúng độ phân giải gốc (trước đây phóng lên 8K)
      SetStatus(_('Đã lưu khung hình: ') + fn)
    else
      Fail(_('Không lưu được khung hình: ') + err);
  finally
    Screen.Cursor := crDefault;
  end;
end;

{ ───────── công cụ video: chống rung, bỏ khoảng lặng, ảnh tổng hợp, ảnh bìa, lưu SRT ───────── }

var
  GVidStab: Integer = 0;   // ffmpeg có vidstabdetect / vidstabtransform: 0 chưa hỏi, 1 có, 2 không

function HasVidStab: Boolean;
var
  o: string;
begin
  if GVidStab = 0 then
  begin
    GVidStab := 2;
    if (FFmpegExe <> '') and (RunCapture(FFmpegExe, ['-hide_banner', '-filters'], o, 20000) = 0) and
      (Pos('vidstabdetect', o) > 0) and (Pos('vidstabtransform', o) > 0) then   {noi18n}
      GVidStab := 1;
  end;
  Result := GVidStab = 1;
end;

{ băm ngắn (FNV-1a) – tên file bản chống rung riêng cho từng file gốc }
function ShortHash(const S: string): string;
var
  h: Cardinal;
  i: Integer;
begin
  h := 2166136261;
  for i := 1 to Length(S) do
    h := (h xor Ord(S[i])) * 16777619;
  Result := LowerCase(IntToHex(h, 8));
end;

{ giữ thư mục bộ nhớ đệm (bản chống rung, kết quả nhận dạng) dưới MaxBytes: xoá file cũ nhất trước, trừ các file trong Keep
  (project đang mở còn dùng). Project cũ trỏ tới bản chống rung đã xoá thì khi mở tự về file gốc (LoadProject) }
procedure PruneCache(const Dir: string; MaxBytes: Int64; const Keep: array of string);
var
  sr: TSearchRec;
  names: TStringList;
  total: Int64;
  i, k: Integer;
  keepIt: Boolean;
  d: string;
begin
  d := IncludeTrailingPathDelimiter(Dir);
  names := TStringList.Create;
  try
    total := 0;
    if FindFirst(d + '*', faAnyFile, sr) = 0 then
    try
      repeat
        if (sr.Attr and faDirectory) <> 0 then
          Continue;
        // khoá sắp xếp: giờ sửa (cũ trước) – dạng chuỗi số cùng độ dài
        names.AddObject(Format('%.16d|%s', [Int64(sr.Time), sr.Name]), TObject(PtrInt(sr.Size)));
        Inc(total, sr.Size);
      until FindNext(sr) <> 0;
    finally
      FindClose(sr);
    end;
    if total <= MaxBytes then
      Exit;
    names.Sort;
    for i := 0 to names.Count - 1 do
    begin
      if total <= MaxBytes then
        Break;
      d := IncludeTrailingPathDelimiter(Dir) + Copy(names[i], Pos('|', names[i]) + 1, MaxInt);
      keepIt := False;
      for k := 0 to High(Keep) do
        if SameFileName(Keep[k], d) then
          keepIt := True;
      if keepIt then
        Continue;
      if DeleteFile(d) then
        Dec(total, PtrInt(names.Objects[i]));
    end;
  finally
    names.Free;
  end;
end;

type
  { nút tự vẽ không có ModalResult – Tag của nút là kết quả }
  TDlgClick = class
    procedure Click(Sender: TObject);
  end;

procedure TDlgClick.Click(Sender: TObject);
begin
  GetParentForm(TControl(Sender)).ModalResult := TControl(Sender).Tag;
end;

{ hộp thoại Bỏ khoảng lặng – ngưỡng, khoảng lặng ngắn nhất, chừa lại, tiếng đệm }
function AskSilence(var Db, MinS, Pad: Double; var Fill: Boolean; var Words: string): Boolean;
var
  f: TForm;
  y, lw, ex, i: Integer;
  caps: array[0..2] of string;
  eDb, eMin, ePad, eWords: TEdit;
  chk: TCheckBox;
  note: TLabel;
  bOk, bCancel: TTmkButton;
  dc: TDlgClick;

  function Row(const Cap, Val: string): TEdit;
  var
    l: TLabel;
  begin
    l := TLabel.Create(f);
    l.Parent := f;
    l.ShowAccelChar := False;
    l.Caption := Cap;
    l.Font.Color := ClrText;
    l.SetBounds(S(20), y + S(4), lw, S(22));
    Result := TEdit.Create(f);
    Result.Parent := f;
    Result.Text := Val;
    Result.SetBounds(ex, y, S(100), S(28));
    Inc(y, S(38));
  end;

  function Num(E: TEdit; Def, Lo, Hi: Double): Double;
  begin
    Result := EnsureRange(StrToFloatDef(StringReplace(Trim(E.Text), ',', '.', []), Def, DotFS), Lo, Hi);
  end;

begin
  Result := False;
  dc := TDlgClick.Create;
  f := TForm.CreateNew(nil);
  try
    f.Caption := _('Bỏ khoảng lặng') + ' – ' + AppName;
    f.BorderStyle := bsDialog;
    f.Position := poOwnerFormCenter;
    f.Color := clWhite;
    f.Font.Name := UIFontBody;
    f.Font.Size := FS(10);
    caps[0] := _('Ngưỡng im lặng (dB – càng âm càng ít bị coi là lặng)');
    caps[1] := _('Chỉ bỏ khoảng lặng dài từ (giây)');
    caps[2] := _('Chừa lại mỗi bên (giây)');
    // chữ dịch / cỡ chữ lớn: đo chữ để ô nhập không đè lên nhãn
    f.HandleNeeded;
    f.Canvas.Font.Assign(f.Font);
    lw := 0;
    for i := 0 to High(caps) do
      lw := Max(lw, f.Canvas.TextWidth(caps[i]));
    lw := lw + S(8);
    ex := S(20) + lw + S(12);
    f.ClientWidth := Max(S(480), ex + S(100) + S(20));
    y := S(18);
    eDb := Row(caps[0], FormatFloat('0', Db));
    eMin := Row(caps[1], FormatFloat('0.0#', MinS));
    ePad := Row(caps[2], FormatFloat('0.0#', Pad));
    Inc(y, S(4));
    chk := TCheckBox.Create(f);
    chk.Parent := f;
    chk.Caption := _('Bỏ cả tiếng đệm (ờ, à, ừm…)');
    chk.Checked := Fill;
    chk.SetBounds(S(20), y, f.ClientWidth - S(40), S(26));
    Inc(y, S(30));
    note := TLabel.Create(f);
    note.Parent := f;
    note.ShowAccelChar := False;
    note.AutoSize := False;
    note.WordWrap := True;
    note.Font.Color := ClrMuted;
    note.Caption := _('Nhận dạng giọng nói bằng whisper.cpp ngay trên máy. Các tiếng đệm cần bỏ, ngăn cách bằng dấu phẩy:');
    note.SetBounds(S(20), y, f.ClientWidth - S(40), S(40));
    Inc(y, S(44));
    eWords := TEdit.Create(f);
    eWords.Parent := f;
    eWords.Text := Words;
    eWords.SetBounds(S(20), y, f.ClientWidth - S(40), S(28));
    Inc(y, S(46));
    bCancel := TTmkButton.Create(f);
    bCancel.Parent := f;
    bCancel.Kind := bkLight;
    bCancel.Caption := _('Hủy');
    bCancel.Height := S(36);
    bCancel.FitWidth;
    bCancel.Tag := mrCancel;
    bCancel.OnClick := @dc.Click;
    bCancel.SetBounds(f.ClientWidth - S(20) - bCancel.Width, y, bCancel.Width, S(36));
    bOk := TTmkButton.Create(f);
    bOk.Parent := f;
    bOk.Kind := bkPrimary;
    bOk.Caption := _('Bỏ khoảng lặng');
    bOk.Icon := 'scissors';
    bOk.Height := S(36);
    bOk.FitWidth;
    bOk.Tag := mrOk;
    bOk.OnClick := @dc.Click;
    bOk.SetBounds(bCancel.Left - S(10) - bOk.Width, y, bOk.Width, S(36));
    f.ClientHeight := y + S(36) + S(18);
    if f.ShowModal <> mrOk then
      Exit;
    Db := Num(eDb, -35, -90, -5);
    MinS := Num(eMin, 0.6, 0.1, 30);
    Pad := Num(ePad, 0.15, 0, 2);
    Fill := chk.Checked;
    Words := Trim(eWords.Text);
    Result := True;
  finally
    f.Free;
    dc.Free;
  end;
end;

{ clip để chạy công cụ: clip đang chọn, không thì clip tại đầu đọc; phải là video (ảnh không chống rung / không có tiếng) }
function TVidView.ToolClip(NeedAudio: Boolean): Integer;
var
  st: Double;
begin
  Result := -1;
  if not NeedClips then
    Exit;
  if (Tl.SelKind = thClip) and (Tl.SelIdx >= 0) and (Tl.SelIdx <= High(FProj.Clips)) then
    Result := Tl.SelIdx
  else
    Result := ClipAt(FProj, Min(Tl.Head, Max(0, ProjDur(FProj) - 0.05)), st);
  if Result < 0 then
  begin
    Info(_('Bấm chọn một clip trên timeline trước.'));
    Exit;
  end;
  if FProj.Clips[Result].IsImage then
  begin
    Info(_('Clip đang chọn là ảnh – công cụ này dùng cho clip video.'));
    Exit(-1);
  end;
  if NeedAudio and not FProj.Clips[Result].HasAudio then
  begin
    Info(_('Clip đang chọn không có tiếng.'));
    Exit(-1);
  end;
end;

procedure TVidView.ToolsClick(Sender: TObject);
var
  p: TPoint;
begin
  p := FToolsBtn.ClientToScreen(Point(0, FToolsBtn.Height + S(2)));
  ShowTools(p.X, p.Y);
end;

procedure TVidView.TlContext(Sender: TObject);
begin
  ShowTools(Mouse.CursorPos.X, Mouse.CursorPos.Y);
end;

procedure TVidView.ShowTools(X, Y: Integer);
const
  CAP_N = 11;
var
  caps: array[0..CAP_N - 1] of string;
  i: Integer;
  mi: TMenuItem;
  stab: Boolean;
begin
  if Busy then
    Exit;
  if FToolsMenu = nil then
  begin
    caps[0] := _('Chống rung clip');
    caps[1] := _('Bỏ chống rung (về file gốc)');
    caps[2] := '-';
    caps[3] := _('Bỏ khoảng lặng, tiếng đệm…');
    caps[4] := _('Sửa bằng bản chữ…');
    caps[5] := '-';
    caps[6] := _('Ảnh tổng hợp khung hình…');
    caps[7] := _('Gợi ý ảnh bìa (3 ảnh)');
    caps[8] := '-';
    caps[9] := _('Lưu phụ đề .srt…');
    caps[10] := _('Phụ đề tự động…');
    FToolsMenu := TTmkPopup.Create(Self);
    for i := 0 to CAP_N - 1 do
    begin
      mi := TMenuItem.Create(FToolsMenu);
      mi.Caption := caps[i];
      mi.Tag := i;
      if caps[i] <> '-' then
        mi.OnClick := @ToolItem;
      FToolsMenu.Items.Add(mi);
    end;
    FToolsMenu.SetIcons(['move', 'rotate-ccw', '', 'scissors', 'text-cursor-input', '', 'layout-grid', 'image-plus', '',
      'file-text', 'wand-sparkles']);
  end;
  stab := (Tl.SelKind = thClip) and (Tl.SelIdx >= 0) and (Tl.SelIdx <= High(FProj.Clips)) and
    (FProj.Clips[Tl.SelIdx].OrigSrc <> '');
  FToolsMenu.Items[1].Visible := stab;
  FToolsMenu.PopUp(X, Y);
end;

procedure TVidView.ToolItem(Sender: TObject);
begin
  if Busy then
    Exit;
  case TMenuItem(Sender).Tag of
    0: StabClick;
    1: UnstabClick;
    3: SilClick;
    4: TrClick;
    6: SheetClick;
    7: CoverClick;
    9: SaveSrtClick;
    10: SubsClick(nil);
  end;
end;

{ ───── chống rung ───── }

procedure TVidView.StabClick;
begin
  if ToolClip(False) < 0 then
    Exit;
  NeedFF(@StabStart);
end;

procedure TVidView.StabStart(Sender: TObject);
var
  i: Integer;
  c: TVidClip;
  a, b, dur: Double;
  dir: string;
  m: TMediaInfo;
begin
  i := ToolClip(False);
  if i < 0 then
    Exit;
  c := FProj.Clips[i];
  // luôn làm từ file gốc (clip đã chống rung thì làm lại từ đầu)
  if c.OrigSrc <> '' then
    RevertStab(c);
  if not FileExists(c.Src) then
  begin
    Fail(_('Không tìm thấy file:') + ' ' + c.Src);
    Exit;
  end;
  dur := c.SrcDur;
  if dur <= 0 then
  begin
    m := Probe(c.Src);
    dur := m.Duration;
  end;
  // file ≤ 3 phút: làm cả file (kéo dài clip về sau vẫn có hình chống rung); dài hơn: đoạn dùng + 10 giây mỗi bên
  StabRange(c.InT, c.OutT, dur, a, b);
  FStabSrc := c.Src;
  FStabFrom := a;
  FStabLen := Max(0.5, b - a);
  dir := DataDir + 'stab' + PathDelim;
  ForceDirectories(dir);
  FStabOut := dir + ChangeFileExt(ExtractFileName(c.Src), '') + Format('_stab_%s_%d_%d.mp4',   {noi18n}
    [ShortHash(c.Src + '|' + IntToStr(FileAge(c.Src))), Round(FStabFrom * 10), Round(FStabLen * 10)]);
  FStabTrf := '';
  // đã làm đoạn này rồi → dùng lại
  if FileSizeOf(FStabOut) > 1024 then
  begin
    StabDone(True, '');
    Exit;
  end;
  if HasVidStab then
  begin
    FStabTrf := TempName('.trf');
    RunFF(['-ss', FNum(FStabFrom), '-t', FNum(FStabLen), '-i', FStabSrc, '-vf',
      'vidstabdetect=shakiness=5:accuracy=15:result=' + FilterPath(FStabTrf), '-an', '-f', 'null', '-'],   {noi18n}
      FStabLen, _('Chống rung – bước 1/2: dò độ rung'), @StabDetectDone);
  end
  else
    // ffmpeg không có vidstab → bộ lọc deshake (một bước, kém hơn)
    RunFF(['-ss', FNum(FStabFrom), '-t', FNum(FStabLen), '-i', FStabSrc, '-vf', 'deshake,unsharp=5:5:0.8:3:3:0.4',   {noi18n}
      '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '18', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k',
      '-movflags', '+faststart', FStabOut], FStabLen, _('Đang chống rung'), @StabDone);
end;

procedure TVidView.StabDetectDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    DeleteFile(FStabTrf);
    Fail(_('Không chống rung được: ') + Err);
    Exit;
  end;
  RunFF(['-ss', FNum(FStabFrom), '-t', FNum(FStabLen), '-i', FStabSrc, '-vf',
    'vidstabtransform=input=' + FilterPath(FStabTrf) + ':smoothing=15:zoom=0:optzoom=1,unsharp=5:5:0.8:3:3:0.4',   {noi18n}
    '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '18', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k',
    '-movflags', '+faststart', FStabOut], FStabLen, _('Chống rung – bước 2/2: làm mượt hình'), @StabDone);
end;

procedure TVidView.StabDone(Ok: Boolean; const Err: string);
var
  keep: array of string;
  i, n: Integer;
  m: TMediaInfo;
  c: TVidClip;
begin
  if FStabTrf <> '' then
    DeleteFile(FStabTrf);
  FStabTrf := '';
  if not Ok then
  begin
    Fail(_('Không chống rung được: ') + Err);
    Exit;
  end;
  m := Probe(FStabOut);
  if not m.Ok or (m.Duration <= 0) then
  begin
    DeleteFile(FStabOut);
    Fail(_('Không chống rung được: ') + FStabOut);
    Exit;
  end;
  // mọi clip của file gốc nằm trọn trong đoạn đã làm (kể cả clip tách ra trong lúc chờ) → dùng bản chống rung
  n := 0;
  for i := 0 to High(FProj.Clips) do
  begin
    c := FProj.Clips[i];
    if c.IsImage then
      Continue;
    if c.OrigSrc <> '' then
      RevertStab(c);
    if (c.Src = FStabSrc) and (c.InT >= FStabFrom - 0.01) and (c.OutT <= FStabFrom + FStabLen + 0.01) then
    begin
      ApplyStab(c, FStabOut, FStabFrom, m.Duration);
      FProj.Clips[i] := c;
      Inc(n);
    end;
  end;
  if n = 0 then
  begin
    Info(_('Clip đã đổi trong lúc chống rung – chọn clip rồi làm lại.'));
    Exit;
  end;
  Changed;
  SyncOpts;
  // bản chống rung cũ: giữ thư mục dưới 2 GB (trừ file project đang dùng)
  SetLength(keep, Length(FProj.Clips));
  for i := 0 to High(FProj.Clips) do
    keep[i] := FProj.Clips[i].Src;
  PruneCache(DataDir + 'stab', Int64(2048) * 1024 * 1024, keep);   {noi18n}
  if GVidStab = 1 then
    Info(Format(_('Đã chống rung %d clip. Bỏ chống rung: chuột phải vào clip › Bỏ chống rung.'), [n]))
  else
    Info(Format(_('Đã chống rung %d clip (bộ lọc deshake – bản ffmpeg này không có vidstab).'), [n]));
end;

procedure TVidView.UnstabClick;
begin
  if (Tl.SelKind <> thClip) or (Tl.SelIdx < 0) or (Tl.SelIdx > High(FProj.Clips)) or
    (FProj.Clips[Tl.SelIdx].OrigSrc = '') then
    Exit;
  RevertStab(FProj.Clips[Tl.SelIdx]);
  Changed;
  SyncOpts;
  SetStatus(_('Đã bỏ chống rung – clip dùng lại file gốc.'));
end;

{ ───── bỏ khoảng lặng / tiếng đệm ───── }

procedure TVidView.SilClick;
var
  i: Integer;
begin
  i := ToolClip(True);
  if i < 0 then
    Exit;
  if not AskSilence(FSilDb, FSilMin, FSilPad, FSilFill, FSilWords) then
    Exit;
  NeedFF(@SilAfterFF);
end;

procedure TVidView.SilAfterFF(Sender: TObject);
begin
  if FSilFill then
    NeedWhisper(@SilStart)
  else
    SilStart(nil);
end;

procedure TVidView.SilStart(Sender: TObject);
var
  i: Integer;
begin
  i := ToolClip(True);
  if i < 0 then
    Exit;
  FSilIdx := i;
  FSilSrc := FProj.Clips[i].Src;
  FSilIn := FProj.Clips[i].InT;
  FSilOut := FProj.Clips[i].OutT;
  FSilRemoves := nil;
  FSilNote := '';
  if FSilFill then
    RunWork(@SilWork, _('Đang tìm khoảng lặng và tiếng đệm (nhận dạng giọng nói)'), @SilDone)
  else
    RunWork(@SilWork, _('Đang tìm khoảng lặng'), @SilDone);
end;

{ nhận dạng từng từ (whisper.cpp -ml 1 -sow, gợi ý để giữ tiếng đệm) đoạn InT..InT+Len của Src – thời gian từ tính từ
  InT (giây trong file). Chạy trong luồng nền; lỗi → ngoại lệ; False = người dùng đã dừng }
function WhisperWords(const Src: string; InT, Len: Double; out Words: TAsrWords): Boolean;
var
  o, base, wav, err, mdl, cache: string;
  thr: Integer;
begin
  Words := nil;
  Result := False;
  mdl := WhisperModelPath(Max(0, WhisperModelAny));
  // đã nhận dạng đúng đoạn này của đúng file (chưa sửa) bằng cùng mô hình → dùng lại (bỏ khoảng lặng / tiếng đệm rồi Sửa
  // bằng bản chữ cùng một clip không phải chạy whisper hai lần)
  cache := DataDir + 'asr' + PathDelim + ShortHash(Src + '|' + IntToStr(FileAge(Src)) + '|' + FNum(InT) + '|' + FNum(Len) +   {noi18n}
    '|' + mdl) + '.json';   {noi18n}
  if FileSizeOf(cache) > 0 then
  begin
    Words := AsrFromWhisperJson(cache);
    if Length(Words) > 0 then
      Exit(True);
  end;
  base := TempName('');
  wav := base + '.wav';
  try
    if not FFRun(['-ss', FNum(InT), '-t', FNum(Len), '-i', Src, '-vn', '-ac', '1', '-ar', '16000',
      '-c:a', 'pcm_s16le', wav], err) then
    begin
      if CaptureCancelled then
        Exit;
      raise Exception.Create(_('Không tách được tiếng: ') + err);
    end;
    thr := Max(2, Min(8, TThread.ProcessorCount));
    if RunCapture(WhisperExe, ['-m', mdl, '-f', wav, '-l', 'auto', '-t', IntToStr(thr), '-ml', '1', '-sow',
      '--prompt', 'Ờ, ừm, à, ừ… uh, um, hmm.', '-oj', '-of', base], o, 0) <> 0 then   {noi18n}
    begin
      if CaptureCancelled then
        Exit;
      raise Exception.Create(_('whisper.cpp lỗi: ') + RightStr(Trim(o), 300));
    end;
    Words := AsrFromWhisperJson(base + '.json');
    Result := not CaptureCancelled;
    if Result and (Length(Words) > 0) and ForceDirectories(ExtractFileDir(cache)) and RenameFile(base + '.json', cache) then
      PruneCache(ExtractFileDir(cache), 64 * 1024 * 1024, [cache]);
  finally
    DeleteFile(wav);
    DeleteFile(base + '.json');
  end;
end;

{ số đoạn bỏ = các khe giữa phần giữ lại (kể cả đầu / cuối clip); Kept = tổng phần giữ lại (giây trong file) }
function CountCuts(InT, OutT: Double; const Parts: TTimeRanges; out Kept: Double): Integer;
var
  i: Integer;
  lastB: Double;
begin
  Result := 0;
  Kept := 0;
  lastB := InT;
  for i := 0 to High(Parts) do
  begin
    if Parts[i].A - lastB > 0.001 then
      Inc(Result);
    Kept := Kept + Parts[i].B - Parts[i].A;
    lastB := Parts[i].B;
  end;
  if OutT - lastB > 0.001 then
    Inc(Result);
end;

{ clip có thể đã bị dời chỗ trong lúc chạy công cụ → tìm lại theo file + đoạn; PrefIdx = chỉ số lúc bắt đầu (nhân bản clip
  thì có nhiều clip giống hệt – ưu tiên clip ở đúng chỗ cũ, không thì clip giống gần chỗ cũ nhất) }
function TVidView.FindToolClip(const Src: string; InT, OutT: Double; PrefIdx: Integer): Integer;

  function Match(I: Integer): Boolean;
  begin
    Result := (I >= 0) and (I <= High(FProj.Clips)) and (FProj.Clips[I].Src = Src) and
      SameValue(FProj.Clips[I].InT, InT, 0.001) and SameValue(FProj.Clips[I].OutT, OutT, 0.001);
  end;

var
  i: Integer;
begin
  Result := -1;
  for i := 0 to High(FProj.Clips) do
    if Match(i) and ((Result < 0) or (Abs(i - PrefIdx) < Abs(Result - PrefIdx))) then
      Result := i;
end;

{ thay clip Idx bằng các phần giữ lại + dời chữ / phụ đề / lớp phủ / âm thanh phía sau theo phần đã cắt – một bước
  hoàn tác cho tất cả. Trả về số mục đã dời / sửa / xoá }
function TVidView.CutClip(Idx: Integer; const Parts: TTimeRanges): Integer;
begin
  // ánh xạ timeline cũ → mới tính từ vị trí clip trước / sau khi thay (đúng cả khi chuyển cảnh ngắn lại)
  Result := ReplaceClipPartsShift(FProj, Idx, Parts);
  Tl.Select(thClip, Idx);
  Changed;
  TlChange(nil);
end;

procedure TVidView.SilWork;
var
  o: string;
  len: Double;
  sil, rem: TTimeRanges;
  ws: TAsrWords;
  pats: TStringList;
  toks: array of string;
  i, j, k, n: Integer;
  ok: Boolean;

  procedure AddRem(A, B: Double);
  begin
    if B <= A then
      Exit;
    SetLength(rem, Length(rem) + 1);
    rem[High(rem)].A := A;
    rem[High(rem)].B := B;
  end;

begin
  len := FSilOut - FSilIn;
  rem := nil;
  if RunCapture(FFmpegExe, ['-hide_banner', '-nostdin', '-nostats', '-ss', FNum(FSilIn), '-t', FNum(len), '-i', FSilSrc,
    '-vn', '-af', 'silencedetect=noise=' + FNum(FSilDb) + 'dB:d=' + FNum(FSilMin), '-f', 'null', '-'], o, 0) <> 0 then   {noi18n}
  begin
    if CaptureCancelled then
      Exit;
    raise Exception.Create(_('Không đọc được tiếng của clip: ') + RightStr(Trim(o), 300));
  end;
  // khoảng lặng (giây trong đoạn) → bỏ phần giữa, chừa lại FSilPad mỗi bên
  sil := ParseSilences(o, len);
  for i := 0 to High(sil) do
    AddRem(FSilIn + sil[i].A + IfThen(sil[i].A <= 0.01, 0, FSilPad),
      FSilIn + sil[i].B - IfThen(sil[i].B >= len - 0.01, 0, FSilPad));
  // tiếng đệm: whisper từng từ (-ml 1 -sow), gợi ý (--prompt) để whisper giữ lại tiếng đệm thay vì bỏ qua
  if FSilFill and (FSilWords <> '') and not CaptureCancelled then
  begin
    pats := TStringList.Create;
    try
      if not WhisperWords(FSilSrc, FSilIn, len, ws) then
        Exit;
      pats.Delimiter := ',';
      pats.StrictDelimiter := True;
      pats.DelimitedText := FSilWords;
      n := 0;
      for k := 0 to pats.Count - 1 do
      begin
        // mẫu nhiều tiếng ("ừ m") → khớp các từ liền nhau
        toks := SplitString(Trim(pats[k]), ' ');
        j := 0;
        for i := 0 to High(toks) do
          if NormWord(toks[i], False) <> '' then
          begin
            toks[j] := NormWord(toks[i], False);
            Inc(j);
          end;
        SetLength(toks, j);
        if j = 0 then
          Continue;
        for i := 0 to Length(ws) - j do
        begin
          ok := True;
          for j := 0 to High(toks) do
            if NormWord(ws[i + j].Text, False) <> toks[j] then
            begin
              ok := False;
              Break;
            end;
          if ok then
          begin
            AddRem(FSilIn + ws[i].T0 - 0.03, FSilIn + ws[i + High(toks)].T1 + 0.03);
            Inc(n);
          end;
        end;
      end;
      if n > 0 then
        FSilNote := Format(_('Trong đó có %d tiếng đệm.'), [n])
      else
        FSilNote := _('whisper không nghe ra tiếng đệm nào trong danh sách.');
    finally
      pats.Free;
    end;
  end;
  FSilRemoves := rem;
end;

procedure TVidView.SilDone(Ok: Boolean; const Err: string);
var
  idx, n, moved: Integer;
  parts: TTimeRanges;
  kept, cut: Double;
begin
  if not Ok then
  begin
    Fail(Err);
    Exit;
  end;
  // clip có thể đã bị dời chỗ trong lúc chờ → tìm lại theo file + đoạn
  idx := FindToolClip(FSilSrc, FSilIn, FSilOut, FSilIdx);
  if idx < 0 then
  begin
    Info(_('Clip đã đổi trong lúc tìm khoảng lặng – chọn clip rồi làm lại.'));
    Exit;
  end;
  parts := KeepParts(FSilIn, FSilOut, FSilRemoves, 0.1);
  if Length(parts) = 0 then
  begin
    Info(_('Cả clip đều im lặng ở ngưỡng này – không bỏ gì. Thử ngưỡng âm hơn (VD −45 dB).'));
    Exit;
  end;
  n := CountCuts(FSilIn, FSilOut, parts, kept);
  if n = 0 then
  begin
    Info(_('Không thấy khoảng lặng nào đủ dài trong clip.') + IfThen(FSilNote <> '', LineEnding + FSilNote, ''));
    Exit;
  end;
  cut := (FSilOut - FSilIn - kept) / Max(0.01, FProj.Clips[idx].Speed);
  moved := CutClip(idx, parts);
  Info(Format(_('Đã bỏ %d đoạn, ngắn đi %s giây. Hoàn tác: Ctrl+Z.'), [n, FormatFloat('0.0', cut)]) +
    IfThen(moved > 0, LineEnding + _('Chữ, phụ đề, lớp phủ phía sau đã dời theo.'), '') +
    IfThen(FSilNote <> '', LineEnding + FSilNote, ''));
end;

{ ───── sửa bằng bản chữ ───── }

type
  { bản chữ dạng "thẻ" từng từ, tự xuống dòng; bấm = đánh dấu bỏ / giữ, kéo = cả dải, bấm đúp = nghe thử }
  TWordFlow = class(TCustomControl)
  private
    FRects: array of TRect;
    FLineFirst: array of Integer;   // mục đầu mỗi dòng (vẽ mốc thời gian bên trái)
    FAnchor, FLast, FHot: Integer;
    FSnapCut: array of Boolean;
    FVal, FDragging: Boolean;
    FChipH, FGapX, FGapY, FTimeW: Integer;
    FTop, FContentH: Integer;       // cuộn tự làm: bản chữ dài (hàng nghìn từ) cao hơn giới hạn 32767 px của control
    function HitAt(X, Y: Integer; Nearest: Boolean): Integer;
    procedure ApplyRange(J: Integer);
    procedure SbChange(Sender: TObject);
  protected
    procedure Paint; override;
    procedure Resize; override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure DblClick; override;
  public
    Items: TCutItems;
    PlayIdx: Integer;
    OnToggle, OnPlay: TNotifyEvent;
    Sb: TScrollBar;                 // thanh cuộn dọc đặt cạnh (hộp thoại tạo)
    constructor Create(AOwner: TComponent); override;
    function ItemCaption(I: Integer): string;
    { xếp các thẻ trong bề rộng W, trả về chiều cao cần (toàn bộ nội dung) }
    function Layout(W: Integer): Integer;
    { cuộn tới V (px nội dung), giới hạn trong phần nội dung; cập nhật thanh cuộn }
    procedure SetTop(V: Integer);
  end;

  { hộp thoại Sửa bằng bản chữ (tGKIT mục 7: đầu S(60) · nội dung cuộn · chân cố định, nút chính bên phải, Esc đóng) }
  TTranscriptDlg = class(TForm)
  private
    procedure KeyDn(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FootResize(Sender: TObject);
    procedure BodyResize(Sender: TObject);
    procedure BtnClick(Sender: TObject);
    procedure ClearClick(Sender: TObject);
    procedure GapsClick(Sender: TObject);
    procedure FlowToggle(Sender: TObject);
    procedure FlowPlay(Sender: TObject);
  public
    Hd: TTmkHeader;
    TopPnl: TPanel;
    Body: TPanel;
    Flow: TWordFlow;
    FlowSb: TScrollBar;
    Foot: TPanel;
    OkBtn, CancelBtn, ClearBtn: TTmkButton;
    ChkGaps: TCheckBox;
    LblHelp, LblSum: TLabel;
    Src: string;
    InT, OutT, Speed: Double;
    constructor CreateDlg(AOwner: TComponent);
    function Removes: TTimeRanges;
    procedure Refresh;
  end;

{ dời mọi đoạn thêm D giây }
function ShiftRanges(const R: TTimeRanges; D: Double): TTimeRanges;
var
  i: Integer;
begin
  Result := Copy(R);
  for i := 0 to High(Result) do
  begin
    Result[i].A := Result[i].A + D;
    Result[i].B := Result[i].B + D;
  end;
end;

{ chiều cao chữ T xuống dòng trong bề rộng W (đo bằng Canvas – nhãn chưa hiện thì AutoSize chưa tính được) }
function WrapHVid(F: TFont; const T: string; W: Integer): Integer;
var
  b: TBitmap;
  words: TStringArray;
  ln, cand: string;
  i, lines: Integer;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Assign(F);
    words := T.Split([' ']);
    lines := 1;
    ln := '';
    for i := 0 to High(words) do
    begin
      if ln = '' then
        cand := words[i]
      else
        cand := ln + ' ' + words[i];
      if (ln <> '') and (b.Canvas.TextWidth(cand) > W) then
      begin
        Inc(lines);
        ln := words[i];
      end
      else
        ln := cand;
    end;
    Result := lines * b.Canvas.TextHeight('Ág') + S(2);   {noi18n}
  finally
    b.Free;
  end;
end;

const
  TR_PAD = 0.05;       // chừa thêm mỗi bên từ bị bỏ (hơi đầu / cuối từ)
  TR_BREATH = 0.15;    // khoảng lặng bị bỏ: chừa lại mỗi bên cho tự nhiên
  TR_MERGE = 0.15;     // hai đoạn bỏ cách nhau dưới mức này thì nối
  TR_GAP = 1.0;        // khoảng lặng dài từ mức này mới hiện thành một thẻ

constructor TWordFlow.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Color := clWhite;
  FHot := -1;
  FAnchor := -1;
  PlayIdx := -1;
  DoubleBuffered := True;
end;

function TWordFlow.ItemCaption(I: Integer): string;
begin
  if Items[I].Gap then
    Result := Format(_('lặng %s giây'), [FormatFloat('0.0', Items[I].B - Items[I].A)])
  else
    Result := Items[I].Text;
end;

function TWordFlow.Layout(W: Integer): Integer;
var
  i, x, y, tw: Integer;
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font.Assign(Font);
    FChipH := b.Canvas.TextHeight('Ág') + S(8);   {noi18n}
    FTimeW := b.Canvas.TextWidth('00:00') + S(14);   {noi18n}
    FGapX := S(4);
    FGapY := S(6);
    SetLength(FRects, Length(Items));
    FLineFirst := nil;
    x := MaxInt;
    y := S(8) - FChipH - FGapY;
    for i := 0 to High(Items) do
    begin
      tw := b.Canvas.TextWidth(ItemCaption(i)) + S(12);
      if (x > FTimeW) and (x + tw > W - S(8)) then
      begin
        x := FTimeW;
        Inc(y, FChipH + FGapY);
        SetLength(FLineFirst, Length(FLineFirst) + 1);
        FLineFirst[High(FLineFirst)] := i;
      end;
      FRects[i] := Rect(x, y, x + tw, y + FChipH);
      Inc(x, tw + FGapX);
    end;
    Result := Max(S(40), y + FChipH + S(12));
    FContentH := Result;
  finally
    b.Free;
  end;
  SetTop(FTop);
end;

procedure TWordFlow.SetTop(V: Integer);
var
  mx: Integer;
begin
  mx := Max(0, FContentH - ClientHeight);
  V := EnsureRange(V, 0, mx);
  if Sb <> nil then
  begin
    Sb.OnChange := nil;
    Sb.Min := 0;
    Sb.Max := Max(1, FContentH);
    Sb.PageSize := Max(1, Min(ClientHeight, FContentH));
    Sb.SmallChange := FChipH + FGapY;
    Sb.LargeChange := Max(S(24), ClientHeight - S(24));
    Sb.Position := V;
    Sb.Enabled := mx > 0;
    Sb.OnChange := @SbChange;
  end;
  if V <> FTop then
  begin
    FTop := V;
    Invalidate;
  end;
end;

procedure TWordFlow.SbChange(Sender: TObject);
begin
  SetTop(Sb.Position);
end;

procedure TWordFlow.Resize;
begin
  inherited Resize;
  if ClientWidth > S(40) then
    Layout(ClientWidth);
  Invalidate;
end;

function TWordFlow.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
begin
  SetTop(FTop - WheelDelta * (FChipH + FGapY) * 3 div 120);
  Result := True;
end;

procedure TWordFlow.Paint;
var
  cv: TCanvas;
  i, ty: Integer;
  r: TRect;
  t: Double;
begin
  cv := Canvas;
  cv.Brush.Color := clWhite;
  cv.FillRect(ClientRect);
  cv.Font.Assign(Font);
  for i := 0 to High(FLineFirst) do
  begin
    r := FRects[FLineFirst[i]];
    OffsetRect(r, 0, -FTop);
    if (r.Bottom < 0) or (r.Top > ClientHeight) then
      Continue;
    t := Items[FLineFirst[i]].A;
    cv.Font.Color := ClrMuted;
    cv.Brush.Style := bsClear;
    cv.TextOut(S(4), r.Top + (FChipH - cv.TextHeight('0')) div 2, Format('%d:%.2d', [Trunc(t) div 60, Trunc(t) mod 60]));   {noi18n}
  end;
  for i := 0 to High(Items) do
  begin
    r := FRects[i];
    OffsetRect(r, 0, -FTop);
    if (r.Bottom < 0) or (r.Top > ClientHeight) then
      Continue;
    cv.Brush.Style := bsSolid;
    if Items[i].Cut then
    begin
      cv.Brush.Color := HexToColor('#FEE2E2');   {noi18n}
      cv.Pen.Color := HexToColor('#FCA5A5');   {noi18n}
    end
    else if Items[i].Gap then
    begin
      cv.Brush.Color := clWhite;
      cv.Pen.Color := ClrLine;
    end
    else
    begin
      cv.Brush.Color := ClrSoft;
      cv.Pen.Color := ClrSoft;
    end;
    if i = FHot then
      cv.Pen.Color := ClrPrimary;
    cv.RoundRect(r.Left, r.Top, r.Right, r.Bottom, S(8), S(8));
    cv.Brush.Style := bsClear;
    if Items[i].Cut then
      cv.Font.Color := ClrDanger
    else if Items[i].Gap then
      cv.Font.Color := ClrMuted
    else
      cv.Font.Color := ClrText;
    ty := r.Top + (FChipH - cv.TextHeight('Ág')) div 2;   {noi18n}
    cv.TextOut(r.Left + S(6), ty, ItemCaption(i));
    if Items[i].Cut then
    begin
      // gạch ngang tự vẽ (fsStrikeOut không chắc có trên mọi nền tảng)
      cv.Pen.Color := ClrDanger;
      cv.Pen.Width := Max(1, S(1));
      cv.Line(r.Left + S(4), (r.Top + r.Bottom) div 2, r.Right - S(4), (r.Top + r.Bottom) div 2);
      cv.Pen.Width := 1;
    end;
  end;
end;

function TWordFlow.HitAt(X, Y: Integer; Nearest: Boolean): Integer;
var
  i: Integer;
begin
  Result := -1;
  Inc(Y, FTop);   // toạ độ nội dung
  for i := 0 to High(FRects) do
    if PtInRect(FRects[i], Point(X, Y)) then
      Exit(i);
  if not Nearest or (Length(FRects) = 0) then
    Exit;
  // kéo ra ngoài thẻ: mục cuối cùng đứng trước điểm chuột theo thứ tự đọc
  if Y < FRects[0].Top then
    Exit(0);
  Result := 0;
  for i := 0 to High(FRects) do
    if (FRects[i].Top - FGapY <= Y) and ((Y >= FRects[i].Bottom + FGapY) or (FRects[i].Left <= X)) then
      Result := i;
end;

procedure TWordFlow.ApplyRange(J: Integer);
var
  k: Integer;
begin
  if (FAnchor < 0) or (J < 0) then
    Exit;
  FLast := J;
  for k := 0 to High(Items) do
    if k <= High(FSnapCut) then
      Items[k].Cut := FSnapCut[k];
  for k := Min(FAnchor, J) to Max(FAnchor, J) do
    Items[k].Cut := FVal;
  Invalidate;
  if Assigned(OnToggle) then
    OnToggle(Self);
end;

procedure TWordFlow.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  i, k: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button <> mbLeft then
    Exit;
  i := HitAt(X, Y, False);
  if i < 0 then
    Exit;
  SetLength(FSnapCut, Length(Items));
  for k := 0 to High(Items) do
    FSnapCut[k] := Items[k].Cut;
  FAnchor := i;
  PlayIdx := i;
  FVal := not Items[i].Cut;
  FDragging := True;
  ApplyRange(i);
end;

procedure TWordFlow.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  i: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if FDragging and (ssLeft in Shift) then
  begin
    // kéo chọn ra ngoài mép trên / dưới: tự cuộn
    if Y < 0 then
      SetTop(FTop - FChipH)
    else if Y > ClientHeight then
      SetTop(FTop + FChipH);
    i := HitAt(X, Y, True);
    if (i >= 0) and (i <> FLast) then
      ApplyRange(i);
  end;
  i := HitAt(X, Y, False);
  if i <> FHot then
  begin
    FHot := i;
    Invalidate;
  end;
  if i >= 0 then
    Cursor := crHandPoint
  else
    Cursor := crDefault;
end;

procedure TWordFlow.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  FDragging := False;
end;

procedure TWordFlow.MouseLeave;
begin
  inherited MouseLeave;
  if FHot >= 0 then
  begin
    FHot := -1;
    Invalidate;
  end;
end;

procedure TWordFlow.DblClick;
begin
  inherited DblClick;
  // lần bấm thứ hai đã đổi lại trạng thái như cũ – chỉ nghe thử
  if (PlayIdx >= 0) and Assigned(OnPlay) then
    OnPlay(Self);
end;

{ TTranscriptDlg }

constructor TTranscriptDlg.CreateDlg(AOwner: TComponent);
var
  ln: TPanel;
  cw: Integer;
begin
  inherited CreateNew(AOwner, 1);
  Caption := _('Sửa bằng bản chữ') + ' – ' + AppName;
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu];
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(10);
  Color := clWhite;
  ClientWidth := Min(S(720), Screen.WorkAreaWidth - S(40));
  cw := ClientWidth - 2 * S(24);
  Hd := TTmkHeader.Create(Self);
  Hd.Parent := Self;
  Hd.Align := alTop;
  Hd.Height := S(60);
  Hd.SubTitle := _('Sửa bằng bản chữ');
  Foot := TPanel.Create(Self);
  Foot.Parent := Self;
  Foot.Align := alBottom;
  Foot.SetBounds(0, 0, ClientWidth, S(60));
  Foot.BevelOuter := bvNone;
  Foot.Color := ClrSoft;
  Foot.ParentColor := False;
  ln := TPanel.Create(Self);
  ln.Parent := Foot;
  ln.Align := alTop;
  ln.Height := 1;
  ln.BevelOuter := bvNone;
  ln.Color := ClrLine;
  ln.ParentColor := False;
  OkBtn := TTmkButton.Create(Self);
  OkBtn.Parent := Foot;
  OkBtn.Kind := bkPrimary;
  OkBtn.Upper := True;
  OkBtn.Icon := 'scissors';
  OkBtn.Caption := _('Cắt');
  OkBtn.Height := S(36);
  OkBtn.FitWidth;
  OkBtn.Width := Max(OkBtn.Width, S(110));
  OkBtn.Tag := mrOk;
  OkBtn.OnClick := @BtnClick;
  CancelBtn := TTmkButton.Create(Self);
  CancelBtn.Parent := Foot;
  CancelBtn.Kind := bkLight;
  CancelBtn.Caption := _('Hủy');
  CancelBtn.Height := S(36);
  CancelBtn.FitWidth;
  CancelBtn.Tag := mrCancel;
  CancelBtn.OnClick := @BtnClick;
  ClearBtn := TTmkButton.Create(Self);
  ClearBtn.Parent := Foot;
  ClearBtn.Kind := bkLight;
  ClearBtn.Icon := 'eraser';
  ClearBtn.Caption := _('Bỏ chọn hết');
  ClearBtn.Height := S(36);
  ClearBtn.FitWidth;
  ClearBtn.OnClick := @ClearClick;
  ClearBtn.SetBounds(S(24), S(12), ClearBtn.Width, S(36));
  LblSum := TLabel.Create(Self);
  LblSum.Parent := Foot;
  LblSum.AutoSize := False;
  LblSum.ShowAccelChar := False;
  LblSum.Layout := tlCenter;
  LblSum.Font.Color := ClrText;
  LblSum.Font.Style := [fsBold];
  Foot.OnResize := @FootResize;
  FootResize(nil);
  // phần trên: hướng dẫn + ô tích (không cuộn)
  TopPnl := TPanel.Create(Self);
  TopPnl.Parent := Self;
  TopPnl.Top := Hd.Top + Hd.Height + 1;   // dưới thanh đầu (alTop xếp theo Top)
  TopPnl.Align := alTop;
  TopPnl.BevelOuter := bvNone;
  TopPnl.Color := clWhite;
  TopPnl.ParentColor := False;
  LblHelp := TLabel.Create(Self);
  LblHelp.Parent := TopPnl;
  LblHelp.AutoSize := False;
  LblHelp.WordWrap := True;
  LblHelp.ShowAccelChar := False;
  LblHelp.Font.Color := ClrMuted;
  LblHelp.Caption := _('Bấm vào từ để đánh dấu bỏ (bấm lần nữa để giữ lại), kéo chuột để đánh dấu cả đoạn, bấm đúp để nghe thử.');
  LblHelp.SetBounds(S(24), S(12), cw, WrapHVid(LblHelp.Font, LblHelp.Caption, cw));
  ChkGaps := TCheckBox.Create(Self);
  ChkGaps.Parent := TopPnl;
  ChkGaps.Caption := _('Đánh dấu cả khoảng lặng dài hơn 1 giây');
  ChkGaps.SetBounds(S(24), LblHelp.Top + LblHelp.Height + S(6), cw, S(26));
  ChkGaps.OnChange := @GapsClick;
  TopPnl.Height := ChkGaps.Top + ChkGaps.Height + S(8);
  ln := TPanel.Create(Self);
  ln.Parent := TopPnl;
  ln.Align := alBottom;
  ln.Height := 1;
  ln.BevelOuter := bvNone;
  ln.Color := ClrLine;
  ln.ParentColor := False;
  // nội dung cuộn: khung chữ tự vẽ cao bằng vùng nhìn + thanh cuộn riêng (không đặt khung cao bằng cả bản chữ)
  Body := TPanel.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.BevelOuter := bvNone;
  Body.Color := clWhite;
  Body.ParentColor := False;
  FlowSb := TScrollBar.Create(Self);
  FlowSb.Parent := Body;
  FlowSb.Kind := sbVertical;
  FlowSb.Align := alRight;
  FlowSb.Width := S(16);
  Flow := TWordFlow.Create(Self);
  Flow.Parent := Body;
  Flow.Align := alClient;
  Flow.Font.Assign(Font);
  Flow.OnToggle := @FlowToggle;
  Flow.OnPlay := @FlowPlay;
  Flow.Sb := FlowSb;
  FlowSb.OnChange := @Flow.SbChange;
  Body.OnResize := @BodyResize;
  KeyPreview := True;
  OnKeyDown := @KeyDn;
end;

procedure TTranscriptDlg.KeyDn(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and (Shift = []) then
  begin
    Key := 0;
    ModalResult := mrCancel;
  end;
end;

procedure TTranscriptDlg.FootResize(Sender: TObject);
var
  x: Integer;
begin
  OkBtn.SetBounds(Foot.ClientWidth - OkBtn.Width - S(24), S(12), OkBtn.Width, S(36));
  CancelBtn.SetBounds(OkBtn.Left - S(10) - CancelBtn.Width, S(12), CancelBtn.Width, S(36));
  x := ClearBtn.Left + ClearBtn.Width + S(14);
  LblSum.SetBounds(x, S(12), Max(S(40), CancelBtn.Left - S(10) - x), S(36));
end;

procedure TTranscriptDlg.BodyResize(Sender: TObject);
begin
  // thanh cuộn luôn có chỗ (alRight) – bề rộng không đổi qua lại; khung chữ tự xếp lại khi đổi cỡ (TWordFlow.Resize)
  if Flow.ClientWidth > S(40) then
    Flow.Layout(Flow.ClientWidth);
  Flow.Invalidate;
end;

procedure TTranscriptDlg.BtnClick(Sender: TObject);
begin
  ModalResult := TControl(Sender).Tag;
end;

procedure TTranscriptDlg.ClearClick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to High(Flow.Items) do
    Flow.Items[i].Cut := False;
  ChkGaps.OnChange := nil;
  ChkGaps.Checked := False;
  ChkGaps.OnChange := @GapsClick;
  Flow.Invalidate;
  Refresh;
end;

procedure TTranscriptDlg.GapsClick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to High(Flow.Items) do
    if Flow.Items[i].Gap then
      Flow.Items[i].Cut := ChkGaps.Checked;
  Flow.Invalidate;
  Refresh;
end;

procedure TTranscriptDlg.FlowToggle(Sender: TObject);
begin
  Refresh;
end;

procedure TTranscriptDlg.FlowPlay(Sender: TObject);
var
  i: Integer;
  err: string;
begin
  i := Flow.PlayIdx;
  if (i < 0) or (i > High(Flow.Items)) then
    Exit;
  StopPlay;
  if not PlayFile(Src, Max(0, InT + Flow.Items[i].A - 0.15), Flow.Items[i].B - Flow.Items[i].A + 0.3, True, err) then
    LblSum.Caption := err;
end;

{ các đoạn bỏ, thời gian trong file }
function TTranscriptDlg.Removes: TTimeRanges;
begin
  Result := ShiftRanges(CutItemsRemoves(Flow.Items, OutT - InT, TR_PAD, TR_BREATH, TR_MERGE), InT);
end;

procedure TTranscriptDlg.Refresh;
var
  parts: TTimeRanges;
  n: Integer;
  kept: Double;
begin
  parts := KeepParts(InT, OutT, Removes, 0.1);
  n := CountCuts(InT, OutT, parts, kept);
  if Length(parts) = 0 then
  begin
    LblSum.Font.Color := ClrDanger;
    LblSum.Caption := _('Không thể bỏ cả clip.');
    OkBtn.Enabled := False;
  end
  else if n = 0 then
  begin
    LblSum.Font.Color := ClrMuted;
    LblSum.Caption := _('Chưa đánh dấu từ nào.');
    OkBtn.Enabled := False;
  end
  else
  begin
    LblSum.Font.Color := ClrText;
    LblSum.Caption := Format(_('Sẽ bỏ %d đoạn, ngắn đi %s giây'), [n, FormatFloat('0.0', (OutT - InT - kept) / Max(0.01, Speed))]);
    OkBtn.Enabled := True;
  end;
end;

{ hộp thoại: True + Items đã đánh dấu khi bấm Cắt }
function AskTranscript(const Src: string; InT, OutT, Speed: Double; var Items: TCutItems; var Gaps: Boolean): Boolean;
var
  f: TTranscriptDlg;
  i, h: Integer;
begin
  Result := False;
  f := TTranscriptDlg.CreateDlg(nil);
  try
    f.Src := Src;
    f.InT := InT;
    f.OutT := OutT;
    f.Speed := Speed;
    f.Flow.Items := Copy(Items);
    f.ChkGaps.OnChange := nil;
    f.ChkGaps.Checked := Gaps;
    f.ChkGaps.OnChange := @f.GapsClick;
    if Gaps then
      for i := 0 to High(f.Flow.Items) do
        if f.Flow.Items[i].Gap then
          f.Flow.Items[i].Cut := True;
    h := f.Flow.Layout(f.ClientWidth - S(18));
    f.ClientHeight := Min(S(60) + f.TopPnl.Height + h + S(60), Screen.WorkAreaHeight * 85 div 100 - S(40));
    f.Constraints.MinWidth := Min(S(480), f.Width);
    f.Constraints.MinHeight := Min(S(360), f.Height);
    f.BodyResize(nil);
    f.Refresh;
    if f.ShowModal = mrOk then
    begin
      Items := Copy(f.Flow.Items);
      Gaps := f.ChkGaps.Checked;
      Result := True;
    end;
  finally
    StopPlay;
    f.Free;
  end;
end;

procedure TVidView.TrClick;
begin
  if ToolClip(True) < 0 then
    Exit;
  NeedFF(@TrAfterFF);
end;

procedure TVidView.TrAfterFF(Sender: TObject);
begin
  NeedWhisper(@TrStart);
end;

procedure TVidView.TrStart(Sender: TObject);
var
  i: Integer;
begin
  i := ToolClip(True);
  if i < 0 then
    Exit;
  FTrIdx := i;
  FTrSrc := FProj.Clips[i].Src;
  FTrIn := FProj.Clips[i].InT;
  FTrOut := FProj.Clips[i].OutT;
  FTrItems := nil;
  RunWork(@TrWork, _('Đang nhận dạng giọng nói để lấy bản chữ'), @TrDone);
end;

procedure TVidView.TrWork;
var
  ws: TAsrWords;
  it: TCutItems;
  i: Integer;
  len: Double;
begin
  len := FTrOut - FTrIn;
  if not WhisperWords(FTrSrc, FTrIn, len, ws) then
    Exit;
  it := nil;
  SetLength(it, Length(ws));
  for i := 0 to High(ws) do
  begin
    it[i] := Default(TCutItem);
    it[i].Text := ws[i].Text;
    it[i].A := EnsureRange(ws[i].T0, 0, len);
    it[i].B := EnsureRange(Max(ws[i].T1, ws[i].T0), it[i].A, len);
  end;
  FTrItems := AddGapItems(it, len, TR_GAP);
end;

procedure TVidView.TrDone(Ok: Boolean; const Err: string);
var
  idx, n, moved: Integer;
  parts: TTimeRanges;
  kept, cut, sp: Double;
  words: Boolean;
  i: Integer;
begin
  if not Ok then
  begin
    Fail(Err);
    Exit;
  end;
  words := False;
  for i := 0 to High(FTrItems) do
    if not FTrItems[i].Gap then
      words := True;
  if not words then
  begin
    Info(_('whisper không nghe ra lời nói nào trong clip.'));
    Exit;
  end;
  idx := FindToolClip(FTrSrc, FTrIn, FTrOut, FTrIdx);
  if idx < 0 then
  begin
    Info(_('Clip đã đổi trong lúc nhận dạng giọng nói – chọn clip rồi làm lại.'));
    Exit;
  end;
  sp := FProj.Clips[idx].Speed;
  if not AskTranscript(FTrSrc, FTrIn, FTrOut, sp, FTrItems, FTrGaps) then
    Exit;
  // hộp thoại là modal nhưng vẫn tìm lại cho chắc
  idx := FindToolClip(FTrSrc, FTrIn, FTrOut, FTrIdx);
  if idx < 0 then
    Exit;
  // CutItemsRemoves tính từ điểm vào của clip → đổi sang thời gian trong file
  parts := KeepParts(FTrIn, FTrOut, ShiftRanges(CutItemsRemoves(FTrItems, FTrOut - FTrIn, TR_PAD, TR_BREATH, TR_MERGE),
    FTrIn), 0.1);
  if Length(parts) = 0 then
    Exit;
  n := CountCuts(FTrIn, FTrOut, parts, kept);
  if n = 0 then
    Exit;
  cut := (FTrOut - FTrIn - kept) / Max(0.01, sp);
  moved := CutClip(idx, parts);
  Info(Format(_('Đã bỏ %d đoạn, ngắn đi %s giây. Hoàn tác: Ctrl+Z.'), [n, FormatFloat('0.0', cut)]) +
    IfThen(moved > 0, LineEnding + _('Chữ, phụ đề, lớp phủ phía sau đã dời theo.'), ''));
end;

{ ───── ảnh tổng hợp khung hình / ảnh bìa ───── }

procedure TVidView.SheetClick;
var
  i: Integer;
begin
  i := ToolClip(False);
  if i < 0 then
    Exit;
  FSheetSrc := FProj.Clips[i].Src;
  if FProj.Clips[i].OrigSrc <> '' then
    FSheetSrc := FProj.Clips[i].OrigSrc;
  case QuestionDlg(AppName, _('Ảnh tổng hợp khung hình của cả video:') + LineEnding + ExtractFileName(FSheetSrc) + LineEnding +
    LineEnding + _('Chọn số khung hình (ảnh PNG lưu cạnh video):'), mtConfirmation,
    [mrYes, '3 × 3', mrNo, '4 × 4', 'IsDefault', mrRetry, '5 × 5', mrCancel, _('Hủy')], 0) of   {noi18n}
    mrYes: FSheetGrid := 3;
    mrNo: FSheetGrid := 4;
    mrRetry: FSheetGrid := 5;
  else
    Exit;
  end;
  NeedFF(@SheetStart);
end;

procedure TVidView.SheetStart(Sender: TObject);
var
  a: TStringArray;
  e: string;
begin
  FSheetOut := FreeName(FSheetSrc, '_sheet', '.png');   {noi18n}
  if not PrepContactSheet(FSheetSrc, FSheetOut, FSheetGrid, FSheetGrid, a, FSheetHdr, e) then
  begin
    Fail(e);
    Exit;
  end;
  RunFF(a, 1, _('Đang làm ảnh tổng hợp khung hình'), @SheetDone);
end;

procedure TVidView.SheetDone(Ok: Boolean; const Err: string);
begin
  if FSheetHdr <> '' then
    DeleteFile(FSheetHdr);
  FSheetHdr := '';
  if not Ok or not FileExists(FSheetOut) then
  begin
    Fail(_('Không làm được ảnh tổng hợp: ') + Err);
    Exit;
  end;
  if AskAction(_('Đã lưu: ') + FSheetOut + LineEnding + _('Mở ảnh?'), _('Mở ảnh')) then
    OpenInShell(FSheetOut);
end;

procedure TVidView.CoverClick;
var
  i: Integer;
begin
  i := ToolClip(False);
  if i < 0 then
    Exit;
  FCoverSrc := FProj.Clips[i].Src;
  if FProj.Clips[i].OrigSrc <> '' then
    FCoverSrc := FProj.Clips[i].OrigSrc;
  NeedFF(@CoverStart);
end;

procedure TVidView.CoverStart(Sender: TObject);
begin
  FCoverFiles := '';
  RunWork(@CoverWork, _('Đang chọn khung hình đẹp nhất cho ảnh bìa'), @CoverDone);
end;

procedure TVidView.CoverWork;
var
  m: TMediaInfo;
  k: Integer;
  third: Double;
  dst, err: string;
begin
  m := Probe(FCoverSrc);
  if not m.Ok or not m.HasVideo or (m.Duration <= 0) then
    raise Exception.Create(_('Không đọc được hình của video này.'));
  third := m.Duration / 3;
  // mỗi phần ba video một ảnh: bộ lọc thumbnail chọn khung tiêu biểu nhất (ít nhoè, nhiều chi tiết)
  for k := 0 to 2 do
  begin
    if CaptureCancelled then
      Exit;
    dst := FreeName(FCoverSrc, '_cover' + IntToStr(k + 1), '.png');   {noi18n}
    if not FFRun(CoverArgs(FCoverSrc, dst, third * k, third), err) or (FileSizeOf(dst) <= 0) then
    begin
      DeleteFile(dst);
      if CaptureCancelled then
        Exit;
      raise Exception.Create(err);
    end;
    FCoverFiles := FCoverFiles + dst + LineEnding;
  end;
end;

procedure TVidView.CoverDone(Ok: Boolean; const Err: string);
var
  sl: TStringList;
begin
  if not Ok then
  begin
    Fail(_('Không làm được ảnh bìa: ') + Err);
    Exit;
  end;
  sl := TStringList.Create;
  try
    sl.Text := FCoverFiles;
    if sl.Count = 0 then
      Exit;
    if AskAction(Format(_('Đã lưu %d ảnh gợi ý làm ảnh bìa cạnh video:'), [sl.Count]) + LineEnding +
      Trim(FCoverFiles) + LineEnding + LineEnding + _('Mở thư mục chứa file?'), _('Mở thư mục')) then
      OpenInShell(ExtractFilePath(sl[0]));
  finally
    sl.Free;
  end;
end;

procedure TVidView.SaveSrtClick;
var
  fn, def: string;
begin
  if Length(FProj.Subs) = 0 then
  begin
    Info(_('Chưa có phụ đề – dùng Phụ đề tự động hoặc kéo thả file SRT vào.'));
    Exit;
  end;
  if FProjFile <> '' then
    def := ChangeFileExt(FProjFile, '.srt')
  else if Length(FProj.Clips) > 0 then
    def := ChangeFileExt(FProj.Clips[0].Src, '.srt')
  else
    def := 'subtitles.srt';   {noi18n}
  if not AskSave(def, _('Phụ đề SRT') + '|*.srt', fn) then
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.srt';
  if SaveSubsSrt(fn, FProj.Subs) then
    SetStatus(_('Đã lưu phụ đề: ') + fn)
  else
    Fail(_('Không ghi được: ') + fn);
end;

end.
