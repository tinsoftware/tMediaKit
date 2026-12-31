{ tMediaKit – chụp / khôi phục trạng thái người dùng chọn / gõ khi dựng lại giao diện (đổi ngôn ngữ / cỡ chữ áp dụng ngay,
  không mở lại app – TMainForm.RebuildUI, TModeView.Relive). Theo mẫu tNetKit tnk_uistate.

  Duyệt cây component theo chủ sở hữu (Owner), mỗi component có "đường dẫn" = chuỗi <lớp>#<thứ tự trong các anh em cùng
  lớp> từ gốc xuống, VD 'TPanel#3/TComboBox#0'. Giao diện dựng bằng mã theo cùng trình tự nên bản mới có cùng đường dẫn;
  component tạo muộn (menu tạo khi bấm lần đầu) chỉ nối vào cuối danh sách anh em nên không làm lệch cái khác.
  Chỉ giữ thứ người dùng chọn / gõ – không đụng chữ đã dịch:
    - TComboBox: mục đang chọn (cùng số mục), chữ gõ tay nếu là ô nhập được (csDropDown)
    - TCheckBox (StdCtrls và ô tích tự vẽ tmk_field): đánh dấu · TTrackBar: vị trí · TTmkSpin: giá trị
    - TEdit / TMemo (không nằm trong TTmkSpin): chữ + vị trí con trỏ · TScrollBox: vị trí cuộn dọc
  Khôi phục KHÔNG gọi sự kiện đổi (OnChange / OnClick / OnSelect tạm gỡ) – giá trị cũ vốn đã khớp với dữ liệu của chế độ,
  gọi sự kiện có thể ghi lại project / đẩy bước hoàn tác / bật việc nền. }
unit tmk_uistate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, contnrs, Controls, StdCtrls, ComCtrls, Forms, tmk_field;

