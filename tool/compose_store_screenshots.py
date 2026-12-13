"""
Composes studio-grade 1080x1920 Google Play Store & Apple App Store promotional
screenshots by framing real mobile gameplay captures inside a sleek modern phone bezel
with bold localized marketing headlines (both Turkish and English!).
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_TR = os.path.join(ROOT, "store_assets", "screenshots", "tr")
OUT_EN = os.path.join(ROOT, "store_assets", "screenshots", "en")

ACCENTS = {
    "emerald": ((92, 230, 186), (16, 201, 143), (5, 133, 92)),
    "amber": ((255, 207, 110), (255, 169, 31), (201, 112, 0)),
    "coral": ((255, 135, 157), (255, 77, 109), (194, 22, 68)),
    "azure": ((116, 179, 255), (43, 132, 255), (12, 82, 189)),
    "violet": ((193, 150, 255), (147, 84, 245), (96, 36, 194)),
}


def lerp_rgb(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))


def load_font(size, bold=True):
    candidates = (
        [
            "C:/Windows/Fonts/segoeuib.ttf",
            "C:/Windows/Fonts/arialbd.ttf",
        ]
        if bold
        else [
            "C:/Windows/Fonts/segoeui.ttf",
            "C:/Windows/Fonts/arial.ttf",
        ]
    )
    for p in candidates:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def draw_gradient(w, h, top_rgb, bot_rgb):
    img = Image.new("RGBA", (w, h), (*top_rgb, 255))
    px = img.load()
    for y in range(h):
        c = lerp_rgb(top_rgb, bot_rgb, y / max(1, h - 1))
        for x in range(w):
            px[x, y] = (*c, 255)
    return img


def add_glow(base, center, radius, rgb, alpha):
    ov = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    cx, cy = center
    d.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=(*rgb, alpha))
    ov = ov.filter(ImageFilter.GaussianBlur(radius * 0.45))
    return Image.alpha_composite(base, ov)


def compose_card(shot_path, out_path, badge_text, line1, line2, accent_key, crop_w=680):
    W, H = 1080, 1920
    light, main, dark = ACCENTS[accent_key]

    # Deep studio midnight backdrop with matching accent glow
    canvas = draw_gradient(W, H, (10, 15, 32), (18, 26, 52))
    canvas = add_glow(canvas, (W * 0.5, 220), 460, main, 95)
    canvas = add_glow(canvas, (W * 0.12, H * 0.85), 380, (43, 132, 255), 65)
    canvas = add_glow(canvas, (W * 0.88, H * 0.72), 360, (255, 77, 109), 55)

    # Subtle dot matrix texture
    dots = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dots)
    for y in range(24, H, 44):
        for x in range(24, W, 44):
            dd.ellipse([x - 1.5, y - 1.5, x + 1.5, y + 1.5], fill=(255, 255, 255, 20))
    canvas = Image.alpha_composite(canvas, dots)

    d = ImageDraw.Draw(canvas)
    f_badge = load_font(34, bold=True)
    f_head = load_font(78, bold=True)

    # Top tactile accent pill badge
    bb = d.textbbox((0, 0), badge_text, font=f_badge)
    bw = (bb[2] - bb[0]) + 64
    bh = 68
    bx = (W - bw) // 2
    by = 82
    d.rounded_rectangle([bx, by + 6, bx + bw, by + bh + 6], radius=34, fill=(*dark, 255))
    d.rounded_rectangle(
        [bx, by, bx + bw, by + bh],
        radius=34,
        fill=(*main, 255),
        outline=(255, 255, 255, 110),
        width=2,
    )
    d.text((bx + 32, by + 13), badge_text, font=f_badge, fill=(255, 255, 255, 255))

    # Bold 2-line centered marketing headline
    for idx, text in enumerate([line1, line2]):
        tb = d.textbbox((0, 0), text, font=f_head)
        tw = tb[2] - tb[0]
        tx = (W - tw) // 2
        ty = 182 + idx * 96
        d.text((tx, ty + 5), text, font=f_head, fill=(0, 0, 0, 120))
        d.text((tx, ty), text, font=f_head, fill=(246, 249, 255, 255))

    # Realistic sleek dark-titanium smartphone bezel showcasing the cropped mobile capture!
    with Image.open(shot_path) as raw:
        raw = raw.convert("RGBA")
        rw, rh = raw.size
        cw = min(rw, crop_w)
        left = (rw - cw) // 2
        cropped = raw.crop((left, 0, left + cw, rh))

        # Fit cleanly inside smartphone frame (fixed sleek portrait phone size)
        target_screen_w = 810
        target_screen_h = int(target_screen_w * (rh / cw))
        max_screen_h = 1380
        if target_screen_h > max_screen_h:
            target_screen_h = max_screen_h
            target_screen_w = int(target_screen_h * (cw / rh))
        screen_img = cropped.resize(
            (target_screen_w, target_screen_h), Image.Resampling.LANCZOS
        )

    screen_w, screen_h = screen_img.size
    bezel = 22
    phone_w = screen_w + bezel * 2
    phone_h = screen_h + bezel * 2
    px0 = (W - phone_w) // 2
    py0 = 420 + max(0, (1430 - phone_h) // 2)

    # Deep studio elevation shadow behind phone
    sh_ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh_ov).rounded_rectangle(
        [px0 - 6, py0 + 28, px0 + phone_w + 6, py0 + phone_h + 34],
        radius=66,
        fill=(0, 0, 0, 175),
    )
    sh_ov = sh_ov.filter(ImageFilter.GaussianBlur(34))
    canvas = Image.alpha_composite(canvas, sh_ov)

    # Outer metallic rim + dark titanium bezel body
    d = ImageDraw.Draw(canvas)
    d.rounded_rectangle(
        [px0 - 3, py0 - 3, px0 + phone_w + 3, py0 + phone_h + 3],
        radius=64,
        fill=(82, 98, 138, 255),
    )
    d.rounded_rectangle(
        [px0, py0, px0 + phone_w, py0 + phone_h],
        radius=61,
        fill=(18, 23, 38, 255),
    )

    # Clip real game screenshot into rounded phone screen
    sx0 = px0 + bezel
    sy0 = py0 + bezel
    mask = Image.new("L", (screen_w, screen_h), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, screen_w - 1, screen_h - 1],
        radius=44,
        fill=255,
    )
    canvas.paste(screen_img, (sx0, sy0), mask)

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    canvas.convert("RGB").save(out_path, quality=96)
    print(f"Saved {out_path}")


def main():
    if len(sys.argv) < 6:
        print("Usage: compose_store_screenshots.py shot1 shot2 shot3 shot4 shot5")
        sys.exit(1)

    shots = sys.argv[1:6]

    specs_tr = [
        ("01_oynanis_suresiz.png", "SÜRE STRESİ YOK", "KAYDIR & ÇÖZ", "SAF ZEKA KEYFİ", "emerald"),
        ("02_akilli_ipucu.png", "AKILLI CANLI ÇÖZÜCÜ", "TAKILDIĞINDA", "ANINDA İPUCU!", "amber"),
        ("03_gunluk_lig.png", "30 KİŞİLİK REKABET", "KOMBO YAP, TIRMAN", "1. ÖDÜLÜNÜ KAP!", "coral"),
        ("04_750_seviye.png", "15 BÖLÜM • 750 SEVİYE", "ZOR & USTA", "LABİRENTLERİ AŞ!", "violet"),
        ("05_temalar_cevrimdisi.png", "KOYU TEMA & ÇEVRİMDIŞI", "HER AN HER YERDE", "AKICI BULMACA!", "azure"),
    ]

    specs_en = [
        ("01_gameplay_notimer.png", "NO STRESSFUL TIMER", "SLIDE & SHRED", "PURE STRATEGY!", "emerald"),
        ("02_smart_hint.png", "LIVE SMART SOLVER", "STUCK ON A KNOT?", "INSTANT HINT!", "amber"),
        ("03_daily_league.png", "30-PLAYER DAILY LEAGUE", "CHAIN COMBO XP", "WIN THE CROWN!", "coral"),
        ("04_750_levels.png", "15 CHAPTERS • 750 LEVELS", "CONQUER HARD", "& BOSS PUZZLES!", "violet"),
        ("05_themes_offline.png", "DARK MODE & OFFLINE", "SILKY SMOOTH", "ANYTIME PLAY!", "azure"),
    ]

    crop_widths = [720, 720, 680, 680, 560]

    for i in range(5):
        fname, badge, l1, l2, acc = specs_tr[i]
        compose_card(shots[i], os.path.join(OUT_TR, fname), badge, l1, l2, acc, crop_w=crop_widths[i])

        fname_e, badge_e, l1_e, l2_e, acc_e = specs_en[i]
        compose_card(shots[i], os.path.join(OUT_EN, fname_e), badge_e, l1_e, l2_e, acc_e, crop_w=crop_widths[i])


if __name__ == "__main__":
    main()
