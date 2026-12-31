{ tMediaKit – tPix · Xem & sửa ảnh.
  - Mở tức thì: JPEG / PNG / BMP / GIF đọc thẳng bằng LCL; định dạng khác (WebP, HEIC, AVIF, TIFF, RAW…) đọc qua ffmpeg.
  - Chuyển ảnh trong cùng thư mục bằng ← → (Page Up / Page Down).
  - Sửa không phá hủy: mọi thao tác là một chuỗi bộ lọc ffmpeg (xoay, lật, cắt theo tỉ lệ, sáng / tương phản / bão hòa,
    đổi kích thước) – xem trước bản thu nhỏ, lưu thì xử lý ảnh gốc đủ độ phân giải.
  - Lưu bản sao / lưu đè / đổi định dạng; xử lý hàng loạt cả thư mục. }
unit tmk_pix;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, ExtCtrls, StdCtrls, ComCtrls, Forms, Dialogs, LCLType, Types,
  tmk_ui, tmk_modes, tmk_view;

type
  TPixEdit = record
    Rot: Integer;          // số lần xoay phải 90° (0..3)
    FlipH, FlipV: Boolean;
    Crop: string;          // '' | '1:1' | '4:3' | '3:2' | '16:9' | '9:16' | '4:5'
    Bright, Contrast, Sat: Integer;   // -100..100
    LongEdge: Integer;     // 0 = giữ nguyên
    Look: Integer;         // bộ lọc màu (LOOKS), 0 = không
    Temp: Integer;         // -100 lạnh .. 100 ấm
    Sharp: Integer;        // -100 mờ .. 100 nét
    Vignette: Boolean;     // tối góc
    Border: Integer;       // viền trắng: 0 không, 1 mảnh, 2 dày
  end;

  { TPixView }

  TPixView = class(TModeView)
  private
    { ===== trường giao diện (BuildView tạo) – CHỈ kiểu component giữa FUi0 và FUi1 (TModeView.Relive / UiBlock) ===== }
    FUi0: Pointer;
    Canvas_: TPaintBox;
    Side: TScrollBox;
    TbBright, TbContrast, TbSat, TbTemp, TbSharp: TTrackBar;
    CbCrop, CbSize, CbLook, CbBorder: TComboBox;
    ChkVig: TCheckBox;
    FUi1: Pointer;
    // ===== trạng thái – giữ nguyên khi dựng lại giao diện =====
    FPic: TPicture;
    FFiles: TStringList;
    FIdx: Integer;
    FFile: string;
    FEdit: TPixEdit;
    FLock: Boolean;
    FRender: TTimer;
    FPrevSrc, FPrevFor: string;   // bản thu nhỏ ~1600 px của ảnh gốc – bộ lọc xem trước áp trên bản này (nhanh), lưu thì dùng ảnh gốc
    FSrcW, FSrcH: Integer;
    // hàng loạt
    FBatchFiles: TStringList;
    FBatchOut, FBatchExt, FBatchVF: string;
    FBatchDone, FBatchFail: Integer;
    procedure BuildSide;
    function SideLabel(const Cap: string; Y: Integer): Integer;
    function SideTrack(Y: Integer): TTrackBar;
    function SideBtn(const Cap, AIcon: string; X, Y, W: Integer; Ev: TNotifyEvent): TTmkButton;
    procedure PaintImg(Sender: TObject);
    procedure ScanFolder(const FN: string);
    procedure LoadCurrent;
    procedure Render;
    procedure RenderTick(Sender: TObject);
    procedure EditChanged;
    function VF: string;
    function IsDefault: Boolean;
    procedure ResetEdit;
    procedure TrackChange(Sender: TObject);
    procedure ComboChange(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure PrevClick(Sender: TObject);
    procedure NextClick(Sender: TObject);
    procedure RotL(Sender: TObject);
    procedure RotR(Sender: TObject);
    procedure FlipHClick(Sender: TObject);
    procedure FlipVClick(Sender: TObject);
    procedure ResetClick(Sender: TObject);
    procedure SaveCopyClick(Sender: TObject);
    procedure SaveOverClick(Sender: TObject);
    procedure BatchClick(Sender: TObject);
    procedure DoSave(const Dst: string; Over: Boolean);
    procedure SaveDone(Ok: Boolean; const Err: string);
    procedure BatchWork;
    procedure BatchDone(Ok: Boolean; const Err: string);
    procedure OpenAfterFF(Sender: TObject);
  protected
    procedure BuildView; override;
    procedure UiBlock(out First, Last: PPointer); override;
    procedure KeepOnRelive(L: TFPList); override;
    procedure ReliveDone; override;
  public
    constructor Create(AOwner: TComponent; AMode: TMode); override;
    destructor Destroy; override;
    procedure OpenFile(const FN: string); override;
    function HandleKey(Key: Word; Shift: TShiftState): Boolean; override;
  end;

{ chuỗi bộ lọc ffmpeg của một bộ chỉnh sửa (không gồm thu nhỏ để xem trước) }
function PixVF(const E: TPixEdit): string;
{ tham số mã hóa theo đuôi file đích }
function PixEncArgs(const Ext: string): TStringArray;

implementation

uses
  StrUtils, tmk_brand, tmk_i18n, tmk_media, tmk_tools, tmk_sys, tmk_recent, tmk_proform;

const
  CROPS: array[0..6] of string = ('', '1:1', '4:3', '3:2', '16:9', '9:16', '4:5');
  SIZES: array[0..6] of Integer = (0, 3840, 2560, 1920, 1280, 1080, 800);
  { bộ lọc màu – thứ tự trùng danh sách trong BuildSide }
  LOOKS: array[0..7] of string = ('',
    'hue=s=0',                                                              // đen trắng
    'colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131',  // nâu cổ điển
    'curves=preset=vintage',                                                // hoài cổ
    'curves=preset=strong_contrast',                                        // tương phản mạnh
    'curves=preset=cross_process',                                          // phim màu
    'curves=preset=lighter',                                                // sáng nhẹ
    'negate');                                                              // âm bản

function PixVF(const E: TPixEdit): string;
var
  f: TStringList;
  a, b: string;
  p: Integer;
begin
  f := TStringList.Create;
  try
    case E.Rot mod 4 of
      1: f.Add('transpose=1');
      2: f.Add('hflip,vflip');
      3: f.Add('transpose=2');
    end;
    if E.FlipH then
      f.Add('hflip');
    if E.FlipV then
      f.Add('vflip');
    if E.Crop <> '' then
    begin
      p := Pos(':', E.Crop);
      a := Copy(E.Crop, 1, p - 1);
      b := Copy(E.Crop, p + 1, MaxInt);
      // lấy phần giữa lớn nhất có tỉ lệ a:b
      f.Add(Format('crop=w=''min(iw,ih*%s/%s)'':h=''min(ih,iw*%s/%s)''', [a, b, b, a]));
    end;
    if (E.Bright <> 0) or (E.Contrast <> 0) or (E.Sat <> 0) then
      f.Add(Format('eq=brightness=%s:contrast=%s:saturation=%s',
        [FNum(E.Bright / 100 * 0.35), FNum(1 + E.Contrast / 100), FNum(1 + E.Sat / 100)]));
    if E.Temp <> 0 then
      f.Add(Format('colortemperature=temperature=%d', [6500 - E.Temp * 30]));   // ấm = nhiệt độ màu thấp
    if (E.Look > 0) and (E.Look <= High(LOOKS)) then
      f.Add(LOOKS[E.Look]);
    if E.Sharp > 0 then
      f.Add(Format('unsharp=5:5:%s', [FNum(E.Sharp / 100 * 1.5)]))
    else if E.Sharp < 0 then
      f.Add(Format('gblur=sigma=%s', [FNum(-E.Sharp / 100 * 8)]));
    if E.Vignette then
      f.Add('vignette=PI/4.5');
    if E.LongEdge > 0 then
      f.Add(Format('scale=w=''if(gt(iw,ih),min(iw,%d),-2)'':h=''if(gt(iw,ih),-2,min(ih,%d))''', [E.LongEdge, E.LongEdge]));
    if E.Border > 0 then
    begin
      a := IntToStr(IfThen(E.Border = 1, 2, 5));   // % cạnh dài
      f.Add('pad=w=''iw+2*trunc(max(iw,ih)*' + a + '/200)'':h=''ih+2*trunc(max(iw,ih)*' + a + '/200)'':x=''trunc(max(iw,ih)*' +
        a + '/200)'':y=''trunc(max(iw,ih)*' + a + '/200)'':color=white');
    end;
    Result := '';
    for p := 0 to f.Count - 1 do
    begin
      if Result <> '' then
        Result := Result + ',';
      Result := Result + f[p];
    end;
  finally
    f.Free;
  end;
end;

function PixEncArgs(const Ext: string): TStringArray;
var
  e: string;
begin
  e := LowerCase(Ext);
  if (e = '.jpg') or (e = '.jpeg') then
    Result := ['-q:v', '2']
  else if e = '.webp' then
    Result := ['-quality', '90']
  else if e = '.avif' then
    Result := ['-c:v', 'libaom-av1', '-still-picture', '1', '-crf', '28']
  else
    Result := [];
end;

{ LCL đọc thẳng được – mở tức thì, không cần ffmpeg }
function LclCanLoad(const FN: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(FN));
  Result := (e = '.jpg') or (e = '.jpeg') or (e = '.png') or (e = '.bmp') or (e = '.gif') or (e = '.ico');
end;

{ TPixView }

constructor TPixView.Create(AOwner: TComponent; AMode: TMode);
begin
  inherited Create(AOwner, AMode);
  FPic := TPicture.Create;
  FFiles := TStringList.Create;
  FBatchFiles := TStringList.Create;
  FIdx := -1;
  ResetEdit;
  FRender := TTimer.Create(Self);
  FRender.Enabled := False;
  FRender.Interval := 250;
  FRender.OnTimer := @RenderTick;
  BuildView;
end;

{ nút + bảng chỉnh bên phải + khung ảnh – dựng lại khi đổi ngôn ngữ / cỡ chữ (ảnh, chỉnh sửa FEdit, danh sách ảnh giữ nguyên) }
procedure TPixView.BuildView;
begin
  AddBtn(_('Mở ảnh'), 'folder-open', bkPrimary, @OpenClick);
  AddBtn(_('Ảnh trước'), 'chevron-left', bkLight, @PrevClick, True);
  AddBtn(_('Ảnh sau'), 'chevron-right', bkLight, @NextClick, True);
  AddGap;
  AddBtn(_('Lưu bản sao'), 'save', bkLight, @SaveCopyClick);
  AddBtn(_('Lưu đè'), 'file-down', bkLight, @SaveOverClick);
  AddBtn(_('Hàng loạt…'), 'layers', bkLight, @BatchClick);

  BuildSide;
  Canvas_ := TPaintBox.Create(Self);
  Canvas_.Parent := Work;
  Canvas_.Align := alClient;
  Canvas_.OnPaint := @PaintImg;
  SetIdleHint(_('tPix · Mở ảnh hoặc kéo thả ảnh vào cửa sổ. ← → chuyển ảnh, R xoay, Ctrl+S lưu bản sao.'));
end;

procedure TPixView.UiBlock(out First, Last: PPointer);
begin
  First := @FUi0;
  Last := @FUi1;
end;

procedure TPixView.KeepOnRelive(L: TFPList);
begin
  L.Add(FRender);
end;

procedure TPixView.ReliveDone;
begin
  Canvas_.Invalidate;
end;

destructor TPixView.Destroy;
begin
  FPic.Free;
  FFiles.Free;
  FBatchFiles.Free;
  inherited Destroy;
end;

function TPixView.SideLabel(const Cap: string; Y: Integer): Integer;
var
  l: TLabel;
begin
  l := TLabel.Create(Self);
  l.ShowAccelChar := False;
  l.Parent := Side;
  l.Caption := Cap;
  l.Font.Name := UIFontHead;
  l.Font.Style := [fsBold];
  l.Font.Color := ClrInk;
  l.Left := S(14);
  l.Top := Y;
  Result := Y + S(22);
end;

function TPixView.SideTrack(Y: Integer): TTrackBar;
begin
  Result := TTrackBar.Create(Self);
  Result.Parent := Side;
  Result.Min := -100;
  Result.Max := 100;
  Result.Position := 0;
  Result.Frequency := 25;
  Result.SetBounds(S(8), Y, S(236), S(30));
  Result.OnChange := @TrackChange;
end;

function TPixView.SideBtn(const Cap, AIcon: string; X, Y, W: Integer; Ev: TNotifyEvent): TTmkButton;
begin
  Result := TTmkButton.Create(Self);
  Result.Parent := Side;
  Result.Kind := bkLight;
  Result.Icon := AIcon;
  Result.Caption := Cap;
  Result.OnClick := Ev;
  Result.SetBounds(X, Y, W, S(34));
end;

procedure TPixView.BuildSide;
var
  y, i: Integer;
begin
  Side := TScrollBox.Create(Self);
  Side.Parent := Work;
  Side.Align := alRight;
  Side.Width := S(264);
  Side.BorderStyle := bsNone;
  Side.Color := clWhite;
  Side.HorzScrollBar.Visible := False;

  y := SideLabel(_('Xoay & lật'), S(14));
  SideBtn(_('Trái'), 'rotate-ccw', S(14), y, S(114), @RotL);
  SideBtn(_('Phải'), 'rotate-cw', S(134), y, S(114), @RotR);
  y := y + S(40);
  SideBtn(_('Lật ngang'), 'arrow-left', S(14), y, S(114), @FlipHClick);
  SideBtn(_('Lật dọc'), 'arrow-up-down', S(134), y, S(114), @FlipVClick);
  y := y + S(50);

  y := SideLabel(_('Cắt theo tỉ lệ'), y);
  CbCrop := TComboBox.Create(Self);
  CbCrop.Parent := Side;
  CbCrop.Style := csDropDownList;
  CbCrop.Items.Add(_('Không cắt'));
  for i := 1 to High(CROPS) do
    CbCrop.Items.Add(CROPS[i]);
  CbCrop.ItemIndex := 0;
  CbCrop.SetBounds(S(14), y, S(234), S(28));
  CbCrop.OnChange := @ComboChange;
  y := y + S(46);

  y := SideLabel(_('Độ sáng'), y);
  TbBright := SideTrack(y);
  y := y + S(40);
  y := SideLabel(_('Tương phản'), y);
  TbContrast := SideTrack(y);
  y := y + S(40);
  y := SideLabel(_('Bão hòa màu'), y);
  TbSat := SideTrack(y);
  y := y + S(46);

  y := SideLabel(_('Nhiệt độ màu (lạnh – ấm)'), y);
  TbTemp := SideTrack(y);
  y := y + S(40);
  y := SideLabel(_('Độ nét (mờ – nét)'), y);
  TbSharp := SideTrack(y);
  y := y + S(46);

  y := SideLabel(_('Bộ lọc màu'), y);
  CbLook := TComboBox.Create(Self);
  CbLook.Parent := Side;
  CbLook.Style := csDropDownList;
  CbLook.Items.Add(_('Không'));
  CbLook.Items.Add(_('Đen trắng'));
  CbLook.Items.Add(_('Nâu cổ điển'));
  CbLook.Items.Add(_('Hoài cổ'));
  CbLook.Items.Add(_('Tương phản mạnh'));
  CbLook.Items.Add(_('Phim màu'));
  CbLook.Items.Add(_('Sáng nhẹ'));
  CbLook.Items.Add(_('Âm bản'));
  CbLook.ItemIndex := 0;
  CbLook.SetBounds(S(14), y, S(234), S(28));
  CbLook.OnChange := @ComboChange;
  y := y + S(40);

  ChkVig := TCheckBox.Create(Self);
  ChkVig.Parent := Side;
  ChkVig.Caption := _('Tối góc ảnh');
  ChkVig.SetBounds(S(14), y, S(234), S(24));
  ChkVig.OnChange := @ComboChange;
  y := y + S(34);

  y := SideLabel(_('Viền trắng'), y);
  CbBorder := TComboBox.Create(Self);
  CbBorder.Parent := Side;
  CbBorder.Style := csDropDownList;
  CbBorder.Items.Add(_('Không'));
  CbBorder.Items.Add(_('Mảnh'));
  CbBorder.Items.Add(_('Dày'));
  CbBorder.ItemIndex := 0;
  CbBorder.SetBounds(S(14), y, S(234), S(28));
  CbBorder.OnChange := @ComboChange;
  y := y + S(46);

  y := SideLabel(_('Kích thước (cạnh dài)'), y);
  CbSize := TComboBox.Create(Self);
  CbSize.Parent := Side;
  CbSize.Style := csDropDownList;
  CbSize.Items.Add(_('Giữ nguyên'));
  for i := 1 to High(SIZES) do
    CbSize.Items.Add(IntToStr(SIZES[i]) + ' px');   {noi18n}
  CbSize.ItemIndex := 0;
  CbSize.SetBounds(S(14), y, S(234), S(28));
  CbSize.OnChange := @ComboChange;
  y := y + S(50);

  SideBtn(_('Đặt lại'), 'rotate-ccw', S(14), y, S(234), @ResetClick);
end;

procedure TPixView.ResetEdit;
begin
  FEdit := Default(TPixEdit);
  if TbBright = nil then
    Exit;
  FLock := True;
  try
    TbBright.Position := 0;
    TbContrast.Position := 0;
    TbSat.Position := 0;
    TbTemp.Position := 0;
    TbSharp.Position := 0;
    CbCrop.ItemIndex := 0;
    CbSize.ItemIndex := 0;
    CbLook.ItemIndex := 0;
    CbBorder.ItemIndex := 0;
    ChkVig.Checked := False;
  finally
    FLock := False;
  end;
end;

function TPixView.IsDefault: Boolean;
begin
  Result := PixVF(FEdit) = '';
end;

function TPixView.VF: string;
begin
  Result := PixVF(FEdit);
end;

procedure TPixView.PaintImg(Sender: TObject);
var
  c: TCanvas;
  w, h, bw, bh: Integer;
  k: Double;
  r: TRect;
  t: string;
begin
  c := Canvas_.Canvas;
  bw := Canvas_.Width;
  bh := Canvas_.Height;
  c.Brush.Color := HexToColor('#1E293B');
  c.FillRect(Types.Rect(0, 0, bw, bh));
  if (FPic.Graphic = nil) or FPic.Graphic.Empty then
  begin
    c.Brush.Style := bsClear;
    c.Font.Name := UIFontBody;
    c.Font.Size := FS(11);
    c.Font.Color := HexToColor('#94A3B8');
    t := _('Kéo thả ảnh vào đây hoặc bấm Mở ảnh');
    c.TextOut((bw - c.TextWidth(t)) div 2, (bh - c.TextHeight(t)) div 2, t);
    c.Brush.Style := bsSolid;
    Exit;
  end;
  w := FPic.Width;
  h := FPic.Height;
  k := Min(1.0, Min((bw - S(32)) / Max(1, w), (bh - S(32)) / Max(1, h)));
  w := Max(1, Round(w * k));
  h := Max(1, Round(h * k));
  r := Types.Rect((bw - w) div 2, (bh - h) div 2, (bw - w) div 2 + w, (bh - h) div 2 + h);
  c.StretchDraw(r, FPic.Graphic);
end;

procedure TPixView.ScanFolder(const FN: string);
var
  sr: TSearchRec;
  d: string;
  m: TMode;
begin
  FFiles.Clear;
  d := ExtractFilePath(ExpandFileName(FN));
  if FindFirst(d + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if ((sr.Attr and faDirectory) = 0) and ModeOfFile(sr.Name, m) and (m = mdPix) then
        FFiles.Add(d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  FFiles.Sort;
  FIdx := FFiles.IndexOf(ExpandFileName(FN));
  if FIdx < 0 then
  begin
    FFiles.Insert(0, ExpandFileName(FN));
    FIdx := 0;
  end;
end;

procedure TPixView.OpenFile(const FN: string);
begin
  if not FileExists(FN) then
    Exit;
  // mở ảnh khác (Mở ảnh, kéo thả, menu chuột phải) khi ảnh đang có chỉnh sửa chưa lưu → hỏi như khi chuyển ảnh
  if FDirty and (FFile <> '') and (FFile <> FN) and
    (not AskAction(_('Ảnh này có chỉnh sửa chưa lưu. Bỏ và chuyển ảnh?'), _('Bỏ thay đổi'))) then
    Exit;
  RecentAdd(mdPix, FN);
  ScanFolder(FN);
  ResetEdit;
  FDirty := False;
  LoadCurrent;
end;

procedure TPixView.OpenAfterFF(Sender: TObject);
begin
  LoadCurrent;
end;

procedure TPixView.LoadCurrent;
var
  minf: TMediaInfo;
begin
  if (FIdx < 0) or (FIdx >= FFiles.Count) then
    Exit;
  FFile := FFiles[FIdx];
  FSrcW := 0;
  FSrcH := 0;
  if IsDefault and LclCanLoad(FFile) then
  begin
    try
      FPic.LoadFromFile(FFile);
      FSrcW := FPic.Width;
      FSrcH := FPic.Height;
    except
      FPic.Clear;
    end;
  end
  else
    FPic.Clear;
  if FPic.Graphic = nil then
  begin
    if not FFmpegReady then
    begin
      NeedFF(@OpenAfterFF);
      Exit;
    end;
    Render;
    minf := Probe(FFile);
    FSrcW := minf.Width;
    FSrcH := minf.Height;
  end;
  Canvas_.Invalidate;
  SetStatus(Format('%d / %d · %s · %d × %d', [FIdx + 1, FFiles.Count, ExtractFileName(FFile), FSrcW, FSrcH]));
end;

{ xem trước: ffmpeg xử lý ảnh gốc theo chuỗi sửa, thu vừa 1600 × 1200 → PNG tạm }
procedure TPixView.Render;
var
  dst, err, key: string;
begin
  if FFile = '' then
    Exit;
  if IsDefault and LclCanLoad(FFile) then
  begin
    try
      FPic.LoadFromFile(FFile);
    except
      FPic.Clear;
    end;
    Canvas_.Invalidate;
    Exit;
  end;
  if not FFmpegReady then
    Exit;
  dst := TempName('.png');
  Screen.Cursor := crHourGlass;
  try
    // giải mã ảnh gốc (HEIC, RAW, ảnh 24 MP…) một lần ra bản thu nhỏ; mỗi lần kéo thanh trượt chỉ lọc bản nhỏ này
    key := FFile + '|' + IntToStr(FileAge(FFile));   // Lưu đè / sửa ngoài app → giờ sửa đổi → giải mã lại
    if FPrevFor <> key then
    begin
      if FPrevSrc <> '' then
        DeleteFile(FPrevSrc);
      FPrevSrc := TempName('.png');
      if GrabFrame(FFile, 0, '', 1600, 1600, FPrevSrc, err) then
        FPrevFor := key
      else
      begin
        FPrevSrc := '';
        FPrevFor := '';
      end;
    end;
    // làm nét / làm mờ tính theo điểm ảnh: lọc trên bản thu nhỏ sẽ mạnh / nhẹ khác hẳn bản lưu → dùng ảnh gốc
    if GrabFrame(IfThen((FPrevFor = key) and (FEdit.Sharp = 0), FPrevSrc, FFile), 0, VF, 1600, 1200, dst, err) then
    begin
      try
        FPic.LoadFromFile(dst);
      except
        FPic.Clear;
      end;
    end
    else
      SetStatus(_('Không đọc được ảnh: ') + err);
  finally
    Screen.Cursor := crDefault;
    DeleteFile(dst);
  end;
  Canvas_.Invalidate;
end;

procedure TPixView.RenderTick(Sender: TObject);
begin
  FRender.Enabled := False;
  Render;
end;

procedure TPixView.EditChanged;
begin
  FDirty := not IsDefault;
  FRender.Enabled := False;
  FRender.Enabled := True;
end;

procedure TPixView.TrackChange(Sender: TObject);
begin
  if FLock then
    Exit;
  FEdit.Bright := TbBright.Position;
  FEdit.Contrast := TbContrast.Position;
  FEdit.Sat := TbSat.Position;
  FEdit.Temp := TbTemp.Position;
  FEdit.Sharp := TbSharp.Position;
  EditChanged;
end;

procedure TPixView.ComboChange(Sender: TObject);
begin
  if FLock then
    Exit;
  FEdit.Crop := CROPS[Max(0, CbCrop.ItemIndex)];
  FEdit.LongEdge := SIZES[Max(0, CbSize.ItemIndex)];
  FEdit.Look := Max(0, CbLook.ItemIndex);
  FEdit.Border := Max(0, CbBorder.ItemIndex);
  FEdit.Vignette := ChkVig.Checked;
  EditChanged;
end;

procedure TPixView.OpenClick(Sender: TObject);
var
  fn: string;
begin
  if AskOpen(_('Ảnh') + '|*.jpg;*.jpeg;*.png;*.gif;*.webp;*.heic;*.heif;*.avif;*.bmp;*.tif;*.tiff;*.ico;*.cr2;*.cr3;*.nef;*.arw;*.dng|' +
    _('Mọi file') + '|*.*', fn) then
    OpenFile(fn);
end;

procedure TPixView.PrevClick(Sender: TObject);
begin
  if FFiles.Count = 0 then
    Exit;
  if FDirty and (not AskAction(_('Ảnh này có chỉnh sửa chưa lưu. Bỏ và chuyển ảnh?'), _('Bỏ thay đổi'))) then
    Exit;
  FIdx := (FIdx - 1 + FFiles.Count) mod FFiles.Count;
  ResetEdit;
  FDirty := False;
  LoadCurrent;
end;

procedure TPixView.NextClick(Sender: TObject);
begin
  if FFiles.Count = 0 then
    Exit;
  if FDirty and (not AskAction(_('Ảnh này có chỉnh sửa chưa lưu. Bỏ và chuyển ảnh?'), _('Bỏ thay đổi'))) then
    Exit;
  FIdx := (FIdx + 1) mod FFiles.Count;
  ResetEdit;
  FDirty := False;
  LoadCurrent;
end;

procedure TPixView.RotL(Sender: TObject);
begin
  FEdit.Rot := (FEdit.Rot + 3) mod 4;
  EditChanged;
end;

procedure TPixView.RotR(Sender: TObject);
begin
  FEdit.Rot := (FEdit.Rot + 1) mod 4;
  EditChanged;
end;

procedure TPixView.FlipHClick(Sender: TObject);
begin
  FEdit.FlipH := not FEdit.FlipH;
  EditChanged;
end;

procedure TPixView.FlipVClick(Sender: TObject);
begin
  FEdit.FlipV := not FEdit.FlipV;
  EditChanged;
end;

procedure TPixView.ResetClick(Sender: TObject);
begin
  ResetEdit;
  EditChanged;
end;

procedure TPixView.DoSave(const Dst: string; Over: Boolean);
var
  args: array of string;
  enc: TStringArray;
  i, n: Integer;
  out_: string;
begin
  if FFile = '' then
    Exit;
  out_ := Dst;
  if Over then
    out_ := ChangeFileExt(Dst, '') + '.tmk-tmp' + ExtractFileExt(Dst);   // ghi ra file tạm rồi mới thay
  enc := PixEncArgs(ExtractFileExt(Dst));
  args := ['-i', FFile];
  n := Length(args);
  if VF <> '' then
  begin
    SetLength(args, n + 2);
    args[n] := '-vf';
    args[n + 1] := VF;
    n := n + 2;
  end;
  SetLength(args, n + 2 + Length(enc) + 1);
  args[n] := '-frames:v';
  args[n + 1] := '1';
  n := n + 2;
  for i := 0 to High(enc) do
    args[n + i] := enc[i];
  args[High(args)] := out_;
  FBatchOut := Dst;          // nhớ đích để SaveDone thay file khi lưu đè
  FBatchExt := out_;
  RunFF(args, 0, _('Đang lưu ảnh'), @SaveDone);
end;

procedure TPixView.SaveDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
  begin
    Fail(_('Không lưu được ảnh: ') + Err);
    Exit;
  end;
  if FBatchExt <> FBatchOut then
  begin
    // thay một bước (không xoá file gốc trước – đổi tên lỗi thì vẫn còn file gốc)
    if not ReplaceFile(FBatchExt, FBatchOut) then
    begin
      DeleteFile(FBatchExt);
      Fail(_('Không thay được file gốc: ') + FBatchOut);
      Exit;
    end;
  end;
  FDirty := False;
  SetStatus(_('Đã lưu: ') + FBatchOut);
  if SameFileName(FBatchOut, FFile) then
  begin
    ResetEdit;
    LoadCurrent;
  end
  else if ExtractFilePath(FBatchOut) = ExtractFilePath(FFile) then
  begin
    FFiles.Add(FBatchOut);
    FFiles.Sort;
    FIdx := FFiles.IndexOf(FFile);
  end;
end;

procedure TPixView.SaveCopyClick(Sender: TObject);
var
  fn, def: string;
begin
  if FFile = '' then
    Exit;
  if not FFmpegReady then
  begin
    NeedFF(@SaveCopyClick);
    Exit;
  end;
  def := ChangeFileExt(FFile, '') + ' (' + _('sửa') + ')' + ExtractFileExt(FFile);
  if not LclCanLoad(FFile) and not SameText(ExtractFileExt(FFile), '.webp') then
    def := ChangeFileExt(def, '.jpg');
  if AskSave(def, 'JPEG|*.jpg|PNG|*.png|WebP|*.webp|AVIF|*.avif|BMP|*.bmp', fn) then   {noi18n}
  begin
    if ExtractFileExt(fn) = '' then
      fn := fn + '.jpg';
    DoSave(fn, SameFileName(fn, FFile));
  end;
end;

procedure TPixView.SaveOverClick(Sender: TObject);
begin
  if FFile = '' then
    Exit;
  if IsDefault then
  begin
    Info(_('Ảnh chưa có chỉnh sửa nào.'));
    Exit;
  end;
  if not FFmpegReady then
  begin
    NeedFF(@SaveOverClick);
    Exit;
  end;
  // GIF động (chỉ giữ 1 khung), HEIC / RAW / SVG… (ffmpeg không ghi được) → chỉ cho Lưu bản sao
  if AnsiIndexText(ExtractFileExt(FFile), ['.jpg', '.jpeg', '.png', '.webp', '.bmp', '.avif']) < 0 then
  begin
    Info(Format(_('Không lưu đè được ảnh %s – dùng Lưu bản sao (JPG / PNG / WebP / AVIF).'), [UpperCase(Copy(ExtractFileExt(FFile), 2, 10))]));
    Exit;
  end;
  if AskAction(Format(_('Ghi đè ảnh gốc %s? Không hoàn tác được.'), [ExtractFileName(FFile)]) + LineEnding +
    _('Thông tin ảnh (EXIF: ngày chụp, vị trí) có thể không được giữ.'), _('Lưu đè')) then
    DoSave(FFile, True);
end;

{ ───────── hàng loạt ───────── }

procedure TPixView.BatchClick(Sender: TObject);
var
  dlg: TSelectDirectoryDialog;
  fmt: string;
  sr: TSearchRec;
  d: string;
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
    dlg.Title := _('Chọn thư mục ảnh cần xử lý');
    if FFile <> '' then
      dlg.InitialDir := ExtractFilePath(FFile);
    if not dlg.Execute then
      Exit;
    d := IncludeTrailingPathDelimiter(dlg.FileName);
  finally
    dlg.Free;
  end;
  fmt := 'jpg';
  if not AskText(_('Xử lý hàng loạt'),
    _('Định dạng kết quả (jpg, png, webp, avif). Chỉnh sửa đang chọn (xoay, cắt, màu, kích thước) áp cho mọi ảnh:'), fmt) then
    Exit;
  fmt := LowerCase(Trim(fmt));
  if (fmt <> 'jpg') and (fmt <> 'png') and (fmt <> 'webp') and (fmt <> 'avif') then
  begin
    Fail(_('Định dạng chưa hỗ trợ: ') + fmt);
    Exit;
  end;
  FBatchFiles.Clear;
  if FindFirst(d + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if ((sr.Attr and faDirectory) = 0) and ModeOfFile(sr.Name, m) and (m = mdPix) then
        FBatchFiles.Add(d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
  if FBatchFiles.Count = 0 then
  begin
    Info(_('Thư mục không có ảnh.'));
    Exit;
  end;
  FBatchOut := d + 'tMediaKit' + PathDelim;   {noi18n}
  FBatchExt := '.' + fmt;
  FBatchVF := VF;
  FBatchDone := 0;
  FBatchFail := 0;
  RunWork(@BatchWork, Format(_('Đang xử lý %d ảnh → %s'), [FBatchFiles.Count, FBatchOut]), @BatchDone);
end;

procedure TPixView.BatchWork;
var
  i, j, n: Integer;
  args: array of string;
  enc: TStringArray;
  err, dst: string;
  used: TStringList;
begin
  ForceDirectories(FBatchOut);
  enc := PixEncArgs(FBatchExt);
  used := TStringList.Create;
  used.Sorted := True;
  used.CaseSensitive := False;
  try
  for i := 0 to FBatchFiles.Count - 1 do
  begin
    if CaptureCancelled then
      Break;   // đã bấm Dừng
    args := ['-i', FBatchFiles[i]];
    n := 2;
    if FBatchVF <> '' then
    begin
      SetLength(args, n + 2);
      args[n] := '-vf';
      args[n + 1] := FBatchVF;
      n := n + 2;
    end;
    SetLength(args, n + 2 + Length(enc) + 1);
    args[n] := '-frames:v';
    args[n + 1] := '1';
    n := n + 2;
    for j := 0 to High(enc) do
      args[n + j] := enc[j];
    // a.png và a.jpg cùng ra a.jpg → file sau thêm đuôi gốc vào tên ("a (png).jpg"), không ghi đè kết quả của nhau
    dst := ChangeFileExt(ExtractFileName(FBatchFiles[i]), FBatchExt);
    if used.IndexOf(dst) >= 0 then
      dst := ChangeFileExt(ExtractFileName(FBatchFiles[i]), '') + ' (' +
        LowerCase(Copy(ExtractFileExt(FBatchFiles[i]), 2, 10)) + ')' + FBatchExt;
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

procedure TPixView.BatchDone(Ok: Boolean; const Err: string);
begin
  if not Ok then
    Fail(Err)
  else
    Info(Format(_('Xong: %d ảnh, lỗi %d. Kết quả ở %s'), [FBatchDone, FBatchFail, FBatchOut]));
  SetStatus(Format(_('Hàng loạt: %d xong, %d lỗi'), [FBatchDone, FBatchFail]));
end;

function TPixView.HandleKey(Key: Word; Shift: TShiftState): Boolean;
begin
  Result := True;
  if ((Key = VK_LEFT) or (Key = VK_PRIOR)) and (Shift = []) then
    PrevClick(nil)
  else if ((Key = VK_RIGHT) or (Key = VK_NEXT) or (Key = VK_SPACE)) and (Shift = []) then
    NextClick(nil)
  else if (Key = VK_R) and (Shift = []) then
    RotR(nil)
  else if (Key = VK_R) and (Shift = [ssShift]) then
    RotL(nil)
  else if (Key = VK_S) and (Shift = [ssCtrl]) then
    SaveCopyClick(nil)
  else
    Result := inherited HandleKey(Key, Shift);
end;

end.
