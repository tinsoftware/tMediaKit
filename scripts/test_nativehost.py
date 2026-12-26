#!/usr/bin/env python3
"""Kiểm thử chương trình nhận của extension tKit tinsoftware (PROTOCOL.md mục 8) – chạy với HOME tạm, không đụng máy thật.
Cách dùng: python3 scripts/test_nativehost.py <tMediaKit-cli> <thư mục tạm>
- khung tin tkit.hello / tkit.status / tmk.open (tệp có → mở "bản giao diện" giả ghi lại tham số; tệp không có → not_found;
  tệp lạ → bad_params; thiếu value → bad_params; lệnh lạ → unknown_method)
- --browser-install / --browser-status / --browser-uninstall vào HOME tạm (Linux: ~/.config/google-chrome/NativeMessagingHosts…)"""
import json, os, shutil, struct, subprocess, sys, time

cli, tmp = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
shutil.rmtree(tmp, ignore_errors=True)
home = os.path.join(tmp, 'home')
app = os.path.join(tmp, 'app')
media = os.path.join(tmp, 'mẫu')
for d in (home, app, media):
    os.makedirs(d)
env = dict(os.environ, HOME=home, XDG_CONFIG_HOME=os.path.join(home, '.config'), TMK_DATA=os.path.join(tmp, 'data'),
           TKIT_APPS_INI=os.path.join(tmp, 'apps.ini'), TMK_LANG='vi')

# bản dòng lệnh + "bản giao diện" giả cạnh nhau (KitFind('tmk') = sibling) – giả chỉ ghi lại tham số
shutil.copy(cli, os.path.join(app, 'tMediaKit-cli'))
gui_log = os.path.join(tmp, 'gui-args.txt')
fake = os.path.join(app, 'tMediaKit')
with open(fake, 'w') as f:
    f.write('#!/bin/sh\nfor a in "$@"; do printf "%%s\\n" "$a"; done > "%s"\n' % gui_log)
os.chmod(fake, 0o755)
host = os.path.join(app, 'tMediaKit-cli')

song = os.path.join(media, 'bài hát.mp3')
open(song, 'wb').write(b'ID3\x03\x00\x00\x00\x00\x00\x00')  # tệp nhỏ – chỉ cần đuôi
odd = os.path.join(media, 'ghi chú.xyz')
open(odd, 'w').write('x')


def frame(o):
    b = json.dumps(o).encode()
    return struct.pack('<I', len(b)) + b


def call(msgs, args=('chrome-extension://nijjajgpikhdjfnophlofihfamkgcmfd/',)):
    p = subprocess.run([host, *args], input=b''.join(frame(m) for m in msgs), capture_output=True, env=env, timeout=30)
    out, res = p.stdout, {}
    while out:
        n = struct.unpack('<I', out[:4])[0]
        d = json.loads(out[4:4 + n])
        res[d['id']] = d
        out = out[4 + n:]
    return res


def file_url(p):
    from urllib.parse import quote
    return 'file://' + quote(p)


