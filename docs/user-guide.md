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
- **Data folder:** Data (settings, downloaded tools, models) is stored in a `data` folder next to `tMediaKit.exe` when that folder is writable (portable – move the folder and your data moves with it); when installed in Program Files or another read-only folder it goes to `%APPDATA%\tinsoftware\tMediaKit` (Linux: `~/.config/tinsoftware/tMediaKit`). Computers that used an earlier version keep their existing folder (`%LOCALAPPDATA%\tMediaKit`), so nothing is lost. Create `portable.txt` next to the exe to always use the `data` folder beside it. To see the folder in use: About or `tMediaKit-cli --data-dir`.
- **Safe tool downloads:** Every tool the app downloads (ffmpeg, whisper.cpp, speech-recognition models, FluidSynth, soundfont) is checked against the SHA-256 published by its source; a file that doesn't match is deleted at once and the app asks you to download again. Sources that publish no checksum (macOS ffmpeg from evermeet.cx) are still fetched over HTTPS. Each download is recorded in `tools-download.log` in the data folder. An interrupted model download resumes next time; a corrupt partial file is deleted and downloaded from scratch.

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
**Text size** (Aa, 90 – 175 %) · **Guide** (F1) · **About** · **Settings** (Ctrl+,). Language / text size changes **apply instantly**, no restart – your project (even unsaved, with its undo history) and running jobs (video, karaoke, audio export, batch images…) are kept.

The **version button** is always shown; its color tells the update status:

| Color | Meaning | Click |
|---|---|---|
| Green · `0.4.3` | you have the latest version | opens About |
| Orange · *Version 0.4.4 available* / *Restart to update* | a new version / downloaded and waiting for a restart | see what is new, update / restart |
| Red · *0.4.1 · outdated* | a newer version has been out for 30+ days, or you are 2+ versions behind | update |
| Dark · `0.4.3` | not checked yet (offline, auto-check off) | check now |

**Settings** pages:
- **General:** language, text size (applied instantly – Settings reopens in the new language / size), app suggestions in the status bar, data folder, clear temporary files;
- **Tools:** status of ffmpeg, whisper.cpp, FluidSynth, Demucs;
- **Linked apps:** open / install other tinsoftware apps (tFolderAudit, tNetKit, tVideoAuto, tCleanKit, tDesKit, tCamKit). Other apps open
  tMediaKit with `tMediaKit "<file>"` (right mode chosen automatically) or `tMediaKit --mode tvid|tkar|taud|tpix`;
  When installing another app you choose the **install folder** (suggested next to your other tinsoftware apps; installed straight
  into the folder, no extra sub-folder). Installed apps have a **Move…** button to relocate them (settings kept, shortcuts fixed). The
  page ends with the **Browser – tKit tinsoftware extension** block (see section 7).
- **License & updates:** activate Pro (TMK-… key or tKit suite key TKS-…), automatic update check, clean old versions. **Install
  folder** shows where tMediaKit lives, with **Open folder** and **Move…**: the whole install folder (settings, license, portable data)
  is copied to the new place, the app reopens there and the old folder is deleted; Desktop / Start menu shortcuts, the right-click
  menu, AI assistant configs and browsers connected to the tKit extension are fixed.
- **AI assistant (MCP):** **Add to every AI assistant on this computer** button (see section 7).
- **Right-click menu:** turn the Explorer right-click menu and each of its commands on / off (Windows – see section 7).

Every dialog closes with **Esc**. A running job (export, speech recognition, vocal separation, tool download) can be stopped with
the **Stop** button in the mode's status bar – the unfinished output file is deleted and a batch stops at the current file.
**F1** opens the guide section of the mode you are in.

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
| Save | **Save a copy** (Ctrl+S; JPG / PNG / WebP / AVIF / BMP) or **Overwrite** the original (JPG, PNG, WebP, BMP, AVIF only – use Save a copy for animated GIF, HEIC, RAW; EXIF info may not be kept) |
| Batch | **Batch…** → folder → format. The current edits apply to every image; output goes to a `tMediaKit` subfolder |

