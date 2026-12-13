"""
Generates a studio-grade 1080x1920 60fps vertical TikTok / Reels / Shorts MP4 video
for Prism Jam featuring authentic Level 9 ('Donmuş Kavşak') gameplay, real game WAV SFX,
subtle lo-fi groove audio, 2.5D glossy blocks, ice-shatter effects, 5x Combo XP chain,
and a high-converting Google Play end-card.
"""

import math
import os
import random
import subprocess
import wave
from pathlib import Path

import imageio_ffmpeg
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(r"C:\Users\berrk\.gemini\antigravity\scratch\prism_jam")
SFX_DIR = ROOT / "assets" / "sfx"
ICON_PATH = ROOT / "store_assets" / "play_store_icon_512.png"
OUT_DIR = ROOT / "store_assets" / "tiktok"
OUT_DIR.mkdir(parents=True, exist_ok=True)
OUT_MP4 = OUT_DIR / "prism_jam_tiktok_01.mp4"
TEMP_WAV = OUT_DIR / "_temp_mix.wav"

W, H = 1080, 1920
FPS = 60
DURATION = 18.0
TOTAL_FRAMES = int(FPS * DURATION)

# Brand Prism Colors (main, light, dark, glow) matching lib/core/prism_colors.dart
COLORS = {
    "coral": ((255, 77, 109), (255, 133, 155), (186, 30, 62), (255, 77, 109)),
    "azure": ((47, 134, 255), (118, 179, 255), (18, 82, 186), (47, 134, 255)),
    "emerald": ((22, 209, 134), (105, 240, 184), (9, 138, 84), (22, 209, 134)),
    "amber": ((255, 176, 32), (255, 213, 118), (191, 116, 6), (255, 176, 32)),
    "violet": ((155, 93, 255), (200, 162, 255), (96, 42, 189), (155, 93, 255)),
    "teal": ((0, 201, 219), (102, 234, 245), (0, 128, 145), (0, 201, 219)),
}


