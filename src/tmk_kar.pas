{ tMediaKit – tKar · Làm karaoke.
  Quy trình: mở nhạc → dán / mở lời (txt, LRC, ASS Aegisub, SRT) → canh lời (tự động bằng whisper.cpp, hoặc gõ Space theo
  từng câu khi nghe) → chọn khử giọng / đổi tông / nền → xem thử 20 giây → xuất MP4 (chữ đổi màu theo từng chữ, 2 dòng xen kẽ)
  hoặc lưu lời ASS / LRC.
  Khử giọng bản đầu dùng bộ lọc ffmpeg (trừ kênh giữa – hợp bản thu stereo); tách giọng bằng AI là bước sau (PRD). }
unit tmk_kar;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, Forms, Dialogs, LCLType, Types,
  tmk_ui, tmk_modes, tmk_view, tmk_media, tmk_karcore;

type
  { TKarView }

  TKarView = class(TModeView)
  private
    Opts: TPanel;
    Memo: TMemo;
    List: TListBox;
    ChkVocal: TCheckBox;
    CbKey: TComboBox;
    EdTitle, EdArtist: TEdit;
    FAudio: string;
    FDur: Double;
    FBg: string;
    FLines: TKarLines;
    FMemoSync: string;          // nội dung Memo lúc FLines được dựng
    // canh tay
    FTapping: Boolean;
    FTapIdx: Integer;
    FTapT0: QWord;
    FTapBase: Double;
    // việc nền
    FAsrErr: string;
    FMatched: Integer;
    FOut: string;
    FPreview: string;
    procedure BuildOpts;
    function OptLabel(const Cap: string; X: Integer): Integer;
    procedure SyncFromMemo;
    procedure RefreshList;
    procedure MemoChange(Sender: TObject);
    procedure ListDblClick(Sender: TObject);
    procedure OpenAudioClick(Sender: TObject);
    procedure OpenLyricsClick(Sender: TObject);
    procedure LoadLyrics(const FN: string);
    procedure AutoClick(Sender: TObject);
    procedure AutoAfterFF(Sender: TObject);
    procedure AutoAfterWhisper(Sender: TObject);
    procedure AutoWork;
    procedure AutoDone(Ok: Boolean; const Err: string);
    procedure TapClick(Sender: TObject);
    procedure TapStop;
    procedure TapHit;
    procedure EarlierClick(Sender: TObject);
    procedure LaterClick(Sender: TObject);
    procedure BgClick(Sender: TObject);
    procedure PreviewClick(Sender: TObject);
    procedure PreviewDone(Ok: Boolean; const Err: string);
    procedure ExportClick(Sender: TObject);
    procedure ExportDone(Ok: Boolean; const Err: string);
    procedure SaveLyricsClick(Sender: TObject);
    function Style: TKarStyle;
    function Ready: Boolean;
    function RenderArgs(const Dst: string; FromT, Len: Double; Small: Boolean): TStringArray;
  public
    constructor Create(AOwner: TComponent; AMode: TMode); override;
    procedure OpenFile(const FN: string); override;
    function HandleKey(Key: Word; Shift: TShiftState): Boolean; override;
  end;

implementation

uses
  StrUtils, tmk_brand, tmk_i18n, tmk_tools, tmk_sys, tmk_assets, tmk_aud;

const
  TAP_LATENCY = 0.15;   // giây – bù độ trễ khởi động ffplay + phản xạ khi gõ phím

{ TKarView }

constructor TKarView.Create(AOwner: TComponent; AMode: TMode);
var
  sp: TSplitter;
  lb: TLabel;
