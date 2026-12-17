{ tMediaKit – tKar · trình sửa thời gian từng chữ của một câu (TKarLineEdit):
  dạng sóng quanh câu (đỉnh âm 100 lần / giây) + mỗi chữ một khối; kéo mép khối để chỉnh mốc bắt đầu / kết thúc
  (hai chữ liền nhau thì kéo cùng nhau); bấm đúp vào chữ → OnPlayWord (nghe từ chữ đó); lăn chuột phóng to. }
unit tmk_karline;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, Types, Forms,
  tmk_ui, tmk_karcore, tmk_media;

type
  TWordEvent = procedure(Sender: TObject; WordIdx: Integer) of object;

  { TKarLineEdit }

  TKarLineEdit = class(TCustomControl)
  private
    FWords: TKarWords;
    FPeaks: TPeaks;
    FRate: Double;           // số đỉnh / giây
    FA, FB: Double;          // vùng đang xem (giây)
    FDrag: Integer;          // mép đang kéo: 2*j = đầu chữ j, 2*j+1 = cuối chữ j; -1 = không
    FHot: Integer;
    FPlayPos: Double;
    FOnChange: TNotifyEvent;
    FOnPlayWord: TWordEvent;
    function XOf(T: Double): Integer;
    function TOf(X: Integer): Double;
    function EdgeAt(X: Integer): Integer;
    function WordAt(X: Integer): Integer;
    function EdgeT(E: Integer): Double;
    procedure SetEdge(E: Integer; T: Double);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    { chữ của câu (bản sao – đọc lại bằng Words sau khi sửa) }
    procedure SetLine(const W: TKarWords);
    procedure SetPeaks(const P: TPeaks; Rate: Double);
    procedure SetPlayPos(T: Double);
    property Words: TKarWords read FWords;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnPlayWord: TWordEvent read FOnPlayWord write FOnPlayWord;
  end;

implementation

uses
  tmk_i18n;

const
  EDGE_PX = 6;
  MIN_WORD = 0.05;

constructor TKarLineEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  DoubleBuffered := True;
  Color := clWhite;
  FDrag := -1;
  FHot := -1;
  FPlayPos := -1;
  FRate := 100;
end;

procedure TKarLineEdit.SetLine(const W: TKarWords);
var
  a, b: Double;
begin
  FWords := Copy(W);
  if (Length(FWords) > 0) and (FWords[0].T0 >= 0) then
  begin
    a := FWords[0].T0;
    b := Max(FWords[High(FWords)].T1, a + 1);
    FA := Max(0, a - 0.6);
    FB := b + 0.6;
  end
  else
  begin
    FA := 0;
    FB := 5;
  end;
  FDrag := -1;
  Invalidate;
end;

procedure TKarLineEdit.SetPeaks(const P: TPeaks; Rate: Double);
begin
  FPeaks := P;
  if Rate > 0 then
    FRate := Rate;
  Invalidate;
end;

procedure TKarLineEdit.SetPlayPos(T: Double);
begin
  FPlayPos := T;
  Invalidate;
end;

function TKarLineEdit.XOf(T: Double): Integer;
begin
  Result := Round((T - FA) / Max(0.01, FB - FA) * Width);
end;

function TKarLineEdit.TOf(X: Integer): Double;
begin
  Result := FA + X / Max(1, Width) * (FB - FA);
end;

function TKarLineEdit.EdgeT(E: Integer): Double;
begin
  if Odd(E) then
    Result := FWords[E div 2].T1
  else
    Result := FWords[E div 2].T0;
end;

function TKarLineEdit.EdgeAt(X: Integer): Integer;
var
  e, best: Integer;
  d, bd: Integer;
begin
  Result := -1;
  bd := S(EDGE_PX) + 1;
  best := -1;
  for e := 0 to 2 * Length(FWords) - 1 do
  begin
    if EdgeT(e) < 0 then
      Continue;
    d := Abs(XOf(EdgeT(e)) - X);
    if d < bd then
    begin
      bd := d;
      best := e;
    end;
  end;
  Result := best;
end;

function TKarLineEdit.WordAt(X: Integer): Integer;
var
  j: Integer;
  t: Double;
begin
  t := TOf(X);
  for j := 0 to High(FWords) do
    if (FWords[j].T0 >= 0) and (t >= FWords[j].T0) and (t <= FWords[j].T1) then
      Exit(j);
  Result := -1;
end;

{ đặt mép E về T – giữ thứ tự chữ; mép dính với chữ bên cạnh (cách < 0,05 s) thì kéo theo }
procedure TKarLineEdit.SetEdge(E: Integer; T: Double);
var
  j: Integer;
  lo, hi: Double;
  linked: Boolean;
begin
  j := E div 2;
  if Odd(E) then
  begin
    // cuối chữ j: ≥ đầu chữ j + MIN_WORD, ≤ cuối chữ j+1 - MIN_WORD (khi dính) / đầu chữ j+1
    lo := FWords[j].T0 + MIN_WORD;
    linked := (j < High(FWords)) and (Abs(FWords[j + 1].T0 - FWords[j].T1) < 0.05);
    if j < High(FWords) then
    begin
      if linked then hi := FWords[j + 1].T1 - MIN_WORD else hi := FWords[j + 1].T0;
    end
    else
      hi := FB;
    T := EnsureRange(T, lo, Max(lo, hi));
    FWords[j].T1 := T;
    if linked then
      FWords[j + 1].T0 := T;
  end
  else
  begin
    hi := FWords[j].T1 - MIN_WORD;
    linked := (j > 0) and (Abs(FWords[j - 1].T1 - FWords[j].T0) < 0.05);
    if j > 0 then
    begin
      if linked then lo := FWords[j - 1].T0 + MIN_WORD else lo := FWords[j - 1].T1;
    end
    else
      lo := Max(0, FA);
    T := EnsureRange(T, Min(lo, hi), hi);
    FWords[j].T0 := T;
    if linked then
      FWords[j - 1].T1 := T;
  end;
