{ tMediaKit – tAud · Sửa audio trên dạng sóng (kiểu "chọn đoạn → áp lệnh → lưu").
  - Mở bất kỳ file audio / video: ffmpeg đổi thành bản làm việc WAV 44,1 kHz stereo trong DataDir/tmp.
  - Mỗi lệnh là một lần ffmpeg trên bản làm việc → bản mới; bản cũ vào ngăn Hoàn tác (Ctrl+Z, tối đa 30 bước).
  - Chọn đoạn bằng kéo chuột trên dạng sóng; Space phát / dừng (ffplay, không hiện cửa sổ); lăn chuột để phóng to.
  - Lưu MP3 / M4A / FLAC / WAV / OGG / OPUS; chuyển định dạng hàng loạt cả thư mục. }
unit tmk_aud;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType, Types,
  tmk_ui, tmk_modes, tmk_view, tmk_media, tmk_menu, Menus;

type
  { TWaveView – dạng sóng + vùng chọn + con trỏ phát; thời gian tính bằng giây }

  TWaveView = class(TCustomControl)
  private
    FPeaks: TPeaks;
    FDur: Double;
    FViewA, FViewB: Double;
    FSelA, FSelB: Double;
    FCurT: Double;
    FPlayPos: Double;       // < 0 = không phát
    FDrag: Boolean;
    FAnchor: Double;
    FOnChange: TNotifyEvent;
    function XOf(T: Double): Integer;
    function TOf(X: Integer): Double;
    function WaveTop: Integer;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetData(const APeaks: TPeaks; ADur: Double);
    procedure ZoomAll;
    procedure ZoomSel;
    procedure Zoom(Factor, Center: Double);
    function HasSel: Boolean;
    procedure SetPlayPos(T: Double);
    property SelA: Double read FSelA;
    property SelB: Double read FSelB;
    property Cursor_: Double read FCurT;
    property Duration: Double read FDur;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { TAudView }

  TAudView = class(TModeView)
  private
    Wave: TWaveView;
    FBar2: TPanel;
    FSrc: string;           // file gốc
    FSrcOld: string;        // file đang mở trước khi Mở file mới – mở hỏng / bị Dừng thì trả lại
    FWork: string;          // bản làm việc hiện tại (WAV)
    FNext: string;          // bản đang được tạo
    FUndo: TStringList;
    FRedo: TStringList;     // làm lại (Ctrl+Y) – xóa khi có lệnh mới
    FFxMenu: TTmkPopup;
    FFxBtn: TTmkButton;
    FOther: string;         // file trộn / nối thêm
    FPeaksTmp: TPeaks;
    FDurTmp: Double;
    FPlayT0: QWord;
    FPlayFrom, FPlayLen: Double;
    FPlayTimer: TTimer;
    FSaveTo: string;
    // hàng loạt
    FBatch: TStringList;
    FBatchOut, FBatchExt: string;
    FBatchNorm: Boolean;
    FBatchDone, FBatchFail: Integer;
    procedure WaveChange(Sender: TObject);
    procedure Bar2Btn(const Cap, AIcon: string; Ev: TNotifyEvent);
    procedure Bar2Resize(Sender: TObject);
    procedure ShowInfo;
    procedure LoadWork(const FN: string);
    procedure ConvertDone(Ok: Boolean; const Err: string);
    procedure PeaksWork;
    procedure PeaksDone(Ok: Boolean; const Err: string);
    { áp bộ lọc âm thanh lên bản làm việc (AF) hoặc chạy Args tùy biến; xong thì thay bản làm việc }
    procedure Apply(const AF, Msg: string);
    procedure ApplyArgs(const Args: array of string; const Msg: string);
    procedure ApplyDone(Ok: Boolean; const Err: string);
    function SelExpr: string;
    function NeedSel: Boolean;
    function NeedFile: Boolean;
    procedure PlayTick(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure OpenAfterFF(Sender: TObject);
    procedure PlayClick(Sender: TObject);
    procedure UndoClick(Sender: TObject);
    procedure RedoClick(Sender: TObject);
    procedure ClearRedo;
    procedure ApplySel(const AF, Msg: string);
    procedure FxClick(Sender: TObject);
    procedure FxItem(Sender: TObject);
    procedure InsertSilence;
    procedure MixOrAppend(Append: Boolean);
    procedure CutClick(Sender: TObject);
    procedure TrimClick(Sender: TObject);
    procedure SilenceClick(Sender: TObject);
    procedure FadeInClick(Sender: TObject);
    procedure FadeOutClick(Sender: TObject);
    procedure GainClick(Sender: TObject);
    procedure NormClick(Sender: TObject);
    procedure DenoiseClick(Sender: TObject);
    procedure SpeedClick(Sender: TObject);
    procedure PitchClick(Sender: TObject);
    procedure ReverseClick(Sender: TObject);
    procedure ZoomSelClick(Sender: TObject);
    procedure ZoomAllClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure SaveDone(Ok: Boolean; const Err: string);
    procedure BatchClick(Sender: TObject);
    procedure BatchWork;
    procedure BatchDone(Ok: Boolean; const Err: string);
  public
    constructor Create(AOwner: TComponent; AMode: TMode); override;
    destructor Destroy; override;
    procedure OpenFile(const FN: string); override;
    function Accepts(const FN: string): Boolean; override;
    function HandleKey(Key: Word; Shift: TShiftState): Boolean; override;
  end;

{ tham số mã hóa âm thanh theo đuôi file đích (.mp3, .m4a…) }
function AudEncArgs(const Ext: string): TStringArray;
{ chuỗi atempo cho hệ số bất kỳ (mỗi atempo chỉ nhận 0,5..2) }
function AtempoChain(F: Double): string;

implementation

uses
  StrUtils, tmk_brand, tmk_i18n, tmk_tools, tmk_sys, tmk_recent, tmk_proform;

const
  WORK_RATE = 44100;
  PEAK_COUNT = 6000;
  MAX_UNDO = 30;

function AudEncArgs(const Ext: string): TStringArray;
var
  e: string;
begin
  e := LowerCase(Ext);
  if e = '.mp3' then
    Result := ['-c:a', 'libmp3lame', '-q:a', '2']
  else if (e = '.m4a') or (e = '.aac') then
    Result := ['-c:a', 'aac', '-b:a', '192k']
  else if e = '.flac' then
    Result := ['-c:a', 'flac']
  else if e = '.ogg' then
    Result := ['-c:a', 'libvorbis', '-q:a', '5']
  else if e = '.opus' then
    Result := ['-c:a', 'libopus', '-b:a', '128k']
  else
    Result := ['-c:a', 'pcm_s16le'];
end;

function AtempoChain(F: Double): string;
begin
  Result := '';
  if F <= 0 then
    Exit;
  while F > 2 do
  begin
    Result := Result + 'atempo=2,';
    F := F / 2;
  end;
  while F < 0.5 do
  begin
    Result := Result + 'atempo=0.5,';
    F := F / 0.5;
  end;
  Result := Result + 'atempo=' + FNum(F);
end;

{ TWaveView }

constructor TWaveView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  DoubleBuffered := True;
  Color := clWhite;
  FPlayPos := -1;
end;

procedure TWaveView.SetData(const APeaks: TPeaks; ADur: Double);
begin
  FPeaks := APeaks;
  FDur := Max(0, ADur);
  FSelA := 0;
  FSelB := 0;
  FCurT := 0;
  ZoomAll;
end;

procedure TWaveView.ZoomAll;
begin
  FViewA := 0;
  FViewB := Max(0.01, FDur);
  Invalidate;
end;

procedure TWaveView.ZoomSel;
begin
  if not HasSel then
    Exit;
  FViewA := FSelA;
  FViewB := Max(FSelA + 0.05, FSelB);
  Invalidate;
end;

procedure TWaveView.Zoom(Factor, Center: Double);
var
  w: Double;
begin
  if FDur <= 0 then
    Exit;
  w := (FViewB - FViewA) * Factor;
  w := EnsureRange(w, Min(0.05, FDur), FDur);
  FViewA := Center - (Center - FViewA) * Factor;
  FViewA := EnsureRange(FViewA, 0, Max(0, FDur - w));
  FViewB := FViewA + w;
  Invalidate;
end;

function TWaveView.HasSel: Boolean;
begin
  Result := FSelB - FSelA > 0.01;
end;

procedure TWaveView.SetPlayPos(T: Double);
begin
  FPlayPos := T;
  Invalidate;
end;

function TWaveView.WaveTop: Integer;
begin
  Result := S(26);
end;

function TWaveView.XOf(T: Double): Integer;
begin
  if FViewB <= FViewA then
    Exit(0);
  Result := Round((T - FViewA) / (FViewB - FViewA) * Width);
end;

function TWaveView.TOf(X: Integer): Double;
begin
  Result := EnsureRange(FViewA + X / Max(1, Width) * (FViewB - FViewA), 0, FDur);
end;

procedure TWaveView.Paint;
var
  c: TCanvas;
  x, mid, hh, i0, i1, i, xa, xb: Integer;
  pk: Single;
  t, stp: Double;
  lbl: string;
begin
  c := Canvas;
  c.Brush.Color := clWhite;
  c.FillRect(ClientRect);
  // thước thời gian
  c.Brush.Color := ClrSoft;
  c.FillRect(Types.Rect(0, 0, Width, WaveTop));
  c.Font.Name := UIFontBody;
  c.Font.Size := FS(7);
  c.Font.Color := ClrMuted;
  if (FDur > 0) and (FViewB > FViewA) then
  begin
    stp := 0.1;
    while (FViewB - FViewA) / stp > Width / S(70) do
      if stp < 1 then stp := stp * 2.5 else if stp < 10 then stp := stp * 2 else stp := stp * 3;
    t := Ceil(FViewA / stp) * stp;
    c.Pen.Color := ClrLine;
    while t <= FViewB do
    begin
      x := XOf(t);
      c.Line(x, WaveTop - S(6), x, WaveTop);
      lbl := TimeStr(t);
      c.Brush.Style := bsClear;
      c.TextOut(x + S(3), S(4), lbl);
      c.Brush.Style := bsSolid;
      t := t + stp;
    end;
  end;
  if Length(FPeaks) = 0 then
  begin
    c.Font.Size := FS(11);
    c.Font.Color := ClrMuted;
    c.Brush.Style := bsClear;
    lbl := _('Kéo thả file audio / video vào đây hoặc bấm Mở');
    c.TextOut((Width - c.TextWidth(lbl)) div 2, (Height - c.TextHeight(lbl)) div 2, lbl);
    c.Brush.Style := bsSolid;
    Exit;
  end;
  // vùng chọn
  if HasSel then
  begin
    xa := XOf(FSelA);
    xb := XOf(FSelB);
    c.Brush.Color := HexToColor('#DBEAFE');
    c.FillRect(Types.Rect(Max(0, xa), WaveTop, Min(Width, xb), Height));
  end;
  // dạng sóng: mỗi cột điểm ảnh = đỉnh lớn nhất trong khoảng thời gian của cột
  mid := WaveTop + (Height - WaveTop) div 2;
  hh := (Height - WaveTop) div 2 - S(6);
  c.Pen.Color := ClrPrimary;
  if FDur > 0 then   // đọc thời lượng lỗi (0) → không vẽ sóng, tránh 0/0
  for x := 0 to Width - 1 do
  begin
    i0 := Trunc(TOf(x) / FDur * Length(FPeaks));
    i1 := Trunc(TOf(x + 1) / FDur * Length(FPeaks));
    i0 := EnsureRange(i0, 0, High(FPeaks));
    i1 := EnsureRange(Max(i0, i1), 0, High(FPeaks));
    pk := 0;
    for i := i0 to i1 do
      if FPeaks[i] > pk then
        pk := FPeaks[i];
    c.Line(x, mid - Round(pk * hh), x, mid + Round(pk * hh) + 1);
  end;
  c.Pen.Color := ClrLine;
  c.Line(0, mid, Width, mid);
  // con trỏ
  c.Pen.Color := ClrInk;
  x := XOf(FCurT);
  c.Line(x, WaveTop, x, Height);
  if FPlayPos >= 0 then
  begin
    c.Pen.Color := ClrDanger;
    x := XOf(FPlayPos);
    c.Line(x, 0, x, Height);
  end;
end;

procedure TWaveView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button <> mbLeft) or (FDur <= 0) then
    Exit;
  if (ssShift in Shift) and HasSel then
  begin
    // Shift + bấm: kéo dài vùng chọn tới điểm bấm
    if TOf(X) < FSelA then FSelA := TOf(X) else FSelB := TOf(X);
    FAnchor := FSelA;
  end
  else
  begin
    FAnchor := TOf(X);
    FCurT := FAnchor;
    FSelA := FAnchor;
    FSelB := FAnchor;
  end;
  FDrag := True;
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWaveView.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  t: Double;
begin
  inherited MouseMove(Shift, X, Y);
  if not FDrag then
    Exit;
  t := TOf(X);
  FSelA := Min(FAnchor, t);
  FSelB := Max(FAnchor, t);
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWaveView.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  FDrag := False;
  if HasSel then
    FCurT := FSelA;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TWaveView.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
