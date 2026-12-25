"""Ripple (tide tier 2) custom textures. Run: py -3 make_ripple_tex.py <outdir>
Writes: rip_ring.png (flat ripple rings), rip_swirl.png (whirlpool disc), rip_lotus.png (4x4 bloom flipbook),
rip_crest.png (cartoon curling wave card), rip_drop.png (cartoon water drop), rip_pearl.png (pearl)."""
import sys, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
os.makedirs(OUT, exist_ok=True)

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def save_rgba(rgb, a, name):
    rgb = np.clip(rgb, 0, 1); a = np.clip(a, 0, 1)
    arr = np.dstack([rgb, a])
    Image.fromarray((arr * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))

# ---------------------------------------------------------------- flat ripple rings (white, tinted at runtime)
def make_ring(N=512):
    y, x = np.mgrid[0:N, 0:N]
    cx = (N - 1) / 2
    dx, dy = (x - cx) / cx, (y - cx) / cx
    r = np.hypot(dx, dy); th = np.arctan2(dy, dx)
    # leading ring (crisp) + 2 trailing rings that fade + soft inner wash
    def ring(c, w): return np.exp(-((r - c) / w) ** 2)
    a = 1.0 * ring(.925, .028) + .55 * ring(.80, .02) + .32 * ring(.69, .016) + .16 * ring(.60, .012)
    a += .14 * smooth(.45, .92, r) * (1 - smooth(.92, .97, r))  # water sheen inside
    shimmer = .86 + .14 * np.sin(th * 9 + 1.3) * np.sin(th * 5 - .7)
    a = a * shimmer * (1 - smooth(.965, 1.0, r))
    rgb = np.dstack([np.ones_like(r)] * 3)
    save_rgba(rgb, a, "rip_ring.png")

# ---------------------------------------------------------------- whirlpool disc (white spiral arms)
def make_swirl(N=512):
    y, x = np.mgrid[0:N, 0:N]
    cx = (N - 1) / 2
    dx, dy = (x - cx) / cx, (y - cx) / cx
    r = np.maximum(np.hypot(dx, dy), 1e-4); th = np.arctan2(dy, dx)
    arms = 0.5 + 0.5 * np.cos(4 * (th - 2.6 * np.log(r)))
    arms = arms ** 2.2
    thin = 0.5 + 0.5 * np.cos(8 * (th - 2.6 * np.log(r)) + 1.0)
    a = (0.85 * arms + 0.25 * thin * arms) * smooth(.06, .28, r) * (1 - smooth(.72, .99, r))
    a += .18 * np.exp(-((r - .95) / .03) ** 2)
    rgb = np.dstack([np.ones_like(r)] * 3)
    save_rgba(rgb, np.clip(a, 0, 1), "rip_swirl.png")

# ---------------------------------------------------------------- lotus bloom flipbook (4x4, baked colours)
def petal_poly(cx, cy, ang, L, W, base=0.0, n=14):
    pts = []
    for i in range(n + 1):
        s = i / n
        w = W * math.sin(math.pi * s ** .72) * (1 - .15 * s)
        pts.append((s * L, w))
    for i in range(n, -1, -1):
        s = i / n
        w = W * math.sin(math.pi * s ** .72) * (1 - .15 * s)
        pts.append((s * L, -w))
    ca, sa = math.cos(ang), math.sin(ang)
    return [(cx + (base + px) * ca - py * sa, cy + (base + px) * sa + py * ca) for px, py in pts]

def lotus_frame(o, S=256, SS=3):
    N = S * SS
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = N / 2
    # bloom opens: petals grow and spread
    grow = .30 + .70 * o
    layers = [(8, 0.0, .46 * grow, .105 * (.7 + .3 * o), (255, 168, 205), (255, 205, 226), (255, 245, 250)),
              (8, math.pi / 8, .40 * grow, .095 * (.7 + .3 * o), (255, 190, 216), (255, 222, 236), (255, 250, 252)),
              (6, math.pi / 6, .27 * grow, .085 * (.75 + .25 * o), (255, 214, 232), (255, 238, 246), (255, 255, 255))]
    for count, off, L, W, c0, c1, c2 in layers:
        for k in range(count):
            ang = off + k * 2 * math.pi / count
            for col, sc in ((c0, 1.0), (c1, .68), (c2, .34)):
                poly = petal_poly(c, c, ang, L * N * sc, W * N * (.85 + .15 * sc), base=.02 * N)
                d.polygon(poly, fill=col + (255,))
            outline = petal_poly(c, c, ang, L * N, W * N, base=.02 * N)
            d.line(outline + [outline[0]], fill=(226, 120, 166, 255), width=max(2, int(N * .006)))
    # golden centre with stamen dots
    rc = N * .055 * (.7 + .3 * o)
    d.ellipse([c - rc, c - rc, c + rc, c + rc], fill=(255, 214, 107, 255), outline=(222, 160, 60, 255), width=max(2, int(N * .005)))
    for k in range(9):
        a = k * 2 * math.pi / 9
        px, py = c + math.cos(a) * rc * 1.7 * o, c + math.sin(a) * rc * 1.7 * o
        rr = N * .012
        d.ellipse([px - rr, py - rr, px + rr, py + rr], fill=(255, 236, 160, 255))
    # tiny sparkle on the centre
    rs = N * .012
    d.ellipse([c - rs * 1.4 - rc * .3, c - rs * 1.4 - rc * .3, c + rs * .2 - rc * .3, c + rs * .2 - rc * .3], fill=(255, 255, 255, 255))
    return im.resize((S, S), Image.LANCZOS)

