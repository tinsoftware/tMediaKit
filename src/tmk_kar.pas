{ tMediaKit – tKar · Làm karaoke (giao diện). Lõi: tmk_karcore (lời, định dạng), tmk_karproj (project .tmkk, lệnh ffmpeg).
  Quy trình: mở nhạc → dán / mở lời (txt, LRC, ASS Aegisub, SRT, KSC Sayatoo, KAR / MIDI, UltraStar) → canh lời
  (tự động bằng whisper.cpp; gõ Space theo câu hoặc theo từng chữ; kéo mép từng chữ trong trình sửa câu) →
  khử giọng (lọc kênh giữa hoặc AI Demucs) / tông / tốc độ / nền / song ca [Nam] [Nữ] [Song ca] / đếm nhịp →
  xem thử 20 giây → xuất MP4 karaoke, xuất beat, lưu lời ASS / LRC, lưu project; hàng đợi xuất cả thư mục project. }
unit tmk_kar;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType, Types,
  Menus, tmk_ui, tmk_modes, tmk_view, tmk_media, tmk_menu, tmk_karcore, tmk_karproj, tmk_karline;

type
  { một bước hoàn tác: lời + mốc, kèm chữ trong ô lời lúc đó (giữ dòng trống, cách viết) }
  TKarSnap = record
    Lines: TKarLines;
    Memo: string;
  end;

  { TKarView }

  TKarView = class(TModeView)
  private
    { ===== trường giao diện (BuildView tạo) – CHỈ kiểu component giữa FUi0 và FUi1 (TModeView.Relive / UiBlock) ===== }
    FUi0: Pointer;
    Opts, RightP, EdBar: TPanel;
    Memo: TMemo;
    List: TListBox;
    CbVocal, CbKey, CbTempo: TComboBox;
    ChkCount, ChkWordTap: TCheckBox;
    EdTitle, EdArtist: TEdit;
    LblArtist: TLabel;
    BtnBg, BtnLyrTools: TTmkButton;
    FStyleMenu, FLyrMenu: TTmkPopup;
    FUi1: Pointer;
    // ===== giữ qua dựng lại giao diện: trình sửa câu (chữ + mốc của câu đang sửa, dạng sóng, khung nhìn) + đồng hồ phát =====
    LineEd: TKarLineEdit;
    FListIdx: Integer;         // dựng lại giao diện: câu đang chọn
    FP: TKarProject;           // project (FP.Lines là lời đang làm)
    FProjFile: string;
    FMemoSync: string;
    FUndo: array of TKarSnap;   // hoàn tác: ảnh chụp lời + mốc trước Tự canh lời / canh Space / dời giờ / sửa chữ (tối đa 30)
    FRedo: array of TKarSnap;   // làm lại: các bước vừa hoàn tác – xoá khi có thay đổi mới (PushUndo, sửa chữ trong ô lời)
    FPeaks: TPeaks;
    FPeaksTmp: TPeaks;
    FPlayTimer: TTimer;
    FPlayT0: QWord;
    FPlayFrom, FPlayRate: Double;
    // canh tay
    FTapping: Boolean;
    FTapIdx, FTapWord: Integer;
    FTapT0: QWord;
    FTapBase: Double;
    // việc nền
    FMatched: Integer;
    FAlignLines: TKarLines;   // tự canh lời: bản sao riêng cho luồng nền (người dùng vẫn sửa được FP.Lines)
    FAlignText, FAlignLang, FAlignAudio: string;
    FOut, FPreview, FMidiSrc, FMidiWav: string;
    FCdg, FCdgAudio, FCdgOut: string;   // CD+G (MP3+G) → MP4
    FBatch: TStringList;
    FBatchDone, FBatchFail: Integer;
    FBatchLog: string;
    procedure BuildOpts;
    procedure OptsResize(Sender: TObject);
    procedure StyleItem(Sender: TObject);
    procedure BgPick;
    procedure BuildRight;
    function OptLabel(const Cap: string; X: Integer): Integer;
    function OptCombo(var X: Integer; W: Integer; const Items: array of string): TComboBox;
    procedure ReadOpts;
    procedure WriteOpts;
    procedure SyncFromMemo;
    procedure RefreshList;
    procedure SetMemoFromLines;
    procedure MemoChange(Sender: TObject);
    procedure OptChange(Sender: TObject);
    procedure ListClick(Sender: TObject);
    procedure ListDblClick(Sender: TObject);
    procedure LineEdChange(Sender: TObject);
    procedure LinePlayWord(Sender: TObject; WordIdx: Integer);
    procedure PlayTick(Sender: TObject);
    procedure PlayLine(Rate: Double; Loop: Boolean);
    procedure PlayLineClick(Sender: TObject);
    procedure PlaySlowClick(Sender: TObject);
    procedure PlayLoopClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure SetAudio(const FN: string);
    procedure PeaksWork;
    procedure PeaksDone(Ok: Boolean; const Err: string);
    procedure OpenAudioClick(Sender: TObject);
    procedure OpenLyricsClick(Sender: TObject);
    procedure LoadLyrics(const FN: string);
    procedure MidiAfterTools(Sender: TObject);
    procedure MidiWork;
    procedure MidiDone(Ok: Boolean; const Err: string);
    procedure OpenCdg(const FN: string);
    procedure CdgAfterFF(Sender: TObject);
    procedure CdgDone(Ok: Boolean; const Err: string);
    procedure OpenProjClick(Sender: TObject);
    procedure SaveProjClick(Sender: TObject);
    procedure AutoClick(Sender: TObject);
    procedure AutoAfterFF(Sender: TObject);
    procedure AutoAfterWhisper(Sender: TObject);
    procedure AutoWork;
    procedure AutoDone(Ok: Boolean; const Err: string);
    procedure TapClick(Sender: TObject);
    procedure TapStop;
    procedure TapHit;
    function SnapLines: TKarLines;
    function Snap: TKarSnap;
    procedure RestoreSnap(const U: TKarSnap);
    procedure PushUndo;
    procedure UndoClick(Sender: TObject);
    procedure RedoClick(Sender: TObject);
    procedure LyrToolsClick(Sender: TObject);
    procedure LyrToolItem(Sender: TObject);
    procedure CopyRepeatsClick;
    procedure NormalizeClick;
    procedure ShiftLines(Delta: Double);
    procedure EarlierClick(Sender: TObject);
    procedure LaterClick(Sender: TObject);
    procedure BgClick(Sender: TObject);
    function EnsureVocal(Next: TNotifyEvent): Boolean;
    procedure SepWork;
    procedure SepDone(Ok: Boolean; const Err: string);
    procedure PreviewClick(Sender: TObject);
    procedure PreviewDone(Ok: Boolean; const Err: string);
    procedure ExportClick(Sender: TObject);
    procedure ExportDone(Ok: Boolean; const Err: string);
    procedure BeatClick(Sender: TObject);
    procedure BeatDone(Ok: Boolean; const Err: string);
    procedure SaveLyricsClick(Sender: TObject);
    procedure BatchClick(Sender: TObject);
    procedure BatchWork;
    procedure BatchDone(Ok: Boolean; const Err: string);
    function FontDir: string;
    function Ready(NeedTimed: Boolean): Boolean;
    function ProjFromView: TKarProject;
  protected
    procedure BuildView; override;
    procedure UiBlock(out First, Last: PPointer); override;
    procedure KeepOnRelive(L: TFPList); override;
    procedure ReliveSave; override;
    procedure ReliveSync; override;
    procedure ReliveDone; override;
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
  StrUtils, tmk_brand, tmk_i18n, tmk_tools, tmk_sys, tmk_assets, tmk_recent, tmk_proform, tmk_vnenc;

const
  TAP_LATENCY = 0.15;   // giây – bù độ trễ khởi động ffplay + phản xạ khi gõ phím
  PEAK_RATE = 100;      // đỉnh / giây cho trình sửa câu
  TEMPOS: array[0..8] of Double = (0.8, 0.85, 0.9, 0.95, 1, 1.05, 1.1, 1.15, 1.2);

{ TKarView }

constructor TKarView.Create(AOwner: TComponent; AMode: TMode);
begin
  inherited Create(AOwner, AMode);
  FP := NewKarProject;
  FBatch := TStringList.Create;
  FPlayTimer := TTimer.Create(Self);
  FPlayTimer.Interval := 40;
  FPlayTimer.Enabled := False;
  FPlayTimer.OnTimer := @PlayTick;
  BuildView;
  WriteOpts;
end;

{ nút + tùy chọn + ô lời + danh sách câu + trình sửa câu – dựng lại khi đổi ngôn ngữ / cỡ chữ (project, lời, hoàn tác,
  việc nền giữ nguyên) }
procedure TKarView.BuildView;
var
  sp: TSplitter;