begin
  Result := True;
  if WheelDelta > 0 then
    Zoom(0.7, TOf(MousePos.X))
  else
    Zoom(1 / 0.7, TOf(MousePos.X));
end;

{ TAudView }

constructor TAudView.Create(AOwner: TComponent; AMode: TMode);
begin
  inherited Create(AOwner, AMode);
  FUndo := TStringList.Create;
  FRedo := TStringList.Create;
  FBatch := TStringList.Create;

  AddBtn(_('Mở'), 'folder-open', bkPrimary, @OpenClick);
  AddBtn(_('Phát / dừng (Space)'), 'play', bkLight, @PlayClick, True);
  AddBtn(_('Hoàn tác (Ctrl+Z)'), 'rotate-ccw', bkLight, @UndoClick, True);
  AddBtn(_('Làm lại (Ctrl+Y)'), 'redo-2', bkLight, @RedoClick, True);
  AddGap;
  AddBtn(_('Cắt bỏ'), 'scissors', bkLight, @CutClick);
  AddBtn(_('Giữ đoạn chọn'), 'arrow-left-to-line', bkLight, @TrimClick);
  AddBtn(_('Im lặng'), 'x', bkLight, @SilenceClick);
  AddBtn(_('Fade vào'), 'arrow-up', bkLight, @FadeInClick);
  AddBtn(_('Fade ra'), 'arrow-down', bkLight, @FadeOutClick);
  AddBtn(_('Âm lượng…'), 'sliders-horizontal', bkLight, @GainClick);
  AddGap;
  AddBtn(_('Lưu thành…'), 'save', bkOk, @SaveClick);
  AddBtn(_('Hàng loạt…'), 'layers', bkLight, @BatchClick);

  // hàng lệnh thứ hai: áp cho cả file
  FBar2 := TPanel.Create(Self);
  FBar2.Parent := Work;
  FBar2.Align := alTop;
  FBar2.Height := S(48);
  FBar2.BevelOuter := bvNone;
  FBar2.Color := ClrBg;
  FBar2.OnResize := @Bar2Resize;
  Bar2Btn(_('Chuẩn hóa âm lượng'), 'wand-sparkles', @NormClick);
  Bar2Btn(_('Giảm ồn'), 'eraser', @DenoiseClick);
  Bar2Btn(_('Tốc độ…'), 'zap', @SpeedClick);
  Bar2Btn(_('Đổi tông…'), 'arrow-up-down', @PitchClick);
  Bar2Btn(_('Đảo ngược'), 'refresh-cw', @ReverseClick);
  Bar2Btn(_('Hiệu ứng khác'), 'sparkles', @FxClick);
  FFxBtn := TTmkButton(FBar2.Controls[FBar2.ControlCount - 1]);
  Bar2Btn(_('Phóng to đoạn chọn'), 'scan-search', @ZoomSelClick);
  Bar2Btn(_('Xem cả file'), 'layout-list', @ZoomAllClick);

  Wave := TWaveView.Create(Self);
  Wave.Parent := Work;
  Wave.Align := alClient;
  Wave.BorderSpacing.Around := S(12);
  Wave.OnChange := @WaveChange;

  FPlayTimer := TTimer.Create(Self);
  FPlayTimer.Interval := 50;
  FPlayTimer.Enabled := False;
  FPlayTimer.OnTimer := @PlayTick;
  SetStatus(_('tAud · Mở file audio / video. Kéo chuột chọn đoạn, Space phát, lăn chuột phóng to, Ctrl+Z hoàn tác.'));
