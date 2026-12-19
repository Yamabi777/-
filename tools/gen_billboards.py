"""Генерация текстур баннеров и билбордов Отрадной: «СЛАВА ГЕРОЯМ РОССИИ!» и «ФРАБРИКА».
Запуск: python tools/gen_billboards.py
Результат: assets/textures/billboards/banner_heroes.png (1600x640), billboard_fabrika.png (1280x560)
"""
from __future__ import annotations
import math
import os
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets' / 'textures' / 'billboards'
OUT.mkdir(parents=True, exist_ok=True)

FONT_BOLD = 'C:/Windows/Fonts/arialbd.ttf'
FONT_REG = 'C:/Windows/Fonts/arial.ttf'


def font(size, bold=True):
    for p in ([FONT_BOLD] if bold else [FONT_REG, FONT_BOLD]):
        try:
            return ImageFont.truetype(p, size)
        except Exception:
            pass
    return ImageFont.load_default()


def text_center(dr, cx, y, text, f, fill, stroke=0, stroke_fill=None):
    b = dr.textbbox((0, 0), text, font=f, stroke_width=stroke)
    w = b[2] - b[0]
    dr.text((cx - w / 2, y), text, font=f, fill=fill, stroke_width=stroke, stroke_fill=stroke_fill)


def star_points(cx, cy, r_out, r_in, n=5, rot=-math.pi / 2):
    pts = []
    for i in range(n * 2):
        r = r_out if i % 2 == 0 else r_in
        a = rot + i * math.pi / n
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def _portrait_sailor(im, cx, cy, r):
    dr = ImageDraw.Draw(im, 'RGBA')
    # фон-диск
    dr.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(198, 214, 230, 255), outline=(245, 245, 245, 255), width=8)
    k = r / 190.0

    def P(x, y):
        return (cx + x * k, cy + y * k)

    # плечи: тёмный бушлат
    dr.polygon([P(-175, 180), P(-80, 90), P(80, 90), P(175, 180), P(175, 230), P(-175, 230)], fill=(28, 36, 60, 255))
    # тельняшка в вырезе
    dr.polygon([P(-48, 95), P(48, 95), P(20, 180), P(-20, 180)], fill=(240, 242, 245, 255))
    for i in range(7):
        yy = 102 + i * 12
        dr.line([P(-46 + i * 2, yy), P(46 - i * 2, yy)], fill=(40, 70, 130, 255), width=max(2, int(4 * k)))
    # бушлат поверх тельняшки (борта)
    dr.polygon([P(-175, 180), P(-80, 90), P(-46, 96), P(-12, 180), P(-175, 235)], fill=(28, 36, 60, 255))
    dr.polygon([P(175, 180), P(80, 90), P(46, 96), P(12, 180), P(175, 235)], fill=(28, 36, 60, 255))
    # воротник
    dr.polygon([P(-80, 90), P(-40, 78), P(-14, 110), P(-46, 118)], fill=(40, 52, 84, 255))
    dr.polygon([P(80, 90), P(40, 78), P(14, 110), P(46, 118)], fill=(40, 52, 84, 255))
    # шея
    dr.rectangle([P(-24, 44), P(24, 100)], fill=(206, 160, 128, 255))
    # уши
    dr.ellipse([P(-62, -34), P(-44, 6)], fill=(206, 160, 128, 255))
    dr.ellipse([P(44, -34), P(62, 6)], fill=(206, 160, 128, 255))
    # лицо
    dr.ellipse([P(-54, -86), P(54, 66)], fill=(226, 180, 148, 255))
    # волосы под фуражкой
    dr.ellipse([P(-56, -96), P(56, -34)], fill=(52, 38, 28, 255))
    # фуражка
    dr.pieslice([P(-62, -150), P(62, -4)], 180, 360, fill=(26, 30, 38, 255))
    dr.rectangle([P(-62, -82), P(62, -64)], fill=(32, 38, 48, 255))
    dr.pieslice([P(-70, -30), P(70, 14)], 190, 350, fill=(16, 18, 22, 255))
    dr.line([P(-64, -64), P(64, -64)], fill=(70, 80, 100, 255), width=max(2, int(4 * k)))
    dr.ellipse([P(-12, -98), P(12, -74)], fill=(214, 178, 70, 255), outline=(120, 90, 20, 255), width=2)
    # брови, глаза, нос, рот
    dr.line([P(-32, -28), P(-10, -32)], fill=(48, 34, 24, 255), width=max(3, int(5 * k)))
    dr.line([P(10, -32), P(32, -28)], fill=(48, 34, 24, 255), width=max(3, int(5 * k)))
    dr.ellipse([P(-28, -22), P(-12, -10)], fill=(36, 28, 22, 255))
    dr.ellipse([P(12, -22), P(28, -10)], fill=(36, 28, 22, 255))
    dr.line([P(0, -18), P(-4, 10), P(6, 12)], fill=(176, 128, 100, 255), width=max(2, int(4 * k)))
    dr.line([P(-20, 30), P(20, 30)], fill=(150, 86, 74, 255), width=max(3, int(5 * k)))
    # блик
    dr.arc([cx - r + 16, cy - r + 16, cx + r - 16, cy + r - 16], 200, 250, fill=(255, 255, 255, 110), width=6)