## 4. tAud – edit audio

1. **Open** an audio or video file.
2. **Drag** on the waveform to select; Shift+click extends. **Scroll** to zoom.
3. **Space** plays / stops the selection (or from the cursor).
4. Selection commands: **Cut** (Delete), **Keep selection**, **Silence**, **Fade in / out**, **Volume…** (±dB).
   Whole-file commands: **Normalize loudness** (pick a platform – see below), **Reduce noise**, **Clean up voice (AI)**, **Speed…** (pitch kept), **Change pitch…**
   (semitones, speed kept), **Reverse**.
   **More effects** (on the selection if there is one, otherwise the whole file): **Bass boost**, **Treble boost**, **Echo**,
   **Room** (light reverb), **Compressor**, **Voice filter** (cut rumble and hiss), **Remove vocals** (stereo); **Trim silence at
   start and end**; **Insert silence** and **Mix in a file** at the cursor (click the waveform to place it); **Append a file**.
5. **Ctrl+Z** undo (30 steps), **Ctrl+Y** redo. **Save as…** (Ctrl+S): MP3, M4A, FLAC, WAV, OGG, OPUS. **Batch…** converts a whole folder.

- **Normalize loudness by platform:** click Normalize loudness and pick YouTube / Spotify / TikTok (−14 LUFS), Apple Music / Podcast (−16 LUFS) or Broadcast / TV EBU R128 (−23 LUFS); true peak ceiling −1 dBTP. tAud measures twice and applies linear gain (no squashing); the status bar shows before / after, e.g. "Before: −19.2 LUFS · peak −0.3 dBTP → After: −14.0 LUFS". With a selection only that part is normalized; the last choice is remembered. Batch (Pro): pick the format and loudness target in one dialog.
- **Split tracks… › Split by silence…:** set the silence threshold (−60…−30 dB, default −40), minimum silence (0.5–5 s), shortest track → FIND SPLIT POINTS. Split points show as numbered orange lines on the waveform; untick a track to merge it into the previous one. Pick format, output folder (default "<file name> – tracks"), name pattern `{nn} - {name}` → EXPORT; a .cue file is written too.
- **Split tracks… › Split by .cue file…:** open an album .cue (one big audio file) – reads TRACK, INDEX 01, TITLE, PERFORMER, splits straight from the original and tags title, artist, album. Never overwrites the .cue you opened (the new .cue gets " (2)") and refuses when a track name equals the source audio.
- **Clean up voice (AI):** removes background noise (fans, AC, room noise) while keeping speech (RNNoise); the first time a 0.3 MB model (BSD open source) is downloaded. Made for speech, not music.

## 5. tKar – make karaoke

1. **Open music.**
2. **Lyrics:** paste on the left, **one line per sung line**; or **Open lyrics**: `.txt`, `.lrc` (incl. enhanced, compressed multi-timestamp lines and `[offset:]`), `.srt` (end times kept, `<i>` tags removed),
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
   **Play line**, **Play slow ×0.75** and **Loop line** help you check. **0.1 s earlier / later** shifts the timing – with the first line (or nothing) selected the whole song moves; select line 2
   or later to shift only from that line to the end. **Undo (Ctrl+Z)** goes back before Auto-sync, Space syncing, shifts, word edits
   or Open lyrics (up to 30 steps). Editing the lyrics box (adding / removing lines) keeps the timing of unchanged lines.
4. **Options:** Vocals – keep / **Remove vocals (filter)** / **AI vocal separation (Demucs**, `pip install demucs`); Key ±6;
   Speed ×0.8 – ×1.2; **Countdown** dots; Title / Artist. **Text style & background:** text size (small / medium / large /
   extra large), sung-text colour (yellow, orange, green, cyan, pink, red), background image or looping video / dark colour.
   Saved in the `.tmkk` project and used by **Save lyrics** (ASS) too.
5. **Preview** 20 seconds, then **Export MP4** (1920 × 1080, two alternating lines, word-by-word colour fill), or
   **Export backing track** (MP3 / M4A / WAV / FLAC).
