{ tMediaKit – dựng video, làm karaoke, sửa audio và ảnh (tinsoftware). Bản giao diện.
  Có tham số --version / --help / --detect thì chạy chế độ dòng lệnh (không mở cửa sổ). }
program tmk;

{$mode objfpc}{$H+}
{$R assets/tmk_assets.res}   // biểu tượng Lucide + phông (scripts/build-assets.sh)
{$R assets/tmk_guide.res}    // Hướng dẫn sử dụng trong app – F1 (scripts/build-guide.sh)

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Dialogs, SysUtils, tmk_sys,
  tmk_brand, tmk_cli, tmk_ui, tmk_i18n, tkit_link, tmk_update, tmk_settings, tmk_kitlink, tmk_license, tmk_single, tmk_xtools, tmk_main, tkit_browser, tmk_nativehost;

{$R *.res}

{ --relaunch (sau cập nhật / đổi ngôn ngữ): phiên cũ đang thoát → chờ tối đa ~20 giây lấy khóa một phiên }
function RelaunchLock: Boolean;
var
  i: Integer;
  again: Boolean;
begin
  again := False;
  for i := 1 to ParamCount do
    if (ParamStr(i) = '--relaunch') or (ParamStr(i) = '--moved-from') then
      again := True;   // phiên cũ đang thoát (cập nhật / đổi ngôn ngữ / Di chuyển…) – chờ nó nhả khoá
  Result := AcquireInstanceLock;
  i := 0;
  while (not Result) and (i < 80) and again do
  begin
    Sleep(250);
    Inc(i);
    Result := AcquireInstanceLock;
  end;
end;

begin
  // trình duyệt gọi (extension tKit tinsoftware) khi máy chỉ có tMediaKit.exe – phục vụ như tMediaKit-cli, không mở cửa sổ
  if KitIsNativeHostLaunch then
  begin
    NativeHostRun;
    Halt(0);
  end;
  if IsCliMode then
  begin
    ExitCode := RunCli;
    Halt(ExitCode);
  end;
  I18nInit(CfgLang);   // Cài đặt › Chung › Ngôn ngữ (auto / vi / en)
  UiZoom := CfgZoom;   // cỡ chữ & giao diện – trước khi dựng cửa sổ
  TranslateLclStrings;
  KitLinkInit;   // tKit Link: tải HTTPS, SHA-256, dịch (KitTranslate) – trang Cài đặt › Ứng dụng liên kết
  // lệnh nhanh từ menu chuột phải Explorer (--quick, --media-info): cửa sổ nhỏ riêng, không giữ khoá một phiên
  if IsQuickTool then
  begin
    Application.Scaled := False;
    Application.Title := AppName;
    Application.Initialize;
    RegisterBrandFonts;
    Halt(RunQuickTool);
  end;
  if not RelaunchLock then
  begin
    // tMediaKit đang chạy → chuyển file / chế độ sang cửa sổ đó (tmk_single); không ai nhận mới báo
    if SingleForward then
      Halt(0);
    Application.Initialize;
    MessageDlg(AppName, _('tMediaKit đang chạy.'), mtInformation, [mbOK], 0);
    Halt(0);
  end;
  CleanupUpdate;   // xóa *.old / thư mục tạm của lần cập nhật trước
  RequireDerivedFormResource := False;
  // giao diện dựng bằng code đã nhân DPI qua S() – tắt tự phóng của LCL (như tVideoAuto)
  Application.Scaled := False;
  Application.UpdateFormatSettings := False;
  Application.Title := AppName;
  Application.Initialize;
  RegisterBrandFonts;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