end;

destructor TAudView.Destroy;
var
  i: Integer;
begin
  StopPlay;
  for i := 0 to FUndo.Count - 1 do
    DeleteFile(FUndo[i]);
  ClearRedo;
  if FWork <> '' then
    DeleteFile(FWork);
  FUndo.Free;
  FRedo.Free;
  FBatch.Free;
  inherited Destroy;
end;

procedure TAudView.Bar2Btn(const Cap, AIcon: string; Ev: TNotifyEvent);
var
  b: TTmkButton;
  i, x: Integer;
begin
  x := S(12);
  for i := 0 to FBar2.ControlCount - 1 do
    x := Max(x, FBar2.Controls[i].Left + FBar2.Controls[i].Width + S(6));
  b := TTmkButton.Create(Self);
  b.Parent := FBar2;
  b.Kind := bkLight;
  b.Caption := Cap;
  b.Icon := AIcon;
  b.OnClick := Ev;
  b.FitWidth;
  b.Hint := Cap;
  b.SetBounds(x, (FBar2.Height - b.Height) div 2, b.Width, b.Height);
end;

procedure TAudView.Bar2Resize(Sender: TObject);
begin
  FitButtonBar(FBar2, S(12));
end;

function TAudView.NeedFile: Boolean;
begin
  Result := FWork <> '';
  if not Result then
    Info(_('Chưa mở file audio.'));
