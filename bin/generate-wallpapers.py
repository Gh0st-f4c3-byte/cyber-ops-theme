#!/usr/bin/env python3
"""
Cyber-Ops Theme — Minimalist Sun Tzu Wallpaper Generator (1920x1080).
Generates 4 minimalist Art of War wallpapers per team (blue, red, purple)
for automatic rotation on every reboot, keeping PNG file sizes lightweight.
"""
from pathlib import Path
import cairo
import numpy as np
from PIL import Image, ImageChops, ImageFilter

W, H = 1920, 1080

TEAM_QUOTES = {
    "blue": (
        "#00e5ff",
        [
            "Victorious warriors win first, and then go to war.",
            "Supreme excellence consists of breaking the enemy's resistance without fighting.",
            "Security against defeat implies defensive tactics.",
            "He will win who, prepared himself, waits to take the enemy unprepared.",
        ],
    ),
    "red": (
        "#ff003c",
        [
            "Attack where he is unprepared; appear where you are not expected.",
            "Appear weak when you are strong, and strong when you are weak.",
            "Speed is the essence of war.",
            "In the midst of chaos, there is also opportunity.",
        ],
    ),
    "purple": (
        "#7c3aed",
        [
            "Invincibility lies in the defence; the possibility of victory in the attack.",
            "Know the enemy and know yourself; in a hundred battles you will never be in peril.",
            "Strategy without tactics is the slowest route to victory.",
            "Opportunities multiply as they are seized.",
        ],
    ),
}


def hex_rgb(h: str):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def cairo_to_pil(surface: cairo.ImageSurface) -> Image.Image:
    buf = surface.get_data()
    arr = np.ndarray(shape=(H, W, 4), dtype=np.uint8, buffer=buf).copy()
    rgba = arr[:, :, [2, 1, 0, 3]]
    return Image.fromarray(rgba, mode="RGBA")


def draw_tracked_centered(ctx: cairo.Context, text: str, cx: float, y: float, tracking: float):
    widths = [ctx.text_extents(ch).x_advance for ch in text]
    total_w = sum(widths) + tracking * max(0, len(text) - 1)
    x = cx - total_w / 2.0
    for ch, adv in zip(text, widths):
        ctx.move_to(x, y)
        ctx.show_text(ch)
        x += adv + tracking


def render_wallpaper(out_path: Path, neon_hex: str, quote: str):
    n_r, n_g, n_b = hex_rgb(neon_hex)
    pad = 28.0
    bw = W - 2.0 * pad
    bh = H - 2.0 * pad
    corner = 28.0

    base_surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    ctx = cairo.Context(base_surf)
    ctx.set_source_rgb(0.020, 0.022, 0.028)
    ctx.paint()

    glow_surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    gctx = cairo.Context(glow_surf)
    gctx.set_source_rgba(n_r, n_g, n_b, 0.55)
    gctx.set_line_width(2.5)
    gctx.rectangle(pad, pad, bw, bh)
    gctx.stroke()

    fg_surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    fctx = cairo.Context(fg_surf)

    fctx.set_source_rgba(n_r, n_g, n_b, 0.56)
    fctx.set_line_width(1.25)
    fctx.rectangle(pad, pad, bw, bh)
    fctx.stroke()

    fctx.set_source_rgba(n_r, n_g, n_b, 0.96)
    fctx.set_line_width(2.2)
    fctx.set_line_cap(cairo.LINE_CAP_SQUARE)
    fctx.move_to(pad, pad + corner); fctx.line_to(pad, pad); fctx.line_to(pad + corner, pad); fctx.stroke()
    fctx.move_to(W - pad - corner, pad); fctx.line_to(W - pad, pad); fctx.line_to(W - pad, pad + corner); fctx.stroke()
    fctx.move_to(pad, H - pad - corner); fctx.line_to(pad, H - pad); fctx.line_to(pad + corner, H - pad); fctx.stroke()
    fctx.move_to(W - pad - corner, H - pad); fctx.line_to(W - pad, H - pad); fctx.line_to(W - pad, H - pad - corner); fctx.stroke()

    cx, cy = W / 2.0, H / 2.0
    fctx.select_font_face("Noto Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_NORMAL)
    fctx.set_font_size(21.0)
    fctx.set_source_rgba(0.92, 0.94, 0.96, 0.94)
    draw_tracked_centered(fctx, f"“{quote}”", cx, cy - 8.0, tracking=1.2)

    fctx.set_source_rgba(n_r, n_g, n_b, 0.85)
    fctx.set_line_width(1.4)
    fctx.move_to(cx - 18.0, cy + 16.0)
    fctx.line_to(cx + 18.0, cy + 16.0)
    fctx.stroke()

    fctx.set_font_size(10.0)
    fctx.set_source_rgba(0.55, 0.60, 0.68, 0.85)
    draw_tracked_centered(fctx, "SUN TZU  ·  THE ART OF WAR", cx, cy + 39.0, tracking=3.8)

    base_img = cairo_to_pil(base_surf).convert("RGB")
    glow_img = cairo_to_pil(glow_surf).convert("RGB")
    fg_img = cairo_to_pil(fg_surf)

    comp = ImageChops.add(base_img, glow_img.filter(ImageFilter.GaussianBlur(radius=11)))
    comp = ImageChops.add(comp, glow_img.filter(ImageFilter.GaussianBlur(radius=3)))
    comp_rgba = comp.convert("RGBA")
    comp_rgba.alpha_composite(fg_img)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    comp_rgba.convert("RGB").save(out_path, format="PNG", optimize=True)


def main():
    out_dir = Path(__file__).resolve().parent.parent / "assets" / "wallpapers"
    for team, (color, quotes) in TEAM_QUOTES.items():
        for idx, q in enumerate(quotes, start=1):
            render_wallpaper(out_dir / f"{team}-{idx:02d}.png", color, q)
    print(f"Generated 12 wallpapers in {out_dir}")


if __name__ == "__main__":
    main()
