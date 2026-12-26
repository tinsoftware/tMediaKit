{ tMediaKit – tVid · nhập project của phần mềm khác (không phụ thuộc LCL, dùng chung giao diện và dòng lệnh):
  - FCP 7 XML (xmeml) – Premiere Pro, DaVinci Resolve, Vegas (qua plugin), Final Cut Pro 7 xuất ra;
  - FCPXML (Final Cut Pro X, DaVinci Resolve) – .fcpxml hoặc gói .fcpxmld;
  - OpenTimelineIO (.otio – DaVinci, Premiere qua plugin, Kdenlive, Shotcut…);
  - CapCut (draft_content.json / draft_info.json của bản chưa mã hóa);
  - EDL (CMX 3600, ở tmk_vidcore).
  Lấy được: track hình chính (clip, điểm vào / ra, tốc độ, chuyển cảnh), track hình phụ → lớp phủ, nhạc / tiếng riêng → track
  âm thanh, chữ (title) → chữ. Không chuyển: hiệu ứng màu, keyframe, mặt nạ… (báo trong Notes). }
unit tmk_vidimport;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tmk_vidcore;

{ True nếu FN là project nhập được (theo đuôi / tên) }
function IsImportable(const FN: string): Boolean;
{ đọc project; Missing = các file nguồn không tìm thấy (mỗi dòng một tên); Notes = ghi chú cho người dùng;
  EdlFps: số khung hình / giây cho EDL (EDL không ghi) }
function ImportProject(const FN: string; EdlFps: Double; out P: TVidProject; out Missing, Notes, Err: string): Boolean;

implementation

uses
  StrUtils, Math, DOM, XMLRead, fpjson, jsonparser;

{ ───────── chung ───────── }

{ số từ file project (không tin cậy): NaN / vô cực / quá lớn → giá trị mặc định }
function NumDef(const S: string; Def: Double; const FS: TFormatSettings): Double;
begin
  Result := StrToFloatDef(S, Def, FS);
  if IsNan(Result) or IsInfinite(Result) or (Abs(Result) > 1e12) then
    Result := Def;
end;

function UrlDecode(const S: string): string;
var
  i: Integer;
  h: string;
begin
  Result := '';
  i := 1;
  while i <= Length(S) do
  begin
    if (S[i] = '%') and (i + 2 <= Length(S)) then
    begin
      h := Copy(S, i + 1, 2);
      Result := Result + Chr(StrToIntDef('$' + h, 32));
      Inc(i, 3);
    end
    else
    begin
      Result := Result + S[i];
      Inc(i);
    end;
  end;
end;