def load_font(size: int, bold: bool = True) -> ImageFont.FreeTypeFont:
    candidates = (
        [r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\arialbd.ttf"]
        if bold
        else [r"C:\Windows\Fonts\segoeui.ttf", r"C:\Windows\Fonts\arial.ttf"]
    )
    for p in candidates:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


FONT_HOOK_LG = load_font(62, True)
FONT_HOOK_MD = load_font(48, True)
FONT_PILL = load_font(28, True)
FONT_HUD_TITLE = load_font(26, True)
FONT_HUD_MOVES = load_font(36, True)
FONT_BANNER = load_font(44, True)
FONT_ICE = load_font(34, True)
FONT_END_TITLE = load_font(84, True)
FONT_END_SUB = load_font(34, True)
FONT_CTA = load_font(42, True)
FONT_WATERMARK = load_font(26, True)


def ease_out_cubic(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return 1.0 - (1.0 - t) ** 3


def ease_in_out_cubic(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return 4 * t * t * t if t < 0.5 else 1 - ((-2 * t + 2) ** 3) / 2


def ease_out_back(t: float) -> float:
    t = max(0.0, min(1.0, t))
    c1 = 1.70158
    c3 = c1 + 1.0
    return 1.0 + c3 * ((t - 1.0) ** 3) + c1 * ((t - 1.0) ** 2)


# ── Board Geometry (6x6 Level 9: Donmuş Kavşak) ─────────────────────────────
ROWS, COLS = 6, 6
CELL = 128
GRID_W = COLS * CELL  # 768
GRID_H = ROWS * CELL  # 768
GRID_X = (W - GRID_W) // 2  # 156
GRID_Y = 635
FRAME_PAD = 34

GATES = [
    {"id": "g1", "side": "top", "start": 1, "len": 2, "color": "emerald"},
    {"id": "g2", "side": "right", "start": 1, "len": 2, "color": "coral"},
    {"id": "g3", "side": "bottom", "start": 2, "len": 2, "color": "azure"},
    {"id": "g4", "side": "left", "start": 3, "len": 2, "color": "violet"},
]

INITIAL_BLOCKS = [
    {
        "id": "b1",
        "color": "coral",
        "r": 1.0,
        "c": 3.0,
        "shape": [(0, 0), (0, 1)],
        "axis": "free",
        "ice": 0,
        "glyph": "circle",
    },
    {
        "id": "b2",
        "color": "emerald",
        "r": 0.0,
        "c": 1.0,
        "shape": [(0, 0), (1, 0)],
        "axis": "free",
        "ice": 0,
        "glyph": "triangle",
    },
    {
        "id": "b3",
        "color": "violet",
        "r": 3.0,
        "c": 1.0,
        "shape": [(0, 0), (1, 0), (1, 1)],
        "axis": "free",
        "ice": 2,
        "glyph": "star",
    },
    {
        "id": "b4",
        "color": "coral",
        "r": 2.0,
        "c": 2.0,
        "shape": [(0, 0), (0, 1)],
        "axis": "horizontal",
        "ice": 0,
        "glyph": "circle",
    },
    {
        "id": "b5",
        "color": "azure",
        "r": 4.0,
        "c": 3.0,
        "shape": [(0, 0), (0, 1)],
        "axis": "free",
        "ice": 0,
        "glyph": "diamond",
    },
]

# Choreographed timeline (every single move is 100% legal in real Level 9!)
# Format:
#  - cursor_move: move touch indicator smoothly
#  - bump: tap frozen block -> shake + "DONMUŞ!"
#  - exit: drag block along waypoints -> exit gate -> burst + combo XP + ice crack!
TIMELINE = [
    # 1.85s: Relatable hook — tap frozen violet L-block -> BUMP!
    {
        "type": "bump",
        "block": "b3",
        "t0": 1.75,
        "t1": 2.35,
        "dir": (0.0, -0.18),
    },
    # 3.15s: Move 1 — Coral b1 slides RIGHT out g2 (+5 XP, Ice 2 -> 1!)
    {
        "type": "exit",
        "block": "b1",
        "gate": "g2",
        "t0": 3.05,
        "t_exit": 3.70,
        "t_end": 4.15,
        "path": [(1.0, 3.0), (1.0, 4.0)],
        "exit_vec": (0.0, 2.2),
        "combo": 1,
        "xp": 5,
        "cracks_ice": True,
    },
    # 4.85s: Move 2 — Coral Rail b4 slides RIGHT out g2 (KOMBO x2 +10 XP, Ice 1 -> 0 MELTED!)
    {
        "type": "exit",
        "block": "b4",
        "gate": "g2",
        "t0": 4.70,
        "t_exit": 5.45,
        "t_end": 5.90,
        "path": [(2.0, 2.0), (2.0, 4.0)],
        "exit_vec": (0.0, 2.2),
        "combo": 2,
        "xp": 10,
        "cracks_ice": True,
    },
    # 6.65s: Move 3 — Emerald b2 slides UP out g1 (KOMBO x3 +15 XP)
    {
        "type": "exit",
        "block": "b2",
        "gate": "g1",
        "t0": 6.50,
        "t_exit": 7.10,
        "t_end": 7.55,
        "path": [(0.0, 1.0), (0.0, 1.0)],
        "exit_vec": (-2.2, 0.0),
        "combo": 3,
        "xp": 15,
        "cracks_ice": False,
    },
    # 8.20s: Move 4 — Thawed Violet L-block b3 slides LEFT out g4 (KOMBO x4 +20 XP!)
    {
        "type": "exit",
        "block": "b3",
        "gate": "g4",
        "t0": 8.05,
        "t_exit": 8.80,
        "t_end": 9.25,
        "path": [(3.0, 1.0), (3.0, 0.0)],
        "exit_vec": (0.0, -2.2),
        "combo": 4,
        "xp": 20,
        "cracks_ice": False,
    },
    # 9.95s: Move 5 — Azure b5 glides smoothly around 90° corner LEFT -> DOWN out g3 (KOMBO x5 +25 XP + WIN!)
    {
        "type": "exit",
        "block": "b5",
        "gate": "g3",
        "t0": 9.80,
        "t_exit": 11.05,
        "t_end": 11.50,
        "path": [(4.0, 3.0), (4.0, 2.0), (5.0, 2.0)],
        "exit_vec": (2.2, 0.0),
        "combo": 5,
        "xp": 25,
        "cracks_ice": False,
        "is_win": True,
    },
]


# ── Audio Mixing (Real Game WAV SFX + Subtle Modern Lo-Fi Synth Groove) ─────
def load_wav_mono_48k(path: Path) -> np.ndarray:
    with wave.open(str(path), "rb") as wf:
        sr = wf.getframerate()
        ch = wf.getnchannels()
        sw = wf.getsampwidth()
        raw = wf.readframes(wf.getnframes())
    if sw == 2:
        data = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    else:
        data = (np.frombuffer(raw, dtype=np.uint8).astype(np.float32) - 128.0) / 128.0
    if ch > 1:
        data = data.reshape(-1, ch).mean(axis=1)
    if sr != 48000:
        new_len = int(round(len(data) * 48000 / sr))
        x_old = np.linspace(0, 1, len(data), endpoint=False)
        x_new = np.linspace(0, 1, new_len, endpoint=False)
        data = np.interp(x_new, x_old, data).astype(np.float32)
    return data


def build_audio_track(out_wav: Path):
    sr = 48000
    n_samples = int(sr * DURATION)
    left = np.zeros(n_samples, dtype=np.float32)
    right = np.zeros(n_samples, dtype=np.float32)

    # 1. Subtle, warm modern puzzle synth pulse (116 BPM C-Major pentatonic pad + soft kick/hat)
    t_arr = np.arange(n_samples, dtype=np.float32) / sr
    bpm = 116.0
    beat_sec = 60.0 / bpm

    # Soft warm sub-chord progression: Cmaj7 -> Am7 -> Fmaj7 -> G6 (1 bar each)
    chords = [
        [261.63, 329.63, 392.00, 493.88],
        [220.00, 261.63, 329.63, 392.00],
        [174.61, 220.00, 261.63, 329.63],
        [196.00, 246.94, 293.66, 392.00],
    ]
    bar_sec = beat_sec * 4.0
    pad = np.zeros(n_samples, dtype=np.float32)
    for bar_idx in range(int(DURATION / bar_sec) + 1):
        t0 = bar_idx * bar_sec
        s0 = int(t0 * sr)
        s1 = min(n_samples, int((t0 + bar_sec) * sr))
        if s0 >= n_samples:
            break
        lt = np.arange(s1 - s0, dtype=np.float32) / sr
        env = np.minimum(lt / 0.12, 1.0) * np.exp(-lt * 0.45)
        chord_sig = np.zeros_like(lt)
        for freq in chords[bar_idx % len(chords)]:
            chord_sig += np.sin(2 * np.pi * freq * lt) * 0.25
            chord_sig += np.sin(2 * np.pi * (freq * 0.5) * lt) * 0.12
        pad[s0:s1] += chord_sig * env * 0.075

    # Soft punchy lo-fi kick on beats 1 & 3 + delicate snap on 2 & 4
    rng = np.random.default_rng(42)
    perc = np.zeros(n_samples, dtype=np.float32)
    beat_idx = 0
    while beat_idx * beat_sec < DURATION - 0.5:
        s0 = int(beat_idx * beat_sec * sr)
        if beat_idx % 2 == 0:
            # Soft kick
            kl = min(int(0.14 * sr), n_samples - s0)
            kt = np.arange(kl, dtype=np.float32) / sr
            freq_env = 52.0 + 95.0 * np.exp(-kt * 32.0)
            phase = 2 * np.pi * np.cumsum(freq_env) / sr
            perc[s0 : s0 + kl] += np.sin(phase) * np.exp(-kt * 18.0) * 0.13
        else:
            # Soft muted rim/hat
            hl = min(int(0.045 * sr), n_samples - s0)
            ht = np.arange(hl, dtype=np.float32) / sr
            noise = rng.standard_normal(hl).astype(np.float32)
            perc[s0 : s0 + hl] += noise * np.exp(-ht * 65.0) * 0.032
        beat_idx += 1

    # Gentle master fade in/out on background music
    bgm_env = np.minimum(t_arr / 0.4, 1.0) * np.minimum((DURATION - t_arr) / 1.2, 1.0)
    bgm = (pad + perc) * bgm_env
    left += bgm
    right += bgm

    # 2. Mix REAL Prism Jam SFX at exact choreographed timestamps!
    def add_sfx(filename: str, at_sec: float, gain: float = 0.85, pan: float = 0.0):
        p = SFX_DIR / filename
        if not p.exists():
            return
        sig = load_wav_mono_48k(p) * gain
        s0 = int(at_sec * sr)
        s1 = min(n_samples, s0 + len(sig))
        if s0 < 0 or s0 >= n_samples:
            return
        seg = sig[: s1 - s0]
        gl = math.sqrt(0.5 * (1.0 - pan))
        gr = math.sqrt(0.5 * (1.0 + pan))
        left[s0:s1] += seg * gl
        right[s0:s1] += seg * gr

    # Intro subtle pop
    add_sfx("ui_tap.wav", 0.20, 0.55)

    for ev in TIMELINE:
        if ev["type"] == "bump":
            add_sfx("pickup.wav", ev["t0"], 0.65, -0.2)
            add_sfx("bump.wav", ev["t0"] + 0.16, 0.90, -0.2)
        elif ev["type"] == "exit":
            add_sfx("pickup.wav", ev["t0"], 0.70)
            combo_idx = min(5, ev["combo"] - 1)
            pan = (ev["combo"] - 3) * 0.12
            add_sfx(f"exit_{combo_idx}.wav", ev["t_exit"], 0.98, pan)
            if ev.get("cracks_ice"):
                add_sfx("ice_crack.wav", ev["t_exit"] + 0.10, 0.88, -0.15)
            if ev.get("is_win"):
                add_sfx("win.wav", ev["t_end"] + 0.12, 0.95)

    # Soft peak limiter
    stereo = np.stack([left, right], axis=1)
    peak = np.max(np.abs(stereo))
    if peak > 0.92:
        stereo *= 0.92 / peak
    pcm = np.clip(stereo * 32767.0, -32768, 32767).astype(np.int16)

    with wave.open(str(out_wav), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


# ── Pre-rendered Crisp Static Base Layer ─────────────────────────────────────
def build_static_backdrop() -> Image.Image:
    # Smooth midnight neon gradient (fast NumPy generation)
    y_grad = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    x_grad = np.linspace(0.0, 1.0, W, dtype=np.float32)[None, :]
    c_top = np.array([10, 15, 32], dtype=np.float32)
    c_bot = np.array([22, 31, 61], dtype=np.float32)
    arr = np.broadcast_to(
        c_top[None, None, :] * (1.0 - y_grad[:, :, None]) + c_bot[None, None, :] * y_grad[:, :, None],
        (H, W, 3),
    ).copy()

    # Ambient neon glow blobs behind board
    def add_glow(cx, cy, rad, rgb, strength):
        dx = (x_grad * W - cx) / rad
        dy = (y_grad * H - cy) / rad
        d2 = dx * dx + dy * dy
        g = np.exp(-d2 * 1.6) * strength
        arr[:, :, 0] += g * rgb[0]
        arr[:, :, 1] += g * rgb[1]
        arr[:, :, 2] += g * rgb[2]

    add_glow(190, 520, 420, (155, 93, 255), 0.18)
    add_glow(920, 1180, 440, (47, 134, 255), 0.16)
    add_glow(540, 1580, 380, (22, 209, 134), 0.12)

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    return img


def draw_star_poly(cx: float, cy: float, r_out: float, r_in: float) -> list[tuple[float, float]]:
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rad = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
    return pts


def draw_snowflake(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color, width: int = 3):
    for i in range(3):
        ang = i * math.pi / 3
        dx = math.cos(ang) * r
        dy = math.sin(ang) * r
        draw.line([(cx - dx, cy - dy), (cx + dx, cy + dy)], fill=color, width=width)
        # small branches
        for s in (-1, 1):
            bx = cx + s * dx * 0.62
            by = cy + s * dy * 0.62
            for b_ang in (ang + 0.65, ang - 0.65):
                draw.line(
                    [(bx, by), (bx + s * math.cos(b_ang) * r * 0.34, by + s * math.sin(b_ang) * r * 0.34)],
                    fill=color,
                    width=max(2, width - 1),
                )


def build_board_layer() -> tuple[Image.Image, Image.Image]:
    """Pre-renders the crisp static board + shadow and glowing gate bloom ONCE for 60fps speed."""
    board = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gx, gy = GRID_X, GRID_Y

    # Soft outer shadow
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle(
        [gx - FRAME_PAD, gy - FRAME_PAD + 14, gx + GRID_W + FRAME_PAD, gy + GRID_H + FRAME_PAD + 18],
        radius=42,
        fill=(0, 0, 0, 155),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(18))
    board.alpha_composite(shadow)

    draw = ImageDraw.Draw(board)
    # 3D bottom lip of board frame
    draw.rounded_rectangle(
        [gx - FRAME_PAD, gy - FRAME_PAD + 10, gx + GRID_W + FRAME_PAD, gy + GRID_H + FRAME_PAD + 12],
        radius=40,
        fill=(12, 17, 32, 255),
    )
    # Main beveled dark board frame
    draw.rounded_rectangle(
        [gx - FRAME_PAD, gy - FRAME_PAD, gx + GRID_W + FRAME_PAD, gy + GRID_H + FRAME_PAD],
        radius=38,
        fill=(24, 33, 59, 255),
        outline=(55, 72, 115, 255),
        width=3,
    )
    # Inner recessed playfield
    draw.rounded_rectangle(
        [gx - 6, gy - 6, gx + GRID_W + 6, gy + GRID_H + 6],
        radius=22,
        fill=(14, 20, 38, 255),
    )
    # Grid cells
    for rr in range(ROWS):
        for cc in range(COLS):
            cx0 = gx + cc * CELL + 6
            cy0 = gy + rr * CELL + 6
            draw.rounded_rectangle(
                [cx0, cy0, cx0 + CELL - 12, cy0 + CELL - 12],
                radius=14,
                fill=(22, 31, 56, 255),
                outline=(34, 47, 82, 200),
                width=2,
            )

    # Pre-rendered gate glow bloom layer
    glow_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow_layer)
    gate_thick = 22
    for g in GATES:
        main, light, dark, glow = COLORS[g["color"]]
        side, st, ln = g["side"], g["start"], g["len"]
        if side == "top":
            rect = [gx + st * CELL + 8, gy - FRAME_PAD + 4, gx + (st + ln) * CELL - 8, gy - FRAME_PAD + 4 + gate_thick]
        elif side == "bottom":
            rect = [gx + st * CELL + 8, gy + GRID_H + FRAME_PAD - 4 - gate_thick, gx + (st + ln) * CELL - 8, gy + GRID_H + FRAME_PAD - 4]
        elif side == "left":
            rect = [gx - FRAME_PAD + 4, gy + st * CELL + 8, gx - FRAME_PAD + 4 + gate_thick, gy + (st + ln) * CELL - 8]
        else:
            rect = [gx + GRID_W + FRAME_PAD - 4 - gate_thick, gy + st * CELL + 8, gx + GRID_W + FRAME_PAD - 4, gy + (st + ln) * CELL - 8]
        gd.rounded_rectangle([rect[0] - 8, rect[1] - 8, rect[2] + 8, rect[3] + 8], radius=16, fill=(*glow, 165))
    glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(12))

    # Crisp gate bars + inward chevrons baked onto board
    for g in GATES:
        main, light, dark, _ = COLORS[g["color"]]
        side, st, ln = g["side"], g["start"], g["len"]
        if side == "top":
            rect = [gx + st * CELL + 8, gy - FRAME_PAD + 4, gx + (st + ln) * CELL - 8, gy - FRAME_PAD + 4 + gate_thick]
            mx, my = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2
            chev = [(mx - 12, my + 4), (mx, my - 5), (mx + 12, my + 4)]
        elif side == "bottom":
            rect = [gx + st * CELL + 8, gy + GRID_H + FRAME_PAD - 4 - gate_thick, gx + (st + ln) * CELL - 8, gy + GRID_H + FRAME_PAD - 4]
            mx, my = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2
            chev = [(mx - 12, my - 4), (mx, my + 5), (mx + 12, my - 4)]
        elif side == "left":
            rect = [gx - FRAME_PAD + 4, gy + st * CELL + 8, gx - FRAME_PAD + 4 + gate_thick, gy + (st + ln) * CELL - 8]
            mx, my = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2
            chev = [(mx + 4, my - 12), (mx - 5, my), (mx + 4, my + 12)]
        else:
            rect = [gx + GRID_W + FRAME_PAD - 4 - gate_thick, gy + st * CELL + 8, gx + GRID_W + FRAME_PAD - 4, gy + (st + ln) * CELL - 8]
            mx, my = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2
            chev = [(mx - 4, my - 12), (mx + 5, my), (mx - 4, my + 12)]
        draw.rounded_rectangle(rect, radius=11, fill=(*main, 255), outline=(*light, 255), width=2)
        draw.line(chev, fill=(255, 255, 255, 230), width=3, joint="curve")

    return board, glow_layer


def draw_board_frame(
    canvas: Image.Image,
    board_img: Image.Image,
    glow_img: Image.Image,
    anim_t: float,
    shake_x: float,
    shake_y: float,
):
    ox, oy = int(round(shake_x)), int(round(shake_y))
    canvas.alpha_composite(glow_img, dest=(ox, oy))
    canvas.alpha_composite(board_img, dest=(ox, oy))


def render_block_sprite(blk: dict, ice: int, lifted: bool = False) -> tuple[Image.Image, int, int]:
    """Pre-renders a tight RGBA sprite for a prism block (15x faster than full-screen compositing)."""
    shape = blk["shape"]
    max_r = max(dr for dr, _ in shape) + 1
    max_c = max(dc for _, dc in shape) + 1
    margin = 36
    sw = max_c * CELL + margin * 2
    sh = max_r * CELL + margin * 2 + 24

    layer = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    main, light, dark, _ = COLORS[blk["color"]]
    pad = 7
    lip = 12 if not lifted else 16
    lift_y = -6 if lifted else 0
    rad = 22
    cells_set = set(shape)

    def draw_union_rects(dx: float, dy: float, fill_col, inset: float = 0.0, radius: float = rad):
        for dr, dc in shape:
            x0 = margin + dc * CELL + pad + inset + dx
            y0 = margin + dr * CELL + pad + inset + dy
            x1 = margin + (dc + 1) * CELL - pad - inset + dx
            y1 = margin + (dr + 1) * CELL - pad - inset + dy
            d.rounded_rectangle([x0, y0, x1, y1], radius=max(6, radius - inset), fill=fill_col)
        for dr, dc in shape:
            if (dr, dc + 1) in cells_set:
                x0 = margin + (dc + 1) * CELL - pad - radius + dx
                x1 = margin + (dc + 1) * CELL + pad + radius + dx
                y0 = margin + dr * CELL + pad + inset + dy
                y1 = margin + (dr + 1) * CELL - pad - inset + dy
                d.rectangle([x0, y0, x1, y1], fill=fill_col)
            if (dr + 1, dc) in cells_set:
                x0 = margin + dc * CELL + pad + inset + dx
                x1 = margin + (dc + 1) * CELL - pad - inset + dx
                y0 = margin + (dr + 1) * CELL - pad - radius + dy
                y1 = margin + (dr + 1) * CELL + pad + radius + dy
                d.rectangle([x0, y0, x1, y1], fill=fill_col)

    draw_union_rects(0, lip + 8 + lift_y, (0, 0, 0, 115), inset=1)
    draw_union_rects(0, lip + lift_y, (*dark, 255), inset=0)
    draw_union_rects(0, lift_y, (*main, 255), inset=0)
    draw_union_rects(0, lift_y, (*light, 90), inset=6)
    draw_union_rects(0, lift_y + 4, (*main, 255), inset=10)

    for dr, dc in shape:
        if (dr - 1, dc) not in cells_set:
            x0 = margin + dc * CELL + pad + 18
            x1 = margin + (dc + 1) * CELL - pad - 18
            y0 = margin + dr * CELL + pad + 10 + lift_y
            d.rounded_rectangle([x0, y0, x1, y0 + 14], radius=7, fill=(255, 255, 255, 72))

    avg_r = sum(dr for dr, _ in shape) / len(shape) + 0.5
    avg_c = sum(dc for _, dc in shape) / len(shape) + 0.5
    cx = margin + avg_c * CELL
    cy = margin + avg_r * CELL + lift_y
    if len(shape) == 3 and (1, 0) in cells_set and (0, 0) in cells_set and (1, 1) in cells_set:
        cx = margin + 0.5 * CELL
        cy = margin + 1.5 * CELL + lift_y

    if blk["axis"] == "horizontal":
        arrow_col = (255, 255, 255, 235)
        d.line([(cx - 46, cy), (cx + 46, cy)], fill=arrow_col, width=5)
        d.polygon([(cx - 56, cy), (cx - 38, cy - 13), (cx - 38, cy + 13)], fill=arrow_col)
        d.polygon([(cx + 56, cy), (cx + 38, cy - 13), (cx + 38, cy + 13)], fill=arrow_col)
    else:
        gc = (255, 255, 255, 195)
        gtype = blk["glyph"]
        if gtype == "circle":
            d.ellipse([cx - 18, cy - 18, cx + 18, cy + 18], outline=gc, width=5)
        elif gtype == "diamond":
            d.polygon([(cx, cy - 22), (cx + 22, cy), (cx, cy + 22), (cx - 22, cy)], outline=gc, width=5)
        elif gtype == "triangle":
            d.polygon([(cx, cy - 20), (cx + 21, cy + 17), (cx - 21, cy + 17)], outline=gc, width=5)
        elif gtype == "star":
            d.polygon(draw_star_poly(cx, cy, 22, 10), outline=gc, width=4)

    if ice > 0:
        draw_union_rects(0, lift_y, (195, 238, 255, 120), inset=2)
        for dr, dc in shape:
            x0 = margin + dc * CELL + pad + 12
            y0 = margin + dr * CELL + pad + 12 + lift_y
            x1 = margin + (dc + 1) * CELL - pad - 12
            y1 = margin + (dr + 1) * CELL - pad - 12 + lift_y
            d.line([(x0 + 6, y0 + 28), (x0 + 38, y0 + 6)], fill=(255, 255, 255, 155), width=4)
            d.line([(x0 + 18, y1 - 8), (x1 - 8, y0 + 22)], fill=(235, 250, 255, 105), width=3)
            if ice == 1:
                d.line(
                    [(x0 + 12, y0 + 14), (x0 + 42, y0 + 48), (x0 + 28, y0 + 70), (x1 - 16, y1 - 10)],
                    fill=(255, 255, 255, 235),
                    width=4,
                )
        br = 30
        d.ellipse([cx - br, cy - br, cx + br, cy + br], fill=(16, 42, 74, 235), outline=(185, 240, 255, 255), width=4)
        draw_snowflake(d, cx - 12, cy, 10, (165, 235, 255, 255), width=2)
        d.text((cx + 10, cy - 2), str(ice), font=FONT_ICE, fill=(255, 255, 255, 255), anchor="mm")

    return layer, margin, margin


def draw_prism_block(
    canvas: Image.Image,
    sprite_cache: dict,
    blk: dict,
    fr: float,
    fc: float,
    shake_x: float,
    shake_y: float,
    alpha: float = 1.0,
    lifted: bool = False,
):
    if alpha <= 0.01:
        return
    key = (blk["id"], blk["ice"], lifted)
    if key not in sprite_cache:
        sprite_cache[key] = render_block_sprite(blk, blk["ice"], lifted)
    spr, mx, my = sprite_cache[key]
    if alpha < 0.99:
        spr = spr.copy()
        a_band = spr.getchannel("A").point(lambda v: int(v * alpha))
        spr.putalpha(a_band)
    px = int(round(GRID_X + shake_x + fc * CELL - mx))
    py = int(round(GRID_Y + shake_y + fr * CELL - my))
    canvas.paste(spr, (px, py), spr)


def draw_hud_and_hook(canvas: Image.Image, t: float, moves: int, xp_total: int):
    draw = ImageDraw.Draw(canvas, "RGBA")

    # ── Top Viral TikTok Hook (Safe Zone y=125..410) ──
    # Pill badge at top
    pill_text = "SÜRESİZ  •  STRESSİZ ZEKA OYUNU"
    pw, ph = 590, 56
    px0, py0 = (W - pw) // 2, 130
    draw.rounded_rectangle(
        [px0, py0, px0 + pw, py0 + ph],
        radius=28,
        fill=(22, 209, 134, 42),
        outline=(22, 209, 134, 210),
        width=3,
    )
    draw.text((W // 2, py0 + ph // 2), pill_text, font=FONT_PILL, fill=(130, 255, 200, 255), anchor="mm")

    # Dynamic high-retention hook headlines
    if t < 4.7:
        line1 = "Süre yok, stres yok..."
        line2 = "Ama tek seferde çözebilir misin?"
        c2 = (255, 208, 92, 255)
    elif t < 11.4:
        line1 = "Buzu kır ve izle..."
        line2 = "ÜST ÜSTE 5x KOMBO!"
        c2 = (118, 235, 255, 255)
    else:
        line1 = "BÖLÜM GEÇİLDİ!"
        line2 = "Sıra sende — kaç hamlede yaparsın?"
        c2 = (105, 240, 184, 255)

    # Soft shadow + crisp white/accent text
    for dx, dy in ((0, 4), (0, 2)):
        draw.text((W // 2 + dx, 252 + dy), line1, font=FONT_HOOK_LG, fill=(0, 0, 0, 160), anchor="mm")
        draw.text((W // 2 + dx, 326 + dy), line2, font=FONT_HOOK_MD, fill=(0, 0, 0, 160), anchor="mm")
    draw.text((W // 2, 252), line1, font=FONT_HOOK_LG, fill=(255, 255, 255, 255), anchor="mm")
    draw.text((W // 2, 326), line2, font=FONT_HOOK_MD, fill=c2, anchor="mm")

    # ── In-Game Top HUD Strip (above board frame, y=460..565) ──
    hud_x0 = GRID_X - FRAME_PAD
    hud_x1 = GRID_X + GRID_W + FRAME_PAD
    hud_y0 = 465
    hud_y1 = 562
    draw.rounded_rectangle(
        [hud_x0, hud_y0, hud_x1, hud_y1],
        radius=24,
        fill=(20, 28, 52, 235),
        outline=(52, 68, 112, 220),
        width=2,
    )
    draw.text((hud_x0 + 28, hud_y0 + 27), "SEVİYE 9 • DONMUŞ KAVŞAK", font=FONT_HUD_TITLE, fill=(148, 168, 210, 255), anchor="lm")
    draw.text((hud_x0 + 28, hud_y0 + 67), f"Hamle: {moves}", font=FONT_HUD_MOVES, fill=(255, 255, 255, 255), anchor="lm")

    # 3 golden stars right next to Hamle
    for i in range(3):
        sx = hud_x0 + 225 + i * 38
        sy = hud_y0 + 66
        draw.polygon(draw_star_poly(sx, sy, 15, 7), fill=(255, 186, 42, 255))

    # Right side of HUD: Live Combo XP Pill + NO TIMER badge
    xp_x1 = hud_x1 - 24
    xp_x0 = xp_x1 - 210
    draw.rounded_rectangle(
        [xp_x0, hud_y0 + 20, xp_x1, hud_y1 - 20],
        radius=18,
        fill=(255, 176, 32, 38),
        outline=(255, 176, 32, 195),
        width=2,
    )
    draw.text(((xp_x0 + xp_x1) // 2, (hud_y0 + hud_y1) // 2), f"LİG: +{xp_total} XP", font=FONT_HUD_TITLE, fill=(255, 214, 110, 255), anchor="mm")

    # Bottom subtle branding pill (above TikTok bottom UI safe zone, y=1510..1580)
    if t < 13.6:
        bx0, by0, bx1, by1 = 220, 1500, W - 220, 1574
        draw.rounded_rectangle(
            [bx0, by0, bx1, by1],
            radius=37,
            fill=(20, 29, 54, 215),
            outline=(70, 92, 148, 200),
            width=2,
        )
        draw.text((W // 2, (by0 + by1) // 2), "PRISM JAM  •  Google Play'de Ücretsiz", font=FONT_PILL, fill=(225, 236, 255, 255), anchor="mm")


def draw_touch_cursor(canvas: Image.Image, x: float, y: float, pressed: bool, alpha: float):
    if alpha <= 0.02:
        return
    sz = 124
    half = sz // 2
    layer = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    r_outer = 44 if pressed else 54
    r_inner = 24 if pressed else 28
    d.ellipse(
        [half - r_outer, half - r_outer, half + r_outer, half + r_outer],
        fill=(255, 255, 255, int((58 if pressed else 30) * alpha)),
        outline=(255, 255, 255, int(210 * alpha)),
        width=4,
    )
    d.ellipse(
        [half - r_inner, half - r_inner, half + r_inner, half + r_inner],
        fill=(255, 255, 255, int(225 * alpha)),
    )
    canvas.paste(layer, (int(round(x - half)), int(round(y - half))), layer)


def draw_end_card(canvas: Image.Image, progress: float, t: float, icon_img: Image.Image):
    p = ease_out_cubic(progress)
    overlay = Image.new("RGBA", (W, H), (8, 12, 26, int(205 * p)))
    canvas.alpha_composite(overlay)

    scale = ease_out_back(min(1.0, progress * 1.25))
    cy = 960

    # Card panel
    cw = int(860 * scale)
    ch = int(820 * scale)
    if cw < 60 or ch < 60:
        return
    cx0, cy0 = (W - cw) // 2, cy - ch // 2
    card = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cd = ImageDraw.Draw(card)
    cd.rounded_rectangle(
        [cx0, cy0 + 12, cx0 + cw, cy0 + ch + 14],
        radius=48,
        fill=(10, 15, 30, int(245 * p)),
    )
    cd.rounded_rectangle(
        [cx0, cy0, cx0 + cw, cy0 + ch],
        radius=46,
        fill=(22, 31, 58, int(248 * p)),
        outline=(86, 118, 188, int(235 * p)),
        width=4,
    )
    canvas.alpha_composite(card)

    if progress < 0.35:
        return

    content_alpha = min(1.0, (progress - 0.35) / 0.35)
    c_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(c_layer)

    # App Icon (230x230 rounded)
    ic_sz = 230
    ic = icon_img.resize((ic_sz, ic_sz), Image.Resampling.LANCZOS)
    mask = Image.new("L", (ic_sz, ic_sz), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, ic_sz, ic_sz], radius=52, fill=int(255 * content_alpha))
    ic_x = (W - ic_sz) // 2
    ic_y = cy0 + 68
    c_layer.paste(ic, (ic_x, ic_y), mask)

    # 3 big golden stars above title
    for i in range(3):
        sx = W // 2 + (i - 1) * 68
        sy = ic_y + ic_sz + 52 - (10 if i == 1 else 0)
        d.polygon(
            draw_star_poly(sx, sy, 26 if i == 1 else 21, 12 if i == 1 else 10),
            fill=(255, 190, 48, int(255 * content_alpha)),
        )

    # Title & subtitle
    a = int(255 * content_alpha)
    d.text((W // 2, ic_y + ic_sz + 135), "PRISM JAM", font=FONT_END_TITLE, fill=(255, 255, 255, a), anchor="mm")
    d.text((W // 2, ic_y + ic_sz + 206), "750 Bölüm  •  Günlük Lig  •  Süresiz", font=FONT_END_SUB, fill=(170, 192, 232, a), anchor="mm")

    # Pulsing 3D emerald tactile CTA button!
    pulse = 1.0 + 0.035 * math.sin(t * 7.0)
    bw = int(710 * pulse)
    bh = int(112 * pulse)
    bx0 = (W - bw) // 2
    by0 = cy0 + ch - 185 + (112 - bh) // 2
    em_main, em_light, em_dark, _ = COLORS["emerald"]
    d.rounded_rectangle([bx0, by0 + 10, bx0 + bw, by0 + bh + 12], radius=32, fill=(*em_dark, a))
    d.rounded_rectangle([bx0, by0, bx0 + bw, by0 + bh], radius=32, fill=(*em_main, a), outline=(*em_light, a), width=3)
    # Specular sheen
    d.rounded_rectangle([bx0 + 26, by0 + 10, bx0 + bw - 26, by0 + 26], radius=8, fill=(255, 255, 255, int(70 * content_alpha)))

    # Play triangle icon + CTA label
    d.text((W // 2 - 26, by0 + bh // 2), "Google Play'de Ücretsiz İndir", font=FONT_CTA, fill=(255, 255, 255, a), anchor="mm")
    tx = bx0 + bw - 48
    ty = by0 + bh // 2
    d.polygon([(tx - 10, ty - 14), (tx + 16, ty), (tx - 10, ty + 14)], fill=(255, 255, 255, a))

    canvas.alpha_composite(c_layer)


def block_center_px(blk: dict, fr: float, fc: float) -> tuple[float, float]:
    avg_r = sum(dr for dr, _ in blk["shape"]) / len(blk["shape"]) + 0.5
    avg_c = sum(dc for _, dc in blk["shape"]) / len(blk["shape"]) + 0.5
    return (GRID_X + (fc + avg_c) * CELL, GRID_Y + (fr + avg_r) * CELL)


def gate_burst_px(gate_id: str) -> tuple[float, float]:
    g = next(x for x in GATES if x["id"] == gate_id)
    mid = (g["start"] + g["len"] / 2.0) * CELL
    if g["side"] == "top":
        return (GRID_X + mid, GRID_Y)
    if g["side"] == "bottom":
        return (GRID_X + mid, GRID_Y + GRID_H)
    if g["side"] == "left":
        return (GRID_X, GRID_Y + mid)
    return (GRID_X + GRID_W, GRID_Y + mid)


def main():
    print("1/3 Mixing 48kHz audio track with real Prism Jam SFX...", flush=True)
    build_audio_track(TEMP_WAV)

    print("2/3 Preparing backdrop and starting FFmpeg H.264 encoder...", flush=True)
    base_bg = build_static_backdrop()
    board_img, glow_img = build_board_layer()
    # Pre-composite static board onto base_bg for 0-shake fast path!
    static_scene = base_bg.copy()
    static_scene.alpha_composite(glow_img)
    static_scene.alpha_composite(board_img)
    icon_img = Image.open(ICON_PATH).convert("RGBA")
    sprite_cache = {}

    ffmpeg_exe = imageio_ffmpeg.get_ffmpeg_exe()
    cmd = [
        ffmpeg_exe,
        "-y",
        "-f",
        "rawvideo",
        "-vcodec",
        "rawvideo",
        "-pix_fmt",
        "rgb24",
        "-s",
        f"{W}x{H}",
        "-r",
        str(FPS),
        "-i",
        "-",
        "-i",
        str(TEMP_WAV),
        "-c:v",
        "libx264",
        "-preset",
        "medium",
        "-crf",
        "18",
        "-pix_fmt",
        "yuv420p",
        "-profile:v",
        "high",
        "-c:a",
        "aac",
        "-b:a",
        "192k",
        "-shortest",
        "-movflags",
        "+faststart",
        str(OUT_MP4),
    ]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stderr=subprocess.PIPE)

    # Simulation state
    rng = random.Random(2026)
    particles = []  # dicts: x, y, vx, vy, size, color, life, shape
    banners = []  # dicts: text, x, y, color, life
    triggered_events = set()
    shake = 0.0

    def spawn_burst(ox: float, oy: float, rgb: tuple[int, int, int], count: int = 34):
        for i in range(count):
            ang = rng.uniform(0, math.tau)
            spd = rng.uniform(160, 560)
            particles.append(
                {
                    "x": ox + rng.uniform(-24, 24),
                    "y": oy + rng.uniform(-24, 24),
                    "vx": math.cos(ang) * spd,
                    "vy": math.sin(ang) * spd - 110,
                    "size": rng.uniform(10, 22),
                    "color": (255, 255, 255) if i % 4 == 0 else rgb,
                    "life": 1.0,
                    "shape": i % 3,
                }
            )

    def spawn_ice_shatter(blk: dict, fr: float, fc: float, count: int = 24):
        cx, cy = block_center_px(blk, fr, fc)
        for i in range(count):
            ang = rng.uniform(0, math.tau)
            spd = rng.uniform(120, 420)
            particles.append(
                {
                    "x": cx + rng.uniform(-45, 45),
                    "y": cy + rng.uniform(-45, 45),
                    "vx": math.cos(ang) * spd,
                    "vy": math.sin(ang) * spd - 90,
                    "size": rng.uniform(9, 18),
                    "color": (195, 244, 255) if i % 2 == 0 else (255, 255, 255),
                    "life": 1.0,
                    "shape": 1,
                }
            )

    # Live mutable block copy
    blocks = [dict(b) for b in INITIAL_BLOCKS]
    block_by_id = {b["id"]: b for b in blocks}
    exited_ids = set()
    moves = 0
    xp_total = 0

    # Keyframes for smooth cursor travel between events
    cursor_x, cursor_y = W * 0.5, GRID_Y + GRID_H + 120
    dt = 1.0 / FPS

    print(f"3/3 Rendering {TOTAL_FRAMES} frames (1080x1920 @ {FPS}fps)...", flush=True)
    for frame_idx in range(TOTAL_FRAMES):
        t = frame_idx / FPS

        # Reset dynamic per-frame render overrides
        render_pos = {b["id"]: (b["r"], b["c"], 1.0, False) for b in blocks if b["id"] not in exited_ids}

        active_cursor = False
        cursor_pressed = False
        target_cx, target_cy = cursor_x, cursor_y

        # Evaluate timeline events
        for idx, ev in enumerate(TIMELINE):
            b = block_by_id[ev["block"]]

            if ev["type"] == "bump":
                # Glide cursor to b3 before t0
                if ev["t0"] - 0.55 <= t < ev["t0"]:
                    u = ease_in_out_cubic((t - (ev["t0"] - 0.55)) / 0.55)
                    bx, by = block_center_px(b, b["r"], b["c"])
                    target_cx = cursor_x + (bx - cursor_x) * u
                    target_cy = cursor_y + (by - cursor_y) * u
                    active_cursor = True
                elif ev["t0"] <= t <= ev["t1"]:
                    u = (t - ev["t0"]) / (ev["t1"] - ev["t0"])
                    bump_curve = math.sin(u * math.pi)
                    dr, dc = ev["dir"]
                    fr = b["r"] + dr * bump_curve
                    fc = b["c"] + dc * bump_curve
                    render_pos[b["id"]] = (fr, fc, 1.0, True)
                    target_cx, target_cy = block_center_px(b, fr, fc)
                    active_cursor = True
                    cursor_pressed = True
                    if (idx, "bump") not in triggered_events and u >= 0.25:
                        triggered_events.add((idx, "bump"))
                        shake = 12.0
                        bx, by = block_center_px(b, b["r"], b["c"])
                        banners.append({"text": "DONMUŞ!", "x": bx, "y": by - 40, "color": (185, 240, 255), "life": 1.0})

            elif ev["type"] == "exit":
                if ev["t0"] - 0.45 <= t < ev["t0"] and b["id"] not in exited_ids:
                    u = ease_in_out_cubic((t - (ev["t0"] - 0.45)) / 0.45)
                    bx, by = block_center_px(b, b["r"], b["c"])
                    target_cx = cursor_x + (bx - cursor_x) * u
                    target_cy = cursor_y + (by - cursor_y) * u
                    active_cursor = True
                elif ev["t0"] <= t < ev["t_exit"]:
                    # Interpolate smoothly along waypoints
                    path = ev["path"]
                    u = ease_in_out_cubic((t - ev["t0"]) / (ev["t_exit"] - ev["t0"]))
                    if len(path) == 2:
                        fr = path[0][0] + (path[1][0] - path[0][0]) * u
                        fc = path[0][1] + (path[1][1] - path[0][1]) * u
                    else:
                        # Multi-segment smooth glide (e.g., 90-deg corner turn!)
                        segs = len(path) - 1
                        su = u * segs
                        si = min(segs - 1, int(su))
                        local_u = su - si
                        fr = path[si][0] + (path[si + 1][0] - path[si][0]) * local_u
                        fc = path[si][1] + (path[si + 1][1] - path[si][1]) * local_u
                    render_pos[b["id"]] = (fr, fc, 1.0, True)
                    target_cx, target_cy = block_center_px(b, fr, fc)
                    active_cursor = True
                    cursor_pressed = True
                elif ev["t_exit"] <= t <= ev["t_end"]:
                    # Trigger exit juice ONCE!
                    if (idx, "exit") not in triggered_events:
                        triggered_events.add((idx, "exit"))
                        moves += 1
                        xp_total += ev["xp"]
                        shake = 9.5
                        bx, by = gate_burst_px(ev["gate"])
                        spawn_burst(bx, by, COLORS[b["color"]][0], count=36)
                        label = f"KOMBO x{ev['combo']}!  +{ev['xp']} XP" if ev["combo"] >= 2 else f"+{ev['xp']} XP"
                        banners.append({"text": label, "x": max(310, min(W - 310, bx)), "y": max(680, min(1320, by)), "color": COLORS[b["color"]][1], "life": 1.15})
                        if ev.get("cracks_ice"):
                            b3 = block_by_id["b3"]
                            b3["ice"] = max(0, b3["ice"] - 1)
                            spawn_ice_shatter(b3, b3["r"], b3["c"], count=28 if b3["ice"] == 0 else 16)
                            if b3["ice"] == 0:
                                ix, iy = block_center_px(b3, b3["r"], b3["c"])
                                banners.append({"text": "BUZ KIRILDI!", "x": ix, "y": iy - 35, "color": (165, 240, 255), "life": 1.05})

                    u = ease_out_cubic((t - ev["t_exit"]) / (ev["t_end"] - ev["t_exit"]))
                    sr, sc = ev["path"][-1]
                    er, ec = ev["exit_vec"]
                    fr = sr + er * u
                    fc = sc + ec * u
                    render_pos[b["id"]] = (fr, fc, max(0.0, 1.0 - u * 1.15), True)
                    active_cursor = u < 0.35
                    cursor_pressed = False
                elif t > ev["t_end"] and b["id"] not in exited_ids:
                    exited_ids.add(b["id"])
                    render_pos.pop(b["id"], None)
                    if ev.get("is_win") and ("win", 0) not in triggered_events:
                        triggered_events.add(("win", 0))
                        for ci, col_key in enumerate(["coral", "emerald", "azure", "amber", "violet"]):
                            spawn_burst(180 + ci * 180, 740 + (ci % 2) * 140, COLORS[col_key][0], count=26)

        cursor_x, cursor_y = target_cx, target_cy

        # Update particles, banners & screen shake
        for p in particles:
            p["x"] += p["vx"] * dt
            p["y"] += p["vy"] * dt
            p["vy"] += 680 * dt
            p["vx"] *= max(0.0, 1.0 - 1.8 * dt)
            p["life"] -= dt * 1.35
        particles = [p for p in particles if p["life"] > 0]

        for bn in banners:
            bn["y"] -= 78 * dt
            bn["life"] -= dt * 1.05
        banners = [bn for bn in banners if bn["life"] > 0]

        if shake > 0.2:
            sh_x = rng.uniform(-shake, shake)
            sh_y = rng.uniform(-shake, shake)
            shake *= math.exp(-15.0 * dt)
        else:
            shake = 0.0
            sh_x = sh_y = 0.0

        # ── Compose Frame ──
        if shake > 0.2:
            frame = base_bg.copy()
            draw_board_frame(frame, board_img, glow_img, t, sh_x, sh_y)
        else:
            frame = static_scene.copy()
        draw_hud_and_hook(frame, t, moves, xp_total)

        # Draw blocks (non-lifted first, lifted block on top!)
        ordered = sorted(render_pos.items(), key=lambda kv: 1 if kv[1][3] else 0)
        for bid, (fr, fc, alpha, lifted) in ordered:
            draw_prism_block(frame, sprite_cache, block_by_id[bid], fr, fc, sh_x, sh_y, alpha=alpha, lifted=lifted)

        # Draw particles directly with RGBA draw
        if particles:
            pd = ImageDraw.Draw(frame, "RGBA")
            for p in particles:
                a = int(max(0, min(255, p["life"] * 255)))
                s = p["size"] * (0.4 + 0.6 * min(1.0, p["life"]))
                x, y = p["x"], p["y"]
                col = (*p["color"], a)
                if p["shape"] == 0:
                    pd.ellipse([x - s / 2, y - s / 2, x + s / 2, y + s / 2], fill=col)
                elif p["shape"] == 1:
                    pd.polygon([(x, y - s * 0.65), (x + s * 0.65, y), (x, y + s * 0.65), (x - s * 0.65, y)], fill=col)
                else:
                    pd.rectangle([x - s / 2, y - s / 2, x + s / 2, y + s / 2], fill=col)

        # Draw floating XP / Combo banners
        if banners:
            bd = ImageDraw.Draw(frame, "RGBA")
            for bn in banners:
                a = int(max(0, min(255, bn["life"] * 255)))
                bd.text((bn["x"], bn["y"] + 4), bn["text"], font=FONT_BANNER, fill=(0, 0, 0, int(a * 0.7)), anchor="mm")
                bd.text((bn["x"], bn["y"]), bn["text"], font=FONT_BANNER, fill=(*bn["color"], a), anchor="mm")

        # Draw animated touch cursor
        if active_cursor and t < 11.4:
            draw_touch_cursor(frame, cursor_x, cursor_y, cursor_pressed, 1.0)

        # End Card fade-in (12.8s -> 18.0s)
        if t >= 12.8:
            ec_prog = min(1.0, (t - 12.8) / 0.85)
            draw_end_card(frame, ec_prog, t, icon_img)

        # Write RGB bytes to ffmpeg
        proc.stdin.write(frame.convert("RGB").tobytes())

        if (frame_idx + 1) % 180 == 0:
            print(f"   Progress: {frame_idx + 1}/{TOTAL_FRAMES} frames ({(frame_idx + 1) * 100 // TOTAL_FRAMES}%)", flush=True)

    proc.stdin.close()
    err = proc.stderr.read().decode("utf-8", "ignore")
    rc = proc.wait()
    if TEMP_WAV.exists():
        TEMP_WAV.unlink()

    if rc != 0:
        raise RuntimeError(f"FFmpeg failed (rc={rc}):\n{err[-800:]}")

    size_mb = OUT_MP4.stat().st_size / (1024 * 1024)
    print(f"DONE! Saved {OUT_MP4} ({size_mb:.2f} MB)")


if __name__ == "__main__":
    main()
