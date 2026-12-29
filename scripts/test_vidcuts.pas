{ Kiểm thử phần thuần của tVid (tmk_vidcore): sửa bằng bản chữ (AddGapItems, CutItemsRemoves), dời chữ / phụ đề theo phần
  đã cắt (CutsOnTimeline, MapAfterCuts, ShiftAfterCuts), khoảng chống rung (StabRange).
  Chạy: fpc -Fusrc -FUlib/test -FEbin scripts/test_vidcuts.pas && bin/test_vidcuts   (in "OK n" và mã 0 nếu đạt) }
program test_vidcuts;

{$mode objfpc}{$H+}

uses
  SysUtils, Math, tmk_vidcore;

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

function R(A, B: Double): TTimeRange;
begin
  Result.A := A;
  Result.B := B;
end;

function W(const T: string; A, B: Double): TCutItem;
begin
  Result := Default(TCutItem);
  Result.Text := T;
  Result.A := A;
  Result.B := B;
end;

var
  it, it2: TCutItems;
  rem, parts, cuts: TTimeRanges;
  p: TVidProject;
  c: TVidClip;
  ov: TVidOverlay;
  au: TVidAudio;
  a, b: Double;
  n: Integer;
  srt: string;
begin
  Fails := 0;
  Passed := 0;

  // MergeRanges: sắp xếp + nối khe nhỏ
  rem := MergeRanges([R(5, 6), R(1, 2), R(2.1, 3), R(5.5, 7)], 0.15);
  Check((Length(rem) = 2) and Near(rem[0].A, 1) and Near(rem[0].B, 3) and Near(rem[1].A, 5) and Near(rem[1].B, 7), 'merge');

  // AddGapItems: khoảng lặng ≥ 1 s chèn giữa / đầu / cuối
  it := nil;
  SetLength(it, 4);
  it[0] := W('xin', 1.5, 1.8);
  it[1] := W('chào', 1.9, 2.3);
  it[2] := W('ờ', 2.5, 2.7);
  it[3] := W('bạn', 4.0, 4.4);
  it2 := AddGapItems(it, 6.0, 1.0);
  Check(Length(it2) = 7, 'gap count ' + IntToStr(Length(it2)));
  Check(it2[0].Gap and Near(it2[0].A, 0) and Near(it2[0].B, 1.5), 'lead gap');
  Check(it2[4].Gap and Near(it2[4].A, 2.7) and Near(it2[4].B, 4.0), 'mid gap');
  Check(it2[6].Gap and Near(it2[6].A, 4.4) and Near(it2[6].B, 6.0), 'tail gap');

  // một từ bỏ: chừa 0,05 s mỗi bên
  it2[3].Cut := True;   // 'ờ'
  rem := CutItemsRemoves(it2, 6.0, 0.05, 0.15, 0.15);
  Check((Length(rem) = 1) and Near(rem[0].A, 2.45) and Near(rem[0].B, 2.75), 'one word');
  // hai từ liền nhau → một đoạn, bỏ cả khe giữa
  it2[2].Cut := True;   // 'chào'
  rem := CutItemsRemoves(it2, 6.0, 0.05, 0.15, 0.15);
  Check((Length(rem) = 1) and Near(rem[0].A, 1.85) and Near(rem[0].B, 2.75), 'two words');
  // từ + khoảng lặng sau nó: mép khoảng lặng chừa lại 0,15 s
  it2[4].Cut := True;
  rem := CutItemsRemoves(it2, 6.0, 0.05, 0.15, 0.15);
  Check((Length(rem) = 1) and Near(rem[0].A, 1.85) and Near(rem[0].B, 3.85), 'word + gap');
  // khoảng lặng đầu / cuối đoạn: bỏ sát mép clip
  it2[2].Cut := False;
  it2[3].Cut := False;
  it2[4].Cut := False;
  it2[0].Cut := True;
  it2[6].Cut := True;
  rem := CutItemsRemoves(it2, 6.0, 0.05, 0.15, 0.15);
  Check((Length(rem) = 2) and Near(rem[0].A, 0) and Near(rem[0].B, 1.35) and Near(rem[1].A, 4.55) and Near(rem[1].B, 6),
    'edge gaps');
  // hai từ bỏ cách nhau một từ giữ ngắn: không nối vì khe ≥ 0,15
  it2[0].Cut := False;
  it2[6].Cut := False;
  it2[1].Cut := True;
  it2[3].Cut := True;
  rem := CutItemsRemoves(it2, 6.0, 0.05, 0.15, 0.15);
  Check(Length(rem) = 2, 'not merged');

  // CutsOnTimeline: clip 2 (bắt đầu ở 10 s trên timeline), tốc độ 2, đoạn file 20..40 → bỏ 24..26 và 30..32 (file)
  p := NewProject;
  c := NewClip;
  c.Src := 'a.mp4';
  c.InT := 0;
  c.OutT := 10;
  AddClip(p, c);
  c.InT := 20;
  c.OutT := 40;
  c.Speed := 2;
  AddClip(p, c);
  parts := KeepParts(20, 40, MergeRanges([R(24, 26), R(30, 32)], 0), 0.1);
  Check(Length(parts) = 3, 'parts');
  cuts := CutsOnTimeline(p, 1, parts);
  Check((Length(cuts) = 2) and Near(cuts[0].A, 12) and Near(cuts[0].B, 13) and Near(cuts[1].A, 15) and Near(cuts[1].B, 16),
    'timeline cuts');
  Check(Near(MapAfterCuts(11, cuts), 11) and Near(MapAfterCuts(12.5, cuts), 12) and Near(MapAfterCuts(14, cuts), 13) and
    Near(MapAfterCuts(19, cuts), 17), 'map');

  // ShiftAfterCuts
  AddText(p.Texts, 'trước', 1, 3, tpBottom);          // trước đoạn cắt: giữ
  AddText(p.Texts, 'chồng', 11, 14, tpBottom);         // chồng đoạn 12..13 → 11..13
  AddText(p.Subs, 'trong', 12.2, 12.8, tpBottom);      // nằm trọn trong đoạn bỏ → xoá
  AddText(p.Subs, 'sau', 17, 19, tpBottom);            // sau cả hai → lùi 2 s
  ov := Default(TVidOverlay);
  ov.Src := 'logo.mp4';
  ov.IsImage := False;
  ov.T0 := 12.5;                                       // bắt đầu trong đoạn bỏ → 12, InT + 0,5
  ov.T1 := 18;
  ov.InT := 1;
  AddOverlay(p, ov);
  au := Default(TVidAudio);
  au.Src := 'voice.wav';
  au.At := 15.5;                                       // bắt đầu trong đoạn 15..16 → 14, InT + 0,5
  au.InT := 0;
  au.OutT := 5;
  au.Vol := 1;
  AddAudio(p, au);
  au.At := 2;                                          // trước đoạn cắt: giữ
  AddAudio(p, au);
  n := ShiftAfterCuts(p, cuts);
  Check(n = 5, 'shift count ' + IntToStr(n));
  Check((Length(p.Texts) = 2) and Near(p.Texts[0].T0, 1) and Near(p.Texts[0].T1, 3), 'text before');
  Check(Near(p.Texts[1].T0, 11) and Near(p.Texts[1].T1, 13), 'text overlap');
  Check((Length(p.Subs) = 1) and (p.Subs[0].Text = 'sau') and Near(p.Subs[0].T0, 15) and Near(p.Subs[0].T1, 17), 'sub after');
  Check((Length(p.Overlays) = 1) and Near(p.Overlays[0].T0, 12) and Near(p.Overlays[0].T1, 16) and
    Near(p.Overlays[0].InT, 1.5), 'overlay');
  Check(Near(p.Audios[0].At, 14) and Near(p.Audios[0].InT, 0.5) and Near(p.Audios[1].At, 2) and Near(p.Audios[1].InT, 0),
    'audio');
  // sau khi thay clip, timeline mới ngắn đi đúng tổng đoạn bỏ
  a := ProjDur(p);
  ReplaceClipParts(p, 1, parts);
  Check(Near(a - ProjDur(p), 2), 'proj shorter');

  // ReplaceClipPartsShift: 3 clip 10 giây, chuyển cảnh mờ 1 giây vào clip 2 và 3 (bắt đầu 0 / 9 / 18); cắt clip 2 còn
  // 0..1 và 9,5..10 → chuyển cảnh vào / ra ngắn lại (0,5 / 0,25) nên timeline không chỉ ngắn đi đúng phần bỏ
  p := NewProject;
  c := NewClip;
  c.Src := 'x.mp4';
  c.SrcDur := 10;
  c.InT := 0;
  c.OutT := 10;
  AddClip(p, c);
  c.Trans := 'fade';
  c.TransDur := 1;
  AddClip(p, c);
  AddClip(p, c);
  AddText(p.Texts, 'sau', 22, 24, tpBottom);           // 4 giây vào clip 3
  au := Default(TVidAudio);
  au.Src := 'voice.wav';
  au.Vol := 1;
  au.At := 12;                                         // nằm trọn trong phần bỏ → xoá
  au.InT := 0;
  au.OutT := 1;
  AddAudio(p, au);
  au.At := 5;                                          // 5..25: chồng qua phần bỏ → tách
  au.OutT := 20;
  AddAudio(p, au);
  n := ReplaceClipPartsShift(p, 1, [R(0, 1), R(9.5, 10)]);
  Check((Length(p.Clips) = 4) and Near(ClipStart(p, 3), 10.75) and Near(ProjDur(p), 20.75), 'fade cut clips');
  Check(Near(p.Texts[0].T0, ClipStart(p, 3) + 4) and Near(p.Texts[0].T1, ClipStart(p, 3) + 6),
    'fade cut text ' + FloatToStr(p.Texts[0].T0));
  Check(Length(p.Audios) = 3, 'fade cut audio count ' + IntToStr(Length(p.Audios)));
  if Length(p.Audios) = 3 then
  begin
    Check(Near(p.Audios[0].At, 5) and Near(p.Audios[0].InT, 0) and Near(p.Audios[0].OutT, 4), 'audio piece 1');
    Check(Near(p.Audios[1].At, 9.5) and Near(p.Audios[1].InT, 4) and Near(p.Audios[1].OutT, 5), 'audio piece 2');
    Check(Near(p.Audios[2].At, 10.75) and Near(p.Audios[2].InT, 13) and Near(p.Audios[2].OutT, 20), 'audio piece 3');
  end;
  Check(n = 3, 'fade cut count ' + IntToStr(n));
  // không chuyển cảnh: kết quả như CutsOnTimeline + ShiftAfterCuts
  p := NewProject;
  c := NewClip;
  c.InT := 0;
  c.OutT := 10;
  AddClip(p, c);
  c.InT := 20;
  c.OutT := 40;
  c.Speed := 2;
  AddClip(p, c);
  AddText(p.Subs, 'sau', 17, 19, tpBottom);
  AddText(p.Subs, 'trong', 12.2, 12.8, tpBottom);
  ReplaceClipPartsShift(p, 1, KeepParts(20, 40, MergeRanges([R(24, 26), R(30, 32)], 0), 0.1));
  Check((Length(p.Subs) = 1) and Near(p.Subs[0].T0, 15) and Near(p.Subs[0].T1, 17), 'shift no trans');

  // SRT song ngữ: ghi rồi đọc lại giữ Text2; SRT 2 dòng thường (không phải song ngữ) giữ nguyên
  p := NewProject;
  AddText(p.Subs, 'Xin chào các bạn', 1, 2, tpBottom);
  p.Subs[0].Text2 := 'Hello everyone';
  AddText(p.Subs, 'Hôm nay trời đẹp', 2, 3, tpBottom);
  p.Subs[1].Text2 := 'Nice weather today';
  AddText(p.Subs, 'Cảm ơn', 3, 4, tpBottom);
  srt := GetTempDir + 'tmk_test_bi.srt';
  SaveSubsSrt(srt, p.Subs);
  p.Subs := ParseSrtTexts(srt);
  Check((Length(p.Subs) = 3) and (p.Subs[0].Text = 'Xin chào các bạn') and (p.Subs[0].Text2 = 'Hello everyone') and
    (p.Subs[1].Text2 = 'Nice weather today') and (p.Subs[2].Text = 'Cảm ơn') and (p.Subs[2].Text2 = ''), 'srt bilingual');
  p := NewProject;
  AddText(p.Subs, 'Anh đi đâu đó' + LineEnding + 'em ở lại', 1, 2, tpBottom);
  AddText(p.Subs, 'Câu một' + LineEnding + 'OK OK', 2, 3, tpBottom);
  SaveSubsSrt(srt, p.Subs);
  p.Subs := ParseSrtTexts(srt);
  Check((Length(p.Subs) = 2) and (p.Subs[0].Text2 = '') and (p.Subs[1].Text2 = '') and (Pos('OK', p.Subs[1].Text) > 0),
    'srt not bilingual');
  DeleteFile(srt);

  // StabRange
  StabRange(30, 40, 150, a, b);
  Check(Near(a, 0) and Near(b, 150), 'stab whole');
  StabRange(30, 40, 300, a, b);
  Check(Near(a, 20) and Near(b, 50), 'stab 5 min margin');
  StabRange(1000, 1010, 3600, a, b);
  Check(Near(a, 990) and Near(b, 1020), 'stab margin');
  StabRange(5, 15, 0, a, b);
  Check(Near(a, 0) and Near(b, 25), 'stab unknown');
  StabRange(3590, 3600, 3600, a, b);
  Check(Near(a, 3580) and Near(b, 3600), 'stab end');

  if Fails = 0 then
  begin
    WriteLn('OK ', Passed);
    Halt(0);
  end;
  WriteLn(Fails, ' FAIL, ', Passed, ' OK');
  Halt(1);
end.
