{ tMediaKit – hằng số thương hiệu tinsoftware (theo TS-SKILL / docs/BRAND.md).
  Màu logo chỉ dùng cho logo & nhận diện; màu nút / chữ giao diện dùng bộ màu UI bên dưới.
  Khuôn theo tva_brand của tVideoAuto – giữ đủ tên hằng để các unit dùng chung (tmk_ui, tmk_sys…) biên dịch y nguyên. }
unit tmk_brand;

{$mode objfpc}{$H+}

interface

const
  AppName      = 'tMediaKit';
  AppNameRest  = 'MediaKit';               // phần sau chữ "t" (màu xanh #3d9bff)
  AppVersion   = '0.1.0';
  { nguồn cập nhật, hỏi lần lượt (như tVideoAuto): 1. kho chỉ chứa bản phát hành (công khai) · 2. kho mã nguồn ·
    3. tệp JSON trên tinsoftware.net }
  UpdateRepo   = 'tinsoftware/tMediaKit-releases';
  UpdateRepo2  = 'tinsoftware/tMediaKit';
  UpdateJsonUrl = 'https://www.tinsoftware.net/tMediaKit-update.json';
  { app cùng hệ sinh thái giới thiệu ở thanh trạng thái }
  TvaUrl       = 'https://tinsoftware.net/app/tvideoauto';
  TfaUrl       = 'https://tinsoftware.net/app/tfolderaudit';
  TnkUrl       = 'https://tinsoftware.net/app/tnetkit';
  TckUrl       = 'https://tinsoftware.net/app/tcleankit';
  AppPageUrl   = 'https://tinsoftware.net/app/tmediakit';
  ReleasesUrl  = 'https://github.com/' + UpdateRepo + '/releases/latest';
  GuideUrlVi   = 'https://github.com/' + UpdateRepo + '/blob/main/docs/huong-dan-su-dung.md';
  GuideUrlEn   = 'https://github.com/' + UpdateRepo + '/blob/main/docs/user-guide.md';
  AppTagline   = 'Dựng video, karaoke, audio, ảnh';
  AppTaglineFull = 'tMediaKit – Dựng video, làm karaoke, sửa audio và ảnh nhanh, dễ dùng';
  Developer    = 'tinsoftware';
  DeveloperUrl = 'https://tinsoftware.net';
  DeveloperEmail = 'tinsoftware89@gmail.com';
  PrivacyNote  = 'tMediaKit chạy hoàn toàn trên máy này. Video, nhạc, ảnh và project của bạn không được gửi về tinsoftware.';
  RightsNote   = 'Chỉ dùng video, nhạc, lời bài hát và hình ảnh bạn sở hữu hoặc được phép sử dụng. Bạn chịu trách nhiệm về bản quyền nội dung mình xuất bản.';

  { Bộ màu nhận diện (hex) }
  HexTDark   = '#FDE047';  // chữ "t" / "tin" trên nền tối
  HexTLight  = '#F87171';  // chữ "t" / "tin" trên nền sáng
  HexBlue    = '#3d9bff';  // phần còn lại của tên app, chữ "software"
  HexLogoBlue = '#60A5FA';
  HexMy      = '#3E8C66';  // dữ liệu cá nhân

  { Màu giao diện (tGKIT mục 2) }
  HexNavy    = '#0F172A';  // thanh đầu
  HexNavy2   = '#1E293B';
  HexInk     = '#0F172A';
  HexText    = '#334155';
  HexMuted   = '#64748B';
  HexLine    = '#E2E8F0';
  HexSoft    = '#F1F5F9';
  HexPrimary = '#2563EB';  // nút hành động chính
  HexWarn    = '#D97706';
  HexDanger  = '#DC2626';
  HexOk      = '#15803D';
  HexLive    = '#E11D48';

  { Logo chính thức: chưa có – khi có assets/brand/tmk-logo.svg thì dán SVG vào đây và chạy scripts/build-assets.sh }
  LogoSvg = '';

  { Phông chữ hệ sinh thái: Chakra Petch (tiêu đề, số, nút) + Exo 2 (nội dung) }
  FontHead = 'Chakra Petch';
  FontBody = 'Exo 2';

implementation

end.
