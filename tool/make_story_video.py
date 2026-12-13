"""PRISM JAM - professional 18s silent Instagram Story (1080x1920 @ 60fps).

Reuses the Level-9 board renderer from make_tiktok_video.py, then adds:
kinetic typography in the game's own Outfit brand font, camera moves with
beat punches, prism flash transitions, real store-screenshot phone shots,
and a spring-animated end card. No audio (add music via Instagram).

Usage: python make_story_video.py
"""
import math
import random
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(r"C:\Users\berrk\.gemini\antigravity\scratch\prism_jam")
sys.path.insert(0, str(ROOT / "tool"))
import make_tiktok_video as base  # reuse board renderer + timeline

W, H, FPS = 1080, 1920, 60
DUR = 18.0
TOTAL = int(round(DUR * FPS))
OUT = ROOT / "store_assets" / "story" / "prism_jam_story_01.mp4"
OUT.parent.mkdir(parents=True, exist_ok=True)

F900 = str(ROOT / "assets" / "fonts" / "Outfit-900.ttf")
F700 = str(ROOT / "assets" / "fonts" / "Outfit-700.ttf")
F500 = str(ROOT / "assets" / "fonts" / "Outfit-500.ttf")

WHITE = (246, 249, 255, 255)
ICE = (118, 235, 255, 255)
AMBER_L = (255, 214, 110, 255)
EM = (*base.COLORS["emerald"][0], 255)
CORAL = (*base.COLORS["coral"][0], 255)
AZURE = (*base.COLORS["azure"][0], 255)
VIOLET = (*base.COLORS["violet"][0], 255)
AMBER = (*base.COLORS["amber"][0], 255)
ICE_TEXT = (185, 240, 255, 255)

# ── timeline ───────────────────────────────────────────────────────────────
T_HOOK = 2.2
T_GAME0, T_GAME1 = 2.2, 11.1
T_WIN = 10.4
SC = (T_WIN - T_GAME0) / (11.5 - 1.75)  # time-scale of the original choreography


def st(x):
    return T_GAME0 + (x - 1.75) * SC


FEATS = [
    dict(t0=11.1, t1=12.2333, img="04_750_seviye.png", bbox=(110, 500, 970, 1769),
         kick="15 BÖLÜM", label="750 SEVİYE", acc=VIOLET[:3]),
    dict(t0=12.2333, t1=13.3667, img="03_gunluk_lig.png", bbox=(110, 500, 970, 1769),
         kick="30 KİŞİLİK REKABET", label="GÜNLÜK LİG", acc=CORAL[:3]),
    dict(t0=13.3667, t1=14.5, img="02_akilli_ipucu.png", bbox=(110, 534, 970, 1736),
         kick="CANLI ÇÖZÜCÜ", label="ANINDA İPUCU", acc=AMBER[:3]),
]
T_END = 14.5
FLASHES = [(2.2, 0.92), (11.1, 0.92), (12.2333, 0.60), (13.3667, 0.60), (14.5, 0.92)]

# ── easing / helpers ──────────────────────────────────────────────────────


def cl01(x):
    return 0.0 if x < 0 else (1.0 if x > 1 else x)


def pr(t, a, b):
    return cl01((t - a) / (b - a))


def eo_cubic(t):
    t = cl01(t)
    return 1 - (1 - t) ** 3


def eio_cubic(t):
    t = cl01(t)
    return 4 * t * t * t if t < 0.5 else 1 - ((-2 * t + 2) ** 3) / 2


def eo_back(t, c1=1.70158):
    t = cl01(t)
    c3 = c1 + 1.0
    return 1 + c3 * (t - 1) ** 3 + c1 * (t - 1) ** 2


def fnt(path, size):
    return ImageFont.truetype(path, size)