begin
  AddBtn(_('Mở nhạc'), 'folder-open', bkPrimary, @OpenAudioClick);
  AddBtn(_('Mở lời'), 'file-text', bkLight, @OpenLyricsClick);
  BtnLyrTools := AddBtn(_('Công cụ lời'), 'text-cursor-input', bkLight, @LyrToolsClick);
  AddBtn(_('Mở project'), 'folder-input', bkLight, @OpenProjClick, True);
  AddBtn(_('Lưu project (Ctrl+S)'), 'save', bkLight, @SaveProjClick, True);
  AddGap;
  AddBtn(_('Tự canh lời'), 'wand-sparkles', bkLight, @AutoClick);
  AddBtn(_('Canh bằng phím Space'), 'clapperboard', bkLight, @TapClick);
  AddBtn(_('Sớm hơn 0,1 s'), 'chevron-left', bkLight, @EarlierClick, True);
  AddBtn(_('Muộn hơn 0,1 s'), 'chevron-right', bkLight, @LaterClick, True);
  AddBtn(_('Hoàn tác (Ctrl+Z)'), 'rotate-ccw', bkLight, @UndoClick, True);
  AddBtn(_('Làm lại (Ctrl+Y)'), 'rotate-cw', bkLight, @RedoClick, True);
  AddGap;
  AddBtn(_('Xem thử'), 'play', bkLight, @PreviewClick);
  AddBtn(_('Xuất MP4'), 'download', bkOk, @ExportClick);
  AddBtn(_('Xuất beat'), 'audio-waveform', bkLight, @BeatClick);
  AddBtn(_('Lưu lời'), 'file-down', bkLight, @SaveLyricsClick, True);
  AddBtn(_('Xuất hàng loạt…'), 'layers', bkLight, @BatchClick, True);

  BuildOpts;

  Memo := TMemo.Create(Self);
  Memo.Parent := Work;
  Memo.Align := alLeft;
  Memo.Width := S(440);
  Memo.ScrollBars := ssAutoBoth;
  Memo.WordWrap := False;
  Memo.Font.Name := UIFontBody;
  Memo.Font.Size := FS(11);
  Memo.BorderSpacing.Around := S(10);
  Memo.OnChange := @MemoChange;

  sp := TSplitter.Create(Self);
  sp.Parent := Work;
  sp.Align := alLeft;
  sp.Left := Memo.Left + Memo.Width + 1;

  BuildRight;
  SetIdleHint(_('tKar · 1. Mở nhạc  2. Dán lời (mỗi câu một dòng; [Nam] [Nữ] [Song ca] cho song ca) hoặc Mở lời  3. Tự canh lời / Canh bằng phím Space  4. Xuất MP4'));
end;

procedure TKarView.UiBlock(out First, Last: PPointer);
begin
  First := @FUi0;
  Last := @FUi1;
end;

procedure TKarView.KeepOnRelive(L: TFPList);
begin
  L.Add(FPlayTimer);
  L.Add(LineEd);
end;

procedure TKarView.ReliveSave;
begin
  FListIdx := List.ItemIndex;
end;

{ project → tùy chọn; ô lời không nạp lại từ project – TUiSnap trả nguyên chữ đang gõ (kể cả phần chưa đồng bộ, FMemoSync giữ) }
procedure TKarView.ReliveSync;
begin
  WriteOpts;
end;

procedure TKarView.ReliveDone;
begin
  RefreshList;
  if (FListIdx >= 0) and (FListIdx < List.Count) then
    List.ItemIndex := FListIdx;
end;

destructor TKarView.Destroy;
begin
  FBatch.Free;
  inherited Destroy;
end;

function TKarView.OptLabel(const Cap: string; X: Integer): Integer;
var
  l: TLabel;
begin
  l := TLabel.Create(Self);
  l.ShowAccelChar := False;
  l.Parent := Opts;
  l.Caption := Cap;
  l.Font.Color := ClrText;
  l.Left := X;
  l.Top := S(18);
  LblArtist := l;              // nhãn cuối cùng tạo là "Ca sĩ" – OptsResize dời theo
  Result := X + l.Canvas.TextWidth(Cap) + S(8);
end;

function TKarView.OptCombo(var X: Integer; W: Integer; const Items: array of string): TComboBox;
var
  s_: string;
begin
  Result := TComboBox.Create(Self);
  Result.Parent := Opts;
  Result.Style := csDropDownList;
  for s_ in Items do
    Result.Items.Add(s_);
  Result.SetBounds(X, S(12), W, S(28));
  Result.OnChange := @OptChange;
  X := X + W + S(14);
end;

procedure TKarView.BuildOpts;
var
  x, k: Integer;
  b: TTmkButton;
  keys, tlist: array of string;
begin
  Opts := TPanel.Create(Self);
  Opts.Parent := Work;
  Opts.Align := alTop;
  Opts.Height := S(52);
  Opts.BevelOuter := bvNone;
  Opts.Color := ClrBg;

  x := OptLabel(_('Giọng ca'), S(12));
  CbVocal := OptCombo(x, S(170), [_('Giữ nguyên'), _('Khử giọng (lọc)'), _('Tách giọng AI (Demucs)')]);
  x := OptLabel(_('Tông'), x);
  SetLength(keys, 13);
  for k := -6 to 6 do
    if k > 0 then keys[k + 6] := '+' + IntToStr(k) else keys[k + 6] := IntToStr(k);
  CbKey := OptCombo(x, S(64), keys);
  x := OptLabel(_('Tốc độ'), x);
  SetLength(tlist, Length(TEMPOS));
  for k := 0 to High(TEMPOS) do
    tlist[k] := '×' + FormatFloat('0.00', TEMPOS[k], DotFmt);
  CbTempo := OptCombo(x, S(80), tlist);

  ChkCount := TCheckBox.Create(Self);
  ChkCount.Parent := Opts;
  ChkCount.Caption := _('Đếm nhịp');
  ChkCount.SetBounds(x, S(14), S(100), S(24));
  ChkCount.OnChange := @OptChange;
  x := x + S(108);

  x := OptLabel(_('Tên bài'), x);
  EdTitle := TEdit.Create(Self);
  EdTitle.Parent := Opts;
  EdTitle.SetBounds(x, S(12), S(170), S(28));
  EdTitle.OnChange := @OptChange;
  x := x + S(182);
  x := OptLabel(_('Ca sĩ'), x);
  EdArtist := TEdit.Create(Self);
  EdArtist.Parent := Opts;
  EdArtist.SetBounds(x, S(12), S(140), S(28));
  EdArtist.OnChange := @OptChange;
  x := x + S(152);

  b := TTmkButton.Create(Self);
  b.Parent := Opts;
  b.Caption := _('Kiểu chữ & nền');
  b.Icon := 'layout-grid';
  b.OnClick := @BgClick;
  b.FitWidth;
  b.SetBounds(x, S(9), b.Width, b.Height);
  BtnBg := b;
  Opts.OnResize := @OptsResize;
end;

{ cửa sổ hẹp: thu ô Tên bài / Ca sĩ để nút Ảnh nền không bị cắt }
procedure TKarView.OptsResize(Sender: TObject);
var
  wT, wA, need, over, lw: Integer;
begin
  if (BtnBg = nil) or (Opts.ClientWidth <= 0) then
    Exit;
  wT := S(170);
  wA := S(140);
  lw := EdArtist.Left - LblArtist.Left;
  need := EdTitle.Left + wT + S(12) + lw + wA + S(12) + BtnBg.Width + S(12);
  over := need - Opts.ClientWidth;
  if over > 0 then
  begin
    wT := Max(S(90), wT - over * 17 div 31);
    wA := Max(S(90), wA - over * 14 div 31);
  end;
  EdTitle.Width := wT;
  LblArtist.Left := EdTitle.Left + wT + S(12);
  EdArtist.SetBounds(LblArtist.Left + lw, EdArtist.Top, wA, EdArtist.Height);
  BtnBg.Left := EdArtist.Left + wA + S(12);
end;

procedure TKarView.BuildRight;
var
  lb: TLabel;

  function EdBtn(const Cap, AIcon: string; Ev: TNotifyEvent): TTmkButton;
  var
    i, x: Integer;
  begin
    x := S(4);
    for i := 0 to EdBar.ControlCount - 1 do
      x := Max(x, EdBar.Controls[i].Left + EdBar.Controls[i].Width + S(6));
    Result := TTmkButton.Create(Self);
    Result.Parent := EdBar;
    Result.Kind := bkLight;
    Result.Caption := Cap;
    Result.Icon := AIcon;
    Result.OnClick := Ev;
    Result.FitWidth;
    Result.SetBounds(x, S(4), Result.Width, Result.Height);
  end;

