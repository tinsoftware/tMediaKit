{ Kiểm thử phần thuần của tAud (tmk_audsplit): đọc CUE, thời gian CUE, silencedetect → điểm tách, JSON loudnorm.
  Chạy: fpc -Fusrc -FUlib/test -FEbin scripts/test_audsplit.pas && bin/test_audsplit   (in "OK n" và mã 0 nếu đạt) }
program test_audsplit;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, tmk_audsplit;

var
  Fails, Passed: Integer;

procedure Check(Cond: Boolean; const What: string);
begin
  if Cond then
    Inc(Passed)
  else
  begin
    Inc(Fails);
    WriteLn('FAIL: ', What);
  end;
end;

function Near(A, B: Double): Boolean;
begin
  Result := Abs(A - B) < 0.001;
end;

const
  CUE1 =
    #$EF#$BB#$BF'REM GENRE Pop'#13#10 +
    'PERFORMER "Ca sĩ A"'#13#10 +
    'TITLE "Album thử"'#13#10 +
    'FILE "album.flac" WAVE'#13#10 +
    '  TRACK 01 AUDIO'#13#10 +
    '    TITLE "Bài một"'#13#10 +
    '    INDEX 01 00:00:00'#13#10 +
    '  TRACK 02 AUDIO'#13#10 +
    '    TITLE "Bài hai"'#13#10 +
    '    PERFORMER "Ca sĩ B"'#13#10 +
    '    INDEX 00 03:58:50'#13#10 +
    '    INDEX 01 04:00:37'#13#10 +
    '  TRACK 03 AUDIO'#13#10 +
    '    TITLE "Bài ba"'#13#10 +
    '    INDEX 01 61:02:74'#13#10;

  LOUD1 =
    '[Parsed_loudnorm_0 @ 0x55] '#10'{'#10#9'"input_i" : "-22.75",'#10#9'"input_tp" : "-17.53",'#10 +
    #9'"input_lra" : "3.10",'#10#9'"input_thresh" : "-32.75",'#10#9'"output_i" : "-14.01",'#10 +
    #9'"output_tp" : "-8.78",'#10#9'"output_lra" : "0.00",'#10#9'"output_thresh" : "-24.01",'#10 +
    #9'"normalization_type" : "dynamic",'#10#9'"target_offset" : "0.01"'#10'}'#10;
  LOUDSIL =
    '{'#10'"input_i" : "-inf",'#10'"input_tp" : "-inf",'#10'"input_lra" : "0.00",'#10 +
    '"input_thresh" : "-inf",'#10'"target_offset" : "inf"'#10'}';

  SIL1 =
    '[silencedetect @ 0x1] silence_start: 0'#10 +
    '[silencedetect @ 0x1] silence_end: 1.2 | silence_duration: 1.2'#10 +
    'size=N/A time=00:01:00.00'#13 +
    '[silencedetect @ 0x1] silence_start: 100.5'#10 +
    '[silencedetect @ 0x1] silence_end: 103.5 | silence_duration: 3'#10 +
    '[silencedetect @ 0x1] silence_start: 120'#10 +       // chỉ 20 s sau điểm trước → bỏ (MinTrack 30)
    '[silencedetect @ 0x1] silence_end: 122 | silence_duration: 2'#10 +
    '[silencedetect @ 0x1] silence_start: 250'#10 +
    '[silencedetect @ 0x1] silence_end: 254 | silence_duration: 4'#10 +
    '[silencedetect @ 0x1] silence_start: 298'#10;        // lặng tới cuối file (chưa đóng)

var
  sh: TCueSheet;
  err: string;
  sil: TSilences;
  pts: TDoubles;
  st: TLoudStats;
  af, cue: string;