def _portrait_soldier(im, cx, cy, r):
    dr = ImageDraw.Draw(im, 'RGBA')
    dr.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(204, 212, 204, 255), outline=(245, 245, 245, 255), width=8)
    k = r / 190.0

    def P(x, y):
        return (cx + x * k, cy + y * k)

    # плечи: камуфляжная куртка
    dr.polygon([P(-172, 180), P(-84, 84), P(84, 84), P(172, 180), P(172, 235), P(-172, 235)], fill=(96, 104, 66, 255))
    for (bx, by, br, col) in [(-110, 150, 34, (70, 78, 48, 255)), (-40, 190, 30, (118, 112, 78, 255)), (60, 150, 36, (70, 78, 48, 255)),
                               (110, 200, 28, (52, 60, 38, 255)), (0, 120, 30, (118, 112, 78, 255)), (-140, 205, 26, (52, 60, 38, 255))]:
        dr.ellipse([P(bx - br, by - br * 0.7), P(bx + br, by + br * 0.7)], fill=col)
    # воротник
    dr.polygon([P(-56, 86), P(-20, 62), P(0, 96), P(-30, 112)], fill=(84, 92, 58, 255))
    dr.polygon([P(56, 86), P(20, 62), P(0, 96), P(30, 112)], fill=(84, 92, 58, 255))
    # шея
    dr.rectangle([P(-23, 46), P(23, 96)], fill=(198, 152, 120, 255))
    # уши
    dr.ellipse([P(-60, -30), P(-42, 10)], fill=(198, 152, 120, 255))
    dr.ellipse([P(42, -30), P(60, 10)], fill=(198, 152, 120, 255))
    # лицо
    dr.ellipse([P(-52, -84), P(52, 62)], fill=(214, 168, 136, 255))
    # борода и усы
    dr.pieslice([P(-54, -10), P(54, 70)], 0, 180, fill=(52, 38, 28, 255))
    dr.rounded_rectangle([P(-26, 14), P(26, 30)], radius=int(8 * k), fill=(52, 38, 28, 255))
    dr.ellipse([P(-12, 26), P(12, 44)], fill=(188, 138, 110, 255))
    # волосы
    dr.pieslice([P(-56, -100), P(56, -20)], 180, 360, fill=(48, 36, 26, 255))
    dr.polygon([P(-56, -52), P(-40, -72), P(-24, -46), P(0, -58), P(24, -46), P(40, -72), P(56, -52), P(56, -64), P(-56, -64)], fill=(48, 36, 26, 255))
    # брови, глаза, нос
    dr.line([P(-34, -30), P(-10, -26)], fill=(42, 30, 22, 255), width=max(3, int(6 * k)))
    dr.line([P(10, -26), P(34, -30)], fill=(42, 30, 22, 255), width=max(3, int(6 * k)))
    dr.ellipse([P(-28, -22), P(-12, -10)], fill=(34, 26, 20, 255))
    dr.ellipse([P(12, -22), P(28, -10)], fill=(34, 26, 20, 255))
    dr.line([P(0, -18), P(-5, 8), P(6, 10)], fill=(170, 122, 96, 255), width=max(2, int(4 * k)))
    dr.arc([cx - r + 16, cy - r + 16, cx + r - 16, cy + r - 16], 200, 250, fill=(255, 255, 255, 110), width=6)