begin
  RightP := TPanel.Create(Self);
  RightP.Parent := Work;
  RightP.Align := alClient;
  RightP.BevelOuter := bvNone;
  RightP.Color := ClrBg;

  // trình sửa câu (dưới) – dựng lại giao diện thì giữ cái cũ (câu đang sửa, dạng sóng, khung nhìn)
  if LineEd = nil then
  begin
    LineEd := TKarLineEdit.Create(Self);
    LineEd.OnChange := @LineEdChange;
    LineEd.OnPlayWord := @LinePlayWord;
  end;
  LineEd.Parent := RightP;
  LineEd.Align := alBottom;
  LineEd.Height := S(150);
  LineEd.BorderSpacing.Left := S(10);
  LineEd.BorderSpacing.Right := S(10);
  LineEd.BorderSpacing.Bottom := S(10);

  EdBar := TPanel.Create(Self);
  EdBar.Parent := RightP;
  EdBar.Align := alBottom;
  EdBar.Height := S(44);
  EdBar.BevelOuter := bvNone;
  EdBar.Color := ClrBg;
  EdBar.BorderSpacing.Left := S(10);
  EdBtn(_('Nghe câu'), 'play', @PlayLineClick);
  EdBtn(_('Nghe chậm ×0,75'), 'clock', @PlaySlowClick);
  EdBtn(_('Nghe lặp'), 'refresh-cw', @PlayLoopClick);
  EdBtn(_('Dừng'), 'square', @StopClick);
  ChkWordTap := TCheckBox.Create(Self);
  ChkWordTap.Parent := EdBar;
  ChkWordTap.Caption := _('Canh bằng Space từng chữ');
  ChkWordTap.SetBounds(S(560), S(10), S(240), S(24));

  lb := TLabel.Create(Self);

  lb.ShowAccelChar := False;
  lb.Parent := RightP;
  lb.Align := alTop;
  lb.Caption := '  ' + _('Thời gian từng câu – bấm để sửa từng chữ bên dưới, bấm đúp để nghe');
  lb.Font.Color := ClrMuted;
  lb.BorderSpacing.Top := S(8);

  List := TListBox.Create(Self);
  List.Parent := RightP;
  List.Align := alClient;
  List.BorderSpacing.Around := S(10);
  List.Font.Name := UIFontBody;
  List.Font.Size := FS(10);
  List.OnClick := @ListClick;
  List.OnDblClick := @ListDblClick;
end;

{ ───────── tùy chọn ↔ project ───────── }

procedure TKarView.WriteOpts;
var
  k: Integer;
begin
  CbVocal.OnChange := nil;
  CbKey.OnChange := nil;
  CbTempo.OnChange := nil;
  EdTitle.OnChange := nil;
  EdArtist.OnChange := nil;
  ChkCount.OnChange := nil;
  try
    CbVocal.ItemIndex := EnsureRange(FP.Vocal, 0, 2);
    CbKey.ItemIndex := EnsureRange(FP.Key + 6, 0, 12);
    CbTempo.ItemIndex := 4;
    for k := 0 to High(TEMPOS) do
      if Abs(TEMPOS[k] - FP.Tempo) < 0.001 then
        CbTempo.ItemIndex := k;
    ChkCount.Checked := FP.Countdown;
    EdTitle.Text := FP.Title;
    EdArtist.Text := FP.Artist;
  finally
    CbVocal.OnChange := @OptChange;
    CbKey.OnChange := @OptChange;
    CbTempo.OnChange := @OptChange;
    EdTitle.OnChange := @OptChange;
    EdArtist.OnChange := @OptChange;
    ChkCount.OnChange := @OptChange;
  end;
end;

procedure TKarView.ReadOpts;
begin
  FP.Vocal := Max(0, CbVocal.ItemIndex);
  FP.Key := Max(0, CbKey.ItemIndex) - 6;
  FP.Tempo := TEMPOS[EnsureRange(CbTempo.ItemIndex, 0, High(TEMPOS))];
  FP.Countdown := ChkCount.Checked;
  FP.Title := Trim(EdTitle.Text);
  FP.Artist := Trim(EdArtist.Text);
end;

procedure TKarView.OptChange(Sender: TObject);
begin
  ReadOpts;
  FDirty := True;
end;

function TKarView.ProjFromView: TKarProject;
begin
  SyncFromMemo;
  ReadOpts;
  KarFillTimes(FP.Lines, FP.Duration);
  Result := FP;
end;

{ ───────── lời ↔ ô soạn ───────── }

procedure TKarView.SetMemoFromLines;
begin
  Memo.OnChange := nil;
  Memo.Text := KarToText(FP.Lines);
  Memo.OnChange := @MemoChange;
  FMemoSync := Memo.Text;
end;

{ Memo đổi → dựng lại các dòng; dòng nào giữ nguyên số chữ thì giữ thời gian }
procedure TKarView.SyncFromMemo;
var
  nl: TKarLines;
  i, j, k, best, last: Integer;
  used, got: array of Boolean;
begin
  if Memo.Text = FMemoSync then
    Exit;
  nl := KarFromText(Memo.Text);
  // khớp câu theo nội dung trước (chèn / xoá dòng không làm các câu sau nhận nhầm mốc của câu bên cạnh),
  // rồi mới theo số thứ tự cho câu được sửa tại chỗ (cùng số chữ)
  SetLength(used, Length(FP.Lines));
  SetLength(got, Length(nl));
  for i := 0 to High(used) do
    used[i] := False;
  last := -1;
  for i := 0 to High(nl) do
  begin
    got[i] := False;
    best := -1;
    // giữ thứ tự: tìm tiếp sau câu vừa khớp trước (điệp khúc lặp lại không nhận mốc của lần hát trước)
    for k := last + 1 to High(FP.Lines) do
      if (not used[k]) and (Length(FP.Lines[k].Words) = Length(nl[i].Words)) and
        (KarToText([FP.Lines[k]]) = KarToText([nl[i]])) then
      begin
        best := k;
        Break;
      end;
    if best < 0 then
    for k := 0 to High(FP.Lines) do
      if (not used[k]) and (Length(FP.Lines[k].Words) = Length(nl[i].Words)) and
        (KarToText([FP.Lines[k]]) = KarToText([nl[i]])) and ((best < 0) or (Abs(k - i) < Abs(best - i))) then
        best := k;
    if best >= 0 then
    begin
      for j := 0 to High(nl[i].Words) do
      begin
        nl[i].Words[j].T0 := FP.Lines[best].Words[j].T0;
        nl[i].Words[j].T1 := FP.Lines[best].Words[j].T1;
      end;
      used[best] := True;
      got[i] := True;
      last := best;
    end;
  end;
  for i := 0 to Min(High(nl), High(FP.Lines)) do
    if (not got[i]) and (not used[i]) and (Length(nl[i].Words) = Length(FP.Lines[i].Words)) then
    begin
      for j := 0 to High(nl[i].Words) do
      begin
        nl[i].Words[j].T0 := FP.Lines[i].Words[j].T0;
        nl[i].Words[j].T1 := FP.Lines[i].Words[j].T1;
      end;
      used[i] := True;
    end;
  // sửa chữ thật (không chỉ dòng trống / khoảng trắng) → các bước đã hoàn tác không làm lại được nữa
  if KarToText(nl) <> KarToText(FP.Lines) then
    FRedo := nil;
  FP.Lines := nl;
  FMemoSync := Memo.Text;
end;

procedure TKarView.MemoChange(Sender: TObject);
begin
  FDirty := True;
end;

procedure TKarView.RefreshList;
const
  ROLE_SHORT: array[0..3] of string = ('', '♂ ', '♀ ', '♂♀ ');   {noi18n}
var
  i, j, idx, timed, total: Integer;
  s, t: string;
begin
  SyncFromMemo;
  idx := List.ItemIndex;
  List.Items.BeginUpdate;
  try
    List.Items.Clear;
    for i := 0 to High(FP.Lines) do
    begin
      if KarLineStart(FP.Lines[i]) >= 0 then
        t := TimeStr(KarLineStart(FP.Lines[i]))
      else
        t := '  –  ';
      s := '';
      for j := 0 to High(FP.Lines[i].Words) do
        s := s + FP.Lines[i].Words[j].Text + ' ';
      List.Items.Add(Format('%2d.  [%s]  %s%s', [i + 1, t, ROLE_SHORT[EnsureRange(FP.Lines[i].Role, 0, 3)], Trim(s)]));
    end;
  finally
    List.Items.EndUpdate;
  end;
  if (idx >= 0) and (idx < List.Count) then
    List.ItemIndex := idx;
  timed := KarTimedCount(FP.Lines, total);
  s := '';
  if FP.Audio <> '' then
    s := ExtractFileName(FP.Audio) + ' · ' + TimeStr(FP.Duration) + ' · ';
  SetStatus(s + Format(_('%d câu, đã canh %d'), [total, timed]));
end;

procedure TKarView.ListClick(Sender: TObject);
var
  i: Integer;
begin
  i := List.ItemIndex;
  if (i < 0) or (i > High(FP.Lines)) then
    Exit;
  KarFillTimes(FP.Lines, FP.Duration);
  LineEd.SetLine(FP.Lines[i].Words);
end;

procedure TKarView.ListDblClick(Sender: TObject);
begin
  PlayLine(1, False);
end;

procedure TKarView.LineEdChange(Sender: TObject);
var
  i: Integer;
begin
  i := List.ItemIndex;
  if (i < 0) or (i > High(FP.Lines)) or (Length(LineEd.Words) <> Length(FP.Lines[i].Words)) then
    Exit;
  PushUndo;
  FP.Lines[i].Words := Copy(LineEd.Words);
  FDirty := True;
  RefreshList;
end;

{ ───────── phát ───────── }

procedure TKarView.PlayLine(Rate: Double; Loop: Boolean);
var
  i: Integer;
  a, b: Double;
  err, af: string;