end;

function TAudView.NeedSel: Boolean;
begin
  Result := NeedFile;
  if Result and not Wave.HasSel then
  begin
    Info(_('Kéo chuột trên dạng sóng để chọn một đoạn trước.'));
    Result := False;
  end;
end;

function TAudView.SelExpr: string;
begin
  Result := Format('between(t,%s,%s)', [FNum(Wave.SelA), FNum(Wave.SelB)]);
end;

procedure TAudView.ShowInfo;
var
  t: string;
begin
  if FWork = '' then
    Exit;
  t := ExtractFileName(FSrc) + ' · ' + TimeStr(Wave.Duration);
  if Wave.HasSel then
    t := t + ' · ' + Format(_('chọn %s – %s (%s)'), [TimeStr(Wave.SelA), TimeStr(Wave.SelB), TimeStr(Wave.SelB - Wave.SelA)])
  else
    t := t + ' · ' + _('con trỏ ') + TimeStr(Wave.Cursor_);
  if FUndo.Count > 0 then
    t := t + ' · ' + Format(_('%d bước hoàn tác'), [FUndo.Count]);
  SetStatus(t);
end;

procedure TAudView.WaveChange(Sender: TObject);
begin
  ShowInfo;
end;

{ audio và video (lấy tiếng) }
function TAudView.Accepts(const FN: string): Boolean;
begin
  Result := FileKindOf(FN) in [fkAudio, fkVideo];
end;