begin
  inherited Create(AOwner, AMode);
  AddBtn(_('Mở nhạc'), 'folder-open', bkPrimary, @OpenAudioClick);
  AddBtn(_('Mở lời'), 'file-text', bkLight, @OpenLyricsClick);
  AddGap;
  AddBtn(_('Tự canh lời'), 'wand-sparkles', bkLight, @AutoClick);
  AddBtn(_('Canh bằng phím Space'), 'clapperboard', bkLight, @TapClick);
  AddBtn(_('Sớm hơn 0,1 s'), 'chevron-left', bkLight, @EarlierClick, True);
  AddBtn(_('Muộn hơn 0,1 s'), 'chevron-right', bkLight, @LaterClick, True);
  AddGap;
  AddBtn(_('Xem thử'), 'play', bkLight, @PreviewClick);
  AddBtn(_('Xuất MP4'), 'download', bkOk, @ExportClick);
  AddBtn(_('Lưu lời'), 'save', bkLight, @SaveLyricsClick);

  BuildOpts;

  Memo := TMemo.Create(Self);
  Memo.Parent := Work;
  Memo.Align := alLeft;
  Memo.Width := S(460);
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

  lb := TLabel.Create(Self);
  lb.Parent := Work;
  lb.Align := alTop;
  lb.Caption := '  ' + _('Thời gian từng câu (bấm đúp để nghe từ câu đó)');
  lb.Font.Color := ClrMuted;
  lb.BorderSpacing.Top := S(8);

  List := TListBox.Create(Self);
  List.Parent := Work;
  List.Align := alClient;
  List.BorderSpacing.Around := S(10);
  List.Font.Name := UIFontBody;
  List.Font.Size := FS(10);
  List.OnDblClick := @ListDblClick;

  SetStatus(_('tKar · 1. Mở nhạc  2. Dán lời (mỗi câu một dòng) hoặc Mở lời  3. Tự canh lời / Canh bằng phím Space  4. Xuất MP4'));
end;

function TKarView.OptLabel(const Cap: string; X: Integer): Integer;
var
  l: TLabel;
begin
  l := TLabel.Create(Self);
  l.Parent := Opts;
  l.Caption := Cap;
  l.Font.Color := ClrText;
  l.Left := X;
  l.Top := S(18);
  Result := X + l.Canvas.TextWidth(Cap) + S(8);
end;

procedure TKarView.BuildOpts;
var
  x, k: Integer;
  b: TTmkButton;
begin
  Opts := TPanel.Create(Self);
  Opts.Parent := Work;
  Opts.Align := alTop;
  Opts.Height := S(52);
  Opts.BevelOuter := bvNone;
  Opts.Color := ClrBg;

  ChkVocal := TCheckBox.Create(Self);
  ChkVocal.Parent := Opts;
  ChkVocal.Caption := _('Khử giọng ca');
  ChkVocal.Checked := True;
  ChkVocal.SetBounds(S(12), S(14), S(150), S(24));

  x := OptLabel(_('Tông'), S(176));
  CbKey := TComboBox.Create(Self);
  CbKey.Parent := Opts;
  CbKey.Style := csDropDownList;
  for k := -6 to 6 do
    if k > 0 then
      CbKey.Items.Add('+' + IntToStr(k))
    else
      CbKey.Items.Add(IntToStr(k));
  CbKey.ItemIndex := 6;
  CbKey.SetBounds(x, S(12), S(70), S(28));
  x := x + S(84);

  x := OptLabel(_('Tên bài'), x);
  EdTitle := TEdit.Create(Self);
  EdTitle.Parent := Opts;
  EdTitle.SetBounds(x, S(12), S(200), S(28));
  x := x + S(212);
  x := OptLabel(_('Ca sĩ'), x);
  EdArtist := TEdit.Create(Self);
  EdArtist.Parent := Opts;
  EdArtist.SetBounds(x, S(12), S(160), S(28));
  x := x + S(172);

  b := TTmkButton.Create(Self);
  b.Parent := Opts;
  b.Caption := _('Ảnh nền…');
  b.Icon := 'layout-grid';
  b.OnClick := @BgClick;
  b.FitWidth;
  b.SetBounds(x, S(9), b.Width, b.Height);
end;

procedure TKarView.OpenFile(const FN: string);
var
  m: TMode;
begin
  if not FileExists(FN) then
    Exit;
  if ModeOfFile(FN, m) and (m = mdKar) then
  begin
    LoadLyrics(FN);
    Exit;
  end;
  // nhạc / video
  if not FFmpegReady then
  begin
    FAudio := FN;
    NeedFF(@OpenAudioClick);
    Exit;
  end;
  FAudio := ExpandFileName(FN);
  FDur := Probe(FAudio).Duration;
  if EdTitle.Text = '' then
    EdTitle.Text := ChangeFileExt(ExtractFileName(FAudio), '');
  RefreshList;