begin
  i := List.ItemIndex;
  if (i < 0) or (i > High(FP.Lines)) or (FP.Audio = '') or (KarLineStart(FP.Lines[i]) < 0) then
    Exit;
  KarFillTimes(FP.Lines, FP.Duration);
  a := Max(0, KarLineStart(FP.Lines[i]) - 0.3);
  b := KarLineEnd(FP.Lines[i]) + 0.3;
  af := '';
  if Abs(Rate - 1) > 0.001 then
    af := 'atempo=' + FNum(Rate);
  if not PlayFileEx(FP.Audio, a, b - a, True, af, Loop, err) then
  begin
    Fail(err);
    Exit;
  end;
  FPlayFrom := a;
  FPlayRate := Rate;
  FPlayT0 := GetTickCount64;
  FPlayTimer.Enabled := not Loop;
end;

procedure TKarView.PlayTick(Sender: TObject);
begin
  if not Playing then
  begin
    FPlayTimer.Enabled := False;
    LineEd.SetPlayPos(-1);
    Exit;
  end;
  LineEd.SetPlayPos(FPlayFrom + (GetTickCount64 - FPlayT0) / 1000 * FPlayRate);
end;

procedure TKarView.PlayLineClick(Sender: TObject);
begin
  PlayLine(1, False);
end;

procedure TKarView.PlaySlowClick(Sender: TObject);
begin
  PlayLine(0.75, False);
end;

procedure TKarView.PlayLoopClick(Sender: TObject);
begin
  PlayLine(1, True);
end;

procedure TKarView.StopClick(Sender: TObject);
begin
  StopPlay;
  FPlayTimer.Enabled := False;
  LineEd.SetPlayPos(-1);
end;

procedure TKarView.LinePlayWord(Sender: TObject; WordIdx: Integer);
var
  i: Integer;
  err: string;
begin
  i := List.ItemIndex;
  if (i < 0) or (FP.Audio = '') or (WordIdx > High(LineEd.Words)) then
    Exit;
  FPlayFrom := Max(0, LineEd.Words[WordIdx].T0 - 0.1);
  if PlayFileEx(FP.Audio, FPlayFrom, KarLineEnd(FP.Lines[i]) - FPlayFrom + 0.3, True, '', False, err) then
  begin
    FPlayRate := 1;
    FPlayT0 := GetTickCount64;
    FPlayTimer.Enabled := True;
  end;
end;

{ ───────── mở ───────── }

procedure TKarView.SetAudio(const FN: string);
begin
  FP.Audio := ExpandFileName(FN);
  FP.Instrumental := '';
  FP.Duration := Probe(FP.Audio).Duration;
  if EdTitle.Text = '' then
    EdTitle.Text := ChangeFileExt(ExtractFileName(FP.Audio), '');
  FPeaks := nil;
  RefreshList;
  RunWork(@PeaksWork, _('Đang đọc dạng sóng'), @PeaksDone);
end;

procedure TKarView.PeaksWork;
var
  e: string;
begin
  if not AudioPeaks(FP.Audio, Max(100, Round(FP.Duration * PEAK_RATE)), FPeaksTmp, e) then
    raise Exception.Create(e);
end;

procedure TKarView.PeaksDone(Ok: Boolean; const Err: string);
begin
  if Ok then
  begin
    FPeaks := FPeaksTmp;
    LineEd.SetPeaks(FPeaks, Length(FPeaks) / Max(0.01, FP.Duration));
  end;
  RefreshList;
end;

{ nhạc / video (làm nhạc karaoke), lời, MIDI / KAR, project .tmkk }
function TKarView.Accepts(const FN: string): Boolean;
begin
  Result := FileKindOf(FN) in [fkAudio, fkVideo, fkLyrics, fkSubtitle, fkMidi, fkKarProject];
end;

{ thả nhạc + lời cùng lúc: project trước (nếu có), rồi nhạc, rồi lời }
procedure TKarView.OpenFiles(Files: TStrings);
var
  i: Integer;
  k: TFileKind;
begin
  for i := 0 to Files.Count - 1 do
    if FileKindOf(Files[i]) = fkKarProject then
    begin
      OpenFile(Files[i]);
      Exit;
    end;
  for i := 0 to Files.Count - 1 do
    if FileKindOf(Files[i]) in [fkAudio, fkVideo] then
    begin
      OpenFile(Files[i]);
      Break;
    end;
  for i := 0 to Files.Count - 1 do
  begin
    k := FileKindOf(Files[i]);
    if k in [fkLyrics, fkSubtitle, fkMidi] then
    begin
      LoadLyrics(Files[i]);
      Break;
    end;
  end;
end;

procedure TKarView.OpenFile(const FN: string);
var
  m: TMode;
  e: string;
begin
  if not FileExists(FN) then
    Exit;
  e := LowerCase(ExtractFileExt(FN));
  if e = '.tmkk' then
  begin
    FProjFile := FN;
    OpenProjClick(Self);
    Exit;
  end;
  if ModeOfFile(FN, m) and (m = mdKar) then
  begin
    LoadLyrics(FN);
    Exit;
  end;
  if not FFmpegReady then
  begin
    FP.Audio := FN;
    NeedFF(@OpenAudioClick);
    Exit;
  end;
  SetAudio(FN);
end;

procedure TKarView.OpenAudioClick(Sender: TObject);
var
  fn: string;
begin
  // gọi lại sau khi tải ffmpeg: đã có FP.Audio
  if (Sender = Self) and (FP.Audio <> '') then
  begin
    SetAudio(FP.Audio);
    Exit;
  end;
  if AskOpen(_('Nhạc / video') + '|*.mp3;*.wav;*.flac;*.m4a;*.aac;*.ogg;*.opus;*.mp4;*.mkv;*.mov;*.webm|' +
    _('Mọi file') + '|*.*', fn) then
    OpenFile(fn);
end;

procedure TKarView.OpenLyricsClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen(_('Lời / file karaoke') + '|*.txt;*.lrc;*.ass;*.ssa;*.srt;*.ksc;*.kar;*.mid;*.midi;*.kfn;*.kbp;*.cdg;*.zip|' +
    'KaraFun (.kfn)|*.kfn|KAR / MIDI|*.kar;*.mid;*.midi|Aegisub (.ass)|*.ass;*.ssa|Karaoke Builder (.kbp)|*.kbp|' +   {noi18n}
    'CD+G / MP3+G (.cdg, .zip)|*.cdg;*.zip|' + _('Mọi file') + '|*.*', fn) then   {noi18n}
    LoadLyrics(fn);
end;

procedure TKarView.LoadLyrics(const FN: string);
var
  err, e: string;
  L: TKarLines;
  meta: TKarMeta;
begin
  RecentAdd(mdKar, FN);
  e := LowerCase(ExtractFileExt(FN));
  if (e = '.cdg') or (e = '.zip') then
  begin
    OpenCdg(FN);
    Exit;
  end;
  if not KarLoadEx(FN, L, meta, err) then
  begin
    if err = 'encrypted' then   {noi18n}
      Fail(_('File KaraFun này được mã hóa. tMediaKit chỉ đọc file KFN không mã hóa (không bẻ khóa nội dung có bản quyền).') + ' ' +
        _('Nếu là bài của bạn, hãy lưu lại trong KaraFun Studio mà không bật mã hóa, hoặc xuất lời ra LRC / ASS rồi mở.'))
    else
      Fail(_('Không đọc được lời: ') + KarErrText(err));
    Exit;
  end;
  PushUndo;   // mở lời mới thay lời đang có – hoàn tác được
  FP.Lines := L;
  if meta.Title <> '' then
    EdTitle.Text := meta.Title;
  if meta.Artist <> '' then
    EdArtist.Text := meta.Artist;
  ReadOpts;
  KarFillTimes(FP.Lines, FP.Duration);
  SetMemoFromLines;
  RefreshList;
  FDirty := True;
  if (meta.Bg <> '') and FileExists(meta.Bg) and (FP.Bg = '') then
    FP.Bg := meta.Bg;
  if (meta.Audio <> '') and FileExists(meta.Audio) and (FP.Audio = '') then
    OpenFile(meta.Audio)
  else if (e = '.kfn') and (FP.Audio = '') then
    Info(_('Đã mở lời từ file KaraFun. Nhạc trong file này được mã hóa hoặc không có – hãy bấm Mở nhạc để chọn file nhạc.'));
  // KAR / MIDI chưa có nhạc → phát MIDI ra âm thanh bằng FluidSynth
  if ((e = '.kar') or (e = '.mid') or (e = '.midi')) and (FP.Audio = '') then
  begin
    FMidiSrc := FN;
    if AskAction(_('File MIDI chưa có nhạc. Phát MIDI ra âm thanh (FluidSynth + soundfont GeneralUser GS – tải một lần khoảng 35 MB) để làm nhạc karaoke?'), _('Phát MIDI')) then
      NeedFF(@MidiAfterTools);
  end;
end;

{ CD+G (MP3+G): hình karaoke dựng sẵn từng điểm ảnh, không có lời dạng chữ để sửa → chuyển thẳng thành video MP4 }
procedure TKarView.OpenCdg(const FN: string);
var
  dir, aud: string;