6. **Save lyrics** as ASS (Aegisub), enhanced LRC or plain text.
7. **Save project (Ctrl+S)** as `.tmkk`; **Batch export…** renders every `.tmkk` project in a folder.

**Lyrics tools & export:**

- **Two audio tracks:** Text & background › Two audio tracks (Backing track + Vocals) – the exported MP4 has track 1 the backing track (default), track 2 the original song with vocals, same key and tempo; switch the audio track in VLC, on a TV or karaoke player. Disabled when Vocals is Keep. Command line: `--kar-render song.tmkk song.mp4 --two-tracks`.
- **Copy chorus timing** (Lyrics tools): word-sync the chorus once, then just tap Space at the start of each repeat (or use LRC line times) – the per-word rhythm is copied without running into the next line; an untimed repeat between two timed lines is placed in the gap. Ctrl+Z to undo.
- **Normalize Vietnamese lyrics** (Lyrics tools): fixes lyrics pasted from the web / PDFs with decomposed diacritics, applies new-style tone marks (hoà → hòa, khoẻ → khỏe, thuỷ → thủy), removes invisible characters and extra spaces; timing kept. Command line `--kar-normalize in.txt out.txt`.
- **Redo** (Ctrl+Y / Ctrl+Shift+Z) next to Undo.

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

- **Bilingual subtitles:** Auto subtitles › "Bilingual (add English line)": whisper.cpp transcribes the speech then translates it to English on your computer (nothing uploaded) – original on top, a smaller English line below; takes twice as long. Turbo models cannot translate – the app uses small / base or offers to download one. English speech gets one line. Double-click a subtitle to edit both lines; Video tools › Save subtitles .srt writes both.
- **Video tools** (wrench button or right-click a clip):
  - **Stabilize clip:** stabilizes the part of the clip in use (plus 1 s each side) with two-pass vidstab (deshake if unavailable), saved in the data folder › stab; Stop cancels; **Remove stabilization** (or Ctrl+Z) goes back to the original.
  - **Remove silences, filler words…:** threshold (−35 dB), minimum silence (0.6 s), padding each side (0.15 s); tick "Also remove filler words" to let whisper.cpp cut "uh, um…" (editable list). The clip is split into kept parts; Ctrl+Z undoes it all. Texts / subtitles after the cuts are not moved.
  - **Contact sheet…:** 3×3 / 4×4 / 5×5 evenly spaced, timestamped frames with a header (name, duration, resolution) – PNG next to the video. Also in the Explorer menu (Quick convert › Contact sheet) and `--contact-sheet <video> [out.png] [--grid 4x4]`.
  - **Edit by transcript…:** the app recognizes the clip's speech on your computer (whisper.cpp) and shows it as word chips. Click a word to mark it for removal (red strikethrough), click again to keep it; drag across words to mark a passage; double-click to listen. Tick **Also mark silences longer than 1 second** to remove long pauses too. The footer shows how many parts go and how much shorter the video gets → **Cut**; one Ctrl+Z undoes it.
  - When removing silences, fillers or editing by transcript, text, subtitles, overlays and timeline audio after the cut move up to match; subtitles entirely inside a removed part are deleted. Background music stays.
  - Stabilize: videos up to 3 minutes are stabilized whole (extend the clip freely); longer videos get the used part plus 10 s each side – dragging beyond stops at the edge (no black frames). Old stabilized copies are cleaned up automatically above 2 GB.
  - **Suggest thumbnails (3 images):** the sharpest, most detailed frame of each third, saved next to the video.

## 7. Right-click menu, AI assistants & Pro

### Explorer right-click menu (Windows)

**Settings › Right-click menu › Turn on the tMediaKit right-click menu** adds a **t M e d i a K i t ▸** menu to the right-click menu
of files and folders (Windows 11: under *Show more options*). Written to HKCU – no administrator rights needed, turning it off removes
it cleanly.