def text_sprite(text, fp, size, fill, tracking=0.0, shadow=(0, 0, 0, 150), sh=(0, 6)):
    """Tight RGBA sprite of text (glyph bbox cropped) for centered blits."""
    f = fnt(fp, size)
    pad = size // 2 + 18
    if tracking:
        wds = [f.getlength(c) for c in text]
        tw = sum(wds) + tracking * (len(text) - 1)
    else:
        wds = None
        tw = f.getlength(text)
    iw = int(tw) + pad * 2 + abs(sh[0]) + 8
    ih = int(size * 1.9) + pad * 2 + abs(sh[1]) + 8
    img = Image.new("RGBA", (iw, ih), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x0, y0 = pad, pad
    if shadow:
        if tracking:
            xx = x0 + sh[0]
            for c, wd in zip(text, wds):
                d.text((xx, y0 + sh[1]), c, font=f, fill=shadow)
                xx += wd + tracking
        else:
            d.text((x0 + sh[0], y0 + sh[1]), text, font=f, fill=shadow)
    if tracking:
        xx = x0
        for c, wd in zip(text, wds):
            d.text((xx, y0), c, font=f, fill=fill)
            xx += wd + tracking
    else:
        d.text((x0, y0), text, font=f, fill=fill)
    bbox = img.getbbox()
    if bbox:
        img = img.crop(bbox)
    return img


def blit(L, sp, cx, cy, scale=1.0, alpha=1.0):
    if alpha <= 0.01 or scale <= 0.01:
        return
    if abs(scale - 1.0) > 0.002:
        nw = max(1, int(sp.width * scale))
        nh = max(1, int(sp.height * scale))
        s = sp.resize((nw, nh), Image.LANCZOS)
    else:
        s = sp
    if alpha < 0.999:
        s = s.copy()
        s.putalpha(s.getchannel("A").point(lambda v: int(v * alpha)))
    L.alpha_composite(s, (int(cx - s.width / 2), int(cy - s.height / 2)))


def anim_text(L, sp, tin, tout, cy, t, dy0=26, gscale=1.0, galpha=1.0, cx=540):
    a = pr(t, tin, tin + 0.22)
    if a <= 0:
        return
    po = pr(t, tout, tout + 0.25) if tout else 0.0
    alpha = a * (1 - po) * galpha
    if alpha <= 0.01:
        return
    pin = pr(t, tin, tin + 0.32)
    scale = (0.74 + 0.26 * eo_back(pin)) * (1 + 0.06 * po) * gscale
    yoff = (1 - eo_cubic(pin)) * dy0 - 18 * po
    blit(L, sp, cx, cy + yoff, scale, alpha)


def make_bg(accent):
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    top = np.array([10, 15, 32], np.float32)[None, None, :]
    bot = np.array([22, 31, 61], np.float32)[None, None, :]
    arr = (top * (1 - y) + bot * y).repeat(W, axis=1)

    def glow(cx, cy, rad, rgb, s):
        dx = (np.arange(W, dtype=np.float32) - cx) / rad
        dy = (np.arange(H, dtype=np.float32) - cy) / rad
        g = np.exp(-((dy[:, None] ** 2) + (dx[None, :] ** 2)) * 1.6) * s
        for k in range(3):
            arr[:, :, k] += g * rgb[k]

    glow(190, 520, 430, (155, 93, 255), 0.20)
    glow(920, 1180, 450, accent, 0.17)
    glow(540, 1620, 400, (22, 209, 134), 0.12)
    return np.clip(arr, 0, 255).astype(np.uint8)


def build_grid():
    g = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    for y in range(70, H - 110, 168):
        for x in range(30, W - 60, 168):
            d.rounded_rectangle([x, y, x + 138, y + 138], radius=22, fill=(255, 255, 255, 6))
    return g


def radial_sprite(size, rgb, amax, power=1.4, soft=1.0):
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    r = np.hypot(xx - size / 2, yy - size / 2) / (size / 2)
    a = (np.clip(1 - r / soft, 0, 1) ** power * amax).astype(np.uint8)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    solid = Image.new("RGBA", (size, size), (*rgb, 255))
    solid.putalpha(Image.fromarray(a))
    return solid


def feather_phone(path, bbox, target_h=1140):
    im = Image.open(path).convert("RGB").crop(
        (bbox[0] - 24, bbox[1] - 24, bbox[2] + 24, bbox[3] + 58)).convert("RGBA")
    w, h = im.size
    xs = np.arange(w)
    ys = np.arange(h)
    ax = np.clip(np.minimum(xs, w - 1 - xs) / 46.0, 0, 1)
    ay = np.minimum(np.clip(np.minimum(ys, h - 1 - ys) / 46.0, 0, 1),
                    np.clip((h - 1 - ys) / 70.0, 0, 1))
    a = (np.minimum.outer(ay, ax) * 255).astype(np.uint8)
    im.putalpha(Image.fromarray(a))
    nw = int(w * target_h / h)
    return im.resize((nw, target_h), Image.LANCZOS)


def zp(img, z, dx=0.0, dy=0.0):
    """Zoom (z>=1) around center with pan (dx,dy); never exposes edges."""
    w, h = img.size
    cx, cy = w / 2, h / 2
    return img.transform((w, h), Image.AFFINE,
                         (1 / z, 0, cx - (cx + dx) / z, 0, 1 / z, cy - (cy + dy) / z),
                         resample=Image.BICUBIC)


# ── prepared assets (filled by prepare()) ─────────────────────────────────
GRID = None
HOOK_BG = None
ICON = ICON_GLOW = RING = SCRIM = None
H1 = H2 = H3 = None
CAP1a = CAP1b = CAP2a = CAP2b = None
WIN1 = WIN2 = None
T_TITLE = T_SUB = T_CTA = None
GAME_STATIC = None
VIG = GRAIN = LUT = None
CONF = None
SPR = {}
_blocks = []
_by_id = {}
render_pos = {}
exited = set()
fired = set()
banners = []
particles = []
PUNCHES = []
moves = 0
xp = 0
win_fired = False
cursor_x, cursor_y = W * 0.5, base.GRID_Y + base.GRID_H + 120

FHUD_T = FHUD_M = FHUD_X = None


def prepare():
    global GRID, HOOK_BG, ICON, ICON_GLOW, RING, SCRIM
    global H1, H2, H3, CAP1a, CAP1b, CAP2a, CAP2b, WIN1, WIN2
    global T_TITLE, T_SUB, T_CTA, GAME_STATIC, VIG, GRAIN, LUT, CONF
    global FHUD_T, FHUD_M, FHUD_X, _blocks, _by_id

    FHUD_T = fnt(F700, 26)
    FHUD_M = fnt(F900, 40)
    FHUD_X = fnt(F700, 28)

    GRID = build_grid()
    HOOK_BG = make_bg(AZURE[:3])

    # app icon (rounded mask) + glow + ring + win scrim
    ic = Image.open(ROOT / "store_assets" / "app_icon_1024.png").convert("RGBA")
    ic = ic.resize((300, 300), Image.LANCZOS)
    mask = Image.new("L", (300, 300), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 299, 299], radius=66, fill=255)
    ic.putalpha(mask)
    ICON = ic
    ICON_GLOW = radial_sprite(560, (22, 209, 134), 120, power=1.8)
    RING = Image.new("RGBA", (460, 460), (0, 0, 0, 0))
    ImageDraw.Draw(RING).ellipse([8, 8, 452, 452], outline=(140, 255, 210, 255), width=9)
    RING = RING.filter(__import__("PIL.ImageFilter", fromlist=["GaussianBlur"]).GaussianBlur(3))
    SCRIM = radial_sprite(1300, (5, 8, 18), 120, power=1.25)

    # hook typography
    H1 = text_sprite("SÜRE YOK.", F900, 110, WHITE, tracking=2, sh=(0, 7))
    H2 = text_sprite("STRES YOK.", F900, 110, EM, tracking=2, sh=(0, 7))
    H3 = text_sprite("AMA TEK SEFERDE ÇÖZEBİLİR MİSİN?", F700, 54, AMBER, tracking=1, sh=(0, 5))

    # gameplay captions
    CAP1a = text_sprite("BUZU KIR", F900, 110, WHITE, tracking=2, sh=(0, 7))
    CAP1b = text_sprite("KOMBOYU YAKALA", F700, 56, ICE, tracking=3, sh=(0, 5))
    CAP2a = text_sprite("ÜST ÜSTE", F900, 80, WHITE, tracking=4, sh=(0, 6))
    CAP2b = text_sprite("5x KOMBO!", F900, 108, ICE, tracking=2, sh=(0, 7))

    WIN1 = text_sprite("BÖLÜM GEÇİLDİ!", F900, 104, (105, 240, 184, 255), tracking=2, sh=(0, 7))
    WIN2 = text_sprite("+75 XP KAZANILDI", F700, 50, AMBER_L, tracking=4, sh=(0, 5))

    T_TITLE = text_sprite("PRISM JAM", F900, 112, WHITE, tracking=12, sh=(0, 7))
    T_SUB = text_sprite("750 Bölüm · Günlük Lig · Süresiz", F500, 46,
                        (174, 196, 232, 255), tracking=1, sh=(0, 4))
    T_CTA = build_cta()

    # gameplay static scene (backdrop + glow + board, like the original)
    bg = base.build_static_backdrop()
    board, glow = base.build_board_layer()
    GAME_STATIC = bg
    GAME_STATIC.alpha_composite(glow)
    GAME_STATIC.alpha_composite(board)

    # feature phones + backgrounds
    shots = ROOT / "store_assets" / "screenshots" / "tr"
    for f in FEATS:
        f["bg"] = make_bg(f["acc"])
        f["phone"] = feather_phone(shots / f["img"], f["bbox"])
        f["kick_sp"] = text_sprite(f["kick"], F700, 38, (*f["acc"], 255), tracking=3, sh=(0, 4))
        f["label_sp"] = text_sprite(f["label"], F900, 96, WHITE, tracking=2, sh=(0, 6))

    # post-processing
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    r = np.hypot(xx - W / 2, yy - H / 2) / (W * 0.74)
    VIG = (1 - 0.40 * np.clip((r - 0.44) / 0.56, 0, 1) ** 1.4)[..., None].astype(np.float32)
    rng = np.random.default_rng(7)
    GRAIN = [(rng.normal(0, 4.2, (H, W, 1))).astype(np.float32) for _ in range(4)]
    LUT = np.clip((np.arange(256, dtype=np.float32) - 128) * 1.06 + 130, 0, 255).astype(np.uint8)

    # end-card confetti
    rng2 = random.Random(11)
    cols = [(255, 77, 109), (22, 209, 134), (47, 134, 255),
            (255, 176, 32), (155, 93, 255), (118, 235, 255)]
    CONF = []
    for i in range(52):
        CONF.append(dict(
            x=rng2.uniform(40, W - 40), delay=rng2.uniform(0, 1.6),
            y0=rng2.uniform(-520, 160), vy=rng2.uniform(200, 380),
            sway=rng2.uniform(8, 26), ph=rng2.uniform(0, 6.28),
            sz=rng2.uniform(7, 15), col=cols[i % 6],
            rot=rng2.uniform(0, 6.28), vr=rng2.uniform(-2.2, 2.2)))

    _blocks = [dict(b) for b in base.INITIAL_BLOCKS]
    _by_id = {b["id"]: b for b in _blocks}


