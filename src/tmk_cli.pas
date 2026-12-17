{ tMediaKit – bản dòng lệnh (tMediaKit-cli, và tMediaKit.exe khi có tham số dòng lệnh).
  Không phụ thuộc LCL. Giai đoạn khung: --version, --help, --detect. Lệnh xử lý thật (--process, --karaoke…)
  thêm dần theo PRD, mỗi lệnh có mục kiểm thử trong tests/. }
unit tmk_cli;

{$mode objfpc}{$H+}

interface

{ có tham số dòng lệnh cần chạy kiểu CLI (không mở cửa sổ)? Đường dẫn file trần → không (mở app vào đúng chế độ) }
function IsCliMode: Boolean;
{ chạy lệnh, trả về mã thoát: 0 được · 1 có file không nhận ra · 2 sai tham số }
function RunCli: Integer;

implementation

uses
  SysUtils, tmk_brand, tmk_sys, tmk_i18n, tmk_modes;

function IsCliMode: Boolean;
var
  a: string;
begin
  Result := False;
  if ArgCount < 1 then
    Exit;
  a := Arg(1);
  Result := (a = '--version') or (a = '--help') or (a = '-h') or (a = '--detect');
end;

procedure Usage;
begin
  WriteLn(AppName, ' ', AppVersion, ' – ', _(AppTagline));
  WriteLn;
  WriteLn(_('Cách dùng:'));
  WriteLn('  tMediaKit-cli --version');   {noi18n}
  WriteLn('  tMediaKit-cli --help');      {noi18n}
  WriteLn('  tMediaKit-cli --detect <file> [file…]');   {noi18n}
  WriteLn('      ', _('in chế độ hợp với từng file (tvid / tkar / twav / tpix); mã thoát 1 nếu có file không nhận ra'));
  WriteLn;
  WriteLn(_('Mở file bằng giao diện: tMediaKit <file> – app tự chọn đúng chế độ.'));
end;

function RunCli: Integer;
var
  i: Integer;
  m: TMode;
  a: string;
begin
  I18nInit('auto');
  Result := 0;
  a := '';
  if ArgCount >= 1 then
    a := Arg(1);
  if a = '--version' then
    WriteLn(AppName, ' ', AppVersion)
  else if (a = '--help') or (a = '-h') or (a = '') then
    Usage
  else if a = '--detect' then
  begin
    if ArgCount < 2 then
    begin
      WriteLn(StdErr, _('Thiếu đường dẫn file sau --detect.'));
      Exit(2);
    end;
    for i := 2 to ArgCount do
      if ModeOfFile(Arg(i), m) then
        WriteLn(MODE_KEYS[m], #9, Arg(i))
      else
      begin
        WriteLn('unknown', #9, Arg(i));   {noi18n}
        Result := 1;
      end;
  end
  else
  begin
    WriteLn(StdErr, Format(_('Không hiểu tham số: %s (xem --help)'), [a]));
    Result := 2;
  end;
end;

end.