procedure TAudView.OpenFile(const FN: string);
begin
  if not FileExists(FN) then
    Exit;
  if FDirty and (MessageDlg(AppName, _('Có thay đổi chưa lưu. Bỏ và mở file khác?'), mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  FSrcOld := FSrc;
  FSrc := ExpandFileName(FN);
  RecentAdd(mdAud, FSrc);
  if not FFmpegReady then
  begin
    NeedFF(@OpenAfterFF);
    Exit;
  end;
  LoadWork(FSrc);
end;

procedure TAudView.OpenAfterFF(Sender: TObject);
begin
  LoadWork(FSrc);
end;

procedure TAudView.LoadWork(const FN: string);
var
  minf: TMediaInfo;
begin
  StopPlay;
  minf := Probe(FN);
  if not minf.HasAudio then
  begin
    Fail(_('File không có âm thanh: ') + ExtractFileName(FN));
    FSrc := FSrcOld;
    Exit;
  end;
  FNext := TempName('.wav');
  FDurTmp := minf.Duration;
  RunFF(['-i', FN, '-vn', '-ac', '2', '-ar', IntToStr(WORK_RATE), '-c:a', 'pcm_s16le', FNext], minf.Duration,
    _('Đang mở ') + ExtractFileName(FN), @ConvertDone);
end;

procedure TAudView.ConvertDone(Ok: Boolean; const Err: string);
var
  i: Integer;
begin
  if not Ok then
  begin
    Fail(_('Không mở được file: ') + Err);
    FSrc := FSrcOld;   // vẫn đang sửa file cũ (bản làm việc chưa đổi)
    DeleteFile(FNext);
    Exit;
  end;
  for i := 0 to FUndo.Count - 1 do
    DeleteFile(FUndo[i]);
  FUndo.Clear;
  ClearRedo;
  if FWork <> '' then
    DeleteFile(FWork);
  FWork := FNext;
  FNext := '';
  FDirty := False;
  RunWork(@PeaksWork, _('Đang vẽ dạng sóng'), @PeaksDone);
end;

procedure TAudView.PeaksWork;
var
  e: string;
  minf: TMediaInfo;
begin
  minf := Probe(FWork);
  FDurTmp := minf.Duration;
  if not AudioPeaks(FWork, PEAK_COUNT, FPeaksTmp, e) then
    raise Exception.Create(e);
end;

procedure TAudView.PeaksDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(_('Không đọc được dạng sóng: ') + Err);
    Wave.SetData(nil, FDurTmp);   // bản làm việc đã đổi: bỏ dạng sóng cũ, giữ đúng thời lượng để chọn đoạn không lệch
    Exit;
  end;
  Wave.SetData(FPeaksTmp, FDurTmp);
  ShowInfo;
end;

procedure TAudView.ApplyArgs(const Args: array of string; const Msg: string);
begin
  if Busy then
    Exit;
  StopPlay;
  RunFF(Args, Wave.Duration, Msg, @ApplyDone);   // FNext do nơi gọi đặt (đã có trong Args)
end;

procedure TAudView.Apply(const AF, Msg: string);
begin
  if Busy then
    Exit;
  StopPlay;
  FNext := TempName('.wav');
  RunFF(['-i', FWork, '-af', AF, '-ar', IntToStr(WORK_RATE), '-c:a', 'pcm_s16le', FNext], Wave.Duration, Msg, @ApplyDone);
end;

procedure TAudView.ApplyDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    DeleteFile(FNext);
    Fail(_('Lệnh không thành công: ') + Err);
    Exit;
  end;
  FUndo.Add(FWork);
  ClearRedo;
  while FUndo.Count > MAX_UNDO do
  begin
    DeleteFile(FUndo[0]);
    FUndo.Delete(0);
  end;
  FWork := FNext;
  FNext := '';
  FDirty := True;
  RunWork(@PeaksWork, _('Đang vẽ dạng sóng'), @PeaksDone);
end;

procedure TAudView.UndoClick(Sender: TObject);
begin
  if Busy or (FUndo.Count = 0) then
    Exit;
  StopPlay;
  FRedo.Add(FWork);
  FWork := FUndo[FUndo.Count - 1];
  FUndo.Delete(FUndo.Count - 1);
  FDirty := FUndo.Count > 0;
  RunWork(@PeaksWork, _('Hoàn tác'), @PeaksDone);
end;

procedure TAudView.RedoClick(Sender: TObject);
begin
  if Busy or (FRedo.Count = 0) then
    Exit;
  StopPlay;
  FUndo.Add(FWork);
  FWork := FRedo[FRedo.Count - 1];
  FRedo.Delete(FRedo.Count - 1);
  FDirty := True;
  RunWork(@PeaksWork, _('Làm lại'), @PeaksDone);
end;

procedure TAudView.ClearRedo;
var
  i: Integer;
begin
  for i := 0 to FRedo.Count - 1 do
    DeleteFile(FRedo[i]);
  FRedo.Clear;
end;

{ áp bộ lọc AF cho đoạn chọn (cắt 3 phần → lọc phần giữa → nối lại); không chọn thì cả file }
procedure TAudView.ApplySel(const AF, Msg: string);
const
  FMT = 'aformat=sample_fmts=s16:sample_rates=44100:channel_layouts=stereo';   {noi18n}
var
  g, cat: string;
  n: Integer;
  a, b: Double;
begin
  if not Wave.HasSel then
  begin
    Apply(AF, Msg + ' · ' + _('cả file'));
    Exit;
  end;
  if Busy then
    Exit;
  a := Wave.SelA;
  b := Wave.SelB;
  g := '';
  cat := '';
  n := 0;
  if a > 0.005 then
  begin
    g := g + Format('[0:a]atrim=end=%s,asetpts=PTS-STARTPTS,%s[p0];', [FNum(a), FMT]);
    cat := cat + '[p0]';
    Inc(n);
  end;
  g := g + Format('[0:a]atrim=start=%s:end=%s,asetpts=PTS-STARTPTS,%s,%s[p1];', [FNum(a), FNum(b), AF, FMT]);
  cat := cat + '[p1]';
  Inc(n);
  if b < Wave.Duration - 0.005 then
  begin
    g := g + Format('[0:a]atrim=start=%s,asetpts=PTS-STARTPTS,%s[p2];', [FNum(b), FMT]);
    cat := cat + '[p2]';
    Inc(n);
  end;
  g := g + cat + Format('concat=n=%d:v=0:a=1[out]', [n]);
  FNext := TempName('.wav');
  ApplyArgs(['-i', FWork, '-filter_complex', g, '-map', '[out]', '-ar', IntToStr(WORK_RATE), '-c:a', 'pcm_s16le', FNext],
    Msg + ' · ' + _('đoạn chọn'));
end;

{ ───────── menu Hiệu ứng khác ───────── }

const
  FX_COUNT = 12;

procedure TAudView.FxClick(Sender: TObject);
var
  i: Integer;
  mi: TMenuItem;
  p: TPoint;
  caps: array[0..FX_COUNT - 1] of string;
begin
  if not NeedFile then
    Exit;
  if FFxMenu = nil then
  begin
    caps[0] := _('Tăng bass');
    caps[1] := _('Tăng treble (trong hơn)');
    caps[2] := _('Vang (echo)');
    caps[3] := _('Phòng hát (reverb nhẹ)');
    caps[4] := _('Nén dải động (giọng đều hơn)');
    caps[5] := _('Lọc giọng nói (bỏ ù, bỏ rít)');
    caps[6] := _('Bỏ giọng ca (bản stereo)');
    caps[7] := '-';
    caps[8] := _('Cắt khoảng lặng đầu và cuối');
    caps[9] := _('Chèn im lặng tại vị trí con trỏ…');
    caps[10] := _('Trộn thêm file tại vị trí con trỏ…');
    caps[11] := _('Nối thêm file vào cuối…');
    FFxMenu := TTmkPopup.Create(Self);
    for i := 0 to FX_COUNT - 1 do
    begin
      mi := TMenuItem.Create(FFxMenu);
      mi.Caption := caps[i];
      mi.Tag := i;
      if caps[i] <> '-' then
        mi.OnClick := @FxItem;
      FFxMenu.Items.Add(mi);
    end;
    FFxMenu.SetIcons(['volume-2', 'sun', 'refresh-cw', 'radio', 'sliders-horizontal', 'mic-vocal', 'eraser', '',
      'scissors', 'plus', 'layers', 'file-plus']);
  end;
  p := FFxBtn.ClientToScreen(Point(0, FFxBtn.Height + S(2)));
  FFxMenu.PopUp(p.X, p.Y);
end;

procedure TAudView.FxItem(Sender: TObject);
begin
  if Busy then
    Exit;
  case TMenuItem(Sender).Tag of
    0: ApplySel('bass=g=6:f=110', _('Tăng bass'));
    1: ApplySel('treble=g=5:f=4500', _('Tăng treble'));
    2: ApplySel('aecho=1:0.9:140|280:0.3|0.18', _('Thêm vang'));
    3: ApplySel('aecho=1:0.92:45|80|120:0.22|0.16|0.1', _('Thêm reverb'));
    4: ApplySel('acompressor=threshold=-18dB:ratio=3:attack=10:release=200:makeup=2', _('Nén dải động'));
    5: ApplySel('highpass=f=90,lowpass=f=9000', _('Lọc giọng nói'));
    6: ApplySel('pan=stereo|c0=c0-c1|c1=c0-c1', _('Bỏ giọng ca'));
    8: Apply('silenceremove=start_periods=1:start_threshold=-50dB,areverse,' +
         'silenceremove=start_periods=1:start_threshold=-50dB,areverse', _('Cắt khoảng lặng đầu và cuối'));
    9: InsertSilence;
    10: MixOrAppend(False);
    11: MixOrAppend(True);
  end;
end;

procedure TAudView.InsertSilence;
var
  v: string;
  d, t: Double;
  ms: string;
begin
  v := '2';
  if not AskText(_('Chèn im lặng'), _('Chèn bao nhiêu giây im lặng tại vị trí con trỏ (bấm lên dạng sóng để đặt con trỏ):'), v) then
    Exit;
  d := StrToFloatDef(StringReplace(Trim(v), ',', '.', []), 0, DotFmt);
  if (d <= 0) or (d > 3600) then
    Exit;
  t := Max(0, Min(Wave.Duration, Wave.Cursor_));
  ms := IntToStr(Round(d * 1000));
  FNext := TempName('.wav');
  if t <= 0.005 then
    ApplyArgs(['-i', FWork, '-af', 'adelay=' + ms + ':all=1', '-c:a', 'pcm_s16le', FNext], _('Chèn im lặng'))
  else if t >= Wave.Duration - 0.005 then
    ApplyArgs(['-i', FWork, '-af', 'apad=pad_dur=' + FNum(d), '-c:a', 'pcm_s16le', FNext], _('Chèn im lặng'))
  else
    ApplyArgs(['-i', FWork, '-filter_complex',
      Format('[0:a]atrim=end=%s,asetpts=PTS-STARTPTS[a];[0:a]atrim=start=%s,asetpts=PTS-STARTPTS,adelay=%s:all=1[b];' +
        '[a][b]concat=n=2:v=0:a=1[out]', [FNum(t), FNum(t), ms]),
      '-map', '[out]', '-c:a', 'pcm_s16le', FNext], _('Chèn im lặng'));
end;

{ Append: nối file khác vào cuối; không thì trộn chồng lên bắt đầu tại con trỏ (giữ độ dài bản đang sửa) }
procedure TAudView.MixOrAppend(Append: Boolean);
const
  FMT = 'aresample=44100,aformat=sample_fmts=s16:channel_layouts=stereo';   {noi18n}
var
  g: string;
  ms: Integer;
begin
  if not AskOpen(_('Audio / video') + '|*.mp3;*.wav;*.flac;*.m4a;*.aac;*.ogg;*.opus;*.wma;*.aif;*.aiff;*.mp4;*.mkv;*.mov;*.webm|' +
    _('Mọi file') + '|*.*', FOther) then
    Exit;
  if Append then
    g := Format('[0:a]%s[a];[1:a]%s[b];[a][b]concat=n=2:v=0:a=1[out]', [FMT, FMT])
  else
  begin
    ms := Round(Max(0, Wave.Cursor_) * 1000);
    g := Format('[1:a]%s,adelay=%d:all=1[b];[0:a]%s[a];[a][b]amix=inputs=2:duration=first:normalize=0[out]', [FMT, ms, FMT]);
  end;
  FNext := TempName('.wav');
  ApplyArgs(['-i', FWork, '-i', FOther, '-filter_complex', g, '-map', '[out]', '-ar', IntToStr(WORK_RATE),
    '-ac', '2', '-c:a', 'pcm_s16le', FNext],
    IfThen(Append, _('Đang nối thêm file'), _('Đang trộn thêm file')));
end;

procedure TAudView.CutClick(Sender: TObject);
begin
  if NeedSel then
    Apply(Format('aselect=''not(%s)'',asetpts=N/SR/TB', [SelExpr]), _('Đang cắt bỏ đoạn chọn'));
end;

procedure TAudView.TrimClick(Sender: TObject);
begin
  if not NeedSel or Busy then
    Exit;
  FNext := TempName('.wav');
  ApplyArgs(['-ss', FNum(Wave.SelA), '-to', FNum(Wave.SelB), '-i', FWork, '-c:a', 'pcm_s16le', FNext],
      _('Đang giữ đoạn chọn'));
end;

procedure TAudView.SilenceClick(Sender: TObject);
begin
  if NeedSel then
    Apply(Format('volume=enable=''%s'':volume=0', [SelExpr]), _('Đang làm im lặng đoạn chọn'));
end;

procedure TAudView.FadeInClick(Sender: TObject);
begin
  if not NeedFile then
    Exit;
  if Wave.HasSel then
    // chỉ đoạn chọn (ApplySel cắt đoạn về mốc 0) – áp afade cho cả file sẽ làm im lặng mọi thứ trước đoạn chọn
    ApplySel(Format('afade=t=in:st=0:d=%s', [FNum(Wave.SelB - Wave.SelA)]), _('Fade vào'))
  else
    Apply('afade=t=in:st=0:d=3', _('Fade vào 3 giây đầu'));
end;

procedure TAudView.FadeOutClick(Sender: TObject);
var
  st: Double;
begin
  if not NeedFile then
    Exit;
  if Wave.HasSel then
    ApplySel(Format('afade=t=out:st=0:d=%s', [FNum(Wave.SelB - Wave.SelA)]), _('Fade ra'))   // phần sau đoạn chọn giữ nguyên
  else
  begin
    st := Max(0, Wave.Duration - 3);
    Apply(Format('afade=t=out:st=%s:d=3', [FNum(st)]), _('Fade ra 3 giây cuối'));
  end;
end;

procedure TAudView.GainClick(Sender: TObject);
var
  v: string;
  db: Double;
begin
  if not NeedFile then
    Exit;
  v := '3';
  if not AskText(_('Âm lượng'), _('Tăng / giảm bao nhiêu dB (VD 3, -6). Có đoạn chọn thì chỉ áp cho đoạn đó:'), v) then
    Exit;
  db := StrToFloatDef(StringReplace(Trim(v), ',', '.', []), 0, DotFmt);
  if db = 0 then
    Exit;
  if Wave.HasSel then
    Apply(Format('volume=enable=''%s'':volume=%sdB', [SelExpr, FNum(db)]), _('Đổi âm lượng đoạn chọn'))
  else
    Apply(Format('volume=%sdB', [FNum(db)]), _('Đổi âm lượng'));
end;

procedure TAudView.NormClick(Sender: TObject);
begin
  if NeedFile then
    Apply('loudnorm=I=-16:TP=-1.5:LRA=11', _('Đang chuẩn hóa âm lượng (-16 LUFS)'));
end;

procedure TAudView.DenoiseClick(Sender: TObject);
begin
  if NeedFile then
    Apply('afftdn=nf=-25,highpass=f=70', _('Đang giảm ồn'));
end;

procedure TAudView.SpeedClick(Sender: TObject);
var
  v: string;
  f: Double;
begin
  if not NeedFile then
    Exit;
  v := '1.25';
  if not AskText(_('Tốc độ'), _('Hệ số tốc độ (0.5 – 2; giữ nguyên tông giọng):'), v) then
    Exit;
  f := StrToFloatDef(StringReplace(Trim(v), ',', '.', []), 0, DotFmt);
  if (f < 0.25) or (f > 4) or (f = 1) then
    Exit;
  Apply(AtempoChain(f), Format(_('Đổi tốc độ ×%s'), [FNum(f)]));
end;

procedure TAudView.PitchClick(Sender: TObject);
var
  v: string;
  n, k: Double;
begin
  if not NeedFile then
    Exit;
  v := '-2';
  if not AskText(_('Đổi tông'), _('Số nửa cung (VD -2 hạ tông, 3 nâng tông; giữ nguyên tốc độ):'), v) then
    Exit;
  n := StrToFloatDef(StringReplace(Trim(v), ',', '.', []), 0, DotFmt);
  if (n = 0) or (Abs(n) > 12) then
    Exit;
  k := Power(2, n / 12);
  Apply(Format('asetrate=%s,aresample=%d,%s', [FNum(WORK_RATE * k), WORK_RATE, AtempoChain(1 / k)]),
    Format(_('Đổi tông %s nửa cung'), [FNum(n)]));
end;

procedure TAudView.ReverseClick(Sender: TObject);
begin
  if NeedFile then
    Apply('areverse', _('Đảo ngược'));
end;

procedure TAudView.ZoomSelClick(Sender: TObject);
begin
  Wave.ZoomSel;
end;

procedure TAudView.ZoomAllClick(Sender: TObject);
begin
  Wave.ZoomAll;
end;

{ ───────── phát ───────── }

procedure TAudView.PlayClick(Sender: TObject);
var
  err: string;
begin
  if Playing then
  begin
    StopPlay;
    FPlayTimer.Enabled := False;
    Wave.SetPlayPos(-1);
    Exit;
  end;
  if FWork = '' then
    Exit;
  if Wave.HasSel then
  begin
    FPlayFrom := Wave.SelA;
    FPlayLen := Wave.SelB - Wave.SelA;
  end
  else
  begin
    FPlayFrom := Wave.Cursor_;
    FPlayLen := 0;
  end;
  if not PlayFile(FWork, FPlayFrom, FPlayLen, True, err) then
  begin
    Fail(err);
    Exit;
  end;
  FPlayT0 := GetTickCount64;
  FPlayTimer.Enabled := True;
end;

procedure TAudView.PlayTick(Sender: TObject);
var
  t: Double;
begin
  if not Playing then
  begin
    FPlayTimer.Enabled := False;
    Wave.SetPlayPos(-1);
    Exit;
  end;
  t := FPlayFrom + (GetTickCount64 - FPlayT0) / 1000;
  Wave.SetPlayPos(t);
end;

procedure TAudView.OpenClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen(_('Audio / video') + '|*.mp3;*.wav;*.flac;*.m4a;*.aac;*.ogg;*.opus;*.wma;*.aif;*.aiff;*.mp4;*.mkv;*.mov;*.webm|' +
    _('Mọi file') + '|*.*', fn) then
    OpenFile(fn);
end;

{ ───────── lưu ───────── }

procedure TAudView.SaveClick(Sender: TObject);
var
  fn, def: string;
  enc: TStringArray;
  args: array of string;
  i: Integer;
begin
  if not NeedFile then
    Exit;
  def := ChangeFileExt(FSrc, '') + ' (' + _('sửa') + ').mp3';
  if not AskSave(def, 'MP3|*.mp3|M4A (AAC)|*.m4a|FLAC|*.flac|WAV|*.wav|OGG|*.ogg|OPUS|*.opus', fn) then   {noi18n}
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.mp3';
  enc := AudEncArgs(ExtractFileExt(fn));
  args := ['-i', FWork];
  SetLength(args, 2 + Length(enc) + 1);
  for i := 0 to High(enc) do
    args[2 + i] := enc[i];
  args[High(args)] := fn;
  FSaveTo := fn;
  RunFF(args, Wave.Duration, _('Đang lưu'), @SaveDone);
end;

procedure TAudView.SaveDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(_('Không lưu được: ') + Err);
    Exit;
  end;
  FDirty := False;
  SetStatus(_('Đã lưu: ') + FSaveTo);
end;

{ ───────── hàng loạt ───────── }

procedure TAudView.BatchClick(Sender: TObject);
var
  dlg: TSelectDirectoryDialog;
  d, fmt: string;
  sr: TSearchRec;
  m: TMode;
begin
  if not ProGate(_('Xuất hàng loạt (karaoke, ảnh, audio)')) then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@BatchClick);
    Exit;
  end;
  dlg := TSelectDirectoryDialog.Create(nil);
  try
    dlg.Title := _('Chọn thư mục audio cần chuyển đổi');
    if not dlg.Execute then
      Exit;
    d := IncludeTrailingPathDelimiter(dlg.FileName);
  finally
    dlg.Free;
  end;
  fmt := 'mp3';
  if not AskText(_('Chuyển định dạng hàng loạt'), _('Định dạng kết quả (mp3, m4a, flac, wav, ogg, opus):'), fmt) then
    Exit;
  fmt := LowerCase(Trim(fmt));
  if Pos(' ' + fmt + ' ', ' mp3 m4a flac wav ogg opus ') = 0 then
  begin
    Fail(_('Định dạng chưa hỗ trợ: ') + fmt);
    Exit;
  end;
  FBatchNorm := MessageDlg(AppName, _('Chuẩn hóa âm lượng (-16 LUFS) cho mọi file?'), mtConfirmation, [mbYes, mbNo], 0) = mrYes;
  FBatch.Clear;
  if FindFirst(d + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if ((sr.Attr and faDirectory) = 0) and ModeOfFile(sr.Name, m) and (m = mdAud) then
        FBatch.Add(d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  if FBatch.Count = 0 then
  begin
    Info(_('Thư mục không có file audio.'));
    Exit;
  end;
  FBatchOut := d + 'tMediaKit' + PathDelim;   {noi18n}
  FBatchExt := '.' + fmt;
  FBatchDone := 0;
  FBatchFail := 0;
  RunWork(@BatchWork, Format(_('Đang chuyển %d file → %s'), [FBatch.Count, FBatchOut]), @BatchDone);
end;

procedure TAudView.BatchWork;
var
  i, j, n: Integer;
  args: array of string;
  enc: TStringArray;
  err, dst: string;
  used: TStringList;
begin
  ForceDirectories(FBatchOut);
  enc := AudEncArgs(FBatchExt);
  used := TStringList.Create;
  used.Sorted := True;
  used.CaseSensitive := False;
  try
  for i := 0 to FBatch.Count - 1 do
  begin
    if CaptureCancelled then
      Break;   // đã bấm Dừng
    args := ['-i', FBatch[i], '-vn'];
    n := 3;
    if FBatchNorm then
    begin
      SetLength(args, n + 2);
      args[n] := '-af';
      args[n + 1] := 'loudnorm=I=-16:TP=-1.5:LRA=11';
      n := n + 2;
    end;
    SetLength(args, n + Length(enc) + 1);
    for j := 0 to High(enc) do
      args[n + j] := enc[j];
    // a.wav và a.flac cùng ra a.mp3 → file sau thêm đuôi gốc vào tên ("a (flac).mp3"), không ghi đè kết quả của nhau
    dst := ChangeFileExt(ExtractFileName(FBatch[i]), FBatchExt);
    if used.IndexOf(dst) >= 0 then
      dst := ChangeFileExt(ExtractFileName(FBatch[i]), '') + ' (' +
        LowerCase(Copy(ExtractFileExt(FBatch[i]), 2, 10)) + ')' + FBatchExt;
    used.Add(dst);
    args[High(args)] := FBatchOut + dst;
    if FFRun(args, err) then
      Inc(FBatchDone)
    else
      Inc(FBatchFail);
  end;
  finally
    used.Free;
  end;
end;

procedure TAudView.BatchDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
    Fail(Err)
  else
    Info(Format(_('Xong: %d file, lỗi %d. Kết quả ở %s'), [FBatchDone, FBatchFail, FBatchOut]));
end;

function TAudView.HandleKey(Key: Word; Shift: TShiftState): Boolean;
begin
  Result := True;
  if (Key = VK_SPACE) and (Shift = []) then
    PlayClick(nil)
  else if (Key = VK_Z) and (Shift = [ssCtrl]) then
    UndoClick(nil)
  else if ((Key = VK_Y) and (Shift = [ssCtrl])) or ((Key = VK_Z) and (Shift = [ssCtrl, ssShift])) then
    RedoClick(nil)
  else if (Key = VK_DELETE) and (Shift = []) then
    CutClick(nil)
  else if (Key = VK_S) and (Shift = [ssCtrl]) then
    SaveClick(nil)
  else
    Result := inherited HandleKey(Key, Shift);
end;

end.