def build_cta():
    c = Image.new("RGBA", (800, 140), (0, 0, 0, 0))
    d = ImageDraw.Draw(c)
    em = base.COLORS["emerald"]
    # 3D lip
    d.rounded_rectangle([10, 14, 790, 140], radius=34, fill=(*em[2], 255))
    # body
    d.rounded_rectangle([10, 0, 790, 126], radius=34, fill=(*em[0], 255),
                        outline=(*em[1], 255), width=3)
    # specular sheen
    d.rounded_rectangle([36, 12, 764, 30], radius=9, fill=(255, 255, 255, 70))
    f = fnt(F700, 44)
    d.text((388, 63), "Google Play'de Ücretsiz", font=f, fill=(255, 255, 255, 255), anchor="mm")
    d.polygon([(724, 49), (752, 63), (724, 77)], fill=(255, 255, 255, 255))
    return c


# ── hook scene ────────────────────────────────────────────────────────────
def hook_frame(t):
    L = Image.fromarray(HOOK_BG, "RGB").convert("RGBA")
    L.alpha_composite(GRID)
    d = ImageDraw.Draw(L, "RGBA")
    # drifting dim blocks for depth
    y1 = 1330 + 16 * math.sin(t * 0.9)
    d.rounded_rectangle([60, y1, 192, y1 + 272], radius=26,
                        fill=(22, 209, 134, 42), outline=(105, 240, 184, 60), width=3)
    y2 = 300 + 14 * math.sin(t * 0.8 + 2)
    d.rounded_rectangle([838, y2, 1110, y2 + 132], radius=26,
                        fill=(255, 77, 109, 38), outline=(255, 133, 155, 55), width=3)

    ex = pr(t, 2.05, 2.2)
    gsc = 1 + 0.07 * ex
    gal = 1 - ex

    p = pr(t, 0.05, 0.5)
    if p > 0:
        isc = (0.5 + 0.5 * eo_back(p)) * gsc
        ia = pr(t, 0.05, 0.28) * gal
        blit(L, ICON_GLOW, 540, 470, (1.0 + 0.05 * math.sin(t * 2.2)) * gsc, ia * 0.85)
        blit(L, ICON, 540, 470 + 5 * math.sin(t * 1.9), isc, ia)

    anim_text(L, H1, 0.32, None, 780, t, gscale=gsc, galpha=gal)
    anim_text(L, H2, 0.58, None, 940, t, gscale=gsc, galpha=gal)
    anim_text(L, H3, 0.90, None, 1090, t, gscale=gsc, galpha=gal)
    return L


