{ tMediaKit – tAud · Sửa audio trên dạng sóng (kiểu "chọn đoạn → áp lệnh → lưu").
  - Mở bất kỳ file audio / video: ffmpeg đổi thành bản làm việc WAV 44,1 kHz stereo trong DataDir/tmp.
  - Mỗi lệnh là một lần ffmpeg trên bản làm việc → bản mới; bản cũ vào ngăn Hoàn tác (Ctrl+Z, tối đa 30 bước).
  - Chọn đoạn bằng kéo chuột trên dạng sóng; Space phát / dừng (ffplay, không hiện cửa sổ); lăn chuột để phóng to.
  - Lưu MP3 / M4A / FLAC / WAV / OGG / OPUS; chuyển định dạng hàng loạt cả thư mục.
  - Chuẩn hóa âm lượng theo nền tảng (YouTube / Spotify / TikTok −14, Apple / Podcast −16, EBU R128 −23 LUFS, đỉnh −1 dBTP):
    loudnorm 2 lần (đo → áp tuyến tính), báo độ to trước / sau.
  - Làm sạch giọng nói (AI): arnndn + mô hình RNNoise gốc của Xiph (BSD-3), tải một lần về DataDir/models.
  - Tách bài: theo khoảng lặng (silencedetect) hoặc theo file .cue → từng file + .cue; phần thuần ở tmk_audsplit. }
unit tmk_aud;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType, Types,
  tmk_ui, tmk_modes, tmk_view, tmk_media, tmk_menu, Menus, tmk_field, tmk_combo, tmk_audsplit;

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
    FMarks: TDoubles;       // điểm tách bài (Tách thành nhiều bài) – vạch dọc đánh số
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
    procedure SetMarkers(const M: TDoubles);
    property SelA: Double read FSelA;
    property SelB: Double read FSelB;
    property Cursor_: Double read FCurT;
    property Duration: Double read FDur;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { TAudView }

  TAudView = class(TModeView)
  private
    { ===== trường giao diện (BuildView tạo) – CHỈ kiểu component giữa FUi0 và FUi1 (TModeView.Relive / UiBlock) ===== }
    FUi0: Pointer;
    FBar2: TPanel;
    FFxMenu: TTmkPopup;
    FFxBtn: TTmkButton;
    FNormBtn: TTmkButton;
    FNormMenu: TTmkPopup;
    FSplitMenu: TTmkPopup;
    FSplitBtn: TTmkButton;
    FUi1: Pointer;
    // ===== giữ qua dựng lại giao diện: dạng sóng (vùng chọn, khung nhìn, điểm tách) + đồng hồ phát =====
    Wave: TWaveView;
    FSrc: string;           // file gốc
    FSrcOld: string;        // file đang mở trước khi Mở file mới – mở hỏng / bị Dừng thì trả lại
    FWork: string;          // bản làm việc hiện tại (WAV)
    FNext: string;          // bản đang được tạo
    FUndo: TStringList;
    FRedo: TStringList;     // làm lại (Ctrl+Y) – xóa khi có lệnh mới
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
    FBatchNorm: Integer;    // -1 = không chuẩn hóa, ngược lại chỉ số LOUD_PRESETS
    FBatchDone, FBatchFail: Integer;
    // chuẩn hóa âm lượng theo nền tảng (2 lần đo)
    FLoudIdx: Integer;
    FLnSel: Boolean;
    FLnA, FLnB, FLnDur: Double;
    FLnIn, FLnOut: TLoudStats;
    FAfterMsg: string;      // hiện ở dòng trạng thái sau khi vẽ lại dạng sóng
    // tách thành nhiều bài
    FSpThresh, FSpMinTrack, FSpFmt: Integer;
    FSpMinSil: Double;
    FSpPattern: string;
    FSpInput: string;       // file nguồn khi xuất (bản làm việc hoặc file audio của .cue)
    FSpDur: Double;
    FSpPts: TDoubles;       // điểm bắt đầu mỗi bài (phần tử 0 = đầu bài 1)
    FSpTitles: TStringArray;
    FSpPerf: TStringArray;
    FSpAlbum, FSpAlbumPerf: string;
    FSpFromCue: Boolean;
    FSpOn: array of Boolean;   // FSpOn[i] (i ≥ 1): có tách tại FSpPts[i]
    FSpDir, FSpExt: string;
    FSpOutFiles: TStringList;
    FSpErr: string;
    FSpSrcName: string;     // file gốc (để đặt tên thư mục / file kết quả)
    FSpA, FSpB: TDoubles;   // kế hoạch xuất: đầu / cuối mỗi bài
    FSpTT, FSpTP: TStringArray;   // tên bài / người trình bày
    FSpFail: Integer;
    FSpCue: string;
    FSpCueSrc: string;      // file .cue đã mở (tách theo .cue) – không bao giờ ghi đè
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
    procedure NormItem(Sender: TObject);
    procedure LoudWork;
    procedure LoudDone(Ok: Boolean; const Err: string);
    function SelArgs(const AF: string; Sel: Boolean; A, B, Dur: Double; const Src, Dst: string): TStringArray;
    procedure VoiceClick(Sender: TObject);
    procedure VoiceApply;
    procedure RnnWork;
    procedure RnnDone(Ok: Boolean; const Err: string);
    procedure SplitClick;
    procedure SplitWork;
    procedure SplitDetectDone(Ok: Boolean; const Err: string);
    procedure SplitAskExport;
    function IsSplitSource(const FN: string): Boolean;
    procedure SplitMarks(Sender: TObject);
    procedure SplitExportWork;
    procedure SplitExportDone(Ok: Boolean; const Err: string);
    procedure CueClick(Sender: TObject);
    procedure SplitBtnClick(Sender: TObject);
    procedure SplitMenuItem(Sender: TObject);
    procedure LoadPrefs;
    procedure SavePrefs;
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
  protected
    procedure BuildView; override;
    procedure UiBlock(out First, Last: PPointer); override;
    procedure KeepOnRelive(L: TFPList); override;
    procedure ReliveDone; override;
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
  StrUtils, IniFiles, tmk_brand, tmk_i18n, tmk_tools, tmk_sys, tmk_recent, tmk_proform, tmk_vnenc;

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

{ ───────── hộp thoại của tAud (tGKIT mục 7: đầu S(60) · nội dung cuộn · chân cố định, nút chính bên phải, Esc đóng) ───────── }