| Command | What it does |
|---|---|
| Open with tMediaKit | the app picks the right mode; for a folder: opens the files in it |
| Edit video (tVid) · Make karaoke (tKar) · Edit audio (tAud) · View & edit image (tPix) | opens the file straight in that mode |
| Quick convert ▸ | to MP3, WAV, MP4 (H.264), GIF (first 10 seconds), JPG, PNG – small window with progress, the new file sits next to the original (never overwritten: " (1)" is added) |
| Media info… | size, duration, resolution, audio or not |
| Quick convert › Contact sheet (video) | a 4×4 grid of timestamped frames – PNG next to the video |
| Remove private data (GPS, EXIF) | writes a clean copy next to the original without GPS location, date, device model, author; JPEG / PNG are not re-encoded (pixels untouched, orientation kept), video / audio streams are copied; shows what was removed; never overwrites an existing file; also drops embedded previews / motion-photo data, GoPro / DJI GPS streams and subtitle streams in videos; WebP is cleaned byte-for-byte (animation kept) |

Turn single commands off with the checkboxes below. **Single window:** while tMediaKit is open, files opened from the right-click menu,
by double-click or by another tKit app go to that window (no extra window); several files selected together open at once (e.g. a video
+ music → the same tVid project). tMediaKit runs in a single window. Files opened from the Explorer menu / Open with while the app is running are passed to the open window. If the receiving mode has a task running (export, download, speech recognition…) or unsaved changes, the app asks: **Stop & start new** · **Later (keep current work)** – the file opens by itself when the task finishes or once you've saved · **Cancel**. Adding clips to tVid doesn't ask. There is no option for a second window, because two windows can't share one data folder.

### AI assistant (MCP)

Let Claude, VS Code Copilot, Cursor… use tMediaKit in plain words. **Settings › AI assistant (MCP) › Add to every AI assistant on this
computer**: tMediaKit writes the right config file (Claude Desktop including the Microsoft Store build, Claude Code, Cursor, Windsurf,
Antigravity, Gemini CLI, VS Code, Cline, Codex, LM Studio), backs up the old file and fixes broken files. Then **fully quit** the
assistant and open it again. Each row has **Add / fix** and **Remove**; below are manual steps and sample questions.

- Ask in plain words and give the path: *"Make a karaoke video from D:\Karaoke\song.mp3 with lyrics song.lrc"*, *"Cut second 30–60
  of song.mp3 into a new MP3"*, *"Convert IMG_0001.HEIC to JPG at most 1920 px wide"*, *"Import the Premiere project movie.xml and
  export MP4"*.
- Tools: media info, detect mode, list media files in a folder, read karaoke lyrics, convert lyrics to ASS / LRC, create a karaoke
  project, render a karaoke video / export the backing track, import & render tVid projects, convert / cut media, tool status, install
  ffmpeg, remove private data (GPS, EXIF) from photos / videos.
- **Safety:** only creates new files – existing files are never overwritten (unless you agree) and nothing is deleted. Add
  `--mcp-roots "D:\Media"` to args (or `tMediaKit-cli --mcp-install all --mcp-roots "D:\Media"`) to limit the folders it may read /
  write – media files referenced inside projects must be inside the limit too, and symlinks pointing outside are blocked. The limit is
  kept when you click Add / fix in Settings or Move… the install folder. Every call is logged in `mcp-log.csv` (**Open MCP log**).
  File names, durations and lyrics returned to the assistant go to that AI provider; videos, music and images are not sent.

### tKit tinsoftware browser extension

The **tKit tinsoftware** extension (Chrome, Edge, Brave, Cốc Cốc, Firefox) is shared by every tKit app. **Settings › Linked apps ›
Browser – tKit tinsoftware extension › CONNECT BROWSERS** registers tMediaKit with the browsers on this computer (current user only,
no admin rights; **Disconnect** removes it). Install the extension, then click **Refresh** in the extension.

