# tMediaKit user guide

tMediaKit puts four tools in one window: **tVid** video editing, **tKar** karaoke making, **tAud** audio editing,
**tPix** image viewing & editing. Everything runs on your computer; your videos, music and images are never uploaded.

> Preview release. Bugs and requests: tinsoftware89@gmail.com

## 1. Install

- **Windows 10 / 11 (64-bit):** download `tMediaKit-win64.zip` from
  [Releases](https://github.com/tinsoftware/tMediaKit-releases/releases/latest), unzip, run `tMediaKit.exe`. No installer.
  SmartScreen may warn because the file is not signed yet: *More info* → *Run anyway*.
- **Linux (x86_64):** download `tMediaKit-linux-x86_64.tar.gz`, unzip, install `libgtk2.0-0` and `ffmpeg`
  (`sudo apt install libgtk2.0-0 ffmpeg`), run `./tMediaKit`.
- **First use:** the app asks to download **ffmpeg** (about 130 MB, once). Speech recognition features (karaoke auto-sync,
  auto subtitles) also ask to download **whisper.cpp** and a recognition model (about 470 MB, once).
- **Portable:** create an empty `portable.txt` next to `tMediaKit.exe` → data is kept in the `data\` folder beside it.

## 2. Home screen

Click one of the four cards, or **drop files / folders** into the window – the right mode opens:
- video / projects → tVid, karaoke lyrics / MIDI / `.tmkk` projects → tKar, audio → tAud, images → tPix;
- if the mode you are in can use the dropped files, it **stays**: in tVid, music becomes an **audio track** and `.srt` becomes
  **subtitles**; in tKar, dropping music and lyrics together loads both;
- mixed files: the mode that fits most of them opens (projects win) and skipped files are listed;
- unknown extensions: ffmpeg is asked – video opens in tVid, audio-only in tAud.

**Home** (or Esc) goes back; each mode keeps its work while you switch.

- Inside a mode the **header** shows which mode is open (e.g. *tVid · Edit video*) with buttons to jump straight to tVid,
  tKar, tAud or tPix – or press **Ctrl+1 … Ctrl+4**. Switching never loses your work.
- The home screen lists **Recent** files and projects opened or saved in each mode – click one to reopen it in the right
  mode; **Clear list** empties it.

In a narrow window or with large text, less used buttons show only their icon – hover to see the name.

**Header:** click the **tMediaKit logo / name** (top left) to open About. On the right: **version button** · **Language** (VI / EN) ·
**Text size** (Aa, 90 – 175 %) · **Guide** (F1) · **About** · **Settings** (Ctrl+,).

The **version button** is always shown; its color tells the update status:

| Color | Meaning | Click |
|---|---|---|
| Green · `0.4.3` | you have the latest version | opens About |
| Orange · *Version 0.4.4 available* / *Restart to update* | a new version / downloaded and waiting for a restart | see what is new, update / restart |
| Red · *0.4.1 · outdated* | a newer version has been out for 30+ days, or you are 2+ versions behind | update |
| Dark · `0.4.3` | not checked yet (offline, auto-check off) | check now |

**Settings** pages:
- **General:** language, text size, app suggestions in the status bar, data folder, clear temporary files;
- **Tools:** status of ffmpeg, whisper.cpp, FluidSynth, Demucs;
- **Linked apps:** open / install other tinsoftware apps (tFolderAudit, tNetKit, tVideoAuto, tCleanKit). Other apps open
  tMediaKit with `tMediaKit "<file>"` (right mode chosen automatically) or `tMediaKit --mode tvid|tkar|taud|tpix`;
  When installing another app you choose the **install folder** (suggested next to your other tinsoftware apps; installed straight
  into the folder, no extra sub-folder). Installed apps have a **Move…** button to relocate them (settings kept, shortcuts fixed).
- **License & updates:** activate Pro (TMK-… key or tKit suite key TKS-…), automatic update check, clean old versions. **Install
  folder** shows where tMediaKit lives, with **Open folder** and **Move…**: the whole install folder (settings, license, portable data)
  is copied to the new place, the app reopens there and the old folder is deleted; Desktop / Start menu shortcuts are fixed.

## 3. tPix – view & edit images

| Task | How |
|---|---|
| View | Open or drag in an image. ← → (Page Up / Page Down, Space) move through the folder |
| Rotate, flip | Right panel, or **R** (rotate right), **Shift+R** (rotate left) |
| Crop to ratio | 1:1, 4:3, 3:2, 16:9, 9:16, 4:5 – centered |
| Color | Brightness, Contrast, Saturation, **Color temperature** (cool – warm) sliders |
| Sharpness | Right to sharpen, left to blur |
| Color filter | Black & white, Sepia, Vintage, Strong contrast, Cross process, Lighter, Negative |
| Vignette, border | **Vignette**; thin / thick **White border** (relative to the long edge) |
| Resize | Long edge 3840 … 800 px |
| Save | **Save a copy** (Ctrl+S; JPG / PNG / WebP / AVIF / BMP) or **Overwrite** the original |
| Batch | **Batch…** → folder → format. The current edits apply to every image; output goes to a `tMediaKit` subfolder |

## 4. tAud – edit audio

1. **Open** an audio or video file.
2. **Drag** on the waveform to select; Shift+click extends. **Scroll** to zoom.
3. **Space** plays / stops the selection (or from the cursor).
4. Selection commands: **Cut** (Delete), **Keep selection**, **Silence**, **Fade in / out**, **Volume…** (±dB).
   Whole-file commands: **Normalize loudness** (-16 LUFS), **Reduce noise**, **Speed…** (pitch kept), **Change pitch…**
   (semitones, speed kept), **Reverse**.
   **More effects** (on the selection if there is one, otherwise the whole file): **Bass boost**, **Treble boost**, **Echo**,
   **Room** (light reverb), **Compressor**, **Voice filter** (cut rumble and hiss), **Remove vocals** (stereo); **Trim silence at
   start and end**; **Insert silence** and **Mix in a file** at the cursor (click the waveform to place it); **Append a file**.
5. **Ctrl+Z** undo (30 steps), **Ctrl+Y** redo. **Save as…** (Ctrl+S): MP3, M4A, FLAC, WAV, OGG, OPUS. **Batch…** converts a whole folder.

## 5. tKar – make karaoke

1. **Open music.**
2. **Lyrics:** paste on the left, **one line per sung line**; or **Open lyrics**: `.txt`, `.lrc` (incl. enhanced), `.srt`,
   `.ass` / `.ssa` (Aegisub, word timing kept), `.ksc` (Kara Title Maker / Sayatoo, experimental), `.kar` / `.mid` (MIDI lyrics,
   RIFF-wrapped files too – if the MIDI has no audio the app offers to render it with FluidSynth, a one-time ~35 MB download),
   `.kfn` (KaraFun: lyrics with syllable timing, music and background from the package; **encrypted** KFN files are not opened –
   the app does not break encryption), `.kbp` (Karaoke Builder Studio) and UltraStar `.txt`. Lyrics written in the legacy
   Vietnamese **TCVN3, VNI or Windows-1258** encodings are detected and converted to Unicode (KaraFun files made from VNI lyrics
   too), and KAR files that store **one letter per event** are joined back into words. **CD+G / MP3+G** (`.cdg` + same-name audio, or a
   `.zip`) is pre-rendered graphics with no text lyrics – the app converts it straight to a 1920 × 1080 MP4.
   **Duets:** start a line with `[Male]`, `[Female]` or `[Duet]` (Vietnamese `[Nam]`, `[Nữ]`, `[Song ca]` also work); `[Chung]`
   returns to the normal colour.
3. **Sync:** **Auto-sync lyrics** (whisper.cpp listens and matches each word), or **Sync with Space** – press Space as each
   line starts (tick **Sync each word with Space** to tap every word), Esc to stop. Click a line to open the **word editor**:
   waveform plus one block per word – **drag block edges** to fix timing, double-click a word to listen, scroll to zoom;
   **Play line**, **Play slow ×0.75** and **Loop line** help you check. **0.1 s earlier / later** shifts everything.
4. **Options:** Vocals – keep / **Remove vocals (filter)** / **AI vocal separation (Demucs**, `pip install demucs`); Key ±6;
   Speed ×0.8 – ×1.2; **Countdown** dots; Title / Artist. **Text style & background:** text size (small / medium / large /
   extra large), sung-text colour (yellow, orange, green, cyan, pink, red), background image or looping video / dark colour.
   Saved in the `.tmkk` project and used by **Save lyrics** (ASS) too.
5. **Preview** 20 seconds, then **Export MP4** (1920 × 1080, two alternating lines, word-by-word colour fill), or
   **Export backing track** (MP3 / M4A / WAV / FLAC).
6. **Save lyrics** as ASS (Aegisub), enhanced LRC or plain text.
7. **Save project (Ctrl+S)** as `.tmkk`; **Batch export…** renders every `.tmkk` project in a folder.

## 6. tVid – edit video

1. **Add clip** (multi-select) or drop videos / images (images last 4 seconds).
2. **Timeline** rows: clips · overlays · text · subtitles · audio (the thin pink strip at the bottom is background music).
   - Click to move the playhead and select an item; the preview shows the frame there.
   - **Drag clip edges** to trim (images: change duration). **Drag** text, overlays, audio to move them; drag edges to resize.
   - ← → move 1 s (Shift: 0.1 s), Home to start, scroll to zoom.
3. **Top option row** (whole project): **Frame** 16:9 / 9:16 / 1:1 / 4:5, **Blurred fill**, **Quality** 720p – 4K, **FPS**
   24 – 60, **Music** level, **Fade music**, **Duck music under speech**.
4. **Bottom option row** follows the selection:
   - **clip:** speed, volume, **transition in** (fade, dissolve, through black / white, slide, wipe, circle…) and its length,
     **brightness**, **contrast**, **saturation**, **rotate**, **flip**, **slow zoom** (images);
   - **text:** position, size, colour, **text background**, animation (fade, pop). Double-click to edit the words;
   - **overlay:** position (corners, centre), size 10 – 100 %;
   - **audio:** volume, fade in / out.
5. **Split (S)**, **Delete**, **Move clip left / right**, **Duplicate clip** (Ctrl+D). **Undo** (Ctrl+Z) / **Redo** (Ctrl+Y)
   any timeline or option change. **Save frame** at the playhead as a PNG / JPG image (source resolution, colour / rotation / flip applied).
6. **Text:** move the playhead → **Text** → content and seconds.
7. **Overlay:** logo / image (top right, until the end) or a small video (picture-in-picture, bottom right).
8. **Audio:** voice-over or sound effects at the playhead. Dropping music into tVid also adds it here.
9. **Auto subtitles:** speech recognition over the whole video; double-click to edit lines. Drop an `.srt` to add ready subtitles.
10. **Music:** pick a file; it loops if shorter than the video.
11. **Preview** renders 8 seconds from the playhead with everything applied. Space plays the source clip quickly.
12. **Export:** choose **MP4** (video), **GIF** (animated, no sound) or **MP3** (audio only). **Export with GPU (NVIDIA)** speeds
    up MP4; it falls back to CPU if it fails.
13. **Save project** (`.tmkv`, Ctrl+S).
14. **Import project** from other editors:

    | Editor | Export as | Imported |
    |---|---|---|
    | Premiere Pro, DaVinci Resolve, Final Cut 7 | **FCP 7 XML** (`.xml`) | clips, speed, transitions, upper tracks → overlays, separate audio, titles |
    | Final Cut Pro, DaVinci Resolve | **FCPXML** (`.fcpxml`, `.fcpxmld` bundle) | clips, transitions, connected clips → overlays / audio, titles |
    | DaVinci, Kdenlive, Shotcut… | **OpenTimelineIO** (`.otio`) | clips, gaps, transitions, audio tracks |
    | CapCut | `draft_content.json` in the project folder | clips, transitions, upper tracks → overlays, audio, text |
    | Premiere, DaVinci, Vegas | **EDL** (`.edl`) | cuts of the video track |

    Premiere `.prproj` files are a private format that changes between versions – in Premiere select the sequence ›
    **File › Export › Final Cut Pro XML…** and import the `.xml`. Vegas Pro `.veg` files are an undocumented binary format –
    in Vegas use **File › Export › Final Cut Pro 7 / DaVinci Resolve (\*.xml)** and import the `.xml`.

    Put the source media next to the project file if paths differ. Colour effects, keyframes and masks are not carried over.
    Newer CapCut versions encrypt projects – export XML instead.

## 7. Command line

```
tMediaKit-cli --help
tMediaKit-cli --detect <file> [file…]
tMediaKit-cli --kar-convert <lyrics> <out.ass|lrc>
tMediaKit-cli --kar-project <lyrics> <music> <song.tmkk>
tMediaKit-cli --kar-render <song.tmkk|song.cdg|song.zip> <out.mp4|mp3|m4a|wav>
tMediaKit-cli --vid-import <project.xml|fcpxml|otio|edl|draft_content.json> <out.tmkv>
tMediaKit-cli --vid-render <project> <out.mp4|gif|mp3>
tMediaKit-cli --vid-args <project.tmkv|edl> <out.mp4>
tMediaKit-cli --capabilities                       # what tMediaKit accepts from other tKit apps (JSON)
tMediaKit-cli --find-app <tfa|tnk|tva|tck|tmk>     # find another tKit app on this computer (exit 1 = not installed)
```

Only use videos, music, lyrics and images you own or have permission to use.
