# Draws the Scrapary app icon. Run: python tool/make_logo.py assets/icon  then: dart run flutter_launcher_icons
import sys, math, random
from PIL import Image, ImageDraw, ImageFilter

S = 4096  # 4x supersampling of 1024
PURPLE_A, PURPLE_B = (122, 92, 158), (78, 56, 104)
CREAM, SAGE, SAGE_DARK, PLUM = (250, 247, 241), (126, 156, 134), (94, 125, 104), (107, 78, 140)

def scrap(size, with_bg):
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    if with_bg:
        bg = Image.new('RGBA', (S, S))
        d = ImageDraw.Draw(bg)
        for y in range(S):  # vertical gradient
            t = y / S
            d.line([(0, y), (S, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(PURPLE_A, PURPLE_B)) + (255,))
        mask = Image.new('L', (S, S), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, S, S], radius=int(S * 0.22), fill=255)
        img.paste(bg, (0, 0), mask)

    # paper scrap with torn bottom and right edges
    k = size  # fraction of canvas the scrap spans
    w, h = S * 0.62 * k, S * 0.66 * k
    cx, cy = S / 2, S / 2 + S * 0.02 * k
    random.seed(7)
    pts = [(-w / 2, -h / 2), (w / 2, -h / 2)]
    n = 14
    for i in range(1, n + 1):  # torn right edge
        pts.append((w / 2 + random.uniform(-0.03, 0.01) * w, -h / 2 + h * i / n))
    for i in range(1, n + 1):  # torn bottom edge
        pts.append((w / 2 - w * i / n, h / 2 + random.uniform(-0.035, 0.01) * h))
    ang = math.radians(-7)
    def rot(p):
        x, y = p
        return (cx + x * math.cos(ang) - y * math.sin(ang), cy + x * math.sin(ang) + y * math.cos(ang))
    poly = [rot(p) for p in pts]

    shadow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).polygon([(x + S * 0.012 * k, y + S * 0.02 * k) for x, y in poly], fill=(30, 15, 45, 110))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(S * 0.018 * k)))
    d = ImageDraw.Draw(img)
    d.polygon(poly, fill=CREAM + (255,))

    # big purple serif quote mark, rotated with the paper
    from PIL import ImageFont
    font = ImageFont.truetype('C:/Windows/Fonts/georgiab.ttf', int(h * 0.42))
    q = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(q).text((cx - w * 0.36, cy - h * 0.43), '\u201C', font=font, fill=PLUM + (255,))
    img.alpha_composite(q.rotate(7, center=(cx, cy), resample=Image.BICUBIC))
    d = ImageDraw.Draw(img)

    # handwritten-looking sage lines
    lw = int(w * 0.055)
    for y, (x0, x1) in zip((0.08, 0.22, 0.36), ((-0.32, 0.30), (-0.32, 0.18), (-0.32, 0.05))):
        a, b = rot((w * x0, h * y)), rot((w * x1, h * y))
        d.line([a, b], fill=SAGE_DARK + (255,), width=lw)
        for p in (a, b):
            d.ellipse([p[0] - lw / 2, p[1] - lw / 2, p[0] + lw / 2, p[1] + lw / 2], fill=SAGE_DARK + (255,))

    # translucent sage washi tape across the top edge
    tw, th = w * 0.42, h * 0.13
    tape = [(-tw / 2, -th / 2), (tw / 2, -th / 2), (tw / 2, th / 2), (-tw / 2, th / 2)]
    ta = math.radians(6)
    tc = rot((w * 0.02, -h / 2))
    tp = [(tc[0] + x * math.cos(ta) - y * math.sin(ta), tc[1] + x * math.sin(ta) + y * math.cos(ta)) for x, y in tape]
    layer = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(layer).polygon(tp, fill=SAGE + (215,))
    img.alpha_composite(layer)
    return img.resize((1024, 1024), Image.LANCZOS)

out = sys.argv[1]
scrap(1.0, True).save(f'{out}/icon.png')
scrap(0.62, False).save(f'{out}/foreground.png')  # stays inside the adaptive-icon safe zone
