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

Click one of the four cards, or **drag a file** into the window – the right mode opens by file type
(video / project → tVid, karaoke lyrics → tKar, audio → tAud, image → tPix). **Home** (or Esc) goes back;
each mode keeps its work while you switch.

## 3. tPix – view & edit images

| Task | How |
|---|---|
| View | Open or drag in an image. ← → (Page Up / Page Down, Space) move through the folder |
| Rotate, flip | Right panel, or **R** (rotate right), **Shift+R** (rotate left) |
| Crop to ratio | 1:1, 4:3, 3:2, 16:9, 9:16, 4:5 – centered |
| Color | Brightness, Contrast, Saturation sliders |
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
5. **Ctrl+Z** undo (30 steps). **Save as…** (Ctrl+S): MP3, M4A, FLAC, WAV, OGG, OPUS. **Batch…** converts a whole folder.

## 5. tKar – make karaoke

1. **Open music.**
2. **Lyrics:** paste on the left, **one line per sung line**; or **Open lyrics**: `.txt`, `.lrc` (incl. enhanced), `.srt`,
   `.ass` / `.ssa` (Aegisub, word timing kept), `.ksc` (Kara Title Maker / Sayatoo, experimental), `.kar` / `.mid` (MIDI lyrics –
   if the MIDI has no audio the app offers to render it with FluidSynth, a one-time ~35 MB download) and UltraStar `.txt`.
   **Duets:** start a line with `[Male]`, `[Female]` or `[Duet]` (Vietnamese `[Nam]`, `[Nữ]`, `[Song ca]` also work); `[Chung]`
   returns to the normal colour.
3. **Sync:** **Auto-sync lyrics** (whisper.cpp listens and matches each word), or **Sync with Space** – press Space as each
   line starts (tick **Sync each word with Space** to tap every word), Esc to stop. Click a line to open the **word editor**:
   waveform plus one block per word – **drag block edges** to fix timing, double-click a word to listen, scroll to zoom;
   **Play line**, **Play slow ×0.75** and **Loop line** help you check. **0.1 s earlier / later** shifts everything.
4. **Options:** Vocals – keep / **Remove vocals (filter)** / **AI vocal separation (Demucs**, `pip install demucs`); Key ±6;
   Speed ×0.8 – ×1.2; **Countdown** dots; Title / Artist; background image or looping video.
5. **Preview** 20 seconds, then **Export MP4** (1920 × 1080, two alternating lines, word-by-word colour fill), or
   **Export backing track** (MP3 / M4A / WAV / FLAC).
6. **Save lyrics** as ASS (Aegisub), enhanced LRC or plain text.
7. **Save project (Ctrl+S)** as `.tmkk`; **Batch export…** renders every `.tmkk` project in a folder.

## 6. tVid – edit video

1. **Add clip** (multi-select) or drag in videos / images (images last 4 seconds).
2. **Timeline:** click to move the playhead; the preview shows the frame there. ← → move 1 s (Shift: 0.1 s), Home to start,
   scroll to zoom.
3. **Clip edits:** select a clip → **Split (S)**, **Delete**, **Move left / right**, **Clip speed**, **Clip volume**.
4. **Frame:** 16:9, 9:16, 1:1, 4:5 with optional **Blurred fill**.
5. **Text:** move the playhead → **Text** → content and seconds. Double-click text on the timeline to edit.
6. **Auto subtitles:** speech recognition over the whole video creates a subtitle row; double-click to edit lines.
7. **Music:** pick a file and its level (10 – 100 %); it loops if shorter than the video.
8. **Preview** renders 8 seconds from the playhead. Space plays the source clip quickly.
9. **Export MP4**, optionally with an NVIDIA GPU (falls back to CPU if it fails).
10. **Save project** (`.tmkv`). **Import EDL** from Premiere Pro, DaVinci Resolve or Vegas keeps the cuts; effects,
    transitions and titles are not carried over.

## 7. Command line

```
tMediaKit-cli --help
tMediaKit-cli --detect <file> [file…]
tMediaKit-cli --kar-convert <lyrics> <out.ass|lrc>
tMediaKit-cli --kar-project <lyrics> <music> <song.tmkk>
tMediaKit-cli --kar-render <song.tmkk> <out.mp4|mp3|m4a|wav>
tMediaKit-cli --vid-args <project.tmkv|edl> <out.mp4>
tMediaKit-cli --capabilities                       # what tMediaKit accepts from other tKit apps (JSON)
tMediaKit-cli --find-app <tfa|tnk|tva|tck|tmk>     # find another tKit app on this computer (exit 1 = not installed)
```

Only use videos, music, lyrics and images you own or have permission to use.