end;

procedure TKarLineEdit.Paint;
var
  c: TCanvas;
  x, x0, x1, mid, hh, i, i0, i1, j, top_, bot: Integer;
  pk: Single;
  r: TRect;
  ts: TTextStyle;
  t, stp: Double;
begin
  c := Canvas;
  c.Brush.Color := clWhite;
  c.FillRect(ClientRect);
  c.Font.Name := UIFontBody;
  c.Font.Size := FS(8);
  // thước thời gian
  c.Font.Color := ClrMuted;
  stp := 0.5;
  while (FB - FA) / stp > Width / S(60) do
    stp := stp * 2;
  t := Ceil(FA / stp) * stp;
  c.Pen.Color := ClrLine;
  while t <= FB do
  begin
    x := XOf(t);
    c.Line(x, 0, x, Height);
    c.Brush.Style := bsClear;
    c.TextOut(x + S(2), S(2), TimeStr(t));
    c.Brush.Style := bsSolid;
    t := t + stp;
  end;
  // dạng sóng
  mid := Height div 2 + S(8);
  hh := Height div 2 - S(18);
  if Length(FPeaks) > 0 then
  begin
    c.Pen.Color := HexToColor('#CBD5E1');
    for x := 0 to Width - 1 do
    begin
      i0 := EnsureRange(Trunc(TOf(x) * FRate), 0, High(FPeaks));
      i1 := EnsureRange(Trunc(TOf(x + 1) * FRate), i0, High(FPeaks));
      pk := 0;
      for i := i0 to i1 do
        if FPeaks[i] > pk then
          pk := FPeaks[i];
      c.Line(x, mid - Round(pk * hh), x, mid + Round(pk * hh) + 1);
    end;
  end;
  if Length(FWords) = 0 then
  begin
    c.Font.Size := FS(10);
    c.Brush.Style := bsClear;
    c.TextOut(S(12), mid - S(10), _('Chọn một câu đã canh trong danh sách để chỉnh thời gian từng chữ.'));
    c.Brush.Style := bsSolid;
    Exit;
  end;
  // khối chữ
  top_ := S(24);
  bot := Height - S(8);
  ts := c.TextStyle;
  ts.Alignment := taCenter;
  ts.Layout := tlCenter;
  ts.Clipping := True;
  ts.SingleLine := True;
  c.Font.Size := FS(10);
  c.Font.Style := [fsBold];
  for j := 0 to High(FWords) do
  begin
    if FWords[j].T0 < 0 then
      Continue;
    x0 := XOf(FWords[j].T0);
    x1 := Max(x0 + 2, XOf(FWords[j].T1));
    c.Brush.Color := HexToColor('#DBEAFE');
    c.Pen.Color := ClrPrimary;
    c.RoundRect(x0, top_, x1, bot, S(6), S(6));
    c.Brush.Style := bsClear;
    c.Font.Color := ClrInk;
    r := Types.Rect(x0 + 2, top_, x1 - 2, bot);
    c.TextRect(r, r.Left, r.Top, FWords[j].Text, ts);
    c.Brush.Style := bsSolid;
  end;
  c.Font.Style := [];
  // mép đang chỉ / kéo
  if (FHot >= 0) or (FDrag >= 0) then
  begin
    if FDrag >= 0 then i := FDrag else i := FHot;
    if i < 2 * Length(FWords) then
    begin
      c.Pen.Color := ClrDanger;
      c.Pen.Width := 2;
      x := XOf(EdgeT(i));
      c.Line(x, top_ - S(4), x, bot + S(4));
      c.Pen.Width := 1;
    end;
  end;
  if FPlayPos >= 0 then
  begin
    c.Pen.Color := ClrOk;
    x := XOf(FPlayPos);
    c.Line(x, 0, x, Height);
  end;
end;

procedure TKarLineEdit.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button = mbLeft then
    FDrag := EdgeAt(X);
end;

procedure TKarLineEdit.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  h: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if FDrag >= 0 then
  begin
    SetEdge(FDrag, TOf(X));
    Invalidate;
    Exit;
  end;
  h := EdgeAt(X);
  if h >= 0 then
    Cursor := crSizeWE
  else
    Cursor := crDefault;
  if h <> FHot then
  begin
    FHot := h;
    Invalidate;
  end;
end;

procedure TKarLineEdit.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if FDrag >= 0 then
  begin
    FDrag := -1;
    Invalidate;
    if Assigned(FOnChange) then
      FOnChange(Self);
  end;
end;

procedure TKarLineEdit.DblClick;
var
  p: TPoint;
  j: Integer;
begin
  inherited DblClick;
  p := ScreenToClient(Mouse.CursorPos);
  j := WordAt(p.X);
  if (j >= 0) and Assigned(FOnPlayWord) then
    FOnPlayWord(Self, j);
end;

function TKarLineEdit.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
var
  c, w: Double;
begin
  Result := True;
  c := TOf(MousePos.X);
  w := FB - FA;
  if WheelDelta > 0 then w := w * 0.75 else w := w / 0.75;
  w := EnsureRange(w, 0.5, 60);
  FA := Max(0, c - (c - FA) * w / (FB - FA));
  FB := FA + w;
  Invalidate;
end;

end.
