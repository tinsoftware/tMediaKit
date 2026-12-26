{ tMediaKit – bản dòng lệnh (không cần thư viện giao diện). }
program tmkcli;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads, cwstring,{$ENDIF}
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  SysUtils, tmk_cli, tkit_browser, tmk_nativehost;

begin
  // mọi chuỗi trong chương trình là UTF-8 (đường dẫn, tên file tiếng Việt)
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  {$IFDEF WINDOWS}
  SetConsoleOutputCP(CP_UTF8);
  {$ENDIF}
  // trình duyệt gọi (extension tKit tinsoftware – Native Messaging): tham số chrome-extension://… / tkit@tinsoftware.net
  if KitIsNativeHostLaunch then
    NativeHostRun
  else
    ExitCode := RunCli;
end.