end;

procedure TKarView.OpenAudioClick(Sender: TObject);
var
  fn: string;
begin
  // gọi lại sau khi tải ffmpeg: đã có FAudio
  if (Sender = Self) and (FAudio <> '') then
  begin
    OpenFile(FAudio);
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
  if AskOpen(_('Lời bài hát') + '|*.txt;*.lrc;*.ass;*.ssa;*.srt|' + _('Mọi file') + '|*.*', fn) then
    LoadLyrics(fn);
end;

procedure TKarView.LoadLyrics(const FN: string);
var
  err: string;
  L: TKarLines;
begin
  if not KarLoad(FN, L, err) then
  begin
    Fail(_('Không đọc được lời: ') + err);
    Exit;
  end;
  KarFillTimes(L, FDur);
  FLines := L;
  Memo.OnChange := nil;
  Memo.Text := KarToText(FLines);
  Memo.OnChange := @MemoChange;
  FMemoSync := Memo.Text;
  RefreshList;
end;

{ Memo đổi → dựng lại các dòng; dòng nào giữ nguyên số chữ thì giữ thời gian }
procedure TKarView.SyncFromMemo;
var
  nl: TKarLines;
  i, j: Integer;
begin
  if Memo.Text = FMemoSync then
    Exit;
  nl := KarFromText(Memo.Text);
  for i := 0 to Min(High(nl), High(FLines)) do
    if Length(nl[i].Words) = Length(FLines[i].Words) then
      for j := 0 to High(nl[i].Words) do
      begin
        nl[i].Words[j].T0 := FLines[i].Words[j].T0;
        nl[i].Words[j].T1 := FLines[i].Words[j].T1;
      end;
  FLines := nl;
  FMemoSync := Memo.Text;
end;

procedure TKarView.MemoChange(Sender: TObject);
begin
  FDirty := True;
end;

procedure TKarView.RefreshList;
var
  i, j, idx, timed, total: Integer;
  s, t: string;
begin
  SyncFromMemo;
  idx := List.ItemIndex;
  List.Items.BeginUpdate;
  try
    List.Items.Clear;
    for i := 0 to High(FLines) do
    begin
      if KarLineStart(FLines[i]) >= 0 then
        t := TimeStr(KarLineStart(FLines[i]))
      else
        t := '  –  ';
      s := '';
      for j := 0 to High(FLines[i].Words) do
        s := s + FLines[i].Words[j].Text + ' ';
      List.Items.Add(Format('%2d.  [%s]  %s', [i + 1, t, Trim(s)]));
    end;
  finally
    List.Items.EndUpdate;
  end;
  if (idx >= 0) and (idx < List.Count) then
    List.ItemIndex := idx;
  timed := KarTimedCount(FLines, total);
  s := '';
  if FAudio <> '' then
    s := ExtractFileName(FAudio) + ' · ' + TimeStr(FDur) + ' · ';
  SetStatus(s + Format(_('%d câu, đã canh %d'), [total, timed]));
end;

procedure TKarView.ListDblClick(Sender: TObject);
var
  i: Integer;
  t: Double;
  err: string;
begin
  i := List.ItemIndex;
  if (i < 0) or (FAudio = '') or (i > High(FLines)) then
    Exit;
  t := Max(0, KarLineStart(FLines[i]) - 0.5);
  if not PlayFile(FAudio, t, 0, True, err) then
    Fail(err);
end;

function TKarView.Ready: Boolean;
begin
  SyncFromMemo;
  Result := False;
  if FAudio = '' then
  begin
    Info(_('Chưa mở nhạc.'));
    Exit;
  end;
  if Length(FLines) = 0 then
  begin
    Info(_('Chưa có lời – dán lời vào ô bên trái (mỗi câu một dòng) hoặc bấm Mở lời.'));
    Exit;
  end;
  Result := True;
end;