type
  TUiSnap = class
  private
    FKeys: TFPStringHashTable;   // đường dẫn → giá trị
    FCount, FRestored: Integer;
    procedure Walk(Root: TComponent; const Prefix: string; Restore: Boolean);
    procedure Put(const Path, V: string);
    function Get(const Path: string; out V: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Capture(Root: TComponent);
    { trả về số component đã khôi phục }
    function Restore(Root: TComponent): Integer;
    property Count: Integer read FCount;
  end;

implementation

constructor TUiSnap.Create;
begin
  FKeys := TFPStringHashTable.Create;
end;

destructor TUiSnap.Destroy;
begin
  FKeys.Free;
  inherited Destroy;
end;

procedure TUiSnap.Put(const Path, V: string);
begin
  FKeys.Add(Path, #1 + V);   // #1: phân biệt chữ rỗng với "không có"
  Inc(FCount);
end;

function TUiSnap.Get(const Path: string; out V: string): Boolean;
begin
  V := FKeys.Items[Path];
  Result := V <> '';
  if Result then
    Delete(V, 1, 1);
end;

{ "số|chữ" → số + phần chữ còn lại }
function CutNum(var V: string; Def: Integer): Integer;
var
  p: SizeInt;
begin
  p := Pos('|', V);
  if p = 0 then
    Exit(Def);
  Result := StrToIntDef(Copy(V, 1, p - 1), Def);
  Delete(V, 1, p);
end;

procedure TUiSnap.Walk(Root: TComponent; const Prefix: string; Restore: Boolean);
var
  i, k, n, a: Integer;
  c: TComponent;
  cnt: TStringList;
  path, v, cls: string;
  ev, ev2: TNotifyEvent;
begin
  cnt := TStringList.Create;
  try
    cnt.Sorted := True;
    for i := 0 to Root.ComponentCount - 1 do
    begin
      c := Root.Components[i];
      cls := c.ClassName;
      k := cnt.IndexOf(cls);
      if k < 0 then
        k := cnt.AddObject(cls, TObject(PtrInt(0)));
      n := PtrInt(cnt.Objects[k]);
      cnt.Objects[k] := TObject(PtrInt(n + 1));
      path := Prefix + '/' + cls + '#' + IntToStr(n);
      if c is TComboBox then
        with TComboBox(c) do
        begin
          if not Restore then
            Put(path, IntToStr(Items.Count) + '|' + IntToStr(ItemIndex) + '|' + Text)
          else if Get(path, v) and (CutNum(v, -1) = Items.Count) then
          begin
            a := CutNum(v, -2);
            ev := OnChange;
            ev2 := OnSelect;
            OnChange := nil;
            OnSelect := nil;
            try
              if (a >= -1) and (a < Items.Count) and (ItemIndex <> a) then
                ItemIndex := a;
              if (Style = csDropDown) and (Text <> v) then
                Text := v;
            finally
              OnChange := ev;
              OnSelect := ev2;
            end;
            Inc(FRestored);
          end;
        end
      else if c is StdCtrls.TCheckBox then
        with StdCtrls.TCheckBox(c) do
        begin
          if not Restore then
            Put(path, BoolToStr(Checked, '1', '0'))
          else if Get(path, v) and (Checked <> (v = '1')) then
          begin
            ev := OnChange;
            ev2 := OnClick;
            OnChange := nil;
            OnClick := nil;
            try
              Checked := v = '1';
            finally
              OnChange := ev;
              OnClick := ev2;
            end;
            Inc(FRestored);
          end;
        end
      else if c is tmk_field.TCheckBox then
        with tmk_field.TCheckBox(c) do
        begin
          if not Restore then
            Put(path, BoolToStr(Checked, '1', '0'))
          else if Get(path, v) and (Checked <> (v = '1')) then
          begin
            ev := OnChange;
            ev2 := OnClick;
            OnChange := nil;
            OnClick := nil;
            try
              Checked := v = '1';
            finally
              OnChange := ev;
              OnClick := ev2;
            end;
            Inc(FRestored);
          end;
        end
      else if c is TTrackBar then
        with TTrackBar(c) do
        begin
          if not Restore then
            Put(path, IntToStr(Position))
          else if Get(path, v) and (StrToIntDef(v, Position) <> Position) then
          begin
            ev := OnChange;
            OnChange := nil;
            try
              Position := StrToIntDef(v, Position);
            finally
              OnChange := ev;
            end;
            Inc(FRestored);
          end;
        end
      else if c is TTmkSpin then
        with TTmkSpin(c) do
        begin
          if not Restore then
            Put(path, IntToStr(Value))
          else if Get(path, v) and (StrToIntDef(v, Value) <> Value) then
          begin
            ev := OnChange;
            OnChange := nil;
            try
              Value := StrToIntDef(v, Value);
            finally
              OnChange := ev;
            end;
            Inc(FRestored);
          end;
        end
      else if (c is TCustomEdit) and not (Root is TTmkSpin) and ((c is StdCtrls.TEdit) or (c is StdCtrls.TMemo)) then
        with TCustomEdit(c) do
        begin
          if not Restore then
            Put(path, IntToStr(SelStart) + '|' + Text)
          else if Get(path, v) then
          begin
            a := CutNum(v, 0);
            if c is StdCtrls.TMemo then
            begin
              ev := StdCtrls.TMemo(c).OnChange;
              StdCtrls.TMemo(c).OnChange := nil;
            end
            else
            begin
              ev := StdCtrls.TEdit(c).OnChange;
              StdCtrls.TEdit(c).OnChange := nil;
            end;
            try
              if Text <> v then
                Text := v;
              if (a > 0) and (a <= Length(v)) then
                SelStart := a;
            finally
              if c is StdCtrls.TMemo then
                StdCtrls.TMemo(c).OnChange := ev
              else
                StdCtrls.TEdit(c).OnChange := ev;
            end;
            Inc(FRestored);
          end;
        end
      else if c is TScrollBox then
        with TScrollBox(c) do
        begin
          if not Restore then
            Put(path, IntToStr(VertScrollBar.Position))
          else if Get(path, v) and (StrToIntDef(v, 0) > 0) then
          begin
            VertScrollBar.Position := StrToIntDef(v, 0);
            Inc(FRestored);
          end;
        end;
      if c.ComponentCount > 0 then
        Walk(c, path, Restore);
    end;
  finally
    cnt.Free;
  end;
end;

procedure TUiSnap.Capture(Root: TComponent);
begin
  FKeys.Clear;
  FCount := 0;
  Walk(Root, '', False);
end;

function TUiSnap.Restore(Root: TComponent): Integer;
begin
  FRestored := 0;
  Walk(Root, '', True);
  Result := FRestored;
end;

end.
