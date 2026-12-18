#!/usr/bin/env python3
"""tMediaKit – kiểm thử đọc các định dạng karaoke bằng tMediaKit-cli (CI job linux).

Sinh file mẫu (chỉ dùng thư viện chuẩn Python + ffmpeg): KAR Soft Karaoke (lời mã VNI, TCVN3, bọc RIFF RMID),
KaraFun .kfn (thường + mã hóa), Karaoke Builder .kbp, CD+G + MP3, gói MP3+G .zip – rồi chạy --kar-convert / --kar-render
và so kết quả.  Cách chạy: python3 scripts/test_kar_formats.py <tMediaKit-cli> <thư mục tạm>
"""
import os
import struct
import subprocess
import sys
import zipfile

CLI, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
FAIL = []

# bảng mã cũ – chỉ những chữ dùng trong bài thử
TCVN3 = {'ù': b'\xef', 'â': b'\xa9', 'đ': b'\xae', 'ế': b'\xd5', 'ở': b'\xeb', 'ơ': b'\xac'}
VNI = {'ù': b'u\xf8', 'â': b'a\xe2', 'đ': b'\xf1', 'ế': b'e\xe1', 'ở': b'\xf4\xfb', 'ơ': b'\xf4'}
WORDS = ['Mùa ', 'xuân ', 'đến ', 'nở ', 'hoa ', 'nơi ', 'nơi']


def enc(s, table):
    out = b''
    for ch in s:
        out += table[ch] if ch in table else ch.encode('latin-1')
    return out


def vlq(n):
    b = [n & 0x7F]
    n >>= 7
    while n:
        b.insert(0, (n & 0x7F) | 0x80)
        n >>= 7
    return bytes(b)


def kar(texts, riff=False):
    """MIDI định dạng 0, 480 tick / phách, 120 BPM; sự kiện text (FF 01) cách nhau 480 tick = 0,5 giây"""
    trk = b'\x00\xff\x51\x03\x07\xa1\x20'
    for i, t in enumerate(texts):
        trk += vlq(0 if i == 0 else 480) + b'\xff\x01' + vlq(len(t)) + t
    trk += b'\x00\xff\x2f\x00'
    mid = b'MThd' + struct.pack('>IHHH', 6, 0, 1, 480) + b'MTrk' + struct.pack('>I', len(trk)) + trk
    if riff:
        data = b'data' + struct.pack('<I', len(mid)) + mid
        mid = b'RIFF' + struct.pack('<I', 4 + len(data)) + b'RMID' + data
    return mid


def run(*args):
    r = subprocess.run([CLI, *args], capture_output=True, text=True)
    return r.returncode, r.stdout + r.stderr


def check(name, cond, info=''):
    print(('OK   ' if cond else 'LỖI ') + name)
    if not cond:
        FAIL.append(name)
        print(info)


def lrc_text(path):
    return open(path, encoding='utf-8').read()


# ── KAR: mã VNI, TCVN3, UTF-8 bọc RIFF ──
for name, table in (('vni', VNI), ('tcvn3', TCVN3)):
    texts = [enc('@TMùa xuân', table), b'\\' + enc(WORDS[0], table)] + [enc(w, table) for w in WORDS[1:]]
    fn = os.path.join(OUT, name + '.kar')
    open(fn, 'wb').write(kar(texts))
    rc, out = run('--kar-convert', fn, fn + '.lrc')
    check('KAR ' + name, rc == 0 and 'Mùa' in lrc_text(fn + '.lrc') and 'đến' in lrc_text(fn + '.lrc'), out)
# KAR Windows-1258 (dấu thanh rời), mỗi chữ cái một sự kiện, dấu cách là sự kiện riêng
cp = [b'H', b'a\xcc', b'n', b'g', b' ', b'g', b'h', b'\xea\xec', b' ', b'\xf0', b'a\xec', b'\r\n',
      b't', b'r', b'\xfd', b'\xf5\xcc', b'n', b'g']
fn = os.path.join(OUT, 'cp1258.kar')
open(fn, 'wb').write(kar(cp))
rc, out = run('--kar-convert', fn, fn + '.lrc')
t = lrc_text(fn + '.lrc') if rc == 0 else ''
check('KAR Windows-1258, từng chữ cái', rc == 0 and '>Hàng <' in t and '>ghế <' in t and '>đá' in t and 'trường' in t, out + t)
fn = os.path.join(OUT, 'rmid.mid')
open(fn, 'wb').write(kar([b'\\Hello ', b'world ', b'/again'], riff=True))
rc, out = run('--kar-convert', fn, fn + '.lrc')
check('KAR bọc RIFF RMID', rc == 0 and 'world' in lrc_text(fn + '.lrc'), out)

# ── nhạc thử ──
mp3 = os.path.join(OUT, 'nhac.mp3')
subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-f', 'lavfi', '-i', 'sine=d=5', mp3], check=True)

# ── KaraFun .kfn ──
ini = ('[General]\nTitle=Mùa xuân\nArtist=Ca sĩ\n[Eff1]\nID=1\n[Eff2]\nID=51\n'
       'Text0=Mùa xu/ân đến\nText1=\nText2=Hoa nở\nSync0=100,150,175,200\nSync1=300,350\n').encode('utf-8')
