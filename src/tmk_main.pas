{ tMediaKit – cửa sổ chính: thanh đầu tGKIT + màn hình chính 4 thẻ chế độ; bấm thẻ / kéo thả file → mở chế độ
  (TModeView: tmk_pix, tmk_aud, tmk_kar, tmk_vid) – mỗi chế độ tạo một lần, giữ trạng thái khi về Trang chính.
  Kéo thả file (hoặc mở bằng "tMediaKit <file>") → nhận chế độ theo đuôi file (tmk_modes).
  Giao diện dựng bằng code, không .lfm; mọi kích thước qua S() / FS() (tGKIT mục 3). }
unit tmk_main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, Dialogs, LCLType, Types,
  tmk_ui, tmk_modes, tmk_view;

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
    procedure BuildUI;
    procedure GoHome(Sender: TObject);
    procedure FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure BodyResize(Sender: TObject);
    procedure CardClick(Sender: TObject);
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure FormShowFirst(Sender: TObject);
    procedure OpenMode(AMode: TMode; const FileName: string);
  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  MainForm: TMainForm;

implementation

uses
  tmk_brand, tmk_i18n, tmk_sys, tmk_media, tmk_pix, tmk_aud, tmk_kar, tmk_vid;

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
  KeyPreview := True;
  OnKeyDown := @FormKey;
  OnCloseQuery := @FormCloseQuery;

  Header := TTmkHeader.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;

  Body := TPanel.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.BevelOuter := bvNone;
  Body.Color := ClrBg;
  Body.OnResize := @BodyResize;

  LblAsk := TLabel.Create(Self);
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

procedure TMainForm.FormDropFiles(Sender: TObject; const FileNames: array of string);
var
  m: TMode;
begin
  if Length(FileNames) = 0 then
    Exit;
  if ModeOfFile(FileNames[0], m) then
    OpenMode(m, FileNames[0])
  else
    MessageDlg(AppName, Format(_('Chưa nhận ra loại file: %s'), [ExtractFileName(FileNames[0])]), mtWarning, [mbOK], 0);
end;

{ mở bằng "tMediaKit <file>" (Explorer › Mở bằng) → vào đúng chế độ sau khi cửa sổ hiện }
procedure TMainForm.FormShowFirst(Sender: TObject);
var
  m: TMode;
begin
  OnShow := nil;
  CleanTemp;
  if (ArgCount >= 1) and FileExists(Arg(1)) and ModeOfFile(Arg(1), m) then
    OpenMode(m, Arg(1));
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
  if ActiveView = nil then
    Exit;
  typing := (ActiveControl is TCustomEdit) or (ActiveControl is TCustomComboBox);
  if typing and (Key <> VK_ESCAPE) and not (ssCtrl in Shift) then
    Exit;
  if ActiveView.HandleKey(Key, Shift) then
    Key := 0;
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