def make_lotus():
    S = 256
    sheet = Image.new("RGBA", (S * 4, S * 4), (0, 0, 0, 0))
    for i in range(16):
        o = min(1.0, i / 11.0)
        o = o * o * (3 - 2 * o)
        fr = lotus_frame(o, S)
        # a gentle settle wobble on the last frames
        if i > 11:
            fr = fr.rotate(math.sin((i - 11) * 1.6) * 2.5, resample=Image.BICUBIC)
        sheet.paste(fr, ((i % 4) * S, (i // 4) * S))
    sheet.save(os.path.join(OUT, "rip_lotus.png"))

# ---------------------------------------------------------------- cartoon curling wave card (baked colours)
def bez(p0, p1, p2, p3, n=24):
    pts = []
    for i in range(n + 1):
        t = i / n; u = 1 - t
        pts.append((u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
                    u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1]))
    return pts

def make_crest(S=512, SS=2):
    N = S * SS
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    k = N / 512.0
    def P(pts): return [(x * k, y * k) for x, y in pts]
    # outline of the wave body: flat base, back slope, tall curl, hook, belly
    top = bez((20, 470), (70, 300), (150, 120), (300, 95))          # back slope up to the lip
    lip = bez((300, 95), (400, 80), (480, 140), (470, 235))           # curl over to the right
    hook = bez((470, 235), (462, 290), (420, 300), (392, 270))        # hook curls back in
    belly = bez((392, 270), (372, 250), (352, 262), (360, 300))       # hollow of the curl
    low = bez((360, 300), (372, 380), (430, 440), (500, 470))         # front face falling to the base
    body = top + lip[1:] + hook[1:] + belly[1:] + low[1:] + [(500, 470), (20, 470)]
    # gradient body: deep blue at the bottom, aqua at the top (draw bands clipped by mask)
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).polygon(P(body), fill=255)
    grad = np.zeros((N, N, 3), np.float32)
    yy = np.linspace(0, 1, N)[:, None]
    top_c = np.array([150, 240, 245]) / 255.0; mid_c = np.array([88, 200, 238]) / 255.0; bot_c = np.array([62, 140, 224]) / 255.0
    t1 = smooth(.15, .55, yy); t2 = smooth(.55, .95, yy)
    col = top_c * (1 - t1) + mid_c * t1
    col = col * (1 - t2) + bot_c * t2
    grad[:] = col[:, None, :] if col.ndim == 2 else col
    gim = Image.fromarray((np.clip(grad, 0, 1) * 255).astype(np.uint8), "RGB").convert("RGBA")
    im.paste(gim, (0, 0), mask)
    d = ImageDraw.Draw(im)
    # swell lines (lighter bands) following the back slope
    for off, w, a in ((40, 10, 150), (80, 8, 110), (125, 6, 80)):
        line = [(x + off * .55, y + off * .35) for x, y in bez((60, 450), (110, 330), (190, 190), (300, 150))]
        d.line(P(line), fill=(235, 252, 255, a), width=int(w * k))
    # foam along the lip and a foam blob row at the base
    foam = bez((250, 100), (360, 70), (470, 120), (474, 236), 30)
    d.line(P(foam), fill=(255, 255, 255, 255), width=int(26 * k), joint="curve")
    for fx, fy, fr in ((300, 92, 24), (352, 84, 28), (410, 98, 24), (452, 140, 22), (474, 196, 20), (250, 112, 20), (214, 138, 16)):
        d.ellipse([(fx - fr) * k, (fy - fr) * k, (fx + fr) * k, (fy + fr) * k], fill=(255, 255, 255, 255))
    for fx, fy, fr in ((60, 462, 22), (130, 470, 26), (210, 466, 22), (290, 472, 26), (370, 468, 22), (440, 470, 24)):
        d.ellipse([(fx - fr) * k, (fy - fr) * k, (fx + fr) * k, (fy + fr) * k], fill=(255, 255, 255, 235))
    # shine dots and sparkle
    for fx, fy, fr in ((170, 300, 9), (200, 262, 6), (150, 340, 5)):
        d.ellipse([(fx - fr) * k, (fy - fr) * k, (fx + fr) * k, (fy + fr) * k], fill=(255, 255, 255, 230))
    # soft dark-blue outline for the cartoon look
    edge = Image.new("L", (N, N), 0)
    ImageDraw.Draw(edge).line(P(body + [body[0]]), fill=255, width=int(7 * k), joint="curve")
    edge = edge.filter(ImageFilter.GaussianBlur(.6 * k))
    outl = Image.new("RGBA", (N, N), (38, 110, 190, 255))
    im.paste(outl, (0, 0), edge)
    im = im.resize((S, S), Image.LANCZOS)
    im.save(os.path.join(OUT, "rip_crest.png"))

# ---------------------------------------------------------------- cartoon drop and pearl (baked)
def make_drop(S=128, SS=4):
    N = S * SS
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    c = N / 2
    pts = []
    for i in range(0, 81):
        t = i / 80 * 2 * math.pi
        x = math.sin(t) * math.sin(t / 2) ** 1.0
        y = -math.cos(t)
        pts.append((c + x * N * .40, c + y * N * .43 + N * .02))
    d.polygon(pts, fill=(120, 220, 250, 255), outline=(48, 130, 220, 255), width=int(N * .035))
    # lower lighter belly and shine
    d.ellipse([c - N * .17, c + N * .02, c + N * .17, c + N * .34], fill=(176, 240, 255, 255))
    d.ellipse([c - N * .22, c - N * .02, c - N * .1, c + N * .12], fill=(255, 255, 255, 240))
    im.resize((S, S), Image.LANCZOS).save(os.path.join(OUT, "rip_drop.png"))

def make_pearl(S=128):
    y, x = np.mgrid[0:S, 0:S]
    c = (S - 1) / 2
    dx, dy = (x - c) / c, (y - c) / c
    r = np.hypot(dx, dy)
    a = 1 - smooth(.86, .92, r)
    lx, ly = dx + .35, dy + .35
    hl = np.exp(-((lx**2 + ly**2) / .05))
    base = np.array([255, 244, 238]) / 255.0
    pink = np.array([255, 205, 225]) / 255.0
    aqua = np.array([200, 236, 255]) / 255.0
    mix = np.clip((dx + dy) * .5 + .5, 0, 1)[..., None]
    rgb = base * (1 - mix * .45) + (pink * (1 - mix) + aqua * mix) * (mix * .45)
    rgb = rgb * (1 - .08 * smooth(.5, .9, r)[..., None]) + .06
    rgb = rgb + hl[..., None] * .55
    rim = np.exp(-((r - .88) / .05) ** 2)[..., None] * np.array([.35, .15, .05])
    rgb = rgb - rim * .25
    save_rgba(rgb, a, "rip_pearl.png")

if __name__ == "__main__":
    make_ring(); make_swirl(); make_lotus(); make_crest(); make_drop(); make_pearl()
    # contact sheet on a dark and a light backdrop
    names = ["rip_ring", "rip_swirl", "rip_lotus", "rip_crest", "rip_drop", "rip_pearl"]
    cell = 320
    sheet = Image.new("RGB", (cell * 6, cell * 2), (0, 0, 0))
    for row, bg in enumerate(((22, 40, 70), (230, 236, 226))):
        for i, n in enumerate(names):
            im = Image.open(os.path.join(OUT, n + ".png")).convert("RGBA")
            if n == "rip_lotus": im = im.crop((256 * 3, 256 * 2, 256 * 4, 256 * 3))
            im = im.resize((cell, cell), Image.LANCZOS)
            tile = Image.new("RGBA", (cell, cell), bg + (255,)); tile.alpha_composite(im)
            sheet.paste(tile.convert("RGB"), (i * cell, row * cell))
    sheet.save(os.path.join(OUT, "_preview.jpg"), quality=88)
    # lotus bloom strip
    lot = Image.open(os.path.join(OUT, "rip_lotus.png")).convert("RGBA")
    strip = Image.new("RGB", (128 * 16, 128), (22, 40, 70))
    for i in range(16):
        f = lot.crop(((i % 4) * 256, (i // 4) * 256, (i % 4) * 256 + 256, (i // 4) * 256 + 256)).resize((128, 128), Image.LANCZOS)
        t = Image.new("RGBA", (128, 128), (22, 40, 70, 255)); t.alpha_composite(f); strip.paste(t.convert("RGB"), (i * 128, 0))
    strip.save(os.path.join(OUT, "_lotus_strip.jpg"), quality=88)
    print("ok")