{ ───────── tự canh lời (whisper.cpp) ───────── }

procedure TKarView.AutoClick(Sender: TObject);
begin
  if not Ready then
    Exit;
  NeedFF(@AutoAfterFF);
end;

procedure TKarView.AutoAfterFF(Sender: TObject);
begin
  NeedWhisper(@AutoAfterWhisper);
end;

procedure TKarView.AutoAfterWhisper(Sender: TObject);
begin
  FAsrErr := '';
  RunWork(@AutoWork, _('Đang nghe bài hát và canh lời (có thể mất vài phút)'), @AutoDone);
end;

procedure TKarView.AutoWork;
var
  wav, base, o, model: string;
  r: TAsrWords;
  thr, mi: Integer;
begin
  base := TempName('');
  wav := base + '.wav';
  try
    // giọng hát nổi hơn nhạc nền: lọc dải tần giọng người trước khi nhận dạng
    if not FFRun(['-i', FAudio, '-vn', '-ac', '1', '-ar', '16000', '-af', 'highpass=f=120,lowpass=f=5000',
      '-c:a', 'pcm_s16le', wav], o) then
      raise Exception.Create(_('Không tách được tiếng: ') + o);
    mi := WhisperModelAny;
    if mi < 0 then
      mi := 1;
    model := WhisperModelPath(mi);
    thr := Max(2, Min(8, TThread.ProcessorCount));
    if RunCapture(WhisperExe, ['-m', model, '-f', wav, '-l', 'auto', '-t', IntToStr(thr), '-ml', '1', '-sow',
      '-oj', '-of', base], o, 0) <> 0 then
      raise Exception.Create(_('whisper.cpp lỗi: ') + RightStr(Trim(o), 300));
    r := AsrFromWhisperJson(base + '.json');
    if Length(r) = 0 then
      raise Exception.Create(_('Không nhận ra lời hát nào trong bài.'));
    FMatched := KarAlign(FLines, r);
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
  KarFillTimes(FLines, FDur);
  n := 0;
  for i := 0 to High(FLines) do
    Inc(n, Length(FLines[i].Words));
  FDirty := True;
  RefreshList;
  Info(Format(_('Đã canh lời: khớp %d / %d chữ, phần còn lại nội suy. Nghe lại và chỉnh bằng Canh bằng phím Space nếu cần.'),
    [FMatched, n]));
end;

{ ───────── canh tay: gõ Space ở đầu mỗi câu ───────── }

procedure TKarView.TapClick(Sender: TObject);
var
  err: string;
begin
  if FTapping then
  begin
    TapStop;
    Exit;
  end;
  if not Ready then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@TapClick);
    Exit;
  end;
  FTapIdx := Max(0, List.ItemIndex);
  FTapBase := 0;
  if (FTapIdx > 0) and (KarLineStart(FLines[FTapIdx - 1]) >= 0) then
    FTapBase := KarLineStart(FLines[FTapIdx - 1]);
  if not PlayFile(FAudio, FTapBase, 0, True, err) then
  begin
    Fail(err);
    Exit;
  end;
  FTapT0 := GetTickCount64;
  FTapping := True;
  List.SetFocus;
  List.ItemIndex := FTapIdx;
  SetStatus(Format(_('Đang canh: gõ Space đúng lúc bắt đầu hát câu %d. Esc để dừng.'), [FTapIdx + 1]));
end;

procedure TKarView.TapHit;
var
  t: Double;
  j: Integer;
begin
  if (FTapIdx < 0) or (FTapIdx > High(FLines)) then
  begin
    TapStop;
    Exit;
  end;
  t := Max(0, FTapBase + (GetTickCount64 - FTapT0) / 1000 - TAP_LATENCY);
  for j := 0 to High(FLines[FTapIdx].Words) do
  begin
    FLines[FTapIdx].Words[j].T0 := -1;
    FLines[FTapIdx].Words[j].T1 := -1;
  end;
  FLines[FTapIdx].Words[0].T0 := t;
  Inc(FTapIdx);
  FDirty := True;
  RefreshList;
  if FTapIdx > High(FLines) then
  begin
    TapStop;
    Exit;
  end;
  List.ItemIndex := FTapIdx;
  SetStatus(Format(_('Đang canh: gõ Space khi bắt đầu câu %d / %d. Esc để dừng.'), [FTapIdx + 1, Length(FLines)]));
