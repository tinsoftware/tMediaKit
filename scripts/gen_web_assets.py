#!/usr/bin/env python3
"""tMediaKit – ảnh cho bản web từ logo assets/brand/tmk-logo.svg: web/public/favicon.svg, icon-192.png, icon-512.png, og.png (1200 × 630).
Cần python3-cairosvg. CI job "assets" chạy sau scripts/build-assets.sh và commit lại vào main."""
import os
import shutil
import cairosvg

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOGO = os.path.join(ROOT, 'assets', 'brand', 'tmk-logo.svg')
PUB = os.path.join(ROOT, 'web', 'public')

shutil.copyfile(LOGO, os.path.join(PUB, 'favicon.svg'))
cairosvg.svg2png(url=LOGO, write_to=os.path.join(PUB, 'icon-192.png'), output_width=192, output_height=192)
# ≥ 512 px: logo của Organization trong JSON-LD (Google yêu cầu ≥ 112 px, khuyên ảnh lớn)
cairosvg.svg2png(url=LOGO, write_to=os.path.join(PUB, 'icon-512.png'), output_width=512, output_height=512)

# ảnh chia sẻ: nền tối, logo trái, tên app (t đỏ / vàng + MediaKit xanh) và 4 chế độ
logo = open(LOGO, encoding='utf-8').read()
inner = logo[logo.index('>', logo.index('<svg')) + 1:logo.rindex('</svg>')]
og = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" viewBox="0 0 1200 630">
<rect width="1200" height="630" fill="#0F172A"/>
<g transform="translate(70 125) scale(0.44)">{inner}</g>
<text x="480" y="270" font-family="Chakra Petch, Exo 2, DejaVu Sans, sans-serif" font-size="104" font-weight="700"><tspan fill="#FDE047">t</tspan><tspan fill="#3d9bff">MediaKit</tspan></text>
<text x="484" y="345" font-family="Exo 2, DejaVu Sans, sans-serif" font-size="36" fill="#E2E8F0">Video · Karaoke · Audio · Ảnh</text>
<text x="484" y="410" font-family="Exo 2, DejaVu Sans, sans-serif" font-size="28" fill="#94A3B8">tmediakit.tinsoftware.net · tinsoftware</text>
</svg>'''
cairosvg.svg2png(bytestring=og.encode('utf-8'), write_to=os.path.join(PUB, 'og.png'), output_width=1200, output_height=630)
print('web: favicon.svg, icon-192.png, icon-512.png, og.png')