def gen_banner_heroes():
    W, H = 1600, 640
    # фон — развевающийся триколор (белый / синий / красный)
    xs = np.linspace(0, W - 1, W)
    ys = np.linspace(0, H - 1, H)
    xx, yy = np.meshgrid(xs, ys)
    wave = 16.0 * np.sin(xx / 140.0) + 9.0 * np.sin(xx / 47.0 + 1.3)
    yv = (yy + wave) / float(H)
    r = np.zeros((H, W), dtype=np.float32)
    g = np.zeros((H, W), dtype=np.float32)
    b = np.zeros((H, W), dtype=np.float32)
    white = yv < 0.34
    blue = (yv >= 0.34) & (yv < 0.66)
    red = yv >= 0.66
    r[white], g[white], b[white] = 243, 243, 243
    r[blue], g[blue], b[blue] = 34, 86, 170
    r[red], g[red], b[red] = 196, 32, 44
    # мягкие переходы между полосами
    for edge, c_top, c_bot in [(0.34, (243, 243, 243), (34, 86, 170)), (0.66, (34, 86, 170), (196, 32, 44))]:
        d = (yv - edge) / 0.025
        k = np.clip(0.5 + 0.5 * d, 0.0, 1.0)
        band = np.abs(yv - edge) < 0.03
        for ch, (a, c) in enumerate(zip(c_top, c_bot)):
            arr = [r, g, b][ch]
            arr[band] = a * (1 - k[band]) + c * k[band]
    # лёгкое затемнение к краям
    shade = 0.86 + 0.14 * np.clip(1.0 - np.abs(xx / W - 0.5) * 1.1, 0.0, 1.0)
    rgb = np.stack([r * shade, g * shade, b * shade], axis=-1).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(rgb, 'RGB').convert('RGBA')
    dr = ImageDraw.Draw(im, 'RGBA')
    # мягкое свечение под текст
    dr.rectangle([0, 0, W, 150], fill=(10, 30, 70, 90))

    # портреты
    _portrait_sailor(im, 300, 300, 186)
    _portrait_soldier(im, 1300, 300, 186)

    # заголовок
    f_title = font(64, True)
    text_center(dr, 800, 24, 'СЛАВА ГЕРОЯМ РОССИИ!', f_title, (255, 255, 255, 255), stroke=5, stroke_fill=(18, 48, 110, 255))
    # звезда с георгиевской лентой под заголовком
    dr.polygon(star_points(800, 142, 42, 17), fill=(214, 40, 40, 255), outline=(250, 210, 90, 255))
    dr.ellipse([770, 112, 830, 172], outline=(250, 210, 90, 255), width=5)

    # ленты с именами
    def ribbon(x0, y0, x1, y1, lines, fs):
        dr.rounded_rectangle([x0 - 6, y0 - 6, x1 + 6, y1 + 6], radius=12, fill=(250, 210, 90, 255))
        dr.rounded_rectangle([x0, y0, x1, y1], radius=10, fill=(170, 26, 34, 255))
        f = font(fs, True)
        total = len(lines) * (fs + 6)
        yy0 = (y0 + y1) / 2 - total / 2 - 2
        for i, ln in enumerate(lines):
            text_center(dr, (x0 + x1) / 2, yy0 + i * (fs + 6), ln, f, (255, 255, 255, 255), stroke=2, stroke_fill=(90, 10, 14, 255))

    ribbon(90, 510, 510, 622, ['ЕРЕУСКАЕВ РУСЛАН'], 34)
    ribbon(1060, 492, 1540, 626, ['ВАРТАНЯН АРСЕН', 'АЛЕКСАНДРОВИЧ'], 32)

    # нижняя красная полоса и мелкая подпись
    dr.rectangle([0, 632, W, H], fill=(150, 22, 30, 240))
    out = OUT / 'banner_heroes.png'
    im.convert('RGB').save(out)
    print('saved', out, im.size)