# ── gameplay simulation (time-scaled original choreography) ───────────────
def add_banner(text, color, x, y, t, life=1.05):
    key = (text, color)
    sp = SPR.get(key)
    if sp is None:
        sp = SPR[key] = text_sprite(text, F900, 52, color, sh=(0, 5))
    banners.append(dict(sp=sp, x=x, y=y, t0=t, life=life))


def spawn_burst(ox, oy, rgb, count=34, rng=None):
    rng = rng or _rng
    for i in range(count):
        ang = rng.uniform(0, math.tau)
        spd = rng.uniform(160, 560)
        particles.append(dict(
            x=ox + rng.uniform(-24, 24), y=oy + rng.uniform(-24, 24),
            vx=math.cos(ang) * spd, vy=math.sin(ang) * spd - 110,
            size=rng.uniform(10, 22),
            color=(255, 255, 255) if i % 4 == 0 else rgb,
            life=1.0, shape=i % 3))


def spawn_ice_shatter(blk, fr, fc, count=24, rng=None):
    rng = rng or _rng
    cx, cy = base.block_center_px(blk, fr, fc)
    for i in range(count):
        ang = rng.uniform(0, math.tau)
        spd = rng.uniform(120, 420)
        particles.append(dict(
            x=cx + rng.uniform(-45, 45), y=cy + rng.uniform(-45, 45),
            vx=math.cos(ang) * spd, vy=math.sin(ang) * spd - 90,
            size=rng.uniform(9, 18),
            color=(195, 244, 255) if i % 2 == 0 else (255, 255, 255),
            life=1.0, shape=1))