end;

procedure TKarView.TapStop;
begin
  FTapping := False;
  StopPlay;
  // chữ trong mỗi câu chia theo độ dài, kết thúc trước câu sau
  KarFillTimes(FLines, FDur);
  RefreshList;
end;

procedure TKarView.EarlierClick(Sender: TObject);
begin
  SyncFromMemo;
  KarShift(FLines, -0.1);
  FDirty := True;
  RefreshList;
end;

procedure TKarView.LaterClick(Sender: TObject);
begin
  SyncFromMemo;
  KarShift(FLines, 0.1);
  FDirty := True;
  RefreshList;
end;

procedure TKarView.BgClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen(_('Ảnh / video nền') + '|*.jpg;*.jpeg;*.png;*.webp;*.bmp;*.mp4;*.mov;*.mkv|' + _('Mọi file') + '|*.*', fn) then
  begin
    FBg := fn;
    SetStatus(_('Nền: ') + ExtractFileName(fn));
  end
  else if (FBg <> '') and (MessageDlg(AppName, _('Bỏ ảnh nền, dùng nền màu?'), mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    FBg := '';
end;

function TKarView.Style: TKarStyle;
begin
  Result := KarDefaultStyle;
  Result.Title := Trim(EdTitle.Text);
  Result.Artist := Trim(EdArtist.Text);
end;

{ lệnh ffmpeg dựng video karaoke: nền (màu / ảnh / video lặp) + chữ ASS + nhạc (khử giọng, đổi tông) }
function TKarView.RenderArgs(const Dst: string; FromT, Len: Double; Small: Boolean): TStringArray;
var
  ass, fontF, vf, af: string;
  a: TStringList;
  k: Integer;
  r: Double;
  e: string;
  i: Integer;
begin
  ass := TempName('.ass');
  KarSaveAss(ass, FLines, Style);
  fontF := AssetFile(ResFontBodyBold, 'Exo2-Bold.ttf');   {noi18n}
  a := TStringList.Create;
  try
    e := LowerCase(ExtractFileExt(FBg));
    if FBg = '' then
    begin
      a.Add('-f'); a.Add('lavfi'); a.Add('-i'); a.Add('color=c=0x0F172A:s=1920x1080:r=25');
    end
    else if (e = '.mp4') or (e = '.mov') or (e = '.mkv') then
    begin
      a.Add('-stream_loop'); a.Add('-1'); a.Add('-i'); a.Add(FBg);
    end
    else
    begin
      a.Add('-loop'); a.Add('1'); a.Add('-framerate'); a.Add('25'); a.Add('-i'); a.Add(FBg);
    end;
    a.Add('-i'); a.Add(FAudio);
    vf := 'scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,setsar=1,ass=filename=' + FilterPath(ass);
    if fontF <> '' then
      vf := vf + ':fontsdir=' + FilterPath(ExtractFileDir(fontF));
    if Small then
      vf := vf + ',scale=960:540';
    af := '';
    // khử giọng = trừ kênh giữa: chỉ có nghĩa với bản stereo – đưa về 2 kênh trước để file mono không làm lỗi bộ lọc
    if ChkVocal.Checked then
      af := 'aformat=channel_layouts=stereo,pan=stereo|c0=c0-c1|c1=c1-c0';
    k := CbKey.ItemIndex - 6;
    if k <> 0 then
    begin
      r := Power(2, k / 12);
      if af <> '' then
        af := af + ',';
      af := af + Format('asetrate=44100*%s,aresample=44100,%s', [FNum(r), AtempoChain(1 / r)]);
    end;
    a.Add('-map'); a.Add('0:v'); a.Add('-map'); a.Add('1:a');
    a.Add('-vf'); a.Add(vf);
    if af <> '' then
    begin
      a.Add('-af'); a.Add('aresample=44100,' + af);
    end;
    if FromT > 0 then
    begin
      a.Add('-ss'); a.Add(FNum(FromT));
    end;
    if Len > 0 then
    begin
      a.Add('-t'); a.Add(FNum(Len));
    end;
    a.Add('-c:v'); a.Add('libx264');
    a.Add('-preset');
    if Small then a.Add('ultrafast') else a.Add('veryfast');
    a.Add('-crf'); a.Add('20');
    a.Add('-pix_fmt'); a.Add('yuv420p');
    a.Add('-c:a'); a.Add('aac'); a.Add('-b:a'); a.Add('192k');
    a.Add('-shortest');
    a.Add(Dst);
    SetLength(Result, a.Count);
    for i := 0 to a.Count - 1 do
      Result[i] := a[i];
  finally
    a.Free;
  end;
end;

procedure TKarView.PreviewClick(Sender: TObject);
var
  t: Double;
  i: Integer;
begin
  if not Ready then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@PreviewClick);
    Exit;
  end;
  KarFillTimes(FLines, FDur);
  t := 0;
  i := List.ItemIndex;
  if (i >= 0) and (i <= High(FLines)) and (KarLineStart(FLines[i]) >= 0) then
    t := Max(0, KarLineStart(FLines[i]) - 3);
  StopPlay;
  FPreview := TempName('.mp4');
  RunFF(RenderArgs(FPreview, t, 20, True), t + 20, _('Đang dựng bản xem thử 20 giây'), @PreviewDone);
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
  fn, def: string;
  timed, total: Integer;
begin
  if not Ready then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@ExportClick);
    Exit;
  end;
  KarFillTimes(FLines, FDur);
  timed := KarTimedCount(FLines, total);
  if timed = 0 then
  begin
    Info(_('Lời chưa có thời gian – bấm Tự canh lời hoặc Canh bằng phím Space trước.'));
    Exit;
  end;
  if (timed < total) and (MessageDlg(AppName, Format(_('Mới canh %d / %d câu – câu chưa canh sẽ không hiện. Vẫn xuất?'),
    [timed, total]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  def := ChangeFileExt(FAudio, '') + ' (karaoke).mp4';
  if not AskSave(def, 'MP4|*.mp4', fn) then   {noi18n}
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.mp4';
  FOut := fn;
  RunFF(RenderArgs(fn, 0, 0, False), FDur, _('Đang xuất video karaoke'), @ExportDone);
end;

procedure TKarView.ExportDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(_('Không xuất được video: ') + Err);
    Exit;
  end;
  FDirty := False;
  if MessageDlg(AppName, _('Đã xuất: ') + FOut + LineEnding + _('Mở thư mục chứa file?'), mtInformation, [mbYes, mbNo], 0) = mrYes then
    OpenInShell(ExtractFilePath(FOut));
end;

procedure TKarView.SaveLyricsClick(Sender: TObject);
var
  fn, def: string;
  ok: Boolean;
begin
  SyncFromMemo;
  if Length(FLines) = 0 then
    Exit;
  KarFillTimes(FLines, FDur);
  if FAudio <> '' then
    def := ChangeFileExt(FAudio, '.ass')
  else
    def := 'karaoke.ass';   {noi18n}
  if not AskSave(def, _('ASS karaoke (Aegisub)') + '|*.ass|' + _('LRC nâng cao') + '|*.lrc|' + _('Lời thường') + '|*.txt', fn) then
    Exit;
  if ExtractFileExt(fn) = '' then
    fn := fn + '.ass';
  if SameText(ExtractFileExt(fn), '.lrc') then
    ok := KarSaveLrc(fn, FLines)
  else if SameText(ExtractFileExt(fn), '.txt') then
  begin
    Memo.Lines.SaveToFile(fn);
    ok := True;
  end
  else
    ok := KarSaveAss(fn, FLines, Style);
  if ok then
  begin
    FDirty := False;
    SetStatus(_('Đã lưu lời: ') + fn);
  end
  else
    Fail(_('Không ghi được: ') + fn);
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
    SaveLyricsClick(nil);
    Exit(True);
  end;
  Result := inherited HandleKey(Key, Shift);
end;

end.
