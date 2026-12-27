{ tMediaKit – lệnh nhanh từ menu chuột phải Explorer (skill tkit-link mục 7c): chạy RIÊNG trong một cửa sổ nhỏ rồi thoát,
  không mở cửa sổ chính, không giữ khoá một phiên.
    tMediaKit --quick mp3|wav|mp4|gif|jpg|png "<file>"   chuyển nhanh → file mới cạnh file gốc (không ghi đè: thêm " (1)"…)
    tMediaKit --quick sheet "<video>"                    ảnh tổng hợp khung hình 4×4 (PNG cạnh video)
    tMediaKit --media-info "<file>"                      thông tin media (thời lượng, độ phân giải, âm thanh…)
  Chưa có ffmpeg → hỏi rồi tải từ bản phát hành chính thức (như khi mở app). }
unit tmk_xtools;

{$mode objfpc}{$H+}

interface

{ có phải lệnh nhanh không (tham số đầu là --quick / --media-info) }
function IsQuickTool: Boolean;
{ chạy lệnh nhanh (Application đã Initialize) – trả mã thoát }
function RunQuickTool: Integer;

implementation

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, Dialogs, LCLIntf, LCLType, Process, StrUtils,
  tmk_brand, tmk_sys, tmk_i18n, tmk_ui, tmk_media, tmk_tools, tmk_modes, tmk_privacy;

type
  TDlThread = class(TThread)
  public
    Ok: Boolean;
    Err: string;
    procedure Log(const Msg: string);
  protected
    procedure Execute; override;
  end;

  TQuickForm = class(TForm)
  private
    FTitle, FFile, FStatus: TLabel;
    FBar, FFill: TPanel;
    FBtnMain, FBtnClose: TTmkButton;
    FTimer: TTimer;
    FTask: TFFTask;
    FDl: TDlThread;
    FFmt, FSrc, FDst, FHdr: string;
    FFound: string;          // Xóa dữ liệu riêng tư: những gì tìm thấy
    FTotal: Double;
    FInfo: Boolean;
    procedure Tick(Sender: TObject);
    procedure MainClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    procedure StartConvert;
    procedure StartClean;
    function CleanMsg: string;
    procedure ShowInfo;
    procedure SetPct(P: Double);
    procedure Finish(Ok: Boolean; const Msg: string);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    constructor CreateQuick(const AFmt, ASrc: string; AInfo: Boolean);
    destructor Destroy; override;
  end;

procedure TDlThread.Log(const Msg: string);
begin
  // tiến độ tải không cần hiện từng dòng
end;

procedure TDlThread.Execute;
begin
  Ok := InstallFFmpeg(@Log, Err);
end;

function IsQuickTool: Boolean;
begin
  Result := (ArgCount >= 2) and ((Arg(1) = '--media-info') or ((Arg(1) = '--quick') and (ArgCount >= 3)));
end;

{ file kết quả cạnh file gốc, không ghi đè: "bài.mp3", "bài (1).mp3"… – file trả về đã được tạo sẵn (rỗng) }
function UniqueOut(const Src, Ext: string): string;
var
  base: string;
  n: Integer;
begin
  base := ChangeFileExt(Src, '');
  Result := base + Ext;
  n := 1;
  // giữ chỗ tên ngay (file rỗng, tạo nguyên tử): chọn nhiều file cùng tên trong Explorer mở nhiều cửa sổ cùng lúc –
  // mỗi cửa sổ một tên riêng, ffmpeg -y chỉ ghi đè chính file giữ chỗ của mình
  while SameText(Result, Src) or not CreateExclusive(Result) do
  begin
    if n > 999 then
      Break;
    Result := base + ' (' + IntToStr(n) + ')' + Ext;
    Inc(n);
  end;
end;

constructor TQuickForm.CreateQuick(const AFmt, ASrc: string; AInfo: Boolean);
var
  y: Integer;