type
  TAudDlg = class(TForm)
  private
    procedure KeyDn(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FootResize(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure AltClick(Sender: TObject);
  public
    Hd: TTmkHeader;
    Body: TScrollBox;
    Foot: TPanel;
    OkBtn, AltBtn: TTmkButton;
    Y, CW: Integer;         // vị trí dòng kế tiếp, bề rộng nội dung
    constructor CreateDlg(AOwner: TComponent; const ASub, AOk: string; W: Integer);
    function AddText(const T: string; Muted: Boolean = False): TLabel;
    { dòng "nhãn · ô": trả về X của ô }
    function RowLabel(const Cap: string): Integer;
    procedure AddAlt(const Cap, AIcon: string);
    procedure SetOk(const Cap: string);
    procedure Finish;
  end;

  { bước 2 của Tách bài: danh sách bài (bỏ tích = gộp với bài trước), định dạng, thư mục, mẫu tên }
  TSplitDlg = class(TAudDlg)
  private
    procedure ChkChange(Sender: TObject);
    procedure DirClick(Sender: TObject);
  public
    Pts: TDoubles;
    Dur: Double;
    Titles: TStringArray;
    Chk: array of TCheckBox;
    Lbl1: TLabel;
    LblSum: TLabel;
    CbFmt: TTmkCombo;
    EdDir, EdPat: TEdit;
    OnToggle: TNotifyEvent;
    function IsOn(I: Integer): Boolean;
    function Count: Integer;
    function RowCap(I: Integer): string;
    procedure Refresh;
  end;

const
  SPLIT_EXT: array[0..5] of string = ('.mp3', '.m4a', '.flac', '.wav', '.ogg', '.opus');   {noi18n}
  SPLIT_FMT: array[0..5] of string = ('MP3', 'M4A (AAC)', 'FLAC', 'WAV', 'OGG', 'OPUS');   {noi18n}

{ chiều cao chữ T xuống dòng trong bề rộng W (đo bằng Canvas – nhãn chưa hiện thì AutoSize chưa tính được) }
function WrapH(F: TFont; const T: string; W: Integer): Integer;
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
      if ln = '' then cand := words[i] else cand := ln + ' ' + words[i];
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

constructor TAudDlg.CreateDlg(AOwner: TComponent; const ASub, AOk: string; W: Integer);
var
  ln: TPanel;
begin
  inherited CreateNew(AOwner, 1);
  Caption := ASub;
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu];
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  ClientWidth := Min(W, Screen.WorkAreaWidth - S(40));
  CW := ClientWidth - 2 * S(24) - S(16);
  Hd := TTmkHeader.Create(Self);
  Hd.Parent := Self;
  Hd.Align := alTop;
  Hd.Height := S(60);
  Hd.SubTitle := ASub;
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
  OkBtn.Height := S(36);
  OkBtn.OnClick := @OkClick;
  SetOk(AOk);
  Foot.OnResize := @FootResize;
  Body := TScrollBox.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.BorderStyle := bsNone;
  Body.Color := clWhite;
  Body.HorzScrollBar.Visible := False;
  Body.VertScrollBar.Tracking := True;
  Body.VertScrollBar.Increment := S(24);
  Y := S(16);
  KeyPreview := True;
  OnKeyDown := @KeyDn;   // Esc = đóng
end;

procedure TAudDlg.KeyDn(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and (Shift = []) then
  begin
    Key := 0;
    ModalResult := mrCancel;
  end;
end;

procedure TAudDlg.FootResize(Sender: TObject);
begin
  OkBtn.Left := Foot.ClientWidth - OkBtn.Width - S(24);
end;

procedure TAudDlg.OkClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TAudDlg.AltClick(Sender: TObject);
begin
  ModalResult := mrRetry;
end;

procedure TAudDlg.SetOk(const Cap: string);
begin
  OkBtn.Caption := Cap;
  OkBtn.FitWidth;
  OkBtn.Width := Max(OkBtn.Width, S(110));
  OkBtn.SetBounds(Foot.ClientWidth - OkBtn.Width - S(24), S(12), OkBtn.Width, S(36));
end;

procedure TAudDlg.AddAlt(const Cap, AIcon: string);
begin
  AltBtn := TTmkButton.Create(Self);
  AltBtn.Parent := Foot;
  AltBtn.Caption := Cap;
  AltBtn.Icon := AIcon;
  AltBtn.Height := S(36);
  AltBtn.FitWidth;
  AltBtn.SetBounds(S(24), S(12), AltBtn.Width, S(36));
  AltBtn.OnClick := @AltClick;
end;

function TAudDlg.AddText(const T: string; Muted: Boolean): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Body;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.Caption := T;
  if Muted then
    Result.Font.Color := ClrMuted
  else
    Result.Font.Color := ClrText;
  Result.SetBounds(S(24), Y, CW, WrapH(Result.Font, T, CW));
  Y := Y + Result.Height + S(10);
end;

function TAudDlg.RowLabel(const Cap: string): Integer;
var
  l: TLabel;
begin
  l := TLabel.Create(Self);
  l.Parent := Body;
  l.AutoSize := False;
  l.Caption := Cap;
  l.Font.Color := ClrText;
  l.Layout := tlCenter;
  l.SetBounds(S(24), Y, S(200), S(28));
  Result := S(24) + S(208);
end;

procedure TAudDlg.Finish;
begin
  ClientHeight := Min(S(60) + Y + S(8) + S(60), Screen.WorkAreaHeight * 85 div 100 - S(40));
end;

{ TSplitDlg }

function TSplitDlg.IsOn(I: Integer): Boolean;
begin
  Result := (I = 0) or ((I <= High(Chk)) and (Chk[I] <> nil) and Chk[I].Checked);
end;

function TSplitDlg.Count: Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(Pts) do
    if IsOn(i) then
      Inc(Result);
end;

{ "Bài 02 · từ 3:25.4 · dài 4:10.2 · Tên" – dài tính tới điểm tách kế tiếp đang bật }
function TSplitDlg.RowCap(I: Integer): string;
var
  j, n: Integer;
  e: Double;
begin
  n := 0;
  for j := 0 to I do
    if IsOn(j) then
      Inc(n);
  e := Dur;
  for j := I + 1 to High(Pts) do
    if IsOn(j) then
    begin
      e := Pts[j];
      Break;
    end;
  if IsOn(I) then
    Result := Format(_('Bài %.2d · từ %s · dài %s'), [n, TimeStr(Pts[I]), TimeStr(e - Pts[I])])
  else
    Result := Format(_('(gộp vào bài %.2d) · từ %s'), [n, TimeStr(Pts[I])]);
  if (I <= High(Titles)) and (Titles[I] <> '') then
    Result := Result + ' · ' + Titles[I];
end;

procedure TSplitDlg.Refresh;
var
  i: Integer;
begin
  Lbl1.Caption := RowCap(0);
  for i := 1 to High(Chk) do
    Chk[i].Caption := RowCap(i);
  SetOk(Format(_('Xuất %d bài'), [Count]));
  FootResize(nil);
end;

procedure TSplitDlg.ChkChange(Sender: TObject);
begin
  Refresh;
  if Assigned(OnToggle) then
    OnToggle(Self);
end;

procedure TSplitDlg.DirClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(nil);
  try
    d.Title := _('Chọn thư mục lưu các bài');
    if DirectoryExists(EdDir.Text) then
      d.InitialDir := EdDir.Text
    else
      d.InitialDir := ExtractFileDir(ExcludeTrailingPathDelimiter(EdDir.Text));
    if d.Execute then
      EdDir.Text := d.FileName;
  finally
    d.Free;
  end;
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

procedure TWaveView.SetMarkers(const M: TDoubles);
begin
  FMarks := Copy(M);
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
  // điểm tách bài: vạch dọc + số bài bắt đầu tại đó (bài 1 bắt đầu ở đầu file)
  if Length(FMarks) > 0 then
  begin
    c.Font.Size := FS(7);
    c.Font.Style := [fsBold];
    for i := 0 to High(FMarks) do
    begin
      x := XOf(FMarks[i]);
      if (x < -S(30)) or (x > Width + S(2)) then
        Continue;
      c.Pen.Color := ClrWarn;
      c.Pen.Width := Max(1, S(2) div 2 + 1);
      c.Line(x, WaveTop, x, Height);
      c.Pen.Width := 1;
      lbl := IntToStr(i + 2);
      c.Brush.Color := ClrWarn;
      c.Brush.Style := bsSolid;
      c.FillRect(Types.Rect(x, WaveTop, x + c.TextWidth(lbl) + S(8), WaveTop + c.TextHeight(lbl) + S(2)));
      c.Font.Color := clWhite;
      c.Brush.Style := bsClear;
      c.TextOut(x + S(4), WaveTop + S(1), lbl);
      c.Brush.Style := bsSolid;
    end;
    c.Font.Style := [];
  end;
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
  FSpOutFiles := TStringList.Create;
  LoadPrefs;
  FPlayTimer := TTimer.Create(Self);
  FPlayTimer.Interval := 50;
  FPlayTimer.Enabled := False;
  FPlayTimer.OnTimer := @PlayTick;
  BuildView;
end;

{ nút + hàng lệnh thứ hai + dạng sóng – dựng lại khi đổi ngôn ngữ / cỡ chữ (bản làm việc, hoàn tác, việc nền giữ nguyên) }
procedure TAudView.BuildView;
begin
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
  FSplitBtn := AddBtn(_('Tách bài…'), 'split', bkLight, @SplitBtnClick);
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
  FNormBtn := TTmkButton(FBar2.Controls[FBar2.ControlCount - 1]);
  Bar2Btn(_('Giảm ồn'), 'eraser', @DenoiseClick);
  Bar2Btn(_('Làm sạch giọng nói (AI)'), 'audio-waveform', @VoiceClick);
  Bar2Btn(_('Tốc độ…'), 'zap', @SpeedClick);
  Bar2Btn(_('Đổi tông…'), 'arrow-up-down', @PitchClick);
  Bar2Btn(_('Đảo ngược'), 'refresh-cw', @ReverseClick);
  Bar2Btn(_('Hiệu ứng khác'), 'sparkles', @FxClick);
  FFxBtn := TTmkButton(FBar2.Controls[FBar2.ControlCount - 1]);
  Bar2Btn(_('Phóng to đoạn chọn'), 'scan-search', @ZoomSelClick);
  Bar2Btn(_('Xem cả file'), 'layout-list', @ZoomAllClick);

  if Wave = nil then   // dựng lại: giữ dạng sóng cũ (dữ liệu đỉnh, vùng chọn, khung nhìn, điểm tách)
  begin
    Wave := TWaveView.Create(Self);
    Wave.OnChange := @WaveChange;
  end;
  Wave.Parent := Work;
  Wave.Align := alClient;
  Wave.BorderSpacing.Around := S(12);
  SetIdleHint(_('tAud · Mở file audio / video. Kéo chuột chọn đoạn, Space phát, lăn chuột phóng to, Ctrl+Z hoàn tác.'));
end;

procedure TAudView.UiBlock(out First, Last: PPointer);
begin
  First := @FUi0;
  Last := @FUi1;
end;

procedure TAudView.KeepOnRelive(L: TFPList);
begin
  L.Add(FPlayTimer);
  L.Add(Wave);
end;

procedure TAudView.ReliveDone;
begin
  Wave.Invalidate;
  if (FWork <> '') and not Busy then
    ShowInfo;   // dòng trạng thái theo ngôn ngữ mới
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
  FSpOutFiles.Free;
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
  if FDirty and (not AskAction(_('Có thay đổi chưa lưu. Bỏ và mở file khác?'), _('Bỏ thay đổi'))) then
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
    FAfterMsg := '';
    Fail(_('Không đọc được dạng sóng: ') + Err);
    Wave.SetData(nil, FDurTmp);   // bản làm việc đã đổi: bỏ dạng sóng cũ, giữ đúng thời lượng để chọn đoạn không lệch
    Exit;
  end;
  Wave.SetData(FPeaksTmp, FDurTmp);
  Wave.SetMarkers(nil);   // bản làm việc đổi → điểm tách cũ không còn đúng
  ShowInfo;
  if FAfterMsg <> '' then
  begin
    SetStatus(FAfterMsg);
    FAfterMsg := '';
  end;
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
begin
  if not Wave.HasSel then
  begin
    Apply(AF, Msg + ' · ' + _('cả file'));
    Exit;
  end;
  if Busy then
    Exit;
  FNext := TempName('.wav');
  ApplyArgs(SelArgs(AF, True, Wave.SelA, Wave.SelB, Wave.Duration, FWork, FNext), Msg + ' · ' + _('đoạn chọn'));
end;

{ tham số ffmpeg áp AF lên Src → Dst (WAV làm việc): Sel = chỉ đoạn A..B (cắt 3 phần → lọc phần giữa → nối lại).
  Không đụng control – gọi được từ luồng nền. }
function TAudView.SelArgs(const AF: string; Sel: Boolean; A, B, Dur: Double; const Src, Dst: string): TStringArray;
const
  FMT = 'aformat=sample_fmts=s16:sample_rates=44100:channel_layouts=stereo';   {noi18n}
var
  g, cat: string;
  n: Integer;
begin
  if not Sel then
    Exit(['-i', Src, '-af', AF, '-ar', IntToStr(WORK_RATE), '-c:a', 'pcm_s16le', Dst]);
  g := '';
  cat := '';
  n := 0;
  if A > 0.005 then
  begin
    g := g + Format('[0:a]atrim=end=%s,asetpts=PTS-STARTPTS,%s[p0];', [FNum(A), FMT]);
    cat := cat + '[p0]';
    Inc(n);
  end;
  g := g + Format('[0:a]atrim=start=%s:end=%s,asetpts=PTS-STARTPTS,%s,%s[p1];', [FNum(A), FNum(B), AF, FMT]);
  cat := cat + '[p1]';
  Inc(n);
  if B < Dur - 0.005 then
  begin
    g := g + Format('[0:a]atrim=start=%s,asetpts=PTS-STARTPTS,%s[p2];', [FNum(B), FMT]);
    cat := cat + '[p2]';
    Inc(n);
  end;
  g := g + cat + Format('concat=n=%d:v=0:a=1[out]', [n]);
  Result := ['-i', Src, '-filter_complex', g, '-map', '[out]', '-ar', IntToStr(WORK_RATE), '-c:a', 'pcm_s16le', Dst];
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

{ ───────── chuẩn hóa âm lượng theo nền tảng (EBU R128, đo 2 lần) ───────── }

function DecSep: Char;
begin
  if IsVi then Result := ',' else Result := '.';
end;

{ tên mức chuẩn để hiện: "YouTube · −14,0 LUFS" }
function LoudPresetName(I: Integer): string;
var
  v: string;
begin
  if I = 4 then
    Result := _('Phát thanh / truyền hình (EBU R128)')
  else
    Result := LOUD_PRESETS[I].Name;
  v := LufsStr(LOUD_PRESETS[I].I, DecSep);
  if Copy(v, Length(v) - 1, 2) = DecSep + '0' then
    SetLength(v, Length(v) - 2);   // −14,0 → −14
  Result := Result + ' · ' + v + ' LUFS';
end;

function AudIni: TIniFile;
begin
  ForceDirectories(DataDir);
  Result := TIniFile.Create(DataDir + 'aud.ini');   {noi18n}
end;

procedure TAudView.LoadPrefs;
var
  ini: TIniFile;
begin
  FLoudIdx := 0;
  FSpThresh := -40;
  FSpMinSil := 2;
  FSpMinTrack := 30;
  FSpFmt := 0;
  FSpPattern := '{nn} - {name}';   {noi18n}
  FBatchNorm := -1;
  try
    ini := AudIni;
    try
      FLoudIdx := EnsureRange(ini.ReadInteger('loudnorm', 'preset', 0), 0, LOUD_PRESET_COUNT - 1);
      FSpThresh := EnsureRange(ini.ReadInteger('split', 'threshold', -40), -60, -30);
      FSpMinSil := EnsureRange(StrToFloatDef(ini.ReadString('split', 'min_silence', '2'), 2, DotFmt), 0.5, 5);
      FSpMinTrack := EnsureRange(ini.ReadInteger('split', 'min_track', 30), 5, 900);
      FSpFmt := EnsureRange(ini.ReadInteger('split', 'format', 0), 0, 5);
      FSpPattern := ini.ReadString('split', 'pattern', FSpPattern);
      FBatchNorm := EnsureRange(ini.ReadInteger('batch', 'loudnorm', -1), -1, LOUD_PRESET_COUNT - 1);
    finally
      ini.Free;
    end;
  except
    // không đọc được cấu hình → giữ mặc định
  end;
end;

procedure TAudView.SavePrefs;
var
  ini: TIniFile;
begin
  try
    ini := AudIni;
    try
      ini.WriteInteger('loudnorm', 'preset', FLoudIdx);
      ini.WriteInteger('split', 'threshold', FSpThresh);
      ini.WriteString('split', 'min_silence', FNum(FSpMinSil));
      ini.WriteInteger('split', 'min_track', FSpMinTrack);
      ini.WriteInteger('split', 'format', FSpFmt);
      ini.WriteString('split', 'pattern', FSpPattern);
      ini.WriteInteger('batch', 'loudnorm', FBatchNorm);
    finally
      ini.Free;
    end;
  except
    // thư mục dữ liệu chỉ đọc – bỏ qua
  end;
end;

procedure TAudView.NormClick(Sender: TObject);
var
  i: Integer;
  mi: TMenuItem;
  p: TPoint;
begin
  if not NeedFile then
    Exit;
  if FNormMenu = nil then
  begin
    FNormMenu := TTmkPopup.Create(Self);
    for i := 0 to LOUD_PRESET_COUNT - 1 do
    begin
      mi := TMenuItem.Create(FNormMenu);
      mi.Caption := LoudPresetName(i);
      mi.Tag := i;
      mi.OnClick := @NormItem;
      FNormMenu.Items.Add(mi);
    end;
  end;
  for i := 0 to FNormMenu.Items.Count - 1 do
    FNormMenu.Items[i].Checked := i = FLoudIdx;
  p := FNormBtn.ClientToScreen(Point(0, FNormBtn.Height + S(2)));
  FNormMenu.PopUp(p.X, p.Y);
end;

procedure TAudView.NormItem(Sender: TObject);
begin
  if Busy or not NeedFile then
    Exit;
  FLoudIdx := EnsureRange(TMenuItem(Sender).Tag, 0, LOUD_PRESET_COUNT - 1);
  SavePrefs;
  StopPlay;
  FLnSel := Wave.HasSel;
  FLnA := Wave.SelA;
  FLnB := Wave.SelB;
  FLnDur := Wave.Duration;
  FNext := TempName('.wav');
  RunWork(@LoudWork, Format(_('Đang chuẩn hóa âm lượng (%s) – đo rồi áp'), [LoudPresetName(FLoudIdx)]) + ' · ' +
    IfThen(FLnSel, _('đoạn chọn'), _('cả file')), @LoudDone);
end;

{ -y -hide_banner -nostdin -nostats + A (chạy ffmpeg bằng RunCapture, đọc được stderr) }
function WithHead(const A: TStringArray): TStringArray;
var
  i: Integer;
begin
  Result := nil;
  SetLength(Result, Length(A) + 4);
  Result[0] := '-y';
  Result[1] := '-hide_banner';
  Result[2] := '-nostdin';
  Result[3] := '-nostats';
  for i := 0 to High(A) do
    Result[i + 4] := A[i];
end;

{ luồng nền: lần 1 đo (print_format=json), lần 2 áp với số đo → chuẩn hóa tuyến tính, không méo }
procedure TAudView.LoudWork;
var
  o: string;
  pre: TLoudPreset;
  a: TStringArray;
  rc: Integer;
begin
  pre := LOUD_PRESETS[FLoudIdx];
  if FLnSel then
    rc := RunCapture(FFmpegExe, ['-hide_banner', '-nostdin', '-nostats', '-ss', FNum(FLnA), '-t', FNum(FLnB - FLnA),
      '-i', FWork, '-af', LoudMeasureAF(pre), '-f', 'null', '-'], o, 0)
  else
    rc := RunCapture(FFmpegExe, ['-hide_banner', '-nostdin', '-nostats', '-i', FWork, '-af', LoudMeasureAF(pre),
      '-f', 'null', '-'], o, 0);
  if CaptureCancelled then
    raise Exception.Create(_('đã dừng'));
  if rc <> 0 then
    raise Exception.Create(TailLines(o, 4));
  if not ParseLoudJson(o, FLnIn) then
    raise Exception.Create(_('Không đo được độ to – đoạn im lặng hoặc quá ngắn (cần ít nhất 0,5 giây có tiếng).'));
  a := SelArgs(LoudApplyAF(pre, FLnIn, WORK_RATE), FLnSel, FLnA, FLnB, FLnDur, FWork, FNext);
  rc := RunCapture(FFmpegExe, WithHead(a), o, 0);
  if CaptureCancelled then
    raise Exception.Create(_('đã dừng'));
  if (rc <> 0) or (FileSizeOf(FNext) <= 44) then
    raise Exception.Create(TailLines(o, 4));
  if not ParseLoudJson(o, FLnOut) then
    FLnOut.OutI := 99;   // không đọc được số sau – vẫn nhận kết quả
end;

procedure TAudView.LoudDone(Ok: Boolean; const Err: string);
var
  t: string;
begin
  if not Ok then
  begin
    DeleteFile(FNext);
    Fail(_('Không chuẩn hóa được: ') + Err);
    Exit;
  end;
  t := Format(_('%s · Trước: %s LUFS · đỉnh %s dBTP → Sau: %s LUFS'),
    [LoudPresetName(FLoudIdx), LufsStr(FLnIn.InI, DecSep), LufsStr(FLnIn.InTP, DecSep),
     IfThen(FLnOut.OutI < 0, LufsStr(FLnOut.OutI, DecSep), '?')]);
  if FLnOut.OutTP < 99 then
    t := t + Format(_(' · đỉnh %s dBTP'), [LufsStr(FLnOut.OutTP, DecSep)]);
  if (FLnOut.OutI < 0) and not FLnOut.Linear then
    t := t + ' · ' + _('đã nén đỉnh để không vượt mức');
  ApplyDone(True, '');
  FAfterMsg := t;
end;

{ ───────── làm sạch giọng nói (RNNoise – arnndn) ───────── }

procedure TAudView.VoiceClick(Sender: TObject);
begin
  if not NeedFile or Busy then
    Exit;
  if RnnoiseModelReady then
    VoiceApply
  else
    RunWork(@RnnWork, _('Đang tải mô hình làm sạch giọng nói (0,3 MB)…'), @RnnDone);
end;

procedure TAudView.RnnWork;
var
  e: string;
begin
  if not DownloadRnnoiseModel(nil, e) then
    raise Exception.Create(e);
end;

procedure TAudView.RnnDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(Err);
    Exit;
  end;
  VoiceApply;
end;

procedure TAudView.VoiceApply;
begin
  if FWork = '' then
    Exit;
  // RNNoise (mạng nơ-ron hồi quy, mô hình gốc của Xiph) – bỏ tiếng ồn nền, quạt, máy lạnh… giữ giọng nói
  ApplySel('arnndn=m=' + FilterPath(RnnoiseModelPath), _('Làm sạch giọng nói (AI)'));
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
  dlg2: TAudDlg;
  cbF, cbN: TTmkCombo;
  x, i: Integer;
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
  dlg2 := TAudDlg.CreateDlg(Self, _('Chuyển định dạng hàng loạt'), _('Bắt đầu'), S(560));
  try
    dlg2.AddText(Format(_('Chuyển mọi file audio trong %s sang định dạng mới (kết quả ở thư mục con tMediaKit).'), [d]));
    x := dlg2.RowLabel(_('Định dạng'));
    cbF := TTmkCombo.Create(dlg2);
    cbF.Parent := dlg2.Body;
    for i := 0 to High(SPLIT_FMT) do
      cbF.Items.Add(SPLIT_FMT[i]);
    cbF.ItemIndex := FSpFmt;
    cbF.SetBounds(x, dlg2.Y, S(170), S(28));
    dlg2.Y := dlg2.Y + S(38);
    x := dlg2.RowLabel(_('Chuẩn hóa âm lượng'));
    cbN := TTmkCombo.Create(dlg2);
    cbN.Parent := dlg2.Body;
    cbN.Items.Add(_('Không chuẩn hóa'));
    for i := 0 to LOUD_PRESET_COUNT - 1 do
      cbN.Items.Add(LoudPresetName(i));
    cbN.ItemIndex := EnsureRange(FBatchNorm + 1, 0, LOUD_PRESET_COUNT);
    cbN.SetBounds(x, dlg2.Y, S(24) + dlg2.CW - x, S(28));
    dlg2.Y := dlg2.Y + S(44);
    dlg2.AddText(_('Chuẩn hóa đo độ to từng file rồi chỉnh về đúng mức của nền tảng (EBU R128, đỉnh −1 dBTP) – chậm gấp đôi.'), True);
    dlg2.Finish;
    if dlg2.ShowModal <> mrOk then
      Exit;
    fmt := Copy(SPLIT_EXT[EnsureRange(cbF.ItemIndex, 0, High(SPLIT_EXT))], 2, 9);
    FBatchNorm := cbN.ItemIndex - 1;
    FSpFmt := EnsureRange(cbF.ItemIndex, 0, High(SPLIT_EXT));
  finally
    dlg2.Free;
  end;
  SavePrefs;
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

{ tần số lấy mẫu của luồng tiếng đầu tiên (loudnorm xuất 192 kHz – trả về đúng tần số gốc); lỗi → 44100 }
function SampleRateOf(const FN: string): Integer;
var
  o: string;
begin
  Result := 44100;
  if RunCapture(FFprobeExe, ['-v', 'error', '-select_streams', 'a:0', '-show_entries', 'stream=sample_rate',
    '-of', 'csv=p=0', FN], o, 30000) = 0 then
    Result := StrToIntDef(Trim(o), 44100);
  if (Result < 8000) or (Result > 192000) then
    Result := 44100;
end;

procedure TAudView.BatchWork;
var
  i, j, n: Integer;
  args: array of string;
  enc: TStringArray;
  err, o, dst: string;
  st: TLoudStats;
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
    if FBatchNorm >= 0 then
    begin
      // lần 1: đo; im lặng / không đo được → giữ nguyên âm lượng file đó
      if (RunCapture(FFmpegExe, ['-hide_banner', '-nostdin', '-nostats', '-i', FBatch[i], '-vn', '-af',
        LoudMeasureAF(LOUD_PRESETS[FBatchNorm]), '-f', 'null', '-'], o, 0) = 0) and ParseLoudJson(o, st) then
      begin
        SetLength(args, n + 2);
        args[n] := '-af';
        args[n + 1] := LoudApplyAF(LOUD_PRESETS[FBatchNorm], st, SampleRateOf(FBatch[i]));
        n := n + 2;
      end;
      if CaptureCancelled then
        Break;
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
    begin
      if CaptureCancelled then
      begin
        DeleteFile(args[High(args)]);   // bị Dừng giữa file → không để file cụt
        Break;
      end;
      Inc(FBatchFail);
    end;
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

{ ───────── tách thành nhiều bài (khoảng lặng / file .cue) ───────── }

procedure TAudView.SplitBtnClick(Sender: TObject);
var
  mi: TMenuItem;
  p: TPoint;
begin
  if FSplitMenu = nil then
  begin
    FSplitMenu := TTmkPopup.Create(Self);
    mi := TMenuItem.Create(FSplitMenu);
    mi.Caption := _('Tách theo khoảng lặng…');
    mi.Tag := 0;
    mi.OnClick := @SplitMenuItem;
    FSplitMenu.Items.Add(mi);
    mi := TMenuItem.Create(FSplitMenu);
    mi.Caption := _('Tách theo file .cue…');
    mi.Tag := 1;
    mi.OnClick := @SplitMenuItem;
    FSplitMenu.Items.Add(mi);
    FSplitMenu.SetIcons(['split', 'file-text']);
  end;
  p := FSplitBtn.ClientToScreen(Point(0, FSplitBtn.Height + S(2)));
  FSplitMenu.PopUp(p.X, p.Y);
end;

procedure TAudView.SplitMenuItem(Sender: TObject);
begin
  if TMenuItem(Sender).Tag = 0 then
    SplitClick
  else
    CueClick(nil);
end;

procedure TAudView.SplitClick;
var
  dlg: TAudDlg;
  spTh, spTr: TTmkSpin;
  edSil: TEdit;
  x: Integer;
  fs: TFormatSettings;
begin
  if not NeedFile or Busy then
    Exit;
  dlg := TAudDlg.CreateDlg(Self, _('Tách thành nhiều bài'), _('Tìm điểm tách'), S(560));
  try
    dlg.AddText(_('Tìm các khoảng lặng giữa các bài để tách một bản ghi dài (buổi diễn, băng cassette, đĩa than…) thành từng bài. Điểm tách hiện trên dạng sóng để bạn xem và bỏ bớt trước khi xuất.'));
    x := dlg.RowLabel(_('Ngưỡng im lặng (dB)'));
    spTh := TTmkSpin.Create(dlg);
    spTh.Parent := dlg.Body;
    spTh.MinValue := -60;
    spTh.MaxValue := -30;
    spTh.Value := FSpThresh;
    spTh.SetBounds(x, dlg.Y, S(120), S(28));
    dlg.Y := dlg.Y + S(38);
    x := dlg.RowLabel(_('Khoảng lặng tối thiểu (giây)'));
    edSil := TEdit.Create(dlg);
    edSil.Parent := dlg.Body;
    fs := DotFmt;
    fs.DecimalSeparator := DecSep;
    edSil.Text := FormatFloat('0.0', FSpMinSil, fs);
    edSil.SetBounds(x, dlg.Y, S(120), S(28));
    dlg.Y := dlg.Y + S(38);
    x := dlg.RowLabel(_('Bài ngắn nhất (giây)'));
    spTr := TTmkSpin.Create(dlg);
    spTr.Parent := dlg.Body;
    spTr.MinValue := 5;
    spTr.MaxValue := 900;
    spTr.Increment := 5;
    spTr.Value := FSpMinTrack;
    spTr.SetBounds(x, dlg.Y, S(120), S(28));
    dlg.Y := dlg.Y + S(44);
    dlg.AddText(_('Ngưỡng −60 … −30 dB (mặc định −40): bản thu có tiếng ồn nền thì tăng lên (VD −35). Khoảng lặng 0,5 … 5 giây (mặc định 2). Bài ngắn hơn mức "bài ngắn nhất" được gộp vào bài sau.'), True);
    dlg.Finish;
    if dlg.ShowModal <> mrOk then
      Exit;
    FSpThresh := spTh.Value;
    FSpMinSil := EnsureRange(StrToFloatDef(StringReplace(Trim(edSil.Text), ',', '.', []), FSpMinSil, DotFmt), 0.5, 5);
    FSpMinTrack := spTr.Value;
  finally
    dlg.Free;
  end;
  SavePrefs;
  StopPlay;
  FSpFromCue := False;
  FSpCueSrc := '';
  FSpInput := FWork;
  FSpSrcName := FSrc;
  FSpDur := Wave.Duration;
  FSpTitles := nil;
  FSpPerf := nil;
  FSpAlbum := '';
  FSpAlbumPerf := '';
  RunWork(@SplitWork, _('Đang tìm khoảng lặng'), @SplitDetectDone);
end;

{ luồng nền: silencedetect trên bản làm việc → điểm tách }
procedure TAudView.SplitWork;
var
  o: string;
  rc, i: Integer;
  pts: TDoubles;
begin
  rc := RunCapture(FFmpegExe, ['-hide_banner', '-nostdin', '-nostats', '-i', FSpInput, '-af',
    Format('silencedetect=noise=%ddB:d=%s', [FSpThresh, FNum(FSpMinSil)]), '-f', 'null', '-'], o, 0);   {noi18n}
  if CaptureCancelled then
    raise Exception.Create(_('đã dừng'));
  if rc <> 0 then
    raise Exception.Create(TailLines(o, 4));
  pts := SplitPoints(ParseSilences(o, FSpDur), FSpDur, FSpMinTrack);
  FSpPts := nil;
  SetLength(FSpPts, Length(pts) + 1);
  FSpPts[0] := 0;
  for i := 0 to High(pts) do
    FSpPts[i + 1] := pts[i];
end;

procedure TAudView.SplitDetectDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(_('Không tìm được khoảng lặng: ') + Err);
    Exit;
  end;
  if Length(FSpPts) < 2 then
  begin
    Info(_('Không tìm thấy khoảng lặng nào đủ dài để tách. Thử tăng ngưỡng (VD −35 dB) hoặc giảm khoảng lặng tối thiểu.'));
    SplitClick;
    Exit;
  end;
  SplitAskExport;
end;

procedure TAudView.SplitMarks(Sender: TObject);
var
  d: TSplitDlg;
  m: TDoubles;
  i, n: Integer;
begin
  // file .cue của file khác với file đang mở → vạch trên dạng sóng không đúng chỗ, không vẽ
  if FSpFromCue and not SameFileName(ExpandFileName(FSpSrcName), FSrc) then
    Exit;
  d := TSplitDlg(Sender);
  m := nil;
  n := 0;
  for i := 1 to High(d.Pts) do
    if d.IsOn(i) then
    begin
      SetLength(m, n + 1);
      m[n] := d.Pts[i];
      Inc(n);
    end;
  Wave.SetMarkers(m);
end;

{ FN là file nguồn của lần tách (file audio đang đọc, file gốc, bản làm việc, file .cue đã mở) – so cả liên kết / hard link }
function TAudView.IsSplitSource(const FN: string): Boolean;

  function Same(const B: string): Boolean;
  begin
    Result := (B <> '') and (SameFileName(ExpandFileName(FN), ExpandFileName(B)) or SameFileIdentity(FN, B));
  end;

begin
  Result := Same(FSpInput) or Same(FSpSrcName) or Same(FSrc) or Same(FWork) or Same(FSpCueSrc);
end;

procedure TAudView.SplitAskExport;
var
  dlg: TSplitDlg;
  i, j, k, x, r, nOn, nExist: Integer;
  b: TTmkButton;
  base, title, nm: string;
  used: TStringList;
begin
  base := ChangeFileExt(ExtractFileName(FSpSrcName), '');
  dlg := TSplitDlg.CreateDlg(Self, IfThen(FSpFromCue, _('Tách theo file .cue'), _('Tách thành nhiều bài')), _('Xuất'), S(600));
  try
    dlg.Pts := FSpPts;
    dlg.Dur := FSpDur;
    dlg.Titles := FSpTitles;
    if FSpFromCue then
      dlg.AddText(Format(_('File .cue có %d bài · nguồn: %s. Bỏ tích một bài để gộp nó vào bài trước.'),
        [Length(FSpPts), ExtractFileName(FSpInput)]))
    else
      dlg.AddText(Format(_('Tìm thấy %d điểm tách (vạch cam đánh số trên dạng sóng). Bỏ tích một bài để gộp nó vào bài trước.'),
        [High(FSpPts)]));
    x := dlg.RowLabel(_('Định dạng'));
    dlg.CbFmt := TTmkCombo.Create(dlg);
    dlg.CbFmt.Parent := dlg.Body;
    for i := 0 to High(SPLIT_FMT) do
      dlg.CbFmt.Items.Add(SPLIT_FMT[i]);
    dlg.CbFmt.ItemIndex := FSpFmt;
    dlg.CbFmt.SetBounds(x, dlg.Y, S(170), S(28));
    dlg.Y := dlg.Y + S(38);
    x := dlg.RowLabel(_('Thư mục lưu'));
    b := TTmkButton.Create(dlg);
    b.Parent := dlg.Body;
    b.Caption := _('Chọn…');
    b.Icon := 'folder-open';
    b.FitWidth;
    b.OnClick := @dlg.DirClick;
    b.SetBounds(S(24) + dlg.CW - b.Width, dlg.Y + (S(28) - b.Height) div 2, b.Width, b.Height);
    dlg.EdDir := TEdit.Create(dlg);
    dlg.EdDir.Parent := dlg.Body;
    dlg.EdDir.Text := ExtractFilePath(FSpSrcName) + base + ' – ' + _('các bài');
    dlg.EdDir.SetBounds(x, dlg.Y, b.Left - S(8) - x, S(28));
    dlg.Y := dlg.Y + S(38);
    x := dlg.RowLabel(_('Tên file'));
    dlg.EdPat := TEdit.Create(dlg);
    dlg.EdPat.Parent := dlg.Body;
    dlg.EdPat.Text := FSpPattern;
    dlg.EdPat.SetBounds(x, dlg.Y, S(24) + dlg.CW - x, S(28));
    dlg.Y := dlg.Y + S(34);
    dlg.AddText(_('{nn} = số bài (01, 02…) · {n} = số bài (1, 2…) · {name} = tên bài trong file .cue, không có thì tên file gốc'), True);
    dlg.Y := dlg.Y + S(4);
    dlg.Lbl1 := TLabel.Create(dlg);
    dlg.Lbl1.Parent := dlg.Body;
    dlg.Lbl1.AutoSize := False;
    dlg.Lbl1.Layout := tlCenter;
    dlg.Lbl1.Font.Color := ClrText;
    dlg.Lbl1.SetBounds(S(24) + S(26), dlg.Y, dlg.CW - S(26), S(24));
    dlg.Y := dlg.Y + S(28);
    SetLength(dlg.Chk, Length(FSpPts));
    dlg.Chk[0] := nil;
    for i := 1 to High(FSpPts) do
    begin
      dlg.Chk[i] := TCheckBox.Create(dlg);
      dlg.Chk[i].Parent := dlg.Body;
      dlg.Chk[i].Checked := True;
      dlg.Chk[i].SetBounds(S(24), dlg.Y, dlg.CW, S(24));
      dlg.Chk[i].OnChange := @dlg.ChkChange;
      dlg.Y := dlg.Y + S(28);
    end;
    dlg.OnToggle := @SplitMarks;
    if not FSpFromCue then
      dlg.AddAlt(_('Dò lại…'), 'refresh-cw');
    dlg.Refresh;
    dlg.Finish;
    SplitMarks(dlg);
    r := dlg.ShowModal;
    if r = mrRetry then
    begin
      Wave.SetMarkers(nil);
      SplitClick;
      Exit;
    end;
    if r <> mrOk then
    begin
      Wave.SetMarkers(nil);
      Exit;
    end;
    FSpFmt := EnsureRange(dlg.CbFmt.ItemIndex, 0, High(SPLIT_EXT));
    FSpPattern := Trim(dlg.EdPat.Text);
    FSpDir := Trim(dlg.EdDir.Text);
    SetLength(FSpOn, Length(FSpPts));
    for i := 0 to High(FSpPts) do
      FSpOn[i] := dlg.IsOn(i);
  finally
    dlg.Free;
  end;
  SavePrefs;
  if FSpDir = '' then
  begin
    Fail(_('Chưa chọn thư mục lưu.'));
    Exit;
  end;
  FSpDir := IncludeTrailingPathDelimiter(ExpandFileName(FSpDir));
  FSpExt := SPLIT_EXT[FSpFmt];
  // kế hoạch xuất: mỗi điểm bật → một bài tới điểm bật kế tiếp
  FSpOutFiles.Clear;
  FSpA := nil;
  FSpB := nil;
  FSpTT := nil;
  FSpTP := nil;
  nOn := 0;
  for i := 0 to High(FSpPts) do
    if FSpOn[i] then
      Inc(nOn);
  SetLength(FSpA, nOn);
  SetLength(FSpB, nOn);
  SetLength(FSpTT, nOn);
  SetLength(FSpTP, nOn);
  used := TStringList.Create;
  try
    used.CaseSensitive := False;
    k := 0;
    nExist := 0;
    for i := 0 to High(FSpPts) do
    begin
      if not FSpOn[i] then
        Continue;
      FSpA[k] := FSpPts[i];
      FSpB[k] := FSpDur;
      for j := i + 1 to High(FSpPts) do
        if FSpOn[j] then
        begin
          FSpB[k] := FSpPts[j];
          Break;
        end;
      title := '';
      if i <= High(FSpTitles) then
        title := FSpTitles[i];
      FSpTT[k] := title;
      if i <= High(FSpPerf) then
        FSpTP[k] := FSpPerf[i];
      if title = '' then
        title := base;
      nm := SafeFileName(TrackName(FSpPattern, k + 1, title));
      if (nm = '') or (used.IndexOf(nm) >= 0) then
        nm := nm + Format(' (%d)', [k + 1]);
      used.Add(nm);
      nm := FSpDir + nm + FSpExt;
      // file kết quả trùng chính file audio gốc (cùng thư mục, mẫu tên ra đúng tên gốc) → ffmpeg sẽ ghi đè file đang đọc
      if IsSplitSource(nm) then
      begin
        Fail(Format(_('File kết quả trùng file gốc: %s – đổi thư mục lưu hoặc mẫu tên.'), [ExtractFileName(nm)]));
        Exit;
      end;
      if PathTaken(nm) then
        Inc(nExist);
      FSpOutFiles.Add(nm);
      Inc(k);
    end;
  finally
    used.Free;
  end;
  // file .cue kết quả: không bao giờ ghi đè file .cue đang tách (cùng tên trong cùng thư mục) → đổi tên "… (2).cue"
  nm := FSpDir + SafeFileName(IfThen(FSpAlbum <> '', FSpAlbum, base));
  FSpCue := nm + '.cue';   {noi18n}
  k := 2;
  while IsSplitSource(FSpCue) and (k < 1000) do
  begin
    FSpCue := nm + Format(' (%d).cue', [k]);   {noi18n}
    Inc(k);
  end;
  if PathTaken(FSpCue) then
    Inc(nExist);
  if (nExist > 0) and (not AskAction(Format(_('Thư mục đã có %d file trùng tên. Ghi đè?'), [nExist]), _('Ghi đè'))) then
    Exit;
  FSpFail := 0;
  FSpErr := '';
  RunWork(@SplitExportWork, Format(_('Đang xuất %d bài → %s'), [FSpOutFiles.Count, FSpDir]), @SplitExportDone);
end;

{ luồng nền: mỗi bài một lần ffmpeg (mã hóa lại từ nguồn, gắn tên / số bài) + file .cue }
procedure TAudView.SplitExportWork;
var
  i, j, n: Integer;
  enc: TStringArray;
  args: array of string;
  err, cue: string;
  files, titles: array of string;
  fsm: TFileStream;
  bom: string;

  procedure Add(const V: string);
  begin
    SetLength(args, n + 1);
    args[n] := V;
    Inc(n);
  end;

begin
  if not ForceDirectories(FSpDir) then
    raise Exception.Create(_('Không tạo được thư mục: ') + FSpDir);
  enc := AudEncArgs(FSpExt);
  SetLength(files, FSpOutFiles.Count);
  SetLength(titles, FSpOutFiles.Count);
  for i := 0 to FSpOutFiles.Count - 1 do
  begin
    if CaptureCancelled then
      raise Exception.Create(_('đã dừng'));
    args := nil;
    n := 0;
    Add('-ss');
    Add(FNum(FSpA[i]));
    Add('-t');
    Add(FNum(Max(0.01, FSpB[i] - FSpA[i])));
    Add('-i');
    Add(FSpInput);
    Add('-vn');
    Add('-map_metadata');
    Add('-1');
    titles[i] := FSpTT[i];
    if titles[i] = '' then
      titles[i] := ChangeFileExt(ExtractFileName(FSpOutFiles[i]), '');
    Add('-metadata');
    Add('title=' + titles[i]);
    Add('-metadata');
    Add(Format('track=%d/%d', [i + 1, FSpOutFiles.Count]));
    if FSpAlbum <> '' then
    begin
      Add('-metadata');
      Add('album=' + FSpAlbum);
    end;
    if FSpTP[i] <> '' then
    begin
      Add('-metadata');
      Add('artist=' + FSpTP[i]);
    end;
    for j := 0 to High(enc) do
      Add(enc[j]);
    Add(FSpOutFiles[i]);
    files[i] := FSpOutFiles[i];
    if not FFRun(args, err) then
    begin
      DeleteFile(FSpOutFiles[i]);   // bị Dừng giữa chừng / lỗi → không để file cụt
      if CaptureCancelled then
        raise Exception.Create(_('đã dừng'));
      Inc(FSpFail);
      FSpErr := err;
    end;
  end;
  // CUE: mỗi bài một FILE (INDEX 01 00:00:00) – đi kèm các file đã tách, không phụ thuộc file gốc
  cue := BuildCue(FSpAlbum, FSpAlbumPerf, files, titles);
  bom := #$EF#$BB#$BF;
  fsm := TFileStream.Create(FSpCue, fmCreate);
  try
    fsm.WriteBuffer(bom[1], Length(bom));
    if cue <> '' then
      fsm.WriteBuffer(cue[1], Length(cue));
  finally
    fsm.Free;
  end;
end;

procedure TAudView.SplitExportDone(Ok: Boolean; const Err: string);
var
  n: Integer;
begin
  if not Ok then
  begin
    Fail(_('Không xuất được: ') + Err);
    Exit;
  end;
  n := FSpOutFiles.Count - FSpFail;
  if FSpFail > 0 then
    Fail(Format(_('Đã xuất %d / %d bài, lỗi %d: %s'), [n, FSpOutFiles.Count, FSpFail, FSpErr]))
  else
  begin
    SetStatus(Format(_('Đã xuất %d bài + file .cue vào %s'), [n, FSpDir]));
    if AskAction(Format(_('Đã xuất %d bài + file .cue vào %s'), [n, FSpDir]) + LineEnding + LineEnding +
      _('Mở thư mục?'), _('Mở thư mục')) then
      OpenInShell(FSpDir);
  end;
end;

{ Tách theo file .cue: đọc TRACK / INDEX 01 / TITLE / PERFORMER, tìm file audio đi kèm, tách thẳng từ file gốc }
procedure TAudView.CueClick(Sender: TObject);
const
  EXTS: array[0..8] of string = ('.flac', '.wav', '.ape', '.wv', '.mp3', '.m4a', '.ogg', '.opus', '.aiff');   {noi18n}
var
  fn, audio, err, raw: string;
  sheet: TCueSheet;
  sl: TStringList;
  fsm: TFileStream;
  minf: TMediaInfo;
  i, n: Integer;
begin
  if Busy then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@CueClick);
    Exit;
  end;
  if not AskOpen(_('File CUE') + '|*.cue|' + _('Mọi file') + '|*.*', fn) then
    Exit;
  raw := '';
  try
    fsm := TFileStream.Create(fn, fmOpenRead or fmShareDenyNone);
    try
      if fsm.Size > 4 * 1024 * 1024 then
        raise Exception.Create(_('File quá lớn'));
      SetLength(raw, fsm.Size);
      if raw <> '' then
        fsm.ReadBuffer(raw[1], Length(raw));
    finally
      fsm.Free;
    end;
  except
    on E: Exception do
    begin
      Fail(_('Không đọc được file: ') + E.Message);
      Exit;
    end;
  end;
  // CUE cũ thường ghi bằng bảng mã Windows / TCVN3 / VNI – đoán & đổi sang UTF-8
  if not ParseCue(VnDecode(raw), sheet, err) then
  begin
    CueFree(sheet);
    Fail(_('File .cue không đúng định dạng: ') + err);
    Exit;
  end;
  try
    if sheet.Files.Count > 1 then
    begin
      Fail(_('File .cue này gồm nhiều file audio (mỗi bài một file) – các bài đã được tách sẵn.'));
      Exit;
    end;
    audio := '';
    if sheet.Files.Count = 1 then
      audio := ExtractFilePath(fn) + ExtractFileName(StringReplace(sheet.Files[0], '\', PathDelim, [rfReplaceAll]));
    if (audio = '') or not FileExists(audio) then
    begin
      // tên trong FILE hay bị sai đuôi (đã đổi WAV → FLAC) hoặc khác tên – thử cùng tên với .cue
      sl := TStringList.Create;
      try
        if audio <> '' then
          for i := 0 to High(EXTS) do
            sl.Add(ChangeFileExt(audio, EXTS[i]));
        for i := 0 to High(EXTS) do
          sl.Add(ChangeFileExt(fn, EXTS[i]));
        audio := '';
        for i := 0 to sl.Count - 1 do
          if FileExists(sl[i]) then
          begin
            audio := sl[i];
            Break;
          end;
      finally
        sl.Free;
      end;
    end;
    if audio = '' then
    begin
      Info(_('Không thấy file audio mà file .cue nhắc tới – chọn file audio.'));
      if not AskOpen(_('Audio') + '|*.flac;*.wav;*.ape;*.wv;*.mp3;*.m4a;*.ogg;*.opus;*.aif;*.aiff|' + _('Mọi file') + '|*.*', audio) then
        Exit;
    end;
    minf := Probe(audio);
    if not minf.HasAudio or (minf.Duration <= 0) then
    begin
      Fail(_('File không có âm thanh: ') + ExtractFileName(audio));
      Exit;
    end;
    FSpPts := nil;
    FSpTitles := nil;
    FSpPerf := nil;
    n := 0;
    for i := 0 to High(sheet.Tracks) do
    begin
      if sheet.Tracks[i].Start >= minf.Duration - 0.5 then
        Break;   // mốc vượt độ dài file – CUE của bản khác
      SetLength(FSpPts, n + 1);
      SetLength(FSpTitles, n + 1);
      SetLength(FSpPerf, n + 1);
      FSpPts[n] := sheet.Tracks[i].Start;
      FSpTitles[n] := sheet.Tracks[i].Title;
      FSpPerf[n] := sheet.Tracks[i].Performer;
      Inc(n);
    end;
    if n = 0 then
    begin
      Fail(_('Mốc thời gian trong file .cue vượt quá độ dài file audio.'));
      Exit;
    end;
    FSpAlbum := sheet.Title;
    FSpAlbumPerf := sheet.Performer;
  finally
    CueFree(sheet);
  end;
  FSpFromCue := True;
  FSpCueSrc := fn;
  FSpInput := audio;
  FSpSrcName := audio;
  FSpDur := minf.Duration;
  SplitAskExport;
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
