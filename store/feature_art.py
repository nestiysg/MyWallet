"""App Store featuring artwork, no text: store/featuring/header-5244x2950.png and
search-results-3840x1646.png. Sky-to-mint gradient, glowing graph lines like the home graph, the
wallet icon artwork, coins, and Nestiy (Green, official 3D render, full size).

    python3 store/feature_art.py
"""
import math
from PIL import Image, ImageDraw, ImageFilter

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / 'store' / 'nestiy' / 'nestiy-celebrate-full.png'  # Green, brand/green/png/green-celebrate.png
ICON = ROOT / 'assets' / 'icon' / 'source' / 'app_icon_original.jpg'
OUT = ROOT / 'store' / 'featuring'

def gradient(W, H):
    top, mid, bot = (206, 236, 252), (222, 244, 236), (238, 249, 230)
    col = Image.new('RGB', (1, H)); px = col.load()
    for y in range(H):
        t = y / (H - 1)
        a, b, u = (top, mid, t * 2) if t < .5 else (mid, bot, (t - .5) * 2)
        px[0, y] = tuple(int(a[i] + (b[i] - a[i]) * u) for i in range(3))
    return col.resize((W, H)).convert('RGBA')

def glow_blob(W, H, cx, cy, r, color, alpha):
    # colour everywhere, only the alpha shaped and blurred (so the edges don't go grey)
    a = Image.new('L', (W, H), 0)
    ImageDraw.Draw(a).ellipse((cx - r, cy - r, cx + r, cy + r), fill=alpha)
    layer = Image.new('RGBA', (W, H), color + (0,))
    layer.putalpha(a.filter(ImageFilter.GaussianBlur(r * .45)))
    return layer

def curve(W, H, base, amp, phase, rise):
    pts = []
    for i in range(121):
        x = W * i / 120
        t = i / 120
        y = base - rise * (t ** 1.6) + amp * math.sin(t * 5.2 + phase) * (1 - t * .4)
        pts.append((x, y))
    return pts

def glow_line(W, H, pts, color, width):
    a = Image.new('L', (W, H), 0)
    ImageDraw.Draw(a).line(pts, fill=140, width=int(width * 3.2), joint='curve')
    glow = Image.new('RGBA', (W, H), color + (0,))
    glow.putalpha(a.filter(ImageFilter.GaussianBlur(width * 2.2)))
    sa = Image.new('L', (W, H), 0)
    ImageDraw.Draw(sa).line(pts, fill=235, width=int(width), joint='curve')
    sharp = Image.new('RGBA', (W, H), color + (0,)); sharp.putalpha(sa)
    return Image.alpha_composite(glow, sharp)

def coin(d_size):
    s = d_size
    im = Image.new('RGBA', (s, s), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse((0, 0, s - 1, s - 1), fill=(236, 178, 62, 255))
    d.ellipse((s * .07, s * .07, s * .93, s * .93), fill=(250, 206, 92, 255))
    d.ellipse((s * .2, s * .2, s * .8, s * .8), outline=(222, 160, 52, 255), width=max(2, int(s * .05)))
    d.ellipse((s * .2, s * .14, s * .5, s * .34), fill=(255, 240, 190, 170))
    return im

def shadow_of(im, blur, alpha=70, offset=(0, 0)):
    a = im.split()[-1].point(lambda v: v * alpha // 255)
    sh = Image.new('RGBA', im.size, (30, 80, 60, 0)); sh.putalpha(a)
    pad = blur * 3
    big = Image.new('RGBA', (im.width + pad * 2, im.height + pad * 2), (0, 0, 0, 0))
    big.alpha_composite(sh, (pad, pad))
    return big.filter(ImageFilter.GaussianBlur(blur)), pad

def rounded(im, r):
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, im.width - 1, im.height - 1), radius=r, fill=255)
    out = im.convert('RGBA'); out.putalpha(m); return out

def icon_tile(path):
    # the artwork is a light rounded tile on black: keep only the tile
    src = Image.open(path).convert('RGB')
    m = src.convert('L').point(lambda v: 255 if v > 30 else 0).filter(ImageFilter.MinFilter(9))
    box = m.getbbox()
    out = src.crop(box).convert('RGBA')
    out.putalpha(m.crop(box).filter(ImageFilter.GaussianBlur(1.5)))
    return out

def place(canvas, im, cx, cy, blur):
    sh, pad = shadow_of(im, blur, offset=(0, 0))
    canvas.alpha_composite(sh, (int(cx - im.width / 2 - pad), int(cy - im.height / 2 - pad + blur * .8)))
    canvas.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))

def render(W, H, name):
    c = gradient(W, H)
    u = H  # unit: canvas height
    c = Image.alpha_composite(c, glow_blob(W, H, int(W * .56), int(H * .45), int(u * .42), (255, 241, 222), 200))
    c = Image.alpha_composite(c, glow_blob(W, H, int(W * .38), int(H * .5), int(u * .30), (200, 240, 215), 120))
    # the home graph's lines: income (teal), expenses (coral), cashflow (purple)
    lw = max(6, int(u * .007))
    c = Image.alpha_composite(c, glow_line(W, H, curve(W, H, H * .86, u * .025, .4, u * .10), (13, 148, 136), lw))
    c = Image.alpha_composite(c, glow_line(W, H, curve(W, H, H * .90, u * .018, 1.9, u * .05), (239, 90, 90), lw))
    c = Image.alpha_composite(c, glow_line(W, H, curve(W, H, H * .93, u * .03, 3.1, u * .16), (99, 102, 241), lw))
    # wallet icon artwork (the app's icon), tilted, left of centre
    icon_s = int(u * .40)
    icon = icon_tile(ICON).resize((icon_s, icon_s), Image.LANCZOS)
    icon = icon.rotate(-8, resample=Image.BICUBIC, expand=True)
    place(c, icon, W * .5 - u * .42, H * .50, int(u * .025))
    # coins
    for fx, fy, fs, rot in [(.5 - .06, .17, .09, 0), (.5 - .72, .28, .07, 0), (.5 + .74, .74, .08, 0), (.5 - .10, .82, .055, 0)]:
        co = coin(int(u * fs))
        place(c, co, W * .5 + (fx - .5) * u, H * fy, int(u * .01))
    # Nestiy, celebrating (official render), right of centre
    n_s = int(min(u * .60, 1254 * 1.25))  # the render is 1254 px; at most a little larger
    nestiy = Image.open(ART).convert('RGBA').resize((n_s, n_s), Image.LANCZOS)
    place(c, nestiy, W * .5 + u * .30, H * .48, int(u * .02))
    c.convert('RGB').save(f'{OUT}/{name}.png', optimize=True)
    print(name, W, H)

render(5244, 2950, 'header-5244x2950')
render(3840, 1646, 'search-results-3840x1646')