music = open(mp3, 'rb').read()


def kfn(path, encrypted, song_ini=None):
    def tag_i(n, v):
        return n.encode() + b'\x01' + struct.pack('<I', v)

    def tag_s(n, s):
        b = s.encode('utf-8')
        return n.encode() + b'\x02' + struct.pack('<I', len(b)) + b
    head = b'KFNB' + tag_i('DIFM', 0) + tag_s('TITL', 'Mùa xuân') + tag_i('ENDH', 0xFFFFFFFF)
    files = [('Song.ini', 1, song_ini or ini, 1 if encrypted else 0), ('nhac.mp3', 2, music, 0)]
    d = struct.pack('<I', len(files))
    off, data = 0, b''
    for nm, kind, b, flag in files:
        d += struct.pack('<I', len(nm)) + nm.encode() + struct.pack('<IIIII', kind, len(b), off, len(b), flag)
        off += len(b)
        data += b
    open(path, 'wb').write(head + d + data)


fn = os.path.join(OUT, 'bai.kfn')
kfn(fn, False)
rc, out = run('--kar-convert', fn, fn + '.lrc')
t = lrc_text(fn + '.lrc') if rc == 0 else ''
check('KFN lời + mốc âm tiết', rc == 0 and '[00:01.00]' in t and 'xuân' in t and '<00:03.50>nở' in t, out + t)
# KaraFun làm từ lời gõ phông VNI: Song.ini là UTF-8 nhưng chữ là VNI đọc theo Windows-1252 ("Haøng gheá ñaù"), tách từng chữ cái
vni_ini = ('[General]\nTitle=TI\u00ccNH TH\u00d5\n[Eff2]\nID=51\nText0=H/a\u00f8/n/g g/h/e\u00e1 \u00f1/a\u00f9\n'
           'Sync0=100,110,120,130,150,160,170,200,210\n').encode('utf-8')
fn = os.path.join(OUT, 'vni.kfn')
kfn(fn, False, vni_ini)
rc, out = run('--kar-convert', fn, fn + '.lrc')
t = lrc_text(fn + '.lrc') if rc == 0 else ''
check('KFN lời VNI lưu dạng Unicode', rc == 0 and 'Hàng' in t and '<00:01.50>ghế' in t and '<00:02.00>đá' in t, out + t)
fn = os.path.join(OUT, 'enc.kfn')
kfn(fn, True)
rc, out = run('--kar-convert', fn, fn + '.lrc')
check('KFN mã hóa → báo, không đọc', rc != 0 and 'encrypted' in out, out)

# ── Karaoke Builder .kbp ──
fn = os.path.join(OUT, 'bai.kbp')
open(fn, 'w', encoding='utf-8').write(
    "'--- Track Information ---\nPAGEV2\nC1/A/0/0/0/0/0\nMùa /   100/  150/     0\nxu/   150/  170/     0\n"
    "ân /   170/  200/     0\n\nC1/A/0/0/0/0/0\nHoa /   300/  350/     0\nnở/   350/  420/     0\n")
rc, out = run('--kar-convert', fn, fn + '.lrc')
t = lrc_text(fn + '.lrc') if rc == 0 else ''
check('KBP', rc == 0 and '<00:01.50>xuân' in t and '[00:03.00]' in t, out + t)

# ── CD+G + MP3, gói MP3+G ──
def cdg_pkt(instr, data):
    data = bytes(data) + bytes(16 - len(data))
    return bytes([0x09, instr, 0, 0]) + data + bytes(4)


pal = [0, 4, 63, 48] + [0] * 12          # màu 0 xanh đậm, màu 1 vàng
pk = [cdg_pkt(30, pal)] + [cdg_pkt(1, [0, i]) for i in range(16)]
pk += [cdg_pkt(6, [0, 1, 2, (t // 30) % 48 + 1] + [0x3F] * 12) if t % 30 == 0 else bytes(24) for t in range(300 * 4)]
cdg = os.path.join(OUT, 'Bai Hat.cdg')
open(cdg, 'wb').write(b''.join(pk))
os.replace(mp3, os.path.join(OUT, 'Bai Hat.mp3'))
z = os.path.join(OUT, 'mp3g.zip')
with zipfile.ZipFile(z, 'w') as zf:
    zf.write(cdg, 'Bai Hat.cdg')
    zf.write(os.path.join(OUT, 'Bai Hat.mp3'), 'Bai Hat.mp3')
rc, out = run('--detect', z)
check('MP3+G .zip → tKar', rc == 0 and 'tkar' in out, out)
for src, dst in ((cdg, 'cdg.mp4'), (z, 'zip.mp4')):
    dst = os.path.join(OUT, dst)
    rc, out = run('--kar-render', src, dst)
    pr = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'stream=codec_type,width,height', '-of', 'csv=p=0', dst],
                        capture_output=True, text=True).stdout if rc == 0 else ''
    check('CD+G → MP4 ' + os.path.basename(src), rc == 0 and 'video,1920,1080' in pr and 'audio' in pr, out + pr)

sys.exit(1 if FAIL else 0)