begin
  if SameText(ExtractFileExt(FN), '.zip') then
  begin
    dir := IncludeTrailingPathDelimiter(DataDir) + 'cdg' + PathDelim + ChangeFileExt(ExtractFileName(FN), '');
    try
      if not KarMp3gUnzip(FN, dir, FCdg, aud) then
      begin
        Fail(_('Gói .zip không có file .cdg (MP3+G).'));
        Exit;
      end;
    except
      on Ex: Exception do
      begin
        Fail(_('Không giải nén được: ') + Ex.Message);
        Exit;
      end;
    end;
  end
  else
  begin
    FCdg := FN;
    aud := KarCdgAudio(FN);
  end;
  if aud = '' then
  begin
    Info(_('Không thấy file nhạc cùng tên cạnh file .cdg. Chọn file nhạc của bài (MP3…).'));
    if not AskOpen(_('Nhạc') + '|*.mp3;*.ogg;*.wav;*.flac;*.m4a|' + _('Mọi file') + '|*.*', aud) then
      Exit;
  end;
  FCdgAudio := aud;
  if not AskAction(_('CD+G (MP3+G) là karaoke dựng sẵn dạng hình, không có lời dạng chữ để sửa. Chuyển thành video MP4 (1920 × 1080)?'), _('Chuyển sang MP4')) then
    Exit;
  if not AskSave(ChangeFileExt(ExtractFileName(FCdg), '.mp4'), 'MP4|*.mp4', FCdgOut) then   {noi18n}
    Exit;
  if ExtractFileExt(FCdgOut) = '' then
    FCdgOut := FCdgOut + '.mp4';
  NeedFF(@CdgAfterFF);
end;

procedure TKarView.CdgAfterFF(Sender: TObject);
begin
  RunFF(KarCdgArgs(FCdg, FCdgAudio, FCdgOut), Probe(FCdgAudio).Duration, _('Đang chuyển CD+G sang MP4'), @CdgDone);
end;

procedure TKarView.CdgDone(Ok: Boolean; const Err: string);
begin
  if Ok then
    SetStatus(_('Đã xuất: ') + FCdgOut)
  else
    Fail(_('Không chuyển được CD+G: ') + Err);
end;

procedure TKarView.MidiAfterTools(Sender: TObject);
begin
  RunWork(@MidiWork, _('Đang phát MIDI ra âm thanh'), @MidiDone);
end;

procedure TKarView.MidiWork;
var
  e: string;
begin
  if not MidiReady then
    if not InstallMidi(nil, e) then
      raise Exception.Create(e);
  ForceDirectories(IncludeTrailingPathDelimiter(DataDir) + 'midi');
  FMidiWav := IncludeTrailingPathDelimiter(DataDir) + 'midi' + PathDelim + ChangeFileExt(ExtractFileName(FMidiSrc), '') + '.wav';
  if not RenderMidi(FMidiSrc, FMidiWav, e) then
    raise Exception.Create(e);
end;

procedure TKarView.MidiDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(Err);
    Exit;
  end;
  SetAudio(FMidiWav);
  // MIDI không có giọng ca – không cần khử giọng
  CbVocal.ItemIndex := VOCAL_KEEP;
  ReadOpts;
end;

procedure TKarView.OpenProjClick(Sender: TObject);
var
  fn, err: string;
  p: TKarProject;
begin
  if (Sender = Self) and (FProjFile <> '') then
    fn := FProjFile
  else if not AskOpen(_('Project karaoke') + '|*.tmkk', fn) then
    Exit;
  if not CanLeave then
    Exit;
  if not KarLoadProject(fn, p, err) then
  begin
    Fail(_('Không mở được project: ') + err);
    Exit;
  end;
  FP := p;
  FProjFile := fn;
  FUndo := nil;      // project khác – lịch sử hoàn tác cũ không còn ý nghĩa
  FRedo := nil;
  RecentAdd(mdKar, fn);
  WriteOpts;
  SetMemoFromLines;
  FDirty := False;
  if (FP.Audio <> '') and FileExists(FP.Audio) and FFmpegReady then
  begin
    if FP.Duration <= 0 then
      FP.Duration := Probe(FP.Audio).Duration;
    RunWork(@PeaksWork, _('Đang đọc dạng sóng'), @PeaksDone);
  end
  else
    RefreshList;
end;

procedure TKarView.SaveProjClick(Sender: TObject);
var
  fn, def: string;
begin
  FP := ProjFromView;
  def := FProjFile;
  if def = '' then
  begin
    if FP.Audio <> '' then
      def := ChangeFileExt(FP.Audio, '.tmkk')
    else
      def := 'karaoke.tmkk';   {noi18n}
  end;
  if not AskSave(def, _('Project karaoke') + '|*.tmkk', fn) then
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.tmkk';
  if KarSaveProject(fn, FP) then
  begin
    RecentAdd(mdKar, fn);
    FProjFile := fn;
    FDirty := False;
    SetStatus(_('Đã lưu project: ') + fn);
  end
  else
    Fail(_('Không ghi được: ') + fn);
end;

function TKarView.Ready(NeedTimed: Boolean): Boolean;
var
  timed, total: Integer;
begin
  FP := ProjFromView;
  Result := False;
  if FP.Audio = '' then
  begin
    Info(_('Chưa mở nhạc.'));
    Exit;
  end;
  if Length(FP.Lines) = 0 then
  begin
    Info(_('Chưa có lời – dán lời vào ô bên trái (mỗi câu một dòng) hoặc bấm Mở lời.'));
    Exit;
  end;
  if NeedTimed then
  begin
    timed := KarTimedCount(FP.Lines, total);
    if timed = 0 then
    begin
      Info(_('Lời chưa có thời gian – bấm Tự canh lời hoặc Canh bằng phím Space trước.'));
      Exit;
    end;
  end;
  Result := True;
end;

{ ───────── tự canh lời (whisper.cpp) ───────── }

procedure TKarView.AutoClick(Sender: TObject);
begin
  if Ready(False) then
    NeedFF(@AutoAfterFF);
end;

procedure TKarView.AutoAfterFF(Sender: TObject);
begin
  NeedWhisper(@AutoAfterWhisper);
end;

procedure TKarView.AutoAfterWhisper(Sender: TObject);
var
  i: Integer;
begin
  // bản sao sâu của lời (mảng chữ của từng câu cũng chép riêng) – luồng nền chỉ đụng bản sao này
  SetLength(FAlignLines, Length(FP.Lines));
  for i := 0 to High(FP.Lines) do
  begin
    FAlignLines[i] := FP.Lines[i];
    FAlignLines[i].Words := Copy(FP.Lines[i].Words);
  end;
  FAlignText := KarToText(FP.Lines);
  FAlignAudio := FP.Audio;
  // lời có dấu tiếng Việt → báo whisper là tiếng Việt; để "auto" thì whisper đoán theo 30 giây đầu (thường là nhạc dạo) hay sai
  if NormWord(FAlignText, True) <> NormWord(FAlignText, False) then
    FAlignLang := 'vi'
  else
    FAlignLang := 'auto';
  RunWork(@AutoWork, _('Đang nghe bài hát và canh lời (có thể mất vài phút)'), @AutoDone);
end;

procedure TKarView.AutoWork;
var
  wav, base, o, src: string;
  r: TAsrWords;
  thr, mi: Integer;
begin
  base := TempName('');
  wav := base + '.wav';
  // giọng đã tách (Demucs) nghe rõ hơn nhạc trộn – có thì dùng
  src := FAlignAudio;
  try
    if not FFRun(['-i', src, '-vn', '-ac', '1', '-ar', '16000', '-af', 'highpass=f=120,lowpass=f=5000',
      '-c:a', 'pcm_s16le', wav], o) then
      raise Exception.Create(_('Không tách được tiếng: ') + o);
    mi := WhisperModelAny;
    if mi < 0 then
      mi := 1;
    thr := Max(2, Min(8, TThread.ProcessorCount));
    if RunCapture(WhisperExe, ['-m', WhisperModelPath(mi), '-f', wav, '-l', FAlignLang, '-t', IntToStr(thr), '-ml', '1', '-sow',
      '-oj', '-of', base], o, 0) <> 0 then
      raise Exception.Create(_('whisper.cpp lỗi: ') + RightStr(Trim(o), 300));
    r := AsrFromWhisperJson(base + '.json');
    if Length(r) = 0 then
      raise Exception.Create(_('Không nhận ra lời hát nào trong bài.'));
    FMatched := KarAlign(FAlignLines, r);
  finally
    DeleteFile(wav);
    DeleteFile(base + '.json');
  end;
end;

procedure TKarView.AutoDone(Ok: Boolean; const Err: string);
var
  n, i: Integer;
