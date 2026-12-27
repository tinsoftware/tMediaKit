{ tMediaKit – một cửa sổ (skill tkit-link mục 7c "Một cửa sổ hay cửa sổ mới"): mở file từ menu chuột phải Explorer, tKit Link
  hay mở app lần nữa khi tMediaKit đang chạy → chuyển tham số sang cửa sổ đang chạy thay vì báo "đang chạy".
  Cách chuyển: hộp thư file trong thư mục dữ liệu (cùng chỗ với khoá một phiên running.lock – mỗi bản portable / người dùng
  một hộp): phiên sau ghi DataDir/inbox/<thời gian>.args (mỗi dòng một tham số, ghi .tmp rồi đổi tên) rồi chờ cửa sổ đang chạy
  nhận (xoá file); cửa sổ đang chạy hỏi hộp thư theo bộ đếm giờ và gom mọi lần gọi cùng lúc (chọn nhiều file → Explorer mở
  nhiều tiến trình) thành một lần mở. Chạy được cả Windows lẫn Linux. Lệnh nhanh (--quick, --media-info) không qua đây.
  Không LCL. }
unit tmk_single;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

{ gửi tham số của lần chạy này sang cửa sổ đang chạy; True = cửa sổ kia đã nhận (lần chạy này thoát) }
function SingleForward: Boolean;
{ cửa sổ đang chạy: ghi mã tiến trình (để lần sau đưa cửa sổ lên trước) }
procedure SingleRegister;
{ lấy hết tham số đang chờ trong hộp thư (theo thứ tự gửi) – rỗng nếu không có }
function SingleTake: TStringArray;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  tmk_sys;

{$IFDEF WINDOWS}
function AllowSetForegroundWindow(dwProcessId: DWORD): BOOL; stdcall; external 'user32.dll';
{$ENDIF}

function InboxDir: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'inbox' + PathDelim;
end;

function PidFile: string;
begin
  Result := IncludeTrailingPathDelimiter(DataDir) + 'ui.pid';
end;

{ đường dẫn tương đối → tuyệt đối (cửa sổ đang chạy có thư mục hiện hành khác) }
function ExpandArg(const A: string): string;
begin
  if (A <> '') and (A[1] <> '-') and (FileExists(A) or DirectoryExists(A)) then
    Result := ExpandFileName(A)
  else
    Result := A;
end;

function SingleForward: Boolean;
var
  sl: TStringList;
  fn, tmp: string;
  i: Integer;
  {$IFDEF WINDOWS}
  pid: DWORD;
  {$ENDIF}
begin
  Result := False;
  sl := TStringList.Create;
  try
    for i := 1 to ArgCount do
      if Arg(i) <> '--relaunch' then
        sl.Add(ExpandArg(Arg(i)));
    if sl.Count = 0 then
      sl.Add('--show');   // mở app lần nữa không kèm file → chỉ đưa cửa sổ lên trước
    ForceDirectories(InboxDir);
    fn := InboxDir + FormatDateTime('yyyymmddhhnnsszzz', Now) + '-' + IntToStr(Random(1000000)) + '.args';
    tmp := fn + '.tmp';
    try
      sl.SaveToFile(tmp);
      if not SysUtils.RenameFile(tmp, fn) then
        Exit;
    except
      Exit;
    end;
  finally
    sl.Free;
  end;
  {$IFDEF WINDOWS}
  // cho cửa sổ đang chạy được tự đưa mình lên trước (Windows chặn nếu không cho phép)
  if FileExists(PidFile) then
  begin
    sl := TStringList.Create;
    try
      try
        sl.LoadFromFile(PidFile);
        pid := StrToIntDef(Trim(sl.Text), 0);
        if pid <> 0 then
          AllowSetForegroundWindow(pid);
      except
      end;
    finally
      sl.Free;
    end;
  end;
  {$ENDIF}
  // cửa sổ đang chạy hỏi hộp thư ~0,5 giây / lần; lúc mới mở (đang dựng cửa sổ) cần lâu hơn → chờ tối đa 10 giây
  for i := 1 to 100 do
  begin
    Sleep(100);
    if not FileExists(fn) then
      Exit(True);
  end;
  // không ai nhận (cửa sổ treo / khoá còn sót) → rút lại, báo "đang chạy".
  // Rút không được = cửa sổ vừa nhận đúng lúc này (đã đổi tên sang .taken) → coi như đã gửi, không báo trùng
  Result := not SysUtils.DeleteFile(fn) and not FileExists(fn);
end;

procedure SingleRegister;
var
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    sl.Text := IntToStr(System.GetProcessID);
    try
      sl.SaveToFile(PidFile);
    except
    end;
  finally
    sl.Free;
  end;
end;

function SingleTake: TStringArray;
var
  sr: TSearchRec;
  names, sl: TStringList;
  i, k: Integer;
begin
  Result := nil;
  if not DirectoryExists(InboxDir) then
    Exit;
  names := TStringList.Create;
  sl := TStringList.Create;
  try
    if FindFirst(InboxDir + '*.args*', faAnyFile, sr) = 0 then
    try
      repeat
        // phiên gửi chỉ chờ 10 giây rồi tự rút thư: thư (hoặc .tmp) cũ hơn 2 phút là sót lại do phiên gửi bị tắt ngang
        // → bỏ, không bất ngờ mở file của lần trước khi app mở lại
        if Now - FileDateToDateTime(sr.Time) > 2 / (24 * 60) then
          SysUtils.DeleteFile(InboxDir + sr.Name)
        else if ExtractFileExt(sr.Name) = '.args' then
          names.Add(sr.Name);
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
    names.Sort;
    for i := 0 to names.Count - 1 do
    begin
      // nhận bằng cách đổi tên (nguyên tử): phiên gửi hết giờ chờ cùng lúc thì không rút lại được → không xử lý hai lần
      if not SysUtils.RenameFile(InboxDir + names[i], InboxDir + names[i] + '.taken') then
        Continue;
      try
        sl.LoadFromFile(InboxDir + names[i] + '.taken');
      except
        sl.Clear;
      end;
      SysUtils.DeleteFile(InboxDir + names[i] + '.taken');   // file .args biến mất = báo cho phiên gửi biết đã nhận
      for k := 0 to sl.Count - 1 do
        if sl[k] <> '' then
        begin
          SetLength(Result, Length(Result) + 1);
          Result[High(Result)] := sl[k];
        end;
    end;
  finally
    sl.Free;
    names.Free;
  end;
end;

initialization
  Randomize;
end.
