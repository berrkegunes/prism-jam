"""
Generates crisp, studio-grade 4x supersampled brand graphics for Prism Jam:
- 1024x1024 master App Icon & 512x512 Google Play Store Icon
- All Android mipmap-* ic_launcher.png sizes
- All iOS AppIcon.appiconset PNG sizes
- Web favicon & PWA icons
- 1024x500 Google Play Store Feature Graphic
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

COLORS = {
    "coral": ((255, 135, 157), (255, 77, 109), (194, 22, 68)),
    "azure": ((116, 179, 255), (43, 132, 255), (12, 82, 189)),
    "emerald": ((92, 230, 186), (16, 201, 143), (5, 133, 92)),
    "amber": ((255, 207, 110), (255, 169, 31), (201, 112, 0)),
    "violet": ((193, 150, 255), (147, 84, 245), (96, 36, 194)),
}


def lerp_rgb(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))


def draw_vertical_gradient(img, top_rgb, bot_rgb):
    w, h = img.size
    px = img.load()
    for y in range(h):
        c = lerp_rgb(top_rgb, bot_rgb, y / max(1, h - 1))
        for x in range(w):
            px[x, y] = (*c, 255)


def add_radial_glow(base, center, radius, rgb, alpha):
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    cx, cy = center
    d.ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius],
        fill=(*rgb, alpha),
    )
    overlay = overlay.filter(ImageFilter.GaussianBlur(radius * 0.45))
    return Image.alpha_composite(base, overlay)


def draw_beveled_block(base, rect, color_key, radius, lip_h, glyph=None):
    light, main, dark = COLORS[color_key]
    x0, y0, x1, y1 = rect

    # Soft glow/drop shadow
    sh = Image.new("RGBA", base.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.rounded_rectangle(
        [x0, y0 + lip_h * 1.4, x1, y1 + lip_h * 1.5],
        radius=radius,
        fill=(0, 0, 0, 110),
    )
    sh = sh.filter(ImageFilter.GaussianBlur(radius * 0.35))
    base.alpha_composite(sh)

    # 3D bottom lip
    d = ImageDraw.Draw(base)
    d.rounded_rectangle(
        [x0, y0 + lip_h, x1, y1 + lip_h],
        radius=radius,
        fill=(*dark, 255),
    )

    # Gradient face clipped to rounded rect
    bw, bh = int(x1 - x0), int(y1 - y0)
    face = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    fpx = face.load()
    for yy in range(bh):
        t = min(1.0, yy / max(1, bh * 0.55))
        c = lerp_rgb(light, main, t)
        for xx in range(bw):
            fpx[xx, yy] = (*c, 255)

    mask = Image.new("L", (bw, bh), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([0, 0, bw - 1, bh - 1], radius=radius, fill=255)
    base.paste(face, (int(x0), int(y0)), mask)

    # Crisp specular border
    d = ImageDraw.Draw(base)
    d.rounded_rectangle(
        [x0, y0, x1, y1],
        radius=radius,
        outline=(255, 255, 255, 115),
        width=max(2, int(radius * 0.12)),
    )

    # Top gloss bar
    gloss_pad = radius * 0.55
    d.rounded_rectangle(
        [x0 + gloss_pad, y0 + radius * 0.25, x1 - gloss_pad, y0 + radius * 0.42],
        radius=max(2, int(radius * 0.1)),
        fill=(255, 255, 255, 70),
    )

    # Optional crisp geometric colorblind symbol in center
    if glyph:
        cx = (x0 + x1) / 2
        cy = (y0 + y1) / 2
        r = min(bw, bh) * 0.23
        sw = max(4, int(r * 0.18))
        col = (255, 255, 255, 130)
        if glyph == "circle":
            d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=col, width=sw)
        elif glyph == "diamond":
            pts = [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
            d.polygon(pts, outline=col, width=sw)
        elif glyph == "triangle":
            pts = [(cx, cy - r), (cx + r * 0.95, cy + r * 0.8), (cx - r * 0.95, cy + r * 0.8)]
            d.polygon(pts, outline=col, width=sw)
        elif glyph == "square":
            d.rounded_rectangle(
                [cx - r * 0.82, cy - r * 0.82, cx + r * 0.82, cy + r * 0.82],
                radius=r * 0.2,
                outline=col,
                width=sw,
            )


def render_app_icon():
    # Render at 2048x2048 (2x supersample) -> downsample to 1024x1024 for razor-sharp AA
    S = 2048
    img = Image.new("RGBA", (S, S), (11, 16, 32, 255))
    draw_vertical_gradient(img, (16, 24, 48), (9, 13, 27))

    # Atmospheric prism glows
    img = add_radial_glow(img, (S * 0.82, S * 0.18), S * 0.42, (43, 132, 255), 85)
    img = add_radial_glow(img, (S * 0.20, S * 0.85), S * 0.40, (255, 77, 109), 75)
    img = add_radial_glow(img, (S * 0.78, S * 0.78), S * 0.35, (16, 201, 143), 65)

    d = ImageDraw.Draw(img)

    # Outer sleek board frame
    margin = int(S * 0.105)
    frame_r = int(S * 0.145)
    d.rounded_rectangle(
        [margin, margin + 28, S - margin, S - margin + 28],
        radius=frame_r,
        fill=(6, 9, 18, 255),
    )
    d.rounded_rectangle(
        [margin, margin, S - margin, S - margin],
        radius=frame_r,
        fill=(40, 52, 89, 255),
        outline=(90, 112, 168, 120),
        width=8,
    )

    # Inner recessed board well (3x3 grid inside icon for bold, unmistakable mobile readability!)
    well_m = int(S * 0.165)
    well_r = int(S * 0.08)
    d.rounded_rectangle(
        [well_m, well_m, S - well_m, S - well_m],
        radius=well_r,
        fill=(16, 23, 43, 255),
    )

    # Subtle 3x3 recessed cells
    grid_span = S - 2 * well_m
    cell = grid_span / 3.0
    pad = cell * 0.075
    for r in range(3):
        for c in range(3):
            x0 = well_m + c * cell + pad
            y0 = well_m + r * cell + pad
            x1 = well_m + (c + 1) * cell - pad
            y1 = well_m + (r + 1) * cell - pad
            d.rounded_rectangle(
                [x0, y0, x1, y1],
                radius=int(cell * 0.16),
                fill=(25, 35, 63, 255),
                outline=(40, 53, 92, 255),
                width=4,
            )

    # Glowing exit gates integrated into the frame rim!
    gate_t = int(S * 0.042)
    # Top Coral Gate (cols 0..2)
    img = add_radial_glow(img, (well_m + cell, well_m), cell * 0.65, (255, 77, 109), 115)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(
        [well_m + pad, well_m - gate_t - 6, well_m + 2 * cell - pad, well_m + 4],
        radius=gate_t // 2,
        fill=(255, 77, 109, 255),
        outline=(255, 190, 204, 200),
        width=4,
    )
    # Right Azure Gate (rows 0..2)
    img = add_radial_glow(img, (S - well_m, well_m + cell), cell * 0.65, (43, 132, 255), 115)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(
        [S - well_m - 4, well_m + pad, S - well_m + gate_t + 6, well_m + 2 * cell - pad],
        radius=gate_t // 2,
        fill=(43, 132, 255, 255),
        outline=(170, 212, 255, 200),
        width=4,
    )
    # Bottom Amber Gate (cols 1..3)
    d.rounded_rectangle(
        [well_m + cell + pad, S - well_m - 4, S - well_m - pad, S - well_m + gate_t + 6],
        radius=gate_t // 2,
        fill=(255, 169, 31, 255),
        outline=(255, 230, 170, 200),
        width=4,
    )
    # Left Emerald Gate (rows 1..3)
    d.rounded_rectangle(
        [well_m - gate_t - 6, well_m + cell + pad, well_m + 4, S - well_m - pad],
        radius=gate_t // 2,
        fill=(16, 201, 143, 255),
        outline=(165, 245, 218, 200),
        width=4,
    )

    # 4 iconic sculpted Prism Jam blocks arranged in the signature pinwheel!
    bpad = cell * 0.06
    br = int(cell * 0.22)
    lip = int(cell * 0.11)

    # Coral 1x2 (top-left)
    draw_beveled_block(
        img,
        (well_m + bpad, well_m + bpad, well_m + 2 * cell - bpad, well_m + cell - bpad - lip * 0.4),
        "coral",
        br,
        lip,
        glyph="circle",
    )
    # Azure 2x1 (top-right)
    draw_beveled_block(
        img,
        (well_m + 2 * cell + bpad, well_m + bpad, well_m + 3 * cell - bpad, well_m + 2 * cell - bpad - lip * 0.4),
        "azure",
        br,
        lip,
        glyph="diamond",
    )
    # Emerald 2x1 (bottom-left)
    draw_beveled_block(
        img,
        (well_m + bpad, well_m + cell + bpad, well_m + cell - bpad, well_m + 3 * cell - bpad - lip * 0.4),
        "emerald",
        br,
        lip,
        glyph="triangle",
    )
    # Amber 1x2 (bottom-right)
    draw_beveled_block(
        img,
        (well_m + cell + bpad, well_m + 2 * cell + bpad, well_m + 3 * cell - bpad, well_m + 3 * cell - bpad - lip * 0.4),
        "amber",
        br,
        lip,
        glyph="square",
    )
    # Center Violet 1x1 jewel!
    draw_beveled_block(
        img,
        (well_m + cell + bpad, well_m + cell + bpad, well_m + 2 * cell - bpad, well_m + 2 * cell - bpad - lip * 0.4),
        "violet",
        br,
        lip,
        glyph="diamond",
    )

    return img.resize((1024, 1024), Image.Resampling.LANCZOS)


def render_feature_graphic(icon_1024):
    # Exact 1024x500 Google Play Store Feature Graphic (rendered at 2048x1000 -> downsampled)
    W, H = 2048, 1000
    img = Image.new("RGBA", (W, H), (11, 16, 32, 255))
    draw_vertical_gradient(img, (13, 19, 38), (22, 31, 58))

    img = add_radial_glow(img, (W * 0.25, H * 0.50), H * 0.72, (43, 132, 255), 100)
    img = add_radial_glow(img, (W * 0.85, H * 0.20), H * 0.60, (255, 77, 109), 85)
    img = add_radial_glow(img, (W * 0.75, H * 0.85), H * 0.55, (16, 201, 143), 75)

    # Subtle dot matrix texture (properly alpha-composited)
    dots = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dots)
    for y in range(28, H, 56):
        for x in range(28, W, 56):
            dd.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 255, 255, 24))
    img = Image.alpha_composite(img, dots)

    # Place rounded icon badge cleanly on the left showcase side
    badge_size = 660
    badge = icon_1024.resize((badge_size, badge_size), Image.Resampling.LANCZOS)
    mask = Image.new("L", (badge_size, badge_size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, badge_size - 1, badge_size - 1], radius=145, fill=255
    )

    bx, by = 180, (H - badge_size) // 2
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        [bx, by + 24, bx + badge_size, by + badge_size + 24],
        radius=145,
        fill=(0, 0, 0, 150),
    )
    sh = sh.filter(ImageFilter.GaussianBlur(36))
    img.alpha_composite(sh)
    img.paste(badge, (bx, by), mask)

    # Crisp right-side title & tagline
    tx = bx + badge_size + 115
    d = ImageDraw.Draw(img)
    font_paths = [
        "C:/Windows/Fonts/segoeuib.ttf",
        "C:/Windows/Fonts/arialbd.ttf",
    ]
    font_path = next((p for p in font_paths if os.path.exists(p)), None)
    if font_path:
        f_title = ImageFont.truetype(font_path, 156)
        f_sub = ImageFont.truetype(font_path, 52)
        f_pill = ImageFont.truetype(font_path, 42)
    else:
        f_title = ImageFont.load_default()
        f_sub = ImageFont.load_default()
        f_pill = ImageFont.load_default()

    d.text((tx, 250), "PRISM JAM", font=f_title, fill=(246, 248, 255, 255))
    d.text((tx + 6, 445), "750+ Pure Logic Slide Puzzles", font=f_sub, fill=(158, 178, 222, 255))

    # Three sleek color feature pills
    pills = [
        ("NO TIMER", "emerald"),
        ("DAILY LEAGUE", "amber"),
        ("OFFLINE", "azure"),
    ]
    px_cursor = tx + 4
    py = 565
    for label, ckey in pills:
        _, main, dark = COLORS[ckey]
        bbox = d.textbbox((0, 0), label, font=f_pill)
        tw = bbox[2] - bbox[0]
        pw = tw + 64
        ph = 86
        d.rounded_rectangle([px_cursor, py + 8, px_cursor + pw, py + ph + 8], radius=24, fill=(*dark, 255))
        d.rounded_rectangle([px_cursor, py, px_cursor + pw, py + ph], radius=24, fill=(*main, 255))
        d.text((px_cursor + 32, py + 18), label, font=f_pill, fill=(255, 255, 255, 255))
        px_cursor += pw + 24

    return img.resize((1024, 500), Image.Resampling.LANCZOS)


def main():
    store_dir = os.path.join(ROOT, "store_assets")
    os.makedirs(store_dir, exist_ok=True)

    icon_1024 = render_app_icon()
    icon_1024.save(os.path.join(store_dir, "app_icon_1024.png"))
    icon_1024.resize((512, 512), Image.Resampling.LANCZOS).save(
        os.path.join(store_dir, "play_store_icon_512.png")
    )

    feature = render_feature_graphic(icon_1024)
    feature.save(os.path.join(store_dir, "feature_graphic_1024x500.png"))

    # Install Android mipmap launcher icons
    android_sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    res_dir = os.path.join(ROOT, "android", "app", "src", "main", "res")
    for folder, sz in android_sizes.items():
        out_path = os.path.join(res_dir, folder, "ic_launcher.png")
        if os.path.isdir(os.path.dirname(out_path)):
            icon_1024.resize((sz, sz), Image.Resampling.LANCZOS).save(out_path)

    # Install iOS AppIcon.appiconset icons (RGB without alpha per Apple App Store requirement!)
    ios_rgb = icon_1024.convert("RGB")
    ios_dir = os.path.join(
        ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset"
    )
    if os.path.isdir(ios_dir):
        for fname in os.listdir(ios_dir):
            if fname.lower().endswith(".png"):
                fpath = os.path.join(ios_dir, fname)
                with Image.open(fpath) as existing:
                    sz = existing.size
                ios_rgb.resize(sz, Image.Resampling.LANCZOS).save(fpath)

    # Install Web favicon & PWA icons
    web_dir = os.path.join(ROOT, "web")
    if os.path.isdir(web_dir):
        icon_1024.resize((64, 64), Image.Resampling.LANCZOS).save(
            os.path.join(web_dir, "favicon.png")
        )
        icons_dir = os.path.join(web_dir, "icons")
        if os.path.isdir(icons_dir):
            for name, sz in [
                ("Icon-192.png", 192),
                ("Icon-512.png", 512),
                ("Icon-maskable-192.png", 192),
                ("Icon-maskable-512.png", 512),
            ]:
                icon_1024.resize((sz, sz), Image.Resampling.LANCZOS).save(
                    os.path.join(icons_dir, name)
                )

    print("SUCCESS: Generated App Icon, Feature Graphic, and installed all Android/iOS/Web icons!")


if __name__ == "__main__":
    main()