begin
  if not Ok then
  begin
    Fail(Err);
    Exit;
  end;
  // lời đã bị sửa trong lúc canh → không áp kết quả lên dòng khác
  SyncFromMemo;   // chữ sửa trong ô lời lúc đang canh cũng phải được so
  if KarToText(FP.Lines) <> FAlignText then
  begin
    Fail(_('Lời đã thay đổi trong lúc canh – bỏ kết quả. Bấm Tự canh lời lần nữa.'));
    Exit;
  end;
  PushUndo;   // Tự canh lời thay mốc canh tay – hoàn tác được
  FP.Lines := FAlignLines;
  FAlignLines := nil;
  KarFillTimes(FP.Lines, FP.Duration);
  n := 0;
  for i := 0 to High(FP.Lines) do
    Inc(n, Length(FP.Lines[i].Words));
  FDirty := True;
  RefreshList;
  Info(Format(_('Đã canh lời: khớp %d / %d chữ, phần còn lại nội suy. Nghe lại và chỉnh bằng Canh bằng phím Space nếu cần.'),
    [FMatched, n]));
end;

{ ───────── canh tay: gõ Space đầu mỗi câu (hoặc mỗi chữ) ───────── }

procedure TKarView.TapClick(Sender: TObject);
var
  err: string;
begin
  if FTapping then
  begin
    TapStop;
    Exit;
  end;
  if not Ready(False) then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@TapClick);
    Exit;
  end;
  FTapIdx := Max(0, List.ItemIndex);
  FTapWord := 0;
  FTapBase := 0;
  if (FTapIdx > 0) and (KarLineStart(FP.Lines[FTapIdx - 1]) >= 0) then
    FTapBase := KarLineStart(FP.Lines[FTapIdx - 1]);
  if not PlayFile(FP.Audio, FTapBase, 0, True, err) then
  begin
    Fail(err);
    Exit;
  end;
  SyncFromMemo;
  PushUndo;
  FTapT0 := GetTickCount64;
  FTapping := True;
  List.SetFocus;
  List.ItemIndex := FTapIdx;
  if ChkWordTap.Checked then
    SetStatus(Format(_('Đang canh từng chữ: gõ Space đúng lúc hát mỗi chữ (câu %d). Esc để dừng.'), [FTapIdx + 1]))
  else
    SetStatus(Format(_('Đang canh: gõ Space đúng lúc bắt đầu hát câu %d. Esc để dừng.'), [FTapIdx + 1]));
end;

procedure TKarView.TapHit;
var
  t: Double;
  j: Integer;
begin
  if (FTapIdx < 0) or (FTapIdx > High(FP.Lines)) then
  begin
    TapStop;
    Exit;
  end;
  t := Max(0, FTapBase + (GetTickCount64 - FTapT0) / 1000 - TAP_LATENCY);
  if ChkWordTap.Checked then
  begin
    // từng chữ: chữ đầu câu xóa mốc cũ của câu; mốc cuối chữ trước = mốc đầu chữ này
    if FTapWord = 0 then
      for j := 0 to High(FP.Lines[FTapIdx].Words) do
      begin
        FP.Lines[FTapIdx].Words[j].T0 := -1;
        FP.Lines[FTapIdx].Words[j].T1 := -1;
      end;
    FP.Lines[FTapIdx].Words[FTapWord].T0 := t;
    if FTapWord > 0 then
      FP.Lines[FTapIdx].Words[FTapWord - 1].T1 := t;
    Inc(FTapWord);
    if FTapWord > High(FP.Lines[FTapIdx].Words) then
    begin
      FTapWord := 0;
      Inc(FTapIdx);
    end;
  end
  else
  begin
    for j := 0 to High(FP.Lines[FTapIdx].Words) do
    begin
      FP.Lines[FTapIdx].Words[j].T0 := -1;
      FP.Lines[FTapIdx].Words[j].T1 := -1;
    end;
    FP.Lines[FTapIdx].Words[0].T0 := t;
    Inc(FTapIdx);
  end;
  FDirty := True;
  RefreshList;
  if FTapIdx > High(FP.Lines) then
  begin
    TapStop;
    Exit;
  end;
  List.ItemIndex := FTapIdx;
  if ChkWordTap.Checked then
    SetStatus(Format(_('Câu %d / %d · chữ %d. Esc để dừng.'), [FTapIdx + 1, Length(FP.Lines), FTapWord + 1]))
  else
    SetStatus(Format(_('Đang canh: gõ Space khi bắt đầu câu %d / %d. Esc để dừng.'), [FTapIdx + 1, Length(FP.Lines)]));
end;

procedure TKarView.TapStop;
begin
  FTapping := False;
  StopPlay;
  // chữ chưa có mốc chia theo độ dài, kết thúc trước câu sau
  KarFillTimes(FP.Lines, FP.Duration);
  RefreshList;
  ListClick(nil);
end;

{ ảnh chụp lời + mốc (chép sâu – mảng chữ không dùng chung với bản đang sửa) }
function TKarView.SnapLines: TKarLines;
var
  i: Integer;
begin
  Result := nil;
  SetLength(Result, Length(FP.Lines));
  for i := 0 to High(FP.Lines) do
  begin
    Result[i] := FP.Lines[i];
    Result[i].Words := Copy(FP.Lines[i].Words);
  end;
end;

function TKarView.Snap: TKarSnap;
begin
  Result.Lines := SnapLines;
  Result.Memo := Memo.Text;
end;

{ trả lại một bước: ô lời lấy đúng chữ đã lưu nếu chữ đó dựng ra đúng các câu đã lưu (giữ dòng trống), không thì dựng lại từ câu }
procedure TKarView.RestoreSnap(const U: TKarSnap);
begin
  FP.Lines := U.Lines;
  if (U.Memo <> '') and (KarToText(KarFromText(U.Memo)) = KarToText(U.Lines)) then
  begin
    Memo.OnChange := nil;
    Memo.Text := U.Memo;
    Memo.OnChange := @MemoChange;
    FMemoSync := Memo.Text;
  end
  else
    SetMemoFromLines;
end;

procedure TKarView.PushUndo;
var
  n: Integer;
  c: TKarSnap;
begin
  c := Snap;
  FRedo := nil;      // thay đổi mới – các bước đã hoàn tác không làm lại được nữa
  n := Length(FUndo);
  if n >= 30 then
  begin
    Delete(FUndo, 0, 1);
    n := Length(FUndo);
  end;
  SetLength(FUndo, n + 1);
  FUndo[n] := c;
end;

procedure TKarView.UndoClick(Sender: TObject);
var
  n: Integer;
begin
  if FTapping or Busy then
    Exit;
  n := Length(FUndo);
  if n = 0 then
  begin
    SetStatus(_('Không còn gì để hoàn tác.'));
    Exit;
  end;
  SyncFromMemo;   // chữ vừa gõ trong ô lời vào bản làm lại
  SetLength(FRedo, Length(FRedo) + 1);
  FRedo[High(FRedo)] := Snap;
  RestoreSnap(FUndo[n - 1]);
  SetLength(FUndo, n - 1);
  FDirty := True;
  RefreshList;
  ListClick(nil);
  SetStatus(Format(_('Đã hoàn tác (còn %d bước).'), [n - 1]));
end;

procedure TKarView.RedoClick(Sender: TObject);
var
  n, k: Integer;
begin
  if FTapping or Busy then
    Exit;
  SyncFromMemo;   // trước khi đếm: sửa chữ sau khi hoàn tác thì không còn gì để làm lại
  n := Length(FRedo);
  if n = 0 then
  begin
    SetStatus(_('Không còn gì để làm lại.'));
    Exit;
  end;
  // bản hiện tại vào hoàn tác (không qua PushUndo – PushUndo xoá danh sách làm lại)
  k := Length(FUndo);
  if k >= 30 then
  begin
    Delete(FUndo, 0, 1);
    k := Length(FUndo);
  end;
  SetLength(FUndo, k + 1);
  FUndo[k] := Snap;
  RestoreSnap(FRedo[n - 1]);
  SetLength(FRedo, n - 1);
  FDirty := True;
  RefreshList;
  ListClick(nil);
  SetStatus(Format(_('Đã làm lại (còn %d bước).'), [n - 1]));
end;

{ menu Công cụ lời: Chép mốc điệp khúc, Chuẩn hóa lời tiếng Việt }
procedure TKarView.LyrToolsClick(Sender: TObject);
var
  mi: TMenuItem;
  p: TPoint;

  procedure Add(const Cap: string; ATag: Integer);
  begin
    mi := TMenuItem.Create(FLyrMenu);
    mi.Caption := Cap;
    mi.Tag := ATag;
    mi.OnClick := @LyrToolItem;
    FLyrMenu.Items.Add(mi);
  end;

begin
  if FLyrMenu = nil then
  begin
    FLyrMenu := TTmkPopup.Create(Self);
    Add(_('Chép mốc điệp khúc'), 1);
    Add(_('Chuẩn hóa lời tiếng Việt'), 2);
    FLyrMenu.SetIcons(['copy', 'languages']);
  end;
  p := BtnLyrTools.ClientToScreen(Point(0, BtnLyrTools.Height + S(2)));
  FLyrMenu.PopUp(p.X, p.Y);
end;

procedure TKarView.LyrToolItem(Sender: TObject);
begin
  if FTapping or Busy then
    Exit;
  case TMenuItem(Sender).Tag of
    1: CopyRepeatsClick;
    2: NormalizeClick;
  end;
end;