- **Right-click** a file path selected on a page (`C:\Music\song.mp3`, `D:\Video\clip.mp4`), a `file:///…` link or a page
  showing a `file:///…` file › **Open in tMediaKit**: the app opens the file in the right mode (video → tVid, music → tAud, karaoke
  lyrics → tKar, image → tPix); if tMediaKit is already open, the file goes to that window. Missing / non-media files → the extension
  shows an error and the app is not opened. Only files on this computer's drives open – network paths (`\\server\…`,
  `file://server/…`) are refused.
- Extension **popup**: open **tVid · tKar · tAud · tPix** directly, an **Open tMediaKit** button and a *Recent* line (last opened file).
- The extension only asks tMediaKit to **open** files – it never uploads, modifies or deletes files, opens no network port and does
  not read your browsing history. Editing and exporting happen in the tMediaKit window as usual.

### Pro

Pro is free to try for 30 days; after that these features need an activation key (TMK-… or tKit suite key TKS-…):

- **2K / 4K video export** (the free edition exports up to 1080p);
- **Batch export / processing**: tKar Batch export, tPix Batch processing, tAud Batch convert;
- **AI vocal separation** (Demucs) – without Pro, Vocal removal (filter) is used.

Free: editing, export up to 1080p, project import, automatic subtitles, AI assistants, right-click menu – exported videos carry no
tMediaKit text or logo.

## 8. Command line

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
tMediaKit-cli --find-app <tfa|tnk|tva|tck|tdk|tcc|tmk>     # find another tKit app on this computer (exit 1 = not installed)
tMediaKit-cli --mcp [--mcp-roots "<folder;…>"]     # MCP server for AI assistants (started by the assistant)
tMediaKit-cli --mcp-clients                        # AI assistants on this computer + whether tmediakit is added
tMediaKit-cli --mcp-install <name|all> [--mcp-roots …]   # add tmediakit to AI assistant configs
tMediaKit-cli --mcp-uninstall <name|all>           # remove it from AI assistant configs
tMediaKit-cli --mcp-config                         # print the mcpServers snippet
tMediaKit-cli --explorer-menu on|off [--off 06quick,07info]   # Explorer right-click menu (Windows)
tMediaKit-cli --kar-render <song.tmkk> <out.mp4> --two-tracks   # MP4 with two audio tracks (backing track + vocals)
tMediaKit-cli --kar-normalize <in.txt> <out.txt>   # normalize Vietnamese lyrics
tMediaKit-cli --contact-sheet <video> [out.png] [--grid 4x4]   # contact sheet
tMediaKit-cli --data-dir                           # data folder in use + kind (env / portable / standard / legacy)
tMediaKit-cli --privacy-scan <file>                # find GPS location, date, device model… in a file
tMediaKit-cli --privacy-clean <file> [out] [--overwrite]   # write a clean copy (default "<name> (clean).<ext>"; never overwrites without --overwrite)
tMediaKit-cli --browser-status                     # which browsers are connected to the tKit tinsoftware extension
tMediaKit-cli --browser-install [chrome,edge,brave,firefox…]   # connect (no list = every browser on this computer)
tMediaKit-cli --browser-uninstall [list]           # disconnect
```

## 9. FAQ

- **Vocals not fully removed?** Remove vocals (filter) subtracts the centre channel of a stereo recording – vocals panned off
  centre or with heavy reverb partly remain. Use **AI vocal separation** (Demucs, Pro) for a much cleaner backing track.
- **Auto-sync a few words off?** Listen again, select the line and use *Sync with Space* from there; or 0.1 s earlier / later.
- **Export failed?** Read the error line in the dialog; usually a source file was moved or deleted. Send the line to tinsoftware
  if needed.
- **Where is my data?** The `data` folder next to the exe (if writable), otherwise `%APPDATA%\tinsoftware\tMediaKit\` (Linux
  `~/.config/tinsoftware/tMediaKit/`); computers that used an earlier version keep `%LOCALAPPDATA%\tMediaKit\`. `tMediaKit-cli --data-dir` prints it. See the exact path in About (downloaded tools in `tools\`, recognition models in `models\`).

Only use videos, music, lyrics and images you own or have permission to use.