begin
  Fails := 0;
  Passed := 0;

  // thời gian CUE
  Check(Near(ParseCueTime('04:00:37'), 240 + 37 / 75), 'ParseCueTime 04:00:37');
  Check(Near(ParseCueTime('61:02:74'), 3662 + 74 / 75), 'ParseCueTime >60 phút');
  Check(ParseCueTime('01:60:00') < 0, 'giây 60 sai');
  Check(ParseCueTime('01:00:75') < 0, 'khung 75 sai');
  Check(ParseCueTime('1:00') < 0, 'thiếu phần');
  Check(CueTimeStr(240 + 37 / 75) = '04:00:37', 'CueTimeStr ' + CueTimeStr(240 + 37 / 75));
  Check(CueTimeStr(0) = '00:00:00', 'CueTimeStr 0');

  // đọc CUE
  Check(ParseCue(CUE1, sh, err), 'ParseCue CUE1: ' + err);
  Check(Length(sh.Tracks) = 3, 'số bài');
  Check(sh.Title = 'Album thử', 'TITLE album');
  Check(sh.Performer = 'Ca sĩ A', 'PERFORMER album');
  Check(sh.Files.Count = 1, 'một FILE');
  Check(sh.Tracks[0].FileName = 'album.flac', 'FILE của bài');
  Check(sh.Tracks[1].Title = 'Bài hai', 'TITLE bài 2');
  Check(sh.Tracks[1].Performer = 'Ca sĩ B', 'PERFORMER bài 2');
  Check(sh.Tracks[0].Performer = 'Ca sĩ A', 'PERFORMER kế thừa');
  Check(Near(sh.Tracks[1].Start, 240 + 37 / 75), 'INDEX 01 (bỏ INDEX 00)');
  Check(sh.Tracks[2].Num = 3, 'số TRACK');
  CueFree(sh);
  Check(not ParseCue('FILE "a.wav" WAVE'#10'TRACK 01 AUDIO'#10, sh, err), 'thiếu INDEX 01 → lỗi');
  CueFree(sh);
  Check(not ParseCue('FILE "a.wav" WAVE'#10'TRACK 01 AUDIO'#10'INDEX 01 01:00:00'#10'TRACK 02 AUDIO'#10'INDEX 01 00:30:00'#10,
    sh, err), 'mốc giảm → lỗi');
  CueFree(sh);
  Check(not ParseCue('REM rỗng'#10, sh, err), 'không có TRACK → lỗi');
  CueFree(sh);

  // ghi CUE (mỗi bài một FILE) rồi đọc lại
  cue := BuildCue('Album "X"', 'Ca sĩ', ['/tmp/01 - a.mp3', '/tmp/02 - b.mp3'], ['A', 'B']);
  Check(Pos('FILE "01 - a.mp3" MP3', cue) > 0, 'BuildCue FILE MP3');
  Check(Pos('TITLE "Album ''X''"', cue) > 0, 'BuildCue bỏ ngoặc kép trong tên');
  Check(ParseCue(cue, sh, err) and (Length(sh.Tracks) = 2) and (sh.Files.Count = 2) and (sh.Tracks[1].Title = 'B'),
    'BuildCue đọc lại được: ' + err);
  CueFree(sh);
  Check(Pos(' WAVE', BuildCue('', '', ['x.flac'], [''])) > 0, 'FLAC → WAVE');

  // silencedetect → điểm tách
  sil := ParseSilences(SIL1, 300);
  Check(Length(sil) = 5, 'số khoảng lặng ' + IntToStr(Length(sil)));
  Check(Near(sil[4].B, 300), 'khoảng lặng chưa đóng → hết file');
  pts := SplitPoints(sil, 300, 30);
  Check(Length(pts) = 2, 'số điểm tách ' + IntToStr(Length(pts)));
  if Length(pts) = 2 then
  begin
    Check(Near(pts[0], 102), 'điểm 1 giữa khoảng lặng');
    Check(Near(pts[1], 252), 'điểm 2');
  end;
  pts := SplitPoints(sil, 300, 60);   // bài cuối 48 s < 60 → bỏ điểm cuối
  Check((Length(pts) = 1) and Near(pts[0], 102), 'bài cuối quá ngắn');

  // loudnorm JSON
  Check(ParseLoudJson('noise before'#10 + LOUD1, st), 'ParseLoudJson');
  Check(Near(st.InI, -22.75) and Near(st.InTP, -17.53) and Near(st.InLRA, 3.1) and Near(st.InThresh, -32.75) and
    Near(st.Offset, 0.01) and Near(st.OutI, -14.01) and Near(st.OutTP, -8.78) and not st.Linear, 'giá trị JSON');
  Check(ParseLoudJson(StringReplace(LOUD1, '"dynamic"', '"linear"', []), st) and st.Linear, 'normalization_type linear');
  Check(not ParseLoudJson(LOUDSIL, st), 'im lặng (-inf) → không đo được');
  Check(not ParseLoudJson('no json', st), 'không có JSON');
  ParseLoudJson(LOUD1, st);
  af := LoudApplyAF(LOUD_PRESETS[0], st, 44100);
  Check(Pos('measured_I=-22.75:measured_TP=-17.53:measured_LRA=3.1:measured_thresh=-32.75:offset=0.01:linear=true', af) > 0,
    'bộ lọc lần 2: ' + af);
  Check(Pos('I=-14:TP=-1:LRA=11:', af) = 10, 'mục tiêu −14 / −1 / LRA 11');
  Check(Copy(af, Length(af) - 15, 16) = ',aresample=44100', 'trả về 44,1 kHz');
  Check(LufsStr(-19.24, ',') = '−19,2', 'LufsStr ' + LufsStr(-19.24, ','));
  Check(TrackName('{nn} - {name}', 3, 'Bài') = '03 - Bài', 'TrackName');
  Check(TrackName('', 12, 'x') = '12 - x', 'TrackName mặc định');

  WriteLn(Format('OK %d, FAIL %d', [Passed, Fails]));
  if Fails > 0 then
    Halt(1);
end.