begin
  inherited CreateNew(nil);
  FFmt := LowerCase(AFmt);
  FSrc := ASrc;
  FInfo := AInfo;
  Caption := AppName;
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  Color := clWhite;
  Font.Name := UIFontBody;
  Font.Size := FS(10);
  ClientWidth := S(520);
  KeyPreview := True;
  OnCloseQuery := @FormCloseQuery;
  OnKeyDown := @FormKeyDown;
  y := S(18);
  FTitle := TLabel.Create(Self);
  FTitle.Parent := Self;
  FTitle.ShowAccelChar := False;
  FTitle.Font.Name := UIFontHead;
  FTitle.Font.Style := [fsBold];
  FTitle.Font.Size := FS(13);
  FTitle.Font.Color := ClrInk;
  FTitle.SetBounds(S(22), y, S(476), S(26));
  Inc(y, S(34));
  FFile := TLabel.Create(Self);
  FFile.Parent := Self;
  FFile.ShowAccelChar := False;
  FFile.AutoSize := False;
  FFile.WordWrap := True;
  FFile.Font.Color := ClrMuted;
  FFile.Caption := ExtractFileName(ASrc);
  FFile.SetBounds(S(22), y, S(476), S(40));
  Inc(y, S(44));
  FBar := TPanel.Create(Self);
  FBar.Parent := Self;
  FBar.BevelOuter := bvNone;
  FBar.Color := ClrSoft;
  FBar.ParentColor := False;
  FBar.SetBounds(S(22), y, S(476), S(10));
  FFill := TPanel.Create(Self);
  FFill.Parent := FBar;
  FFill.BevelOuter := bvNone;
  FFill.Color := ClrPrimary;
  FFill.ParentColor := False;
  FFill.SetBounds(0, 0, 0, S(10));
  Inc(y, S(20));
  FStatus := TLabel.Create(Self);
  FStatus.Parent := Self;
  FStatus.ShowAccelChar := False;
  FStatus.AutoSize := False;
  FStatus.WordWrap := True;
  FStatus.Font.Color := ClrText;
  FStatus.SetBounds(S(22), y, S(476), S(130));
  Inc(y, S(140));
  FBtnClose := TTmkButton.Create(Self);
  FBtnClose.Parent := Self;
  FBtnClose.Kind := bkLight;
  FBtnClose.Caption := _('Huỷ');
  FBtnClose.Icon := 'x';
  FBtnClose.Height := S(36);
  FBtnClose.FitWidth;
  FBtnClose.OnClick := @CloseClick;
  FBtnMain := TTmkButton.Create(Self);
  FBtnMain.Parent := Self;
  FBtnMain.Kind := bkPrimary;
  FBtnMain.Height := S(36);
  FBtnMain.Visible := False;
  FBtnMain.OnClick := @MainClick;
  FBtnClose.SetBounds(ClientWidth - S(22) - FBtnClose.Width, y, FBtnClose.Width, S(36));
  ClientHeight := y + S(36) + S(18);
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 200;
  FTimer.Enabled := False;
  FTimer.OnTimer := @Tick;
  if FInfo then
    ShowInfo
  else
  begin
    if FFmt = 'clean' then
      FTitle.Caption := _('Xóa dữ liệu riêng tư')
    else if FFmt = 'sheet' then
      FTitle.Caption := _('Ảnh tổng hợp khung hình')
    else
      FTitle.Caption := Format(_('Chuyển sang %s'), [UpperCase(FFmt)]);
    if (FFmt = 'clean') and (PrivacyKind(FSrc) in [pkJpeg, pkPng]) then
      StartConvert                 // JPEG / PNG xoá thẳng trên byte – không cần ffmpeg
    else if FFmpegExe = '' then
    begin
      if MessageDlg(AppName, _('tMediaKit cần ffmpeg (miễn phí) để xử lý video, âm thanh. Tải về ngay (khoảng 80 MB)?'),
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      begin
        Finish(False, _('Chưa có ffmpeg.'));
        Exit;
      end;
      FStatus.Caption := _('Đang tải ffmpeg…');
      FDl := TDlThread.Create(False);
      FTimer.Enabled := True;
    end
    else
      StartConvert;
  end;
end;

destructor TQuickForm.Destroy;
begin
  if FTask <> nil then
  begin
    FTask.Cancel;
    FTask.WaitFor;
    FreeAndNil(FTask);
  end;
  if FDl <> nil then
  begin
    FDl.WaitFor;
    FreeAndNil(FDl);
  end;
  if FHdr <> '' then
    DeleteFile(FHdr);
  inherited Destroy;
end;

{ Xóa dữ liệu riêng tư: báo những gì tìm thấy rồi ghi bản sạch cạnh file gốc (không nén lại, không ghi đè) }
procedure TQuickForm.StartClean;
var
  e, err: string;
begin
  if PrivacyKind(FSrc) = pkNone then
  begin
    Finish(False, _('Loại file này chưa hỗ trợ xoá dữ liệu riêng tư.'));
    Exit;
  end;
  FFound := PrivacyScan(FSrc);
  e := ExtractFileExt(PrivacyDefaultOut(FSrc));
  FDst := UniqueOut(FSrc, ' (' + _('sạch') + ')' + e);
  if PrivacyKind(FSrc) in [pkJpeg, pkPng] then
  begin
    if PrivacyCleanDirect(FSrc, FDst, err) then
    begin
      SetPct(100);
      Finish(True, CleanMsg);
    end
    else
    begin
      DeleteFile(FDst);
      Finish(False, err);
    end;
    Exit;
  end;
  FStatus.Caption := _('Đang xóa dữ liệu riêng tư…') + LineEnding + ExtractFileName(FDst);
  FTask := TFFTask.Create(FFmpegExe, PrivacyFFArgs(FSrc, FDst), Probe(FSrc).Duration);
  FTimer.Enabled := True;
end;

function TQuickForm.CleanMsg: string;
begin
  if FFound = '' then
    Result := _('Không thấy vị trí, ngày giờ hay đời máy trong file. Đã ghi bản sạch:') + ' ' + ExtractFileName(FDst)
  else
    Result := _('Đã xóa:') + ' ' + StringReplace(Trim(FFound), LineEnding, ', ', [rfReplaceAll]) + LineEnding +
      ExtractFileName(FDst);
end;

procedure TQuickForm.StartConvert;
var
  m: TMediaInfo;
  a: TStringArray;
  ext: string;

  procedure Add(const V: string);
  begin
    SetLength(a, Length(a) + 1);
    a[High(a)] := V;
  end;

begin
  if FFmt = 'clean' then
  begin
    StartClean;
    Exit;
  end;
  if FFmt = 'sheet' then
  begin
    // ảnh tổng hợp khung hình 4×4 – một lệnh ffmpeg, tiến độ chỉ có đầu / cuối
    FDst := UniqueOut(FSrc, '_sheet.png');   {noi18n}
    if not PrepContactSheet(FSrc, FDst, 4, 4, a, FHdr, ext) then
    begin
      DeleteFile(FDst);
      Finish(False, ext);
      Exit;
    end;
    FStatus.Caption := _('Đang ghép khung hình…') + LineEnding + ExtractFileName(FDst);
    FTask := TFFTask.Create(FFmpegExe, a, 1);
    FTimer.Enabled := True;
    Exit;
  end;
  m := Probe(FSrc);
  ext := '.' + FFmt;
  FDst := UniqueOut(FSrc, ext);
  FTotal := m.Duration;
  a := nil;
  if FFmt = 'gif' then
  begin
    Add('-t');
    Add('10');
    FTotal := Min(10, Max(m.Duration, 0.1));
  end;
  Add('-i');
  Add(FSrc);
  case FFmt of
    'mp3':
      begin Add('-vn'); Add('-b:a'); Add('192k'); end;
    'wav':
      begin Add('-vn'); Add('-c:a'); Add('pcm_s16le'); end;
    'mp4':
      begin
        Add('-c:v'); Add('libx264'); Add('-preset'); Add('veryfast'); Add('-crf'); Add('21'); Add('-pix_fmt'); Add('yuv420p');
        Add('-c:a'); Add('aac'); Add('-b:a'); Add('160k'); Add('-movflags'); Add('+faststart');
      end;
    'gif':
      begin
        Add('-vf'); Add('fps=12,scale=''min(640,iw)'':-2:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse');
        Add('-loop'); Add('0');
      end;
    'jpg':
      begin Add('-frames:v'); Add('1'); Add('-q:v'); Add('2'); end;
    'png':
      begin Add('-frames:v'); Add('1'); end;
  else
    begin
      DeleteFile(FDst);   // file giữ chỗ
      Finish(False, Format(_('Không hiểu định dạng: %s'), [FFmt]));
      Exit;
    end;
  end;
  Add(FDst);
  FStatus.Caption := _('Đang chuyển…') + LineEnding + ExtractFileName(FDst);
  FTask := TFFTask.Create(FFmpegExe, a, FTotal);
  FTimer.Enabled := True;
end;

procedure TQuickForm.SetPct(P: Double);
begin
  FFill.Width := Round(FBar.Width * EnsureRange(P, 0, 100) / 100);
end;

procedure TQuickForm.Tick(Sender: TObject);
begin
  if FDl <> nil then
  begin
    if not FDl.Finished then
      Exit;
    FTimer.Enabled := False;
    if not FDl.Ok then
    begin
      Finish(False, _('Không tải được ffmpeg: ') + FDl.Err);
      Exit;
    end;
    FreeAndNil(FDl);
    StartConvert;
    Exit;
  end;
  if FTask = nil then
    Exit;
  SetPct(FTask.Pct);
  if not FTask.Finished then
    Exit;
  FTimer.Enabled := False;
  if FTask.Ok and FileExists(FDst) then
  begin
    SetPct(100);
    if FFmt = 'clean' then
      Finish(True, CleanMsg)
    else
      Finish(True, _('Xong:') + ' ' + ExtractFileName(FDst));
  end
  else
  begin
    if FileExists(FDst) then
      DeleteFile(FDst);
    Finish(False, _('Lỗi khi chuyển:') + LineEnding + RightStr(Trim(FTask.Err), 400));
  end;
  FreeAndNil(FTask);
end;

procedure TQuickForm.Finish(Ok: Boolean; const Msg: string);
begin
  FStatus.Caption := Msg;
  if Ok then
    FStatus.Font.Color := ClrOk
  else
    FStatus.Font.Color := ClrDanger;
  FBtnClose.Caption := _('Đóng');
  FBtnClose.FitWidth;
  FBtnClose.Left := ClientWidth - S(22) - FBtnClose.Width;
  if Ok then
  begin
    FBtnMain.Caption := _('Mở thư mục');
    FBtnMain.Icon := 'folder-open';
    FBtnMain.FitWidth;
    FBtnMain.SetBounds(FBtnClose.Left - S(10) - FBtnMain.Width, FBtnClose.Top, FBtnMain.Width, S(36));
    FBtnMain.Visible := True;
  end;
end;

procedure TQuickForm.ShowInfo;
var
  m: TMediaInfo;
  md: TMode;
  t: string;
  sr: TSearchRec;
  sz: Int64;
begin
  FTitle.Caption := _('Thông tin media');
  FBar.Visible := False;
  sz := 0;
  if FindFirst(FSrc, faAnyFile, sr) = 0 then
  begin
    sz := sr.Size;
    FindClose(sr);
  end;
  t := _('Dung lượng:') + ' ' + FormatFloat('0.0', sz / 1048576) + ' MB';
  if ModeOfFile(FSrc, md) then
    t := t + LineEnding + _('Mở bằng chế độ:') + ' ' + MODE_NAMES[md];
  if FFmpegExe <> '' then
  begin
    m := Probe(FSrc);
    if m.Ok then
    begin
      if m.Duration > 0 then
        t := t + LineEnding + _('Thời lượng:') + ' ' + TimeStr(m.Duration);
      if m.HasVideo then
        t := t + LineEnding + Format(_('Hình: %d × %d, %s khung/giây'), [m.Width, m.Height, FormatFloat('0.##', m.Fps)]);
      if m.HasAudio then
        t := t + LineEnding + _('Có âm thanh')
      else
        t := t + LineEnding + _('Không có âm thanh');
    end;
  end
  else
    t := t + LineEnding + _('Mở tMediaKit một lần để tải ffmpeg – sẽ xem được thời lượng, độ phân giải.');
  FStatus.Caption := t;
  FStatus.Top := FBar.Top - S(6);
  FBtnClose.Caption := _('Đóng');
  FBtnClose.FitWidth;
  FBtnClose.Left := ClientWidth - S(22) - FBtnClose.Width;
  FBtnMain.Caption := _('Mở bằng tMediaKit');
  FBtnMain.Icon := 'external-link';
  FBtnMain.FitWidth;
  FBtnMain.SetBounds(FBtnClose.Left - S(10) - FBtnMain.Width, FBtnClose.Top, FBtnMain.Width, S(36));
  FBtnMain.Visible := True;
end;

procedure TQuickForm.MainClick(Sender: TObject);
var
  p: TProcess;
begin
  if FInfo then
  begin
    // mở file bằng tMediaKit (cửa sổ đang chạy nhận nếu có – tmk_single)
    p := TProcess.Create(nil);
    try
      p.Executable := SelfExe;
      p.Parameters.Add(FSrc);
      p.Options := [];
      try
        p.Execute;
      except
      end;
    finally
      p.Free;
    end;
  end
  else
    OpenDocument(ExtractFileDir(FDst));
  Close;
end;

procedure TQuickForm.CloseClick(Sender: TObject);
begin
  Close;
end;

procedure TQuickForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  // đang chuyển → huỷ ffmpeg và xoá file dở
  if (FTask <> nil) and not FTask.Finished then
  begin
    FTask.Cancel;
    FTask.WaitFor;
    if FileExists(FDst) then
      DeleteFile(FDst);
  end;
  CanClose := (FDl = nil) or FDl.Finished;
  if not CanClose then
    FStatus.Caption := _('Đang tải ffmpeg – chờ tải xong rồi đóng (tải dở sẽ phải tải lại).');
end;

procedure TQuickForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    Key := 0;
    Close;
  end;
end;

function RunQuickTool: Integer;
var
  f: TQuickForm;
  src: string;
begin
  Result := 0;
  if Arg(1) = '--media-info' then
    src := Arg(2)
  else
    src := Arg(3);
  if not FileExists(src) then
  begin
    MessageDlg(AppName, _('Không tìm thấy file:') + ' ' + src, mtError, [mbOK], 0);
    Exit(1);
  end;
  f := TQuickForm.CreateQuick(IfThen(Arg(1) = '--quick', Arg(2), ''), ExpandFileName(src), Arg(1) = '--media-info');
  try
    f.ShowModal;
  finally
    f.Free;
  end;
end;

end.
