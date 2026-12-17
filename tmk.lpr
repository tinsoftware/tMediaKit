{ tMediaKit – dựng video, làm karaoke, sửa audio và ảnh (tinsoftware). Bản giao diện.
  Có tham số --version / --help / --detect thì chạy chế độ dòng lệnh (không mở cửa sổ). }
program tmk;

{$mode objfpc}{$H+}
{$R assets/tmk_assets.res}   // biểu tượng Lucide + phông (scripts/build-assets.sh)

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Dialogs, SysUtils, tmk_sys,
  tmk_brand, tmk_cli, tmk_ui, tmk_i18n, tkit_link, tmk_main;

{$R *.res}

begin
  if IsCliMode then
  begin
    ExitCode := RunCli;
    Halt(ExitCode);
  end;
  I18nInit('auto');
  TranslateLclStrings;
  KitTranslate := @tmk_i18n._;   // chữ của tKit Link (ô giới thiệu app) theo ngôn ngữ app
  if not AcquireInstanceLock then
  begin
    Application.Initialize;
    MessageDlg(AppName, _('tMediaKit đang chạy.'), mtInformation, [mbOK], 0);
    Halt(0);
  end;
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