{ câu điệp khúc lặp lại: chép nhịp từng chữ của lần hát trước đã canh đủ sang câu chỉ có mốc đầu câu (gõ Space theo câu / LRC) }
procedure TKarView.CopyRepeatsClick;
var
  L: TKarLines;
  n: Integer;
begin
  SyncFromMemo;
  if Length(FP.Lines) = 0 then
    Exit;
  L := SnapLines;
  n := KarCopyRepeats(L);
  if n = 0 then
  begin
    SetStatus(_('Không có câu lặp nào cần chép mốc (cần một lần hát đã canh từng chữ và câu lặp có mốc đầu câu).'));
    Exit;
  end;
  PushUndo;
  FP.Lines := L;
  KarFillTimes(FP.Lines, FP.Duration);
  FDirty := True;
  RefreshList;
  ListClick(nil);
  SetStatus(Format(_('Đã chép mốc điệp khúc cho %d câu (Ctrl+Z để hoàn tác).'), [n]));
end;

{ dựng sẵn chữ có dấu (NFC), dấu thanh kiểu mới, gộp khoảng trắng – chuẩn hóa từng chữ trên các câu nên giữ mốc
  (KarNormalizeLines: chữ có khoảng trắng đặc biệt bên trong tách ra và chia mốc, không mất mốc cả câu) }
procedure TKarView.NormalizeClick;
var
  t: string;
  nl: TKarLines;
begin
  SyncFromMemo;
  nl := SnapLines;
  KarNormalizeLines(nl);
  t := VnNormalize(Memo.Text);
  if (t = Memo.Text) and (KarToText(nl) = KarToText(FP.Lines)) then
  begin
    SetStatus(_('Lời đã chuẩn, không có gì để sửa.'));
    Exit;
  end;
  PushUndo;
  FP.Lines := nl;
  // ô lời: chữ đã chuẩn hóa (giữ dòng trống) nếu dựng ra đúng các câu, không thì dựng lại từ câu
  if KarToText(KarFromText(t)) = KarToText(nl) then
  begin
    Memo.OnChange := nil;
    Memo.Text := t;
    Memo.OnChange := @MemoChange;
    FMemoSync := Memo.Text;
  end
  else
    SetMemoFromLines;
  FDirty := True;
  RefreshList;
  ListClick(nil);
  SetStatus(_('Đã chuẩn hóa lời tiếng Việt (Ctrl+Z để hoàn tác).'));
end;

{ dời mốc: chọn câu thứ 2 trở đi → chỉ dời từ câu đó tới cuối (lệch sau một đoạn); không chọn / câu đầu → cả bài }
procedure TKarView.ShiftLines(Delta: Double);
var
  i, j, i0: Integer;
begin
  if Busy then
    Exit;
  SyncFromMemo;
  PushUndo;
  i0 := Max(0, List.ItemIndex);
  if i0 > High(FP.Lines) then
    i0 := 0;
  for i := i0 to High(FP.Lines) do
    for j := 0 to High(FP.Lines[i].Words) do
    begin
      if FP.Lines[i].Words[j].T0 >= 0 then
        FP.Lines[i].Words[j].T0 := Max(0, FP.Lines[i].Words[j].T0 + Delta);
      if FP.Lines[i].Words[j].T1 >= 0 then
        FP.Lines[i].Words[j].T1 := Max(0, FP.Lines[i].Words[j].T1 + Delta);
    end;
  FDirty := True;
  RefreshList;
  ListClick(nil);
  if i0 > 0 then
    SetStatus(Format(_('Đã dời %s giây từ câu %d tới cuối bài.'), [FormatFloat('+0.0;-0.0', Delta), i0 + 1]))
  else
    SetStatus(Format(_('Đã dời %s giây cả bài.'), [FormatFloat('+0.0;-0.0', Delta)]));
end;

procedure TKarView.EarlierClick(Sender: TObject);
begin
  ShiftLines(-0.1);
end;

procedure TKarView.LaterClick(Sender: TObject);
begin
  ShiftLines(0.1);
end;

{ menu Kiểu chữ & nền: cỡ chữ (✓), màu chữ đã hát (✓), ảnh / video nền }
procedure TKarView.BgClick(Sender: TObject);
var
  i: Integer;
  mi: TMenuItem;
  p: TPoint;
  icons: array of string;

  procedure Add(const Cap, AIcon: string; ATag: Integer; Chk: Boolean);
  begin
    mi := TMenuItem.Create(FStyleMenu);
    mi.Caption := Cap;
    mi.Tag := ATag;
    mi.Checked := Chk;
    if Cap <> '-' then
      mi.OnClick := @StyleItem;
    FStyleMenu.Items.Add(mi);
    SetLength(icons, Length(icons) + 1);
    icons[High(icons)] := AIcon;
  end;

begin
  FreeAndNil(FStyleMenu);
  FStyleMenu := TTmkPopup.Create(Self);
  icons := nil;
  Add(_('Chữ nhỏ'), 'type', 100, FP.FontSize = KAR_SIZES[0]);
  Add(_('Chữ vừa'), 'type', 101, (FP.FontSize = 0) or (FP.FontSize = KAR_SIZES[1]));
  Add(_('Chữ lớn'), 'type', 102, FP.FontSize = KAR_SIZES[2]);
  Add(_('Chữ rất lớn'), 'type', 103, FP.FontSize = KAR_SIZES[3]);
  Add('-', '', 0, False);
  Add(_('Chữ đã hát: vàng'), 'blend', 200, FP.SungColor = 0);
  Add(_('Chữ đã hát: cam'), 'blend', 201, FP.SungColor = 1);
  Add(_('Chữ đã hát: xanh lá'), 'blend', 202, FP.SungColor = 2);
  Add(_('Chữ đã hát: xanh ngọc'), 'blend', 203, FP.SungColor = 3);
  Add(_('Chữ đã hát: hồng'), 'blend', 204, FP.SungColor = 4);
  Add(_('Chữ đã hát: đỏ'), 'blend', 205, FP.SungColor = 5);
  Add('-', '', 0, False);
  Add(_('Ảnh / video nền…'), 'image', 300, FP.Bg <> '');
  Add(_('Nền màu tối (bỏ ảnh nền)'), 'square', 301, FP.Bg = '');
  Add('-', '', 0, False);
  // MP4 hai rãnh tiếng: giữ nguyên giọng ca thì hai rãnh giống hệt – tắt mục
  Add(_('Hai rãnh tiếng (Beat + Có lời)'), 'layers', 400, FP.TwoTracks and KarTwoTracksUseful(FP));
  mi.Enabled := KarTwoTracksUseful(FP);
  FStyleMenu.SetIcons(icons);
  p := BtnBg.ClientToScreen(Point(0, BtnBg.Height + S(2)));
  FStyleMenu.PopUp(p.X, p.Y);
end;

procedure TKarView.StyleItem(Sender: TObject);
var
  t: Integer;
begin
  t := TMenuItem(Sender).Tag;
  case t of
    100..103: FP.FontSize := KAR_SIZES[t - 100];
    200..205: FP.SungColor := t - 200;
    300:
      begin
        BgPick;
        Exit;
      end;
    301: FP.Bg := '';
    400:
      begin
        FP.TwoTracks := not FP.TwoTracks;
        FDirty := True;
        if FP.TwoTracks then
          SetStatus(_('Xuất MP4 sẽ có hai rãnh tiếng: Beat (mặc định) và Có lời – chọn rãnh trong trình phát (VLC, TV…).'))
        else
          SetStatus(_('Xuất MP4 một rãnh tiếng (Beat).'));
        Exit;
      end;
  end;
  FDirty := True;
  SetStatus(_('Đã đổi kiểu chữ / nền – bấm Xem thử để xem.'));
end;

procedure TKarView.BgPick;
var
  fn: string;
begin
  if AskOpen(_('Ảnh / video nền') + '|*.jpg;*.jpeg;*.png;*.webp;*.bmp;*.mp4;*.mov;*.mkv|' + _('Mọi file') + '|*.*', fn) then
  begin
    FP.Bg := fn;
    FDirty := True;
    SetStatus(_('Nền: ') + ExtractFileName(fn));
  end;
end;

{ ───────── tách giọng AI ───────── }

{ chọn Tách giọng AI mà chưa có beat → chạy Demucs trước, xong gọi Next; True = đã sẵn sàng (gọi Next ngay) }
function TKarView.EnsureVocal(Next: TNotifyEvent): Boolean;
begin
  Result := True;
  if (FP.Vocal <> VOCAL_BEAT) or ((FP.Instrumental <> '') and FileExists(FP.Instrumental)) then
    Exit;
  // PRO: tách giọng bằng AI – chưa có Pro thì dùng Khử giọng (lọc)
  if not ProGate(_('Tách giọng bằng AI')) then
  begin
    CbVocal.ItemIndex := VOCAL_FILTER;
    ReadOpts;
    Exit(True);
  end;
  Result := False;
  if SeparatorExe = '' then
  begin
    if AskAction(_('Tách giọng AI cần Demucs (cài: pip install demucs). Máy chưa có – dùng Khử giọng (lọc) lần này?'), _('Dùng Khử giọng (lọc)')) then
    begin
      CbVocal.ItemIndex := VOCAL_FILTER;
      ReadOpts;
      Next(Self);
    end;
    Exit;
  end;
  RunWork(@SepWork, _('Đang tách giọng bằng AI (Demucs – có thể mất vài phút)'), @SepDone);