_rng = random.Random(2026)


def simulate(t):
    global cursor_x, cursor_y, moves, xp, win_fired
    render_pos.clear()
    for b in _blocks:
        if b["id"] not in exited:
            render_pos[b["id"]] = (b["r"], b["c"], 1.0, False)
    active = pressed = False
    tcx, tcy = cursor_x, cursor_y
    for idx, ev in enumerate(base.TIMELINE):
        b = _by_id[ev["block"]]
        t0 = st(ev["t0"])
        if ev["type"] == "bump":
            t1 = st(ev["t1"])
            lead = t0 - 0.55 * SC
            if lead <= t < t0:
                u = eio_cubic((t - lead) / (t0 - lead))
                bx, by = base.block_center_px(b, b["r"], b["c"])
                tcx = cursor_x + (bx - cursor_x) * u
                tcy = cursor_y + (by - cursor_y) * u
                active = True
            elif t0 <= t <= t1:
                u = (t - t0) / (t1 - t0)
                curve = math.sin(u * math.pi)
                dr, dc = ev["dir"]
                fr = b["r"] + dr * curve
                fc = b["c"] + dc * curve
                render_pos[b["id"]] = (fr, fc, 1.0, True)
                bx, by = base.block_center_px(b, fr, fc)
                tcx, tcy = bx, by
                active = pressed = True
                if (idx, "bump") not in fired and u >= 0.25:
                    fired.add((idx, "bump"))
                    PUNCHES.append((t, 0.022))
                    bx, by = base.block_center_px(b, b["r"], b["c"])
                    add_banner("DONMUŞ!", ICE_TEXT, bx, by - 46, t, life=0.95)
        else:
            tg = st(ev["t_exit"])
            te = st(ev["t_end"])
            lead = t0 - 0.45 * SC
            if lead <= t < t0 and b["id"] not in exited:
                u = eio_cubic((t - lead) / (t0 - lead))
                bx, by = base.block_center_px(b, b["r"], b["c"])
                tcx = cursor_x + (bx - cursor_x) * u
                tcy = cursor_y + (by - cursor_y) * u
                active = True
            elif t0 <= t < tg:
                path = ev["path"]
                u = eio_cubic((t - t0) / (tg - t0))
                if len(path) == 2:
                    fr = path[0][0] + (path[1][0] - path[0][0]) * u
                    fc = path[0][1] + (path[1][1] - path[0][1]) * u
                else:
                    segs = len(path) - 1
                    su = u * segs
                    si = min(segs - 1, int(su))
                    lu = su - si
                    fr = path[si][0] + (path[si + 1][0] - path[si][0]) * lu
                    fc = path[si][1] + (path[si + 1][1] - path[si][1]) * lu
                render_pos[b["id"]] = (fr, fc, 1.0, True)
                bx, by = base.block_center_px(b, fr, fc)
                tcx, tcy = bx, by
                active = pressed = True
            elif tg <= t <= te:
                if (idx, "exit") not in fired:
                    fired.add((idx, "exit"))
                    moves += 1
                    xp += ev["xp"]
                    PUNCHES.append((t, 0.035))
                    gx, gy = base.gate_burst_px(ev["gate"])
                    spawn_burst(gx, gy, base.COLORS[b["color"]][0], 36)
                    lab = (f"KOMBO x{ev['combo']}! +{ev['xp']} XP"
                           if ev["combo"] >= 2 else f"+{ev['xp']} XP")
                    add_banner(lab, base.COLORS[b["color"]][1],
                               max(330, min(W - 330, gx)),
                               max(700, min(1300, gy)), t, life=1.1)
                    if ev.get("cracks_ice"):
                        b3 = _by_id["b3"]
                        b3["ice"] = max(0, b3["ice"] - 1)
                        spawn_ice_shatter(b3, b3["r"], b3["c"],
                                          28 if b3["ice"] == 0 else 16)
                        if b3["ice"] == 0:
                            ix, iy = base.block_center_px(b3, b3["r"], b3["c"])
                            add_banner("BUZ KIRILDI!", (165, 240, 255, 255),
                                       ix, iy - 46, t, life=1.0)
                u = eo_cubic((t - tg) / (te - tg))
                sr, sc_ = ev["path"][-1]
                er, ec = ev["exit_vec"]
                fr = sr + er * u
                fc = sc_ + ec * u
                render_pos[b["id"]] = (fr, fc, max(0.0, 1 - u * 1.15), True)
                bx, by = base.block_center_px(b, fr, fc)
                tcx, tcy = bx, by
                active = u < 0.35
                pressed = False
            elif t > te and b["id"] not in exited:
                exited.add(b["id"])
                render_pos.pop(b["id"], None)
                if ev.get("is_win") and not win_fired:
                    win_fired = True
                    PUNCHES.append((t, 0.05))
                    for ci, ck in enumerate(["coral", "emerald", "azure", "amber", "violet"]):
                        spawn_burst(180 + ci * 180, 740 + (ci % 2) * 140,
                                    base.COLORS[ck][0], 26)
    cursor_x, cursor_y = tcx, tcy
    return active, pressed, tcx, tcy