r = call([
    {'id': 1, 'method': 'tkit.hello', 'params': {}, 'lang': 'vi'},
    {'id': 2, 'method': 'tkit.status', 'lang': 'vi'},
    {'id': 3, 'method': 'tmk.open', 'params': {'value': os.path.join(media, 'không có.mp4')}, 'lang': 'vi'},
    {'id': 4, 'method': 'tmk.open', 'params': {'value': odd}, 'lang': 'vi'},
    {'id': 5, 'method': 'tmk.open', 'params': {}, 'lang': 'en'},
    {'id': 6, 'method': 'tmk.open', 'params': {'value': song, 'mode': 'xyz'}},
    {'id': 7, 'method': 'tmk.nope'},
    {'id': 8, 'method': 'tkit.open', 'params': {'page': 'scan'}},
    {'id': 9, 'method': 'tmk.open', 'params': {'value': 'https://example.com/a.mp4'}},
])
h = r[1]['result']
assert h['key'] == 'tmk' and h['app'] == 'tMediaKit' and h['protocol'] == 1, h
assert [p['id'] for p in h['pages']] == ['tvid', 'tkar', 'taud', 'tpix'], h['pages']
acts = {a['id']: a for a in h['actions']}
assert acts['tmk.open']['contexts'] == ['selection', 'link', 'page'] and acts['tmk.open']['match'] == 'path', acts
assert acts['tmk.open']['kind'] == 'action'
assert acts['tmk.home']['contexts'] == ['popup'], acts
assert isinstance(h['pro'], bool) and 'update' in h and h['page'].startswith('https://'), h
assert r[2]['result']['lines'] and r[2]['result']['badge'] == '', r[2]
assert r[3]['error']['code'] == 'not_found', r[3]
assert r[4]['error']['code'] == 'bad_params', r[4]
assert r[5]['error']['code'] == 'bad_params' and 'media' in r[5]['error']['message'], r[5]
assert r[6]['error']['code'] == 'bad_params', r[6]
assert r[7]['error']['code'] == 'unknown_method', r[7]
assert r[8]['error']['code'] == 'bad_params', r[8]
assert r[9]['error']['code'] == 'bad_params', r[9]
assert not os.path.exists(gui_log), 'không được mở app khi lỗi'


def wait_log():
    for _ in range(150):
        if os.path.exists(gui_log) and os.path.getsize(gui_log) > 0:
            break
        time.sleep(0.1)
    a = open(gui_log).read().splitlines()
    os.remove(gui_log)
    return a


# tệp có thật (URL file, tên tiếng Việt) → mở bản giao diện "<tệp>"; chọn chế độ → thêm --mode
r = call([{'id': 10, 'method': 'tmk.open', 'params': {'value': file_url(song)}, 'lang': 'vi'}])
res = r[10]['result']
assert res['level'] == 'ok' and 'Đã mở trong tMediaKit' in res['summary'] and 'tAud' in res['summary'], res
assert wait_log() == [song]
r = call([{'id': 11, 'method': 'tmk.open', 'params': {'value': '"%s"' % song, 'mode': 'tkar'}, 'lang': 'en'}])
assert 'tKar' in r[11]['result']['summary'], r[11]
assert wait_log() == [song, '--mode', 'tkar']
# Firefox: <tệp khai báo> tkit@tinsoftware.net
r = call([{'id': 12, 'method': 'tkit.open', 'params': {'page': 'tpix'}}], args=('/x/net.tinsoftware.tmk.json', 'tkit@tinsoftware.net'))
assert r[12]['result'] == {'ok': True}, r[12]
assert wait_log() == ['--page', 'tpix']
r = call([{'id': 13, 'method': 'tmk.home', 'params': {}}])
assert r[13]['result']['level'] == 'ok', r[13]
wait_log()
print('khung tin ok')

# đăng ký chương trình nhận vào HOME tạm
mf = os.path.join(home, '.config', 'google-chrome', 'NativeMessagingHosts', 'net.tinsoftware.tmk.json')
ff = os.path.join(home, '.mozilla', 'native-messaging-hosts', 'net.tinsoftware.tmk.json')
p = subprocess.run([host, '--browser-install', 'chrome,firefox'], capture_output=True, text=True, env=env)
print(p.stdout, p.stderr)
assert p.returncode == 0, p
m = json.load(open(mf))
assert m['name'] == 'net.tinsoftware.tmk' and m['path'] == host and m['type'] == 'stdio', m
assert 'chrome-extension://nijjajgpikhdjfnophlofihfamkgcmfd/' in m['allowed_origins'], m
assert json.load(open(ff))['allowed_extensions'] == ['tkit@tinsoftware.net']
st = subprocess.run([host, '--browser-status'], capture_output=True, text=True, env=env).stdout
print(st)
assert 'Google Chrome' in st and 'đã kết nối' in st, st
p = subprocess.run([host, '--browser-uninstall', 'chrome,firefox'], capture_output=True, text=True, env=env)
assert p.returncode == 0 and not os.path.exists(mf) and not os.path.exists(ff), p
print('đăng ký trình duyệt ok')