end;

procedure TKarView.SepWork;
var
  inst, e: string;
begin
  if not SeparateVocals(FP.Audio, IncludeTrailingPathDelimiter(DataDir) + 'demucs', inst, e) then
    raise Exception.Create(e);
  FP.Instrumental := inst;
end;

procedure TKarView.SepDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(Err);
    Exit;
  end;
  FDirty := True;
  Info(_('Đã tách giọng. Bấm lại Xem thử / Xuất MP4 / Xuất beat để dùng bản beat AI.'));
end;

{ ───────── xem thử / xuất ───────── }

function TKarView.FontDir: string;
var
  f: string;
begin
  f := AssetFile(ResFontBodyBold, 'Exo2-Bold.ttf');   {noi18n}
  if f <> '' then
    Result := ExtractFileDir(f)
  else
    Result := '';
end;

procedure TKarView.PreviewClick(Sender: TObject);
var
  t: Double;
  i: Integer;
  ass: string;
begin
  if not Ready(True) then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@PreviewClick);
    Exit;
  end;
  if not EnsureVocal(@PreviewClick) then
    Exit;
  t := 0;
  i := List.ItemIndex;
  if (i >= 0) and (i <= High(FP.Lines)) and (KarLineStart(FP.Lines[i]) >= 0) then
    t := Max(0, KarLineStart(FP.Lines[i]) - 3) / Max(0.1, FP.Tempo);
  StopPlay;
  ass := TempName('.ass');
  KarWriteAss(FP, ass);
  FPreview := TempName('.mp4');
  RunFF(KarRenderArgs(FP, FPreview, ass, FontDir, t, 20, True), 20, _('Đang dựng bản xem thử 20 giây'), @PreviewDone);
end;

procedure TKarView.PreviewDone(Ok: Boolean; const Err: string);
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

procedure TKarView.ExportClick(Sender: TObject);
var
  fn, def, ass: string;
  timed, total: Integer;
begin
  if not Ready(True) then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@ExportClick);
    Exit;
  end;
  if not EnsureVocal(@ExportClick) then
    Exit;
  timed := KarTimedCount(FP.Lines, total);
  if (timed < total) and (not AskAction(Format(_('Mới canh %d / %d câu – câu chưa canh sẽ không hiện. Vẫn xuất?'),
    [timed, total]), _('Vẫn xuất'))) then
    Exit;
  def := ChangeFileExt(FP.Audio, '') + ' (karaoke).mp4';
  if not AskSave(def, 'MP4|*.mp4', fn) then   {noi18n}
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.mp4';
  FOut := fn;
  ass := TempName('.ass');
  KarWriteAss(FP, ass);
  RunFF(KarRenderArgs(FP, fn, ass, FontDir, 0, 0, False), KarOutDuration(FP), _('Đang xuất video karaoke'), @ExportDone);
end;

procedure TKarView.ExportDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(_('Không xuất được video: ') + Err);
    Exit;
  end;
  if AskAction(_('Đã xuất: ') + FOut + LineEnding + _('Mở thư mục chứa file?'), _('Mở thư mục')) then
    OpenInShell(ExtractFilePath(FOut));
end;

procedure TKarView.BeatClick(Sender: TObject);
var
  fn, def: string;
begin
  if not Ready(False) then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@BeatClick);
    Exit;
  end;
  if not EnsureVocal(@BeatClick) then
    Exit;
  def := ChangeFileExt(FP.Audio, '') + ' (beat).mp3';
  if not AskSave(def, 'MP3|*.mp3|M4A|*.m4a|WAV|*.wav|FLAC|*.flac', fn) then   {noi18n}
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.mp3';
  FOut := fn;
  RunFF(KarBeatArgs(FP, fn), KarOutDuration(FP), _('Đang xuất beat'), @BeatDone);
end;

procedure TKarView.BeatDone(Ok: Boolean; const Err: string);
begin
  if Ok then
    SetStatus(_('Đã xuất beat: ') + FOut)
  else
    Fail(_('Không xuất được beat: ') + Err);
end;

procedure TKarView.SaveLyricsClick(Sender: TObject);
var
  fn, def: string;
  ok: Boolean;
  st: TKarStyle;
begin
  FP := ProjFromView;
  if Length(FP.Lines) = 0 then
    Exit;
  if FP.Audio <> '' then
    def := ChangeFileExt(FP.Audio, '.ass')
  else
    def := 'karaoke.ass';   {noi18n}
  if not AskSave(def, _('ASS karaoke (Aegisub)') + '|*.ass|' + _('LRC nâng cao') + '|*.lrc|' + _('Lời thường') + '|*.txt', fn) then
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.ass';
  if SameText(ExtractFileExt(fn), '.lrc') then
    ok := KarSaveLrc(fn, FP.Lines)
  else if SameText(ExtractFileExt(fn), '.txt') then
  begin
    ok := SaveStringsAtomic(Memo.Lines, fn);
  end
  else
  begin
    st := KarProjStyle(FP);
    ok := KarSaveAss(fn, FP.Lines, st);
  end;
  if ok then
    SetStatus(_('Đã lưu lời: ') + fn)
  else
    Fail(_('Không ghi được: ') + fn);
end;

{ ───────── xuất hàng loạt (mọi project .tmkk trong một thư mục) ───────── }

procedure TKarView.BatchClick(Sender: TObject);
var
  dlg: TSelectDirectoryDialog;
  d: string;
  sr: TSearchRec;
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
    dlg.Title := _('Chọn thư mục chứa các project karaoke (.tmkk)');
    if not dlg.Execute then
      Exit;
    d := IncludeTrailingPathDelimiter(dlg.FileName);
  finally
    dlg.Free;
  end;
  FBatch.Clear;
  if FindFirst(d + '*.tmkk', faAnyFile, sr) = 0 then
  try
    repeat
      FBatch.Add(d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  if FBatch.Count = 0 then
  begin
    Info(_('Thư mục không có project karaoke (.tmkk). Lưu project cho từng bài trước (nút Lưu project).'));
    Exit;
  end;
  FBatchDone := 0;
  FBatchFail := 0;
  FBatchLog := '';
  RunWork(@BatchWork, Format(_('Đang xuất %d video karaoke'), [FBatch.Count]), @BatchDone);
end;

procedure TKarView.BatchWork;
var
  i: Integer;
  p: TKarProject;
  err, ass, dst: string;
begin
  for i := 0 to FBatch.Count - 1 do
  begin
    if CaptureCancelled then
      Break;   // đã bấm Dừng
    if not KarLoadProject(FBatch[i], p, err) then
    begin
      Inc(FBatchFail);
      FBatchLog := FBatchLog + ExtractFileName(FBatch[i]) + ': ' + err + LineEnding;
      Continue;
    end;
    if p.Duration <= 0 then
      p.Duration := Probe(p.Audio).Duration;
    ass := TempName('.ass');
    KarWriteAss(p, ass);
    dst := ChangeFileExt(FBatch[i], '') + ' (karaoke).mp4';
    if FFRun(KarRenderArgs(p, dst, ass, FontDir, 0, 0, False), err) then
      Inc(FBatchDone)
    else
    begin
      Inc(FBatchFail);
      FBatchLog := FBatchLog + ExtractFileName(FBatch[i]) + ': ' + err + LineEnding;
    end;
    DeleteFile(ass);
  end;
end;

procedure TKarView.BatchDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
    Fail(Err)
  else if FBatchFail > 0 then
    Fail(Format(_('Xong %d video, lỗi %d:'), [FBatchDone, FBatchFail]) + LineEnding + FBatchLog)
  else
    Info(Format(_('Xong %d video karaoke (cạnh từng file project).'), [FBatchDone]));
end;

function TKarView.HandleKey(Key: Word; Shift: TShiftState): Boolean;
begin
  Result := False;
  if FTapping then
  begin
    Result := True;
    if Key = VK_SPACE then
      TapHit
    else if Key = VK_ESCAPE then
      TapStop
    else
      Result := False;
    Exit;
  end;
  if (Key = VK_S) and (Shift = [ssCtrl]) then
  begin
    SaveProjClick(nil);
    Exit(True);
  end;
  // Ctrl+Z: hoàn tác mốc thời gian (trong ô lời thì để ô lời tự hoàn tác chữ)
  if (Key = VK_Z) and (Shift = [ssCtrl]) and not Memo.Focused then
  begin
    UndoClick(nil);
    Exit(True);
  end;
  // Ctrl+Y (hoặc Ctrl+Shift+Z): làm lại
  if (((Key = VK_Y) and (Shift = [ssCtrl])) or ((Key = VK_Z) and (Shift = [ssCtrl, ssShift]))) and not Memo.Focused then
  begin
    RedoClick(nil);
    Exit(True);
  end;
  Result := inherited HandleKey(Key, Shift);
end;

end.