{ file://localhost/C%3a/x.mp4 · file:///Users/a/x.mov · C:\x.mp4 → đường dẫn trên máy }
function UrlToPath(const U: string): string;
begin
  Result := Trim(U);
  if AnsiStartsText('file://localhost/', Result) then
    Result := Copy(Result, 17, MaxInt)
  else if AnsiStartsText('file://', Result) then
    Result := Copy(Result, 8, MaxInt);
  Result := UrlDecode(Result);
  // /C:/x → C:/x
  if (Length(Result) >= 3) and (Result[1] = '/') and (Result[3] = ':') then
    Delete(Result, 1, 1);
  {$IFDEF WINDOWS}
  Result := StringReplace(Result, '/', '\', [rfReplaceAll]);
  {$ENDIF}
end;

{ 'concat:a|b', 'pipe:0', 'tcp:…' – tiền tố giao thức ffmpeg (≥ 2 chữ trước ':'; 'C:' là ổ đĩa) }
function IsProtoPath(const P: string): Boolean;
var
  i, c: Integer;
begin
  c := Pos(':', P);
  Result := c > 2;
  for i := 1 to c - 1 do
    if not (P[i] in ['a'..'z', 'A'..'Z', '0'..'9', '_', '-', '+', '.']) then
      Exit(False);
end;

{ tìm file nguồn: đúng đường dẫn → cạnh file project → thư mục con cùng tên; không thấy thì ghi vào Missing }
function Resolve(const Raw, BaseDir: string; var Missing: string): string;
var
  p, nm: string;
begin
  p := UrlToPath(Raw);
  Result := p;
  nm := ExtractFileName(StringReplace(p, '\', '/', [rfReplaceAll]));
  nm := ExtractFileName(StringReplace(nm, '/', PathDelim, [rfReplaceAll]));
  // project lạ có thể trỏ http://…, concat:…, pipe:… – ffmpeg sẽ tải / chạy giao thức đó → chỉ nhận đường dẫn trên máy
  if (Pos('://', p) > 0) or IsProtoPath(p) then
  begin
    p := nm;
    Result := '';
  end;
  if (p = '') or ((Result <> '') and FileExists(p)) then
    Exit;
  if FileExists(BaseDir + nm) then
    Exit(BaseDir + nm);
  if FileExists(BaseDir + 'media' + PathDelim + nm) then
    Exit(BaseDir + 'media' + PathDelim + nm);
  if Pos(nm + LineEnding, Missing) = 0 then
    Missing := Missing + nm + LineEnding;
end;

function IsImageFile(const FN: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(FN));
  Result := Pos(' ' + e + ' ', ' .jpg .jpeg .png .webp .bmp .gif .tif .tiff .heic .psd .tga ') > 0;
end;

function IsAudioFile(const FN: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(FN));
  Result := Pos(' ' + e + ' ', ' .mp3 .wav .m4a .aac .flac .ogg .opus .aif .aiff .wma ') > 0;
end;

procedure AddMainClip(var P: TVidProject; const Src: string; InT, OutT, Speed: Double);
var
  c: TVidClip;
begin
  c := NewClip;
  c.Src := Src;
  c.IsImage := IsImageFile(Src);
  c.InT := Max(0, InT);
  c.OutT := Max(c.InT + 0.04, OutT);
  if c.IsImage then
  begin
    c.InT := 0;
    c.OutT := Max(0.2, (OutT - InT) / Max(0.01, Speed));
  end
  else
    c.Speed := EnsureRange(Speed, 0.1, 10);
  c.HasAudio := not c.IsImage;
  AddClip(P, c);
end;

procedure AddOver(var P: TVidProject; const Src: string; T0, T1, InT: Double);
var
  o: TVidOverlay;
begin
  o := Default(TVidOverlay);
  o.Src := Src;
  o.IsImage := IsImageFile(Src);
  o.T0 := Max(0, T0);
  o.T1 := Max(o.T0 + 0.1, T1);
  o.InT := Max(0, InT);
  o.X := 0.5;
  o.Y := 0.5;
  o.W := 1;
  AddOverlay(P, o);
end;

procedure AddTrackAudio(var P: TVidProject; const Src: string; At, InT, OutT: Double);
var
  a: TVidAudio;
begin
  a := Default(TVidAudio);
  a.Src := Src;
  a.At := Max(0, At);
  a.InT := Max(0, InT);
  a.OutT := Max(a.InT + 0.1, OutT);
  a.Vol := 1;
  AddAudio(P, a);
end;

{ tiếng của chính clip hình (cùng file, cùng chỗ trên timeline) – không thêm lần nữa }
function IsLinkedAudio(const P: TVidProject; const Src: string; At: Double): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 0 to High(P.Clips) do
    if SameFileName(P.Clips[i].Src, Src) and (Abs(ClipStart(P, i) - At) < 0.6) then
      Exit(True);
end;

{ tên chuyển cảnh của phần mềm khác → xfade }
function TransName(const S: string): string;
var
  t: string;
begin
  t := LowerCase(S);
  if Pos('black', t) > 0 then Result := 'fadeblack'
  else if Pos('white', t) > 0 then Result := 'fadewhite'
  else if (Pos('slide', t) > 0) or (Pos('push', t) > 0) then Result := 'slideleft'
  else if Pos('wipe', t) > 0 then Result := 'wipeleft'
  else if (Pos('iris', t) > 0) or (Pos('circle', t) > 0) then Result := 'circleopen'
  else if Pos('dissolve', t) > 0 then Result := 'dissolve'
  else Result := 'fade';
end;

{ ───────── XML: tiện ích DOM ───────── }

function Child(N: TDOMNode; const Name: string): TDOMNode;
begin
  Result := nil;
  if N = nil then
    Exit;
  Result := N.FirstChild;
  while (Result <> nil) and (Result.NodeName <> Name) do
    Result := Result.NextSibling;
end;

function ChildText(N: TDOMNode; const Name: string): string;
var
  c: TDOMNode;
begin
  c := Child(N, Name);
  if c <> nil then
    Result := Trim(string(c.TextContent))
  else
    Result := '';
end;

function Attr(N: TDOMNode; const Name: string): string;
begin
  Result := '';
  if (N <> nil) and (N is TDOMElement) then
    Result := string(TDOMElement(N).GetAttribute(DOMString(Name)));
end;

function FindDeep(N: TDOMNode; const Name: string): TDOMNode;
var
  c: TDOMNode;
begin
  Result := nil;
  if N = nil then
    Exit;
  if N.NodeName = Name then
    Exit(N);
  c := N.FirstChild;
  while c <> nil do
  begin
    Result := FindDeep(c, Name);
    if Result <> nil then
      Exit;
    c := c.NextSibling;
  end;
end;

{ ───────── FCP 7 XML (xmeml) ───────── }

function RateOf(N: TDOMNode; Def: Double): Double;
var
  r: TDOMNode;
begin
  Result := Def;
  r := Child(N, 'rate');
  if r = nil then
    Exit;
  Result := NumDef(ChildText(r, 'timebase'), Def, DotFS);
  if SameText(ChildText(r, 'ntsc'), 'TRUE') then
    Result := Result * 1000 / 1001;
  if Result <= 0 then
    Result := Def;
end;

procedure CollectFiles(N: TDOMNode; Map: TStrings);
var
  c: TDOMNode;
  id, url: string;
begin
  if N = nil then
    Exit;
  if N.NodeName = 'file' then
  begin
    id := Attr(N, 'id');
    url := ChildText(N, 'pathurl');
    if (id <> '') and (url <> '') and (Map.IndexOfName(id) < 0) then
      Map.Values[id] := url;
  end;
  c := N.FirstChild;
  while c <> nil do
  begin
    CollectFiles(c, Map);
    c := c.NextSibling;
  end;
end;

function ImportXmeml(Doc: TXMLDocument; const BaseDir: string; var P: TVidProject; var Missing, Notes: string): Boolean;
var
  seq, media, vid, aud, tr, it, f, eff, par: TDOMNode;
  files: TStringList;
  fps, cfps, st, en, ins, outs, lastEnd, sp: Double;
  ti, i: Integer;
  src, txt, pendingTrans: string;
  pendingDur: Double;
begin
  Result := False;
  seq := FindDeep(Doc.DocumentElement, 'sequence');
  if seq = nil then
    Exit;
  fps := RateOf(seq, 25);
  files := TStringList.Create;
  try
    CollectFiles(Doc.DocumentElement, files);
    media := Child(seq, 'media');
    vid := Child(media, 'video');
    aud := Child(media, 'audio');
    ti := 0;
    tr := Child(vid, 'track');
    while tr <> nil do
    begin
      if tr.NodeName = 'track' then
      begin
        lastEnd := 0;
        pendingTrans := '';
        pendingDur := 0;
        it := tr.FirstChild;
        while it <> nil do
        begin
          if it.NodeName = 'transitionitem' then
          begin
            st := NumDef(ChildText(it, 'start'), 0, DotFS);
            en := NumDef(ChildText(it, 'end'), 0, DotFS);
            pendingTrans := TransName(ChildText(Child(it, 'effect'), 'name'));
            pendingDur := Max(0.1, (en - st) / fps);
          end
          else if it.NodeName = 'clipitem' then
          begin
            cfps := RateOf(it, fps);
            st := NumDef(ChildText(it, 'start'), -1, DotFS);
            en := NumDef(ChildText(it, 'end'), -1, DotFS);
            ins := NumDef(ChildText(it, 'in'), 0, DotFS);
            outs := NumDef(ChildText(it, 'out'), 0, DotFS);
            if st < 0 then
              st := lastEnd * fps;
            if en < 0 then
              en := st + (outs - ins);
            lastEnd := en / fps;
            f := Child(it, 'file');
            src := '';
            if f <> nil then
            begin
              src := ChildText(f, 'pathurl');
              if src = '' then
                src := files.Values[Attr(f, 'id')];
            end;
            if src <> '' then
            begin
              src := Resolve(src, BaseDir, Missing);
              sp := 1;
              if (en > st) and (outs > ins) then
                sp := (outs - ins) / (en - st);
              if ti = 0 then
              begin
                AddMainClip(P, src, ins / cfps, outs / cfps, sp);
                if pendingTrans <> '' then
                begin
                  P.Clips[High(P.Clips)].Trans := pendingTrans;
                  P.Clips[High(P.Clips)].TransDur := pendingDur;
                end;
              end
              else
                AddOver(P, src, st / fps, en / fps, ins / cfps);
            end
            else
            begin
              // chữ (Basic Title / Text): tham số "str"
              eff := FindDeep(it, 'effect');
              txt := '';
              if eff <> nil then
              begin
                par := eff.FirstChild;
                while par <> nil do
                begin
                  if (par.NodeName = 'parameter') and (SameText(ChildText(par, 'parameterid'), 'str') or
                    SameText(ChildText(par, 'name'), 'Text')) then
                    txt := ChildText(par, 'value');
                  par := par.NextSibling;
                end;
              end;
              if txt <> '' then
                AddText(P.Texts, txt, st / fps, en / fps, tpBottom);
            end;
            pendingTrans := '';
          end;
          it := it.NextSibling;
        end;
        Inc(ti);
      end;
      tr := tr.NextSibling;
    end;
    // âm thanh riêng (nhạc, lồng tiếng) – bỏ tiếng đi kèm clip hình
    tr := Child(aud, 'track');
    while tr <> nil do
    begin
      if tr.NodeName = 'track' then
      begin
        it := tr.FirstChild;
        while it <> nil do
        begin
          if it.NodeName = 'clipitem' then
          begin
            cfps := RateOf(it, fps);
            st := NumDef(ChildText(it, 'start'), 0, DotFS);
            ins := NumDef(ChildText(it, 'in'), 0, DotFS);
            outs := NumDef(ChildText(it, 'out'), 0, DotFS);
            f := Child(it, 'file');
            src := '';
            if f <> nil then
            begin
              src := ChildText(f, 'pathurl');
              if src = '' then
                src := files.Values[Attr(f, 'id')];
            end;
            if src <> '' then
            begin
              src := Resolve(src, BaseDir, Missing);
              if not IsLinkedAudio(P, src, st / fps) then
              begin
                // bỏ trùng (mỗi kênh trái / phải một clipitem)
                for i := 0 to High(P.Audios) do
                  if SameFileName(P.Audios[i].Src, src) and (Abs(P.Audios[i].At - st / fps) < 0.05) then
                    src := '';
                if src <> '' then
                  AddTrackAudio(P, src, st / fps, ins / cfps, outs / cfps);
              end;
            end;
          end;
          it := it.NextSibling;
        end;
      end;
      tr := tr.NextSibling;
    end;
  finally
    files.Free;
  end;
  Notes := 'FCP XML';   {noi18n}
  Result := Length(P.Clips) > 0;
end;

{ ───────── FCPXML ───────── }

{ "1001/30000s" · "5s" · "0s" → giây }
function FcpTime(const S: string): Double;
var
  t: string;
  p: Integer;
begin
  t := Trim(S);
  if t = '' then
    Exit(0);
  if t[Length(t)] = 's' then
    Delete(t, Length(t), 1);
  p := Pos('/', t);
  if p > 0 then
    Result := NumDef(Copy(t, 1, p - 1), 0, DotFS) / Max(1, NumDef(Copy(t, p + 1, MaxInt), 1, DotFS))
  else
    Result := NumDef(t, 0, DotFS);
end;

function ImportFcpxml(Doc: TXMLDocument; const BaseDir: string; var P: TVidProject; var Missing, Notes: string): Boolean;
var
  res, n, spine, it, sub, mr, ts: TDOMNode;
  assets, astart: TStringList;
  ref, src, txt: string;
  off, st, dur, pOff, pStart, pendingDur, sp: Double;
  pendingTrans: string;

  function AssetSrc(const Id: string): string;
  begin
    Result := assets.Values[Id];
  end;

  function AssetStart(const Id: string): Double;
  begin
    Result := NumDef(astart.Values[Id], 0, DotFS);
  end;

  { clip trên spine: asset-clip (ref) · clip / ref-clip chứa video / asset-clip (ref) }
  function ClipRef(N: TDOMNode): string;
  var
    c: TDOMNode;
  begin
    Result := Attr(N, 'ref');
    if (Result <> '') and (N.NodeName <> 'ref-clip') then
      Exit;
    Result := '';
    c := N.FirstChild;
    while (c <> nil) and (Result = '') do
    begin
      if (c.NodeName = 'video') or (c.NodeName = 'asset-clip') then
        Result := Attr(c, 'ref');
      c := c.NextSibling;
    end;
  end;

begin
  Result := False;
  assets := TStringList.Create;
  astart := TStringList.Create;
  try
    res := FindDeep(Doc.DocumentElement, 'resources');
    n := nil;
    if res <> nil then
      n := res.FirstChild;
    while n <> nil do
    begin
      if n.NodeName = 'asset' then
      begin
        src := Attr(n, 'src');
        mr := Child(n, 'media-rep');
        if (src = '') and (mr <> nil) then
          src := Attr(mr, 'src');
        assets.Values[Attr(n, 'id')] := src;
        astart.Values[Attr(n, 'id')] := FloatToStr(FcpTime(Attr(n, 'start')), DotFS);
      end;
      n := n.NextSibling;
    end;
    spine := FindDeep(FindDeep(Doc.DocumentElement, 'sequence'), 'spine');
    if spine = nil then
      Exit;
    pendingTrans := '';
    pendingDur := 0;
    it := spine.FirstChild;
    while it <> nil do
    begin
      if it.NodeName = 'transition' then
      begin
        pendingTrans := TransName(Attr(it, 'name'));
        pendingDur := Max(0.1, FcpTime(Attr(it, 'duration')));
      end
      else if (it.NodeName = 'asset-clip') or (it.NodeName = 'clip') or (it.NodeName = 'video') or (it.NodeName = 'ref-clip') then
      begin
        ref := ClipRef(it);
        pOff := FcpTime(Attr(it, 'offset'));
        pStart := FcpTime(Attr(it, 'start'));
        dur := FcpTime(Attr(it, 'duration'));
        src := AssetSrc(ref);
        if src <> '' then
        begin
          src := Resolve(src, BaseDir, Missing);
          st := pStart - AssetStart(ref);
          sp := 1;
          AddMainClip(P, src, st, st + dur, sp);
          if pendingTrans <> '' then
          begin
            P.Clips[High(P.Clips)].Trans := pendingTrans;
            P.Clips[High(P.Clips)].TransDur := pendingDur;
          end;
        end;
        pendingTrans := '';
        // clip nối (lane): hình → lớp phủ, tiếng → track âm thanh, title → chữ
        sub := it.FirstChild;
        while sub <> nil do
        begin
          if Attr(sub, 'lane') <> '' then
          begin
            off := pOff + FcpTime(Attr(sub, 'offset')) - pStart;
            dur := FcpTime(Attr(sub, 'duration'));
            if sub.NodeName = 'title' then
            begin
              ts := FindDeep(sub, 'text');
              txt := '';
              if ts <> nil then
                txt := Trim(string(ts.TextContent));
              if txt <> '' then
                AddText(P.Texts, txt, off, off + dur, tpBottom);
            end
            else
            begin
              ref := ClipRef(sub);
              src := AssetSrc(ref);
              if src <> '' then
              begin
                src := Resolve(src, BaseDir, Missing);
                st := FcpTime(Attr(sub, 'start')) - AssetStart(ref);
                if (StrToIntDef(Attr(sub, 'lane'), 1) < 0) or IsAudioFile(src) then
                  AddTrackAudio(P, src, off, st, st + dur)
                else
                  AddOver(P, src, off, off + dur, st);
              end;
            end;
          end;
          sub := sub.NextSibling;
        end;
      end;
      it := it.NextSibling;
    end;
  finally
    astart.Free;
    assets.Free;
  end;
  Notes := 'FCPXML';   {noi18n}
  Result := Length(P.Clips) > 0;
end;

{ XML có khai báo thực thể (<!ENTITY …>): đọc được file trên máy vào đường dẫn clip (XXE) hoặc nổ bộ nhớ – project thật
  của các phần mềm dựng không dùng → từ chối }
function XmlHasEntities(const FN: string): Boolean;
var
  fs: TFileStream;
  buf: string;
  n: Integer;
begin
  Result := False;
  fs := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    n := Min(fs.Size, 1 shl 20);   // DTD luôn ở đầu file
    SetLength(buf, n);
    if n > 0 then
      fs.ReadBuffer(buf[1], n);
  finally
    fs.Free;
  end;
  buf := UpperCase(buf);
  Result := (Pos('<!ENTITY', buf) > 0) or (Pos('SYSTEM "', buf) > 0) and (Pos('<!DOCTYPE', buf) > 0);
end;

function ImportXmlFile(const FN, BaseDir: string; var P: TVidProject; var Missing, Notes, Err: string): Boolean;
var
  doc: TXMLDocument;
begin
  Result := False;
  doc := nil;
  try
    try
      if XmlHasEntities(FN) then
      begin
        Err := 'XML: entities not allowed';   {noi18n}
        Exit;
      end;
      ReadXMLFile(doc, FN);
    except
      on E: Exception do
      begin
        Err := 'XML: ' + E.Message;   {noi18n}
        Exit;
      end;
    end;
    if doc.DocumentElement = nil then
      Exit;
    if doc.DocumentElement.NodeName = 'xmeml' then
      Result := ImportXmeml(doc, BaseDir, P, Missing, Notes)
    else if doc.DocumentElement.NodeName = 'fcpxml' then
      Result := ImportFcpxml(doc, BaseDir, P, Missing, Notes)
    else
      Err := 'XML: <' + string(doc.DocumentElement.NodeName) + '>';   {noi18n}
  finally
    doc.Free;
  end;
end;

{ ───────── OpenTimelineIO ───────── }

function RTime(O: TJSONData): Double;
var
  r: Double;
begin
  Result := 0;
  if not (O is TJSONObject) then
    Exit;
  r := TJSONObject(O).Get('rate', 1.0);
  Result := TJSONObject(O).Get('value', 0.0) / Max(0.001, r);
end;

function OtioUrl(C: TJSONObject): string;
var
  mr, refs: TJSONData;
  key: string;
begin
  Result := '';
  mr := C.Find('media_reference');
  refs := C.Find('media_references');
  if (refs is TJSONObject) then
  begin
    key := C.Get('active_media_reference_key', 'DEFAULT_MEDIA');
    mr := TJSONObject(refs).Find(key);
  end;
  if mr is TJSONObject then
    Result := TJSONObject(mr).Get('target_url', '');
end;

function ImportOtio(const FN, BaseDir: string; var P: TVidProject; var Missing, Notes, Err: string): Boolean;
var
  sl: TStringList;
  js: TJSONData;
  tracks, ch, items: TJSONArray;
  tr, it, sr: TJSONObject;
  i, j, vi: Integer;
  kind, schema, src, pendingTrans: string;
  t, st, dur, pendingDur: Double;
  trk: TJSONData;
begin
  Result := False;
  sl := TStringList.Create;
  js := nil;
  try
    try
      sl.LoadFromFile(FN);
      js := GetJSON(sl.Text);
    except
      on E: Exception do
      begin
        Err := E.Message;
        Exit;
      end;
    end;
    if not (js is TJSONObject) then
      Exit;
    trk := TJSONObject(js).Find('tracks');
    ch := nil;
    if trk is TJSONObject then
      ch := TJSONObject(trk).Find('children', jtArray) as TJSONArray;
    if ch = nil then
    begin
      Err := 'OTIO: tracks';   {noi18n}
      Exit;
    end;
    tracks := ch;
    vi := 0;
    for i := 0 to tracks.Count - 1 do
    begin
      if not (tracks.Items[i] is TJSONObject) then
        Continue;
      tr := tracks.Objects[i];
      kind := tr.Get('kind', 'Video');
      items := tr.Find('children', jtArray) as TJSONArray;
      if items = nil then
        Continue;
      t := 0;
      pendingTrans := '';
      pendingDur := 0;
      for j := 0 to items.Count - 1 do
      begin
        if not (items.Items[j] is TJSONObject) then
          Continue;
        it := items.Objects[j];
        schema := it.Get('OTIO_SCHEMA', '');
        sr := nil;
        if it.Find('source_range') is TJSONObject then
          sr := TJSONObject(it.Find('source_range'));
        st := 0;
        dur := 0;
        if sr <> nil then
        begin
          st := RTime(sr.Find('start_time'));
          dur := RTime(sr.Find('duration'));
        end;
        if AnsiStartsText('Transition', schema) then
        begin
          pendingTrans := TransName(it.Get('transition_type', 'dissolve'));
          pendingDur := Max(0.1, RTime(it.Find('in_offset')) + RTime(it.Find('out_offset')));
        end
        else if AnsiStartsText('Gap', schema) then
          t := t + dur
        else if AnsiStartsText('Clip', schema) then
        begin
          src := OtioUrl(it);
          if src <> '' then
          begin
            src := Resolve(src, BaseDir, Missing);
            if SameText(kind, 'Audio') then
            begin
              if not IsLinkedAudio(P, src, t) then
                AddTrackAudio(P, src, t, st, st + dur);
            end
            else if vi = 0 then
            begin
              AddMainClip(P, src, st, st + dur, 1);
              if pendingTrans <> '' then
              begin
                P.Clips[High(P.Clips)].Trans := pendingTrans;
                P.Clips[High(P.Clips)].TransDur := pendingDur;
              end;
            end
            else
              AddOver(P, src, t, t + dur, st);
          end;
          pendingTrans := '';
          t := t + dur;
        end;
      end;
      if not SameText(kind, 'Audio') then
        Inc(vi);
    end;
  finally
    js.Free;
    sl.Free;
  end;
  Notes := 'OTIO';   {noi18n}
  Result := Length(P.Clips) > 0;
end;

{ ───────── CapCut (draft_content.json) ───────── }

function CapText(const Content: string): string;
var
  js: TJSONData;
  a, b: Integer;
begin
  Result := '';
  // bản mới: content là chuỗi JSON {"text": "...", "styles": [...]}
  try
    js := GetJSON(Content);
    try
      if js is TJSONObject then
        Result := TJSONObject(js).Get('text', '');
    finally
      js.Free;
    end;
  except
    Result := '';
  end;
  if Result <> '' then
    Exit;
  // bản cũ: <font ...>[chữ]</font>
  a := Pos('[', Content);
  b := RPos(']', Content);
  if (a > 0) and (b > a) then
    Result := Copy(Content, a + 1, b - a - 1)
  else
    Result := Content;
end;

function ImportCapCut(const FN, BaseDir: string; var P: TVidProject; var Missing, Notes, Err: string): Boolean;
var
  sl: TStringList;
  js: TJSONData;
  root, mats, seg, tr, cl, tf, sc: TJSONObject;
  tracks, segs, refs: TJSONArray;
  paths, kinds, texts, trans, transDur: TStringList;
  i, j, k, vi: Integer;
  ttype, id, src, tid: string;
  st, dur, at, sp, x, y, w: Double;
  isMain: Boolean;

  procedure LoadMats(const Key: string; Dest: TStringList; const Field: string);
  var
    q: Integer;
    a: TJSONArray;
  begin
    a := mats.Find(Key, jtArray) as TJSONArray;
    if a = nil then
      Exit;
    for q := 0 to a.Count - 1 do
      if a.Items[q] is TJSONObject then
        Dest.Values[a.Objects[q].Get('id', '')] := a.Objects[q].Get(Field, '');
  end;

  function FixPath(const S: string): string;
  var
    p: Integer;
  begin
    Result := S;
    // "##_draftpath_placeholder_<UUID>_##/x.mp4" → thư mục draft
    if AnsiStartsText('##_draftpath_placeholder', Result) then
    begin
      p := Pos('_##', Result);
      Result := BaseDir + Copy(Result, p + 4, MaxInt);
    end;
  end;

begin
  Result := False;
  sl := TStringList.Create;
  paths := TStringList.Create;
  kinds := TStringList.Create;
  texts := TStringList.Create;
  trans := TStringList.Create;
  transDur := TStringList.Create;
  js := nil;
  try
    try
      sl.LoadFromFile(FN);
      js := GetJSON(sl.Text);
    except
      Err := 'CapCut';   {noi18n}
      Exit;
    end;
    if not (js is TJSONObject) then
      Exit;
    root := TJSONObject(js);
    mats := nil;
    if root.Find('materials') is TJSONObject then
      mats := TJSONObject(root.Find('materials'));
    tracks := root.Find('tracks', jtArray) as TJSONArray;
    if (mats = nil) or (tracks = nil) then
    begin
      Err := 'CapCut';   {noi18n}
      Exit;
    end;
    LoadMats('videos', paths, 'path');
    LoadMats('videos', kinds, 'type');
    LoadMats('audios', paths, 'path');
    LoadMats('texts', texts, 'content');
    LoadMats('transitions', trans, 'name');
    LoadMats('transitions', transDur, 'duration');   // micro giây
    vi := 0;
    for i := 0 to tracks.Count - 1 do
    begin
      if not (tracks.Items[i] is TJSONObject) then
        Continue;
      tr := tracks.Objects[i];
      ttype := tr.Get('type', '');
      segs := tr.Find('segments', jtArray) as TJSONArray;
      if segs = nil then
        Continue;
      isMain := (ttype = 'video') and (vi = 0);
      for j := 0 to segs.Count - 1 do
      begin
        if not (segs.Items[j] is TJSONObject) then
          Continue;
        seg := segs.Objects[j];
        id := seg.Get('material_id', '');
        st := 0;
        dur := 0;
        at := 0;
        if seg.Find('source_timerange') is TJSONObject then
        begin
          st := TJSONObject(seg.Find('source_timerange')).Get('start', 0.0) / 1e6;
          dur := TJSONObject(seg.Find('source_timerange')).Get('duration', 0.0) / 1e6;
        end;
        if seg.Find('target_timerange') is TJSONObject then
        begin
          at := TJSONObject(seg.Find('target_timerange')).Get('start', 0.0) / 1e6;
          if dur <= 0 then
            dur := TJSONObject(seg.Find('target_timerange')).Get('duration', 0.0) / 1e6;
        end;
        sp := seg.Get('speed', 1.0);
        if ttype = 'text' then
        begin
          if texts.IndexOfName(id) >= 0 then
            AddText(P.Texts, CapText(texts.Values[id]), at,
              at + TJSONObject(seg.Find('target_timerange')).Get('duration', 0.0) / 1e6, tpBottom);
          Continue;
        end;
        src := paths.Values[id];
        if src = '' then
          Continue;
        src := Resolve(FixPath(src), BaseDir, Missing);
        if ttype = 'audio' then
          AddTrackAudio(P, src, at, st, st + dur)
        else if ttype = 'video' then
        begin
          if isMain then
          begin
            if kinds.Values[id] = 'photo' then
              AddMainClip(P, src, 0, dur, 1)
            else
              AddMainClip(P, src, st, st + dur, sp);
            P.Clips[High(P.Clips)].Vol := EnsureRange(seg.Get('volume', 1.0), 0, 2);
            // chuyển cảnh gắn ở đoạn trước → áp vào đoạn này
            if (j > 0) and (segs.Items[j - 1] is TJSONObject) then
            begin
              refs := segs.Objects[j - 1].Find('extra_material_refs', jtArray) as TJSONArray;
              if refs <> nil then
                for k := 0 to refs.Count - 1 do
                begin
                  tid := refs.Strings[k];
                  if trans.IndexOfName(tid) >= 0 then
                  begin
                    P.Clips[High(P.Clips)].Trans := TransName(trans.Values[tid]);
                    P.Clips[High(P.Clips)].TransDur := Max(0.1, NumDef(transDur.Values[tid], 500000, DotFS) / 1e6);
                  end;
                end;
            end;
          end
          else
          begin
            // track phụ → lớp phủ: vị trí / cỡ từ clip.transform, clip.scale (-1..1, 1 = vừa khung)
            AddOver(P, src, at, at + dur, st);
            cl := nil;
            if seg.Find('clip') is TJSONObject then
              cl := TJSONObject(seg.Find('clip'));
            if cl <> nil then
            begin
              x := 0;
              y := 0;
              w := 1;
              if cl.Find('transform') is TJSONObject then
              begin
                tf := TJSONObject(cl.Find('transform'));
                x := tf.Get('x', 0.0);
                y := tf.Get('y', 0.0);
              end;
              if cl.Find('scale') is TJSONObject then
              begin
                sc := TJSONObject(cl.Find('scale'));
                w := sc.Get('x', 1.0);
              end;
              P.Overlays[High(P.Overlays)].X := EnsureRange(0.5 + x / 2, 0, 1);
              P.Overlays[High(P.Overlays)].Y := EnsureRange(0.5 - y / 2, 0, 1);
              P.Overlays[High(P.Overlays)].W := EnsureRange(w, 0.05, 1);
            end;
          end;
        end;
      end;
      if ttype = 'video' then
        Inc(vi);
    end;
  finally
    js.Free;
    transDur.Free;
    trans.Free;
    texts.Free;
    kinds.Free;
    paths.Free;
    sl.Free;
  end;
  Notes := 'CapCut';   {noi18n}
  Result := Length(P.Clips) > 0;
end;

{ ───────── chọn bộ đọc ───────── }

function IsImportable(const FN: string): Boolean;
var
  e, nm: string;
begin
  e := LowerCase(ExtractFileExt(FN));
  nm := LowerCase(ExtractFileName(FN));
  Result := (e = '.edl') or (e = '.xml') or (e = '.fcpxml') or (e = '.fcpxmld') or (e = '.otio') or
    (nm = 'draft_content.json') or (nm = 'draft_info.json');   {noi18n}
end;

function ImportProject0(const FN: string; EdlFps: Double; out P: TVidProject; out Missing, Notes, Err: string): Boolean;
var
  e, nm, dir, f: string;
begin
  P := NewProject;
  Missing := '';
  Notes := '';
  Err := '';
  e := LowerCase(ExtractFileExt(FN));
  nm := LowerCase(ExtractFileName(FN));
  dir := IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(FN)));
  if e = '.edl' then
    Result := ImportEdl(FN, EdlFps, P, Missing)
  else if e = '.fcpxmld' then
  begin
    // gói Final Cut: thư mục chứa Info.fcpxml
    f := IncludeTrailingPathDelimiter(FN) + 'Info.fcpxml';
    Result := FileExists(f) and ImportXmlFile(f, dir, P, Missing, Notes, Err);
  end
  else if (e = '.xml') or (e = '.fcpxml') then
    Result := ImportXmlFile(FN, dir, P, Missing, Notes, Err)
  else if e = '.otio' then
    Result := ImportOtio(FN, dir, P, Missing, Notes, Err)
  else if (nm = 'draft_content.json') or (nm = 'draft_info.json') then   {noi18n}
    Result := ImportCapCut(FN, dir, P, Missing, Notes, Err)
  else
    Result := False;
end;

function ImportProject(const FN: string; EdlFps: Double; out P: TVidProject; out Missing, Notes, Err: string): Boolean;
begin
  // file project lạ / hỏng: mọi ngoại lệ (JSON sai kiểu, nút thiếu…) thành lỗi đọc, không làm đổ app / CLI
  try
    Result := ImportProject0(FN, EdlFps, P, Missing, Notes, Err);
  except
    on E: Exception do
    begin
      P := NewProject;
      Err := E.ClassName + ': ' + E.Message;
      Result := False;
    end;
  end;
end;

end.