def gen_billboard_fabrika():
    W, H = 1280, 560
    xs = np.linspace(0, W - 1, W)
    ys = np.linspace(0, H - 1, H)
    xx, yy = np.meshgrid(xs, ys)
    g = 1.0 - 0.45 * (yy / H)
    r = (34 * g + 16 * np.sin(xx / 190.0) * 0.3).clip(0, 255)
    gg = (24 * g).clip(0, 255)
    b = (20 * g).clip(0, 255)
    rgb = np.stack([r, gg, b], axis=-1).astype(np.uint8)
    im = Image.fromarray(rgb, 'RGB').convert('RGBA')
    dr = ImageDraw.Draw(im, 'RGBA')
    # тёплое пятно света в левой части
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for i in range(12):
        rad = 250 - i * 18
        gd.ellipse([250 - rad, 280 - rad, 250 + rad, 280 + rad], fill=(120, 70, 30, 12))
    glow = glow.filter(ImageFilter.GaussianBlur(22))
    im.alpha_composite(glow)
    dr = ImageDraw.Draw(im, 'RGBA')

    # чашка кофе сверху с латте-артом
    cx, cy = 260, 282
    dr.ellipse([cx - 186, cy - 186, cx + 186, cy + 186], fill=(60, 40, 26, 255), outline=(150, 110, 70, 255), width=6)
    dr.ellipse([cx - 152, cy - 152, cx + 152, cy + 152], fill=(236, 226, 208, 255), outline=(120, 100, 80, 255), width=5)
    dr.ellipse([cx - 130, cy - 130, cx + 130, cy + 130], fill=(122, 74, 38, 255))
    dr.ellipse([cx - 122, cy - 122, cx + 122, cy + 122], fill=(150, 94, 48, 255))
    # молочный рисунок «розетта»
    white = (244, 236, 218, 235)
    dr.ellipse([cx - 86, cy - 96, cx + 86, cy + 80], outline=white, width=5)
    for i in range(7):
        t = i / 6.0
        ww = 84 * math.sin(math.pi * (0.25 + 0.6 * t))
        y0 = cy + 70 - t * 140
        dr.arc([cx - ww, y0 - 34, cx + ww, y0 + 34], 200, 340, fill=white, width=7)
    dr.line([(cx, cy - 86), (cx, cy + 76)], fill=white, width=7)
    dr.ellipse([cx - 10, cy + 62, cx + 10, cy + 82], fill=white)
    # пар / блик
    dr.arc([cx - 160, cy - 160, cx + 160, cy + 160], 205, 250, fill=(255, 240, 220, 80), width=10)
    # кофейные зёрна рядом
    for (bx, by, ang, s) in [(96, 112, -0.5, 1.0), (132, 468, 0.7, 0.9), (438, 116, 0.3, 0.9), (428, 470, -0.8, 1.0), (72, 306, 0.1, 0.75)]:
        bean = Image.new('RGBA', (64, 44), (0, 0, 0, 0))
        bd = ImageDraw.Draw(bean)
        bd.ellipse([4, 4, 60, 40], fill=(126, 82, 48, 255), outline=(74, 44, 24, 255), width=3)
        bd.arc([14, 8, 50, 36], 250, 70, fill=(74, 44, 24, 255), width=4)
        bean = bean.rotate(math.degrees(ang) , resample=Image.BICUBIC, expand=True)
        bs = bean.resize((int(bean.width * s), int(bean.height * s)))
        im.alpha_composite(bs, (int(bx - bs.width / 2), int(by - bs.height / 2)))
    dr = ImageDraw.Draw(im, 'RGBA')

    # вертикальная разделительная черта
    dr.line([(478, 84), (478, 476)], fill=(190, 150, 96, 120), width=3)

    # тексты
    f_name = font(122, True)
    dr.text((514, 118), 'ФРАБРИКА', font=f_name, fill=(250, 240, 222, 255))
    f_sub = font(28, True)
    dr.text((520, 286), 'КОФЕ   ·   ВЫПЕЧКА   ·   ЗАВТРАКИ', font=f_sub, fill=(224, 190, 130, 255))
    # телефон
    dr.rounded_rectangle([520, 352, 1150, 448], radius=18, fill=(150, 108, 56, 255))
    text_center(dr, 835, 362, '8 981 015 77 77', font(58, True), (26, 18, 12, 255))
    dr.text((524, 476), 'ОТРАДНАЯ', font=font(24, False), fill=(200, 176, 140, 190))

    out = OUT / 'billboard_fabrika.png'
    im.convert('RGB').save(out)
    print('saved', out, im.size)


if __name__ == '__main__':
    gen_banner_heroes()
    gen_billboard_fabrika()