def step_fx(dt):
    for p in particles:
        p["x"] += p["vx"] * dt
        p["y"] += p["vy"] * dt
        p["vy"] += 680 * dt
        p["vx"] *= max(0.0, 1.0 - 1.8 * dt)
        p["life"] -= dt * 1.35
    particles[:] = [p for p in particles if p["life"] > 0]


def draw_hud(L, mv, xpv):
    d = ImageDraw.Draw(L, "RGBA")
    x0 = base.GRID_X - base.FRAME_PAD
    x1 = base.GRID_X + base.GRID_W + base.FRAME_PAD
    y0, y1 = 468, 566
    d.rounded_rectangle([x0, y0, x1, y1], radius=24,
                        fill=(20, 28, 52, 235), outline=(52, 68, 112, 220), width=2)
    d.text((x0 + 28, y0 + 27), "SEVİYE 9 · DONMUŞ KAVŞAK",
           font=FHUD_T, fill=(148, 168, 210, 255), anchor="lm")
    hm = f"Hamle: {mv}"
    d.text((x0 + 28, y0 + 68), hm, font=FHUD_M, fill=(255, 255, 255, 255), anchor="lm")
    sx = x0 + 28 + FHUD_M.getlength(hm) + 30
    for i in range(3):
        pts = base.draw_star_poly(sx + 16 + i * 40, y0 + 67, 15, 7)
        d.polygon(pts, fill=(255, 186, 42, 255))
    pw = 216
    px1 = x1 - 24
    px0 = px1 - pw
    d.rounded_rectangle([px0, y0 + 20, px1, y1 - 20], radius=18,
                        fill=(255, 176, 32, 40), outline=(255, 176, 32, 200), width=2)
    d.text(((px0 + px1) // 2, (y0 + y1) // 2), f"LİG: +{xpv} XP",
           font=FHUD_X, fill=AMBER_L, anchor="mm")


def draw_brand_pill(L, alpha):
    if alpha <= 0.01:
        return
    d = ImageDraw.Draw(L, "RGBA")
    a = int(215 * alpha)
    ao = int(200 * alpha)
    d.rounded_rectangle([240, 1502, 840, 1572], radius=35,
                        fill=(20, 29, 54, a), outline=(70, 92, 148, ao), width=2)
    d.text((540, 1537), "PRISM JAM · Google Play'de Ücretsiz",
           font=fnt(F700, 28), fill=(225, 236, 255, int(255 * alpha)), anchor="mm")


def draw_win(L, t):
    p = pr(t, T_WIN, T_WIN + 0.35)
    if p <= 0:
        return
    scrim_a = eo_cubic(pr(t, T_WIN, T_WIN + 0.3))
    blit(L, SCRIM, 540, 1010, 1.15, scrim_a)
    blit(L, WIN1, 540, 985, 0.6 + 0.4 * eo_back(p), pr(t, T_WIN, T_WIN + 0.18))
    blit(L, WIN2, 540, 1092, 0.85 + 0.15 * eo_back(pr(t, T_WIN + 0.15, T_WIN + 0.45)),
         pr(t, T_WIN + 0.15, T_WIN + 0.35))


def game_frame(t, dt):
    L = GAME_STATIC.copy()
    active, pressed, tcx, tcy = simulate(t)
    ordered = sorted(render_pos.items(), key=lambda kv: 1 if kv[1][3] else 0)
    for bid, (fr, fc, al, lf) in ordered:
        base.draw_prism_block(L, SPR, _by_id[bid], fr, fc, 0, 0, alpha=al, lifted=lf)
    step_fx(dt)

    if particles:
        d = ImageDraw.Draw(L, "RGBA")
        for p in particles:
            a = int(max(0, min(255, p["life"] * 255)))
            s = p["size"] * (0.4 + 0.6 * min(1.0, p["life"]))
            x, y = p["x"], p["y"]
            col = (*p["color"], a)
            if p["shape"] == 0:
                d.ellipse([x - s / 2, y - s / 2, x + s / 2, y + s / 2], fill=col)
            elif p["shape"] == 1:
                d.polygon([(x, y - s * 0.65), (x + s * 0.65, y),
                           (x, y + s * 0.65), (x - s * 0.65, y)], fill=col)
            else:
                d.rectangle([x - s / 2, y - s / 2, x + s / 2, y + s / 2], fill=col)

    banners[:] = [b for b in banners if t - b["t0"] < b["life"]]
    for b in banners:
        age = t - b["t0"]
        p = age / b["life"]
        alpha = 1.0 if p < 0.6 else 1 - pr(p, 0.6, 1.0)
        scale = 1.26 - 0.26 * eo_back(min(1.0, age / 0.18))
        blit(L, b["sp"], b["x"], b["y"] - 74 * age, scale, alpha)

    if active:
        base.draw_touch_cursor(L, tcx, tcy, pressed, 1.0)

    draw_hud(L, moves, xp)
    anim_text(L, CAP1a, 2.30, 6.05, 268, t)
    anim_text(L, CAP1b, 2.42, 6.17, 372, t)
    anim_text(L, CAP2a, 6.35, 9.45, 240, t)
    anim_text(L, CAP2b, 6.47, 9.57, 356, t)
    draw_brand_pill(L, pr(t, 3.0, 3.4) * (1 - pr(t, 10.7, 11.0)))
    draw_win(L, t)
    return L


# ── feature scene ─────────────────────────────────────────────────────────
def feat_frame(t):
    fb = FEATS[0]
    for f in FEATS:
        if f["t0"] <= t < f["t1"]:
            fb = f
            break
    L = Image.fromarray(fb["bg"], "RGB").convert("RGBA")
    L.alpha_composite(GRID)
    bt = fb["t0"]
    kb = 1.0 + 0.07 * pr(t, bt, fb["t1"])
    entry = 1 + 0.05 * (1 - eo_cubic(pr(t, bt, bt + 0.35)))
    sc = kb * entry
    dy = -12 * pr(t, bt, fb["t1"])
    sp = fb["phone"]
    nw, nh = int(sp.width * sc), int(sp.height * sc)
    im = sp.resize((nw, nh), Image.LANCZOS) if abs(sc - 1) > 0.002 else sp
    L.alpha_composite(im, (int(540 - nw / 2), int(795 + dy - nh / 2)))

    anim_text(L, fb["label_sp"], bt + 0.02, None, 1552, t, dy0=30)
    anim_text(L, fb["kick_sp"], bt + 0.10, None, 1462, t, dy0=14)
    bw = int(170 * eo_cubic(pr(t, bt + 0.14, bt + 0.5)))
    if bw > 2:
        d = ImageDraw.Draw(L, "RGBA")
        d.rounded_rectangle([540 - bw // 2, 1612, 540 + bw // 2, 1624],
                            radius=6, fill=(*fb["acc"], 235))
    return L


# ── end card ──────────────────────────────────────────────────────────────
def end_frame(t):
    L = Image.fromarray(make_bg(VIOLET[:3]), "RGB").convert("RGBA")
    L.alpha_composite(GRID)
    d = ImageDraw.Draw(L, "RGBA")
    for p in CONF:
        age = t - T_END - p["delay"]
        if age <= 0:
            continue
        y = p["y0"] + p["vy"] * age
        if y > H + 30:
            continue
        x = p["x"] + p["sway"] * math.sin(p["ph"] + age * 2.2)
        a = int(150 * min(1, age / 0.25))
        s = p["sz"]
        rot = p["rot"] + p["vr"] * age
        pts = [(x + math.cos(rot + k * math.pi / 2) * s,
                y + math.sin(rot + k * math.pi / 2) * s) for k in range(4)]
        d.polygon(pts, fill=(*p["col"], a))

    p = pr(t, 14.55, 14.98)
    if p > 0:
        isc = (0.5 + 0.5 * eo_back(p))
        ia = pr(t, 14.55, 14.72)
        blit(L, ICON_GLOW, 540, 600, 1.0 + 0.05 * math.sin((t - 14.55) * 2.4), ia * 0.9)
        blit(L, ICON, 540, 600 + 4 * math.sin((t - 14.55) * 2.0), isc, ia)
        rp = pr(t, 14.9, 15.5)
        if rp < 1:
            blit(L, RING, 540, 600, 0.8 + 0.9 * eo_cubic(rp), (1 - rp) * 0.55)

    tp = pr(t, 14.85, 15.18)
    if tp > 0:
        blit(L, T_TITLE, 540, 850, 0.82 + 0.18 * eo_back(tp), pr(t, 14.85, 15.02))
    sp_ = pr(t, 15.05, 15.4)
    if sp_ > 0:
        yoff = (1 - eo_cubic(pr(t, 15.05, 15.35))) * 18
        blit(L, T_SUB, 540, 985 + yoff, 1.0, sp_)
    cp = pr(t, 15.25, 15.62)
    if cp > 0:
        pulse = 1.0 if t < 15.75 else 1 + 0.022 * math.sin((t - 15.75) * 2 * math.pi * 1.15)
        sc = (0.78 + 0.22 * eo_back(cp)) * pulse
        blit(L, T_CTA, 540, 1137, sc, pr(t, 15.25, 15.4))
    return L


# ── camera / transitions / post ───────────────────────────────────────────
def cam(t):
    z, dx, dy = 1.0, 0.0, 0.0
    if t < T_HOOK:
        z = 1.0 + 0.03 * pr(t, 0, T_HOOK)
    elif t < T_GAME1:
        base_z = 1.02 + 0.022 * pr(t, T_GAME0, T_GAME1)
        kick = 0.10 * (1 - eo_cubic(pr(t, T_GAME0, T_GAME0 + 0.45)))
        punches = sum(s * math.exp(-(t - t0) / 0.16) for t0, s in PUNCHES if t >= t0)
        z = base_z + kick + min(punches, 0.09)
        dx = 5.5 * math.sin(2 * math.pi * t / 6.5)
        dy = 4.0 * math.sin(2 * math.pi * t / 8.0 + 1.2)
    elif t < T_END:
        z = 1.02
        for f in FEATS:
            if f["t0"] <= t < f["t1"]:
                z += 0.05 * (1 - eo_cubic(pr(t, f["t0"], f["t0"] + 0.35)))
                break
        dx = 2.2 * math.sin(2 * math.pi * t / 5.0)
        dy = 1.8 * math.sin(t * 1.3)
    else:
        z = 1.0 + 0.045 * pr(t, T_END, DUR)
    return z, dx, dy


def flash_amt(t):
    a = 0.0
    for t0, pk in FLASHES:
        dt = t - t0
        if 0 <= dt < 0.13:
            a = max(a, pk * (1 - dt / 0.13))
    return a


def main():
    print("preparing assets...", flush=True)
    prepare()
    import imageio_ffmpeg
    ff = imageio_ffmpeg.get_ffmpeg_exe()
    cmd = [ff, "-y", "-f", "rawvideo", "-vcodec", "rawvideo", "-pix_fmt", "rgb24",
           "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
           "-c:v", "libx264", "-preset", "medium", "-crf", "18",
           "-pix_fmt", "yuv420p", "-profile:v", "high",
           "-movflags", "+faststart", str(OUT)]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stderr=subprocess.PIPE)
    dt = 1.0 / FPS
    print(f"rendering {TOTAL} frames...", flush=True)
    for i in range(TOTAL):
        t = i / FPS
        if t < T_HOOK:
            layer = hook_frame(t)
        elif t < T_GAME1:
            layer = game_frame(t, dt)
        elif t < T_END:
            layer = feat_frame(t)
        else:
            layer = end_frame(t)
        z, dx, dy = cam(t)
        layer = zp(layer, z, dx, dy)
        a = LUT[np.asarray(layer.convert("RGB"), dtype=np.uint8)].astype(np.float32)
        a *= VIG
        fa = flash_amt(t)
        if fa > 0:
            a = a * (1 - fa) + np.array([242, 247, 255], np.float32) * fa
        a += GRAIN[i % 4]
        fade = pr(t, 0, 0.12) * (1 - pr(t, DUR - 0.22, DUR))
        if fade < 1:
            a *= fade
        np.clip(a, 0, 255, out=a)
        proc.stdin.write(a.astype(np.uint8).tobytes())
        if (i + 1) % 180 == 0:
            print(f"  {i + 1}/{TOTAL} frames ({(i + 1) * 100 // TOTAL}%)", flush=True)
    proc.stdin.close()
    err = proc.stderr.read().decode("utf-8", "ignore")
    rc = proc.wait()
    if rc != 0:
        raise RuntimeError(f"ffmpeg failed (rc={rc}):\n{err[-800:]}")
    print(f"done -> {OUT} ({OUT.stat().st_size / 1e6:.1f} MB)")


if __name__ == "__main__":
    main()
