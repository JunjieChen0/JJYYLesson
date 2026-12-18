"""Generate all raster app icons for Android, Flutter, Web, and docs/ from a square master image."""

from __future__ import annotations

import argparse
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ANDROID_DENSITIES: dict[str, float] = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}


def make_squircle_mask(size: int, radius_ratio: float = 0.225, supersample: int = 4) -> Image.Image:
    """Create a 4x supersampled antialiased rounded-square alpha mask."""
    big = size * supersample
    mask = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(mask)
    radius = int(round(big * radius_ratio))
    draw.rounded_rectangle((0, 0, big - 1, big - 1), radius=radius, fill=255)
    return mask.resize((size, size), Image.Resampling.LANCZOS)


def make_circle_mask(size: int, supersample: int = 4) -> Image.Image:
    """Create a 4x supersampled antialiased circular alpha mask."""
    big = size * supersample
    mask = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((0, 0, big - 1, big - 1), fill=255)
    return mask.resize((size, size), Image.Resampling.LANCZOS)


def normalize_white_master(master: Image.Image) -> Image.Image:
    """Clean near-white JPEG compression noise (>249) to pure #FFFFFF and optically center the motif."""
    rgb = master.convert("RGB")
    w, h = rgb.size
    px = rgb.load()

    # Smoothly snap near-white outer compression drift (249..255 -> 255) while preserving soft shadows.
    lut = []
    for v in range(256):
        if v >= 250:
            lut.append(255)
        elif v >= 244:
            t = (v - 244) / 6.0
            lut.append(int(round(244 + t * 11.0)))
        else:
            lut.append(v)
    cleaned = rgb.point(lut * 3)
    cpx = cleaned.load()

    # Measure non-white visual bounding box to recenter optical midpoint cleanly at (0.5, 0.5).
    xs: list[int] = []
    ys: list[int] = []
    for y in range(h):
        for x in range(w):
            r, g, b = cpx[x, y]
            if r < 242 or g < 242 or b < 242:
                xs.append(x)
                ys.append(y)

    if not xs or not ys:
        return cleaned.convert("RGBA")

    cx = (min(xs) + max(xs)) / 2.0
    cy = (min(ys) + max(ys)) / 2.0
    dx = int(round(w / 2.0 - cx))
    dy = int(round(h / 2.0 - cy))

    centered = Image.new("RGBA", (w, h), (255, 255, 255, 255))
    centered.paste(cleaned.convert("RGBA"), (dx, dy))
    return centered


def place_on_white(master: Image.Image, size: int, content_scale: float = 1.0) -> Image.Image:
    """Place white-background master centered on a pure #FFFFFF RGBA canvas."""
    canvas = Image.new("RGBA", (size, size), (255, 255, 255, 255))
    inner_size = int(round(size * content_scale))
    inner = master.resize((inner_size, inner_size), Image.Resampling.LANCZOS).convert("RGBA")
    offset = (size - inner_size) // 2
    canvas.paste(inner, (offset, offset))
    return canvas


def render_squircle_icon(
    master: Image.Image,
    size: int,
    radius_ratio: float = 0.225,
    content_scale: float = 0.96,
    add_subtle_border: bool = False,
) -> Image.Image:
    """Resize master on pure white and clip with a clean rounded-squircle alpha mask."""
    base = place_on_white(master, size, content_scale=content_scale)
    if add_subtle_border:
        # Crisp hairline rim so white squircle favicons stay legible on light browser tabs.
        ss = 4
        big = size * ss
        rim = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        radius = int(round(big * radius_ratio))
        stroke = max(2, ss)
        ImageDraw.Draw(rim).rounded_rectangle(
            (stroke // 2, stroke // 2, big - 1 - stroke // 2, big - 1 - stroke // 2),
            radius=radius,
            outline=(109, 40, 217, 38),
            width=stroke,
        )
        base.alpha_composite(rim.resize((size, size), Image.Resampling.LANCZOS))
    base.putalpha(make_squircle_mask(size, radius_ratio=radius_ratio))
    return base


def render_round_icon(master: Image.Image, size: int, content_scale: float = 0.90) -> Image.Image:
    """Resize master on pure white and clip with a circular alpha mask."""
    base = place_on_white(master, size, content_scale=content_scale)
    base.putalpha(make_circle_mask(size))
    return base


def render_white_adaptive_foreground(master: Image.Image, size: int, content_scale: float = 0.66) -> Image.Image:
    """Scale master cleanly into the 66dp safe zone of the 108dp adaptive canvas over pure white."""
    # Because ic_launcher_background is pure #FFFFFF, keeping pure white RGB everywhere and softly
    # feathering alpha outside the 72dp visible circle guarantees zero seams during launcher parallax.
    base = place_on_white(master, size, content_scale=content_scale)
    grad = Image.radial_gradient("L")
    inner_v = 0.36 * 2.0 * 255.0
    outer_v = 0.47 * 2.0 * 255.0
    span = max(outer_v - inner_v, 1.0)

    def _lut(v: int) -> int:
        if v <= inner_v:
            return 255
        if v >= outer_v:
            return 0
        t = (v - inner_v) / span
        s = t * t * (3.0 - 2.0 * t)
        return int(round(255.0 * (1.0 - s)))

    feather = grad.point(_lut).resize((size, size), Image.Resampling.BICUBIC)
    base.putalpha(feather)
    return base


def render_white_adaptive_background(size: int) -> Image.Image:
    """Pure crisp #FFFFFF adaptive background layer."""
    return Image.new("RGB", (size, size), (255, 255, 255))


def render_monochrome_foreground(master: Image.Image, size: int, content_scale: float = 0.66) -> Image.Image:
    """White silhouette of the motif for Android 13+ themed icons.

    Launchers tint the monochrome layer from its alpha only, so alpha is the
    motif's distance from white (boosted so light accents still read).
    """
    darkness = place_on_white(master, size, content_scale=content_scale).convert("L").point(
        lambda v: min(255, int(round((255 - v) * 1.8)))
    )
    out = Image.new("RGBA", (size, size), (255, 255, 255, 255))
    out.putalpha(darkness)
    return out


def render_maskable_icon(master: Image.Image, size: int, content_scale: float = 0.78) -> Image.Image:
    """Pad white-background master into PWA maskable safe zone on pure #FFFFFF."""
    return place_on_white(master, size, content_scale=content_scale).convert("RGB")


def save_png(img: Image.Image, path: Path) -> None:
    """Create parent directories and save an optimized PNG."""
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, format="PNG", optimize=True)


def render_adaptive_composite(master: Image.Image, size: int) -> Image.Image:
    """Compose pure-white adaptive background + foreground cropped to Android's 72/108 visible aperture."""
    full_px = int(round(size * 108.0 / 72.0))
    bg = render_white_adaptive_background(full_px).convert("RGBA")
    fg = render_white_adaptive_foreground(master, full_px, content_scale=0.66)
    bg.alpha_composite(fg)
    crop = (full_px - size) // 2
    return bg.crop((crop, crop, crop + size, crop + size))


def _with_soft_shadow(icon: Image.Image, mask: Image.Image, is_dark: bool) -> tuple[Image.Image, int]:
    sz = icon.size[0]
    pad = max(10, sz // 8)
    out = Image.new("RGBA", (sz + pad * 2, sz + pad * 2), (0, 0, 0, 0))
    alpha_scale = 110 if is_dark else 48
    sh = Image.new("RGBA", (sz + pad * 2, sz + pad * 2), (0, 0, 0, 0))
    sh_fill = Image.new("RGBA", (sz, sz), (15, 23, 42, alpha_scale))
    sh_fill.putalpha(mask.point(lambda v: int(v * alpha_scale / 255)))
    sh.paste(sh_fill, (pad, pad + max(2, sz // 32)))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=max(3, sz // 18)))
    out.alpha_composite(sh)
    out.alpha_composite(icon, (pad, pad))
    return out, pad


def build_preview_sheet(master: Image.Image, preview_path: Path) -> None:
    """Render an inspection sheet across Light/Dark wallpapers and Circle/Squircle/Rounded masks at 192/96/48px."""
    sizes = [192, 96, 48]
    adaptive_composite = render_adaptive_composite(master, 512)

    def _masked(src: Image.Image, s: int, mask: Image.Image) -> Image.Image:
        out = src.resize((s, s), Image.Resampling.LANCZOS).convert("RGBA")
        out.putalpha(mask)
        return out

    masks = [
        ("Adaptive Circle", lambda img, s: (_masked(adaptive_composite, s, make_circle_mask(s)), make_circle_mask(s))),
        ("Adaptive Squircle", lambda img, s: (_masked(adaptive_composite, s, make_squircle_mask(s, 0.28)), make_squircle_mask(s, 0.28))),
        ("Legacy Rounded", lambda img, s: (render_squircle_icon(img, s, 0.22), make_squircle_mask(s, 0.22))),
    ]
    themes = [
        ("Light (#EEF1F7)", (238, 241, 247, 255), False),
        ("Dark (#0F172A)", (15, 23, 42, 255), True),
    ]

    pad = 28
    col_w = 240
    row_h = 250
    header_h = 46
    width = pad * 2 + len(masks) * col_w
    height = pad * 2 + len(themes) * (header_h + len(sizes) * row_h)

    sheet = Image.new("RGBA", (width, height), (232, 235, 243, 255))
    draw = ImageDraw.Draw(sheet)

    y = pad
    for theme_name, bg_color, is_dark in themes:
        panel_h = header_h + len(sizes) * row_h
        draw.rounded_rectangle((pad, y, width - pad, y + panel_h), radius=20, fill=bg_color)
        text_color = (15, 23, 42, 255) if not is_dark else (241, 245, 249, 255)
        draw.text((pad + 18, y + 14), theme_name, fill=text_color)
        row_y = y + header_h
        for sz in sizes:
            for idx, (mask_name, fn) in enumerate(masks):
                cx = pad + idx * col_w + col_w // 2
                cy = row_y + 106
                icon, m = fn(master, sz)
                shadowed, sp = _with_soft_shadow(icon, m, is_dark)
                sheet.alpha_composite(shadowed, (cx - sz // 2 - sp, cy - sz // 2 - sp))
                draw.text((cx - 48, row_y + 216), f"{mask_name} {sz}px", fill=text_color)
            row_y += row_h
        y += header_h + len(sizes) * row_h + 16

    save_png(sheet.convert("RGB"), preview_path)


def generate_all(master_path: Path, repo_root: Path, preview_path: Path | None) -> None:
    """Generate all PNG assets across assets/, docs/, web/, and android/."""
    with Image.open(master_path) as raw:
        w, h = raw.size
        if w != h:
            side = min(w, h)
            left = (w - side) // 2
            top = (h - side) // 2
            cropped = raw.crop((left, top, left + side, top + side))
        else:
            cropped = raw.copy()
        master = normalize_white_master(cropped)

    # 1. Flutter in-app & Download Page assets (pure white full-bleed square)
    master_512 = place_on_white(master, 512, content_scale=0.96).convert("RGB")
    save_png(master_512, repo_root / "assets" / "icon" / "app_icon.png")
    save_png(master_512, repo_root / "docs" / "app-icon.png")

    favicon_64 = render_squircle_icon(master, 64, radius_ratio=0.24, content_scale=0.96, add_subtle_border=True)
    save_png(favicon_64, repo_root / "docs" / "favicon.png")
    save_png(favicon_64, repo_root / "web" / "favicon.png")

    # 2. Flutter Web PWA icons
    save_png(place_on_white(master, 192, content_scale=0.96).convert("RGB"), repo_root / "web" / "icons" / "Icon-192.png")
    save_png(master_512, repo_root / "web" / "icons" / "Icon-512.png")
    save_png(render_maskable_icon(master, 192, content_scale=0.78), repo_root / "web" / "icons" / "Icon-maskable-192.png")
    save_png(render_maskable_icon(master, 512, content_scale=0.78), repo_root / "web" / "icons" / "Icon-maskable-512.png")

    # 3. Android launcher, round, adaptive layers, and pre-API-31 splash image
    res_dir = repo_root / "android" / "app" / "src" / "main" / "res"
    for density, scale in ANDROID_DENSITIES.items():
        mipmap_dir = res_dir / f"mipmap-{density}"
        legacy_px = int(round(48 * scale))
        adaptive_px = int(round(108 * scale))
        splash_px = int(round(96 * scale))

        save_png(render_squircle_icon(master, legacy_px, radius_ratio=0.22, content_scale=0.96), mipmap_dir / "ic_launcher.png")
        save_png(render_round_icon(master, legacy_px, content_scale=0.90), mipmap_dir / "ic_launcher_round.png")
        save_png(render_white_adaptive_foreground(master, adaptive_px, content_scale=0.66), mipmap_dir / "ic_launcher_foreground.png")
        save_png(render_white_adaptive_background(adaptive_px), mipmap_dir / "ic_launcher_background.png")
        # Referenced by drawable/ic_launcher_monochrome.xml (adaptive <monochrome> layer).
        save_png(render_monochrome_foreground(master, adaptive_px, content_scale=0.66), mipmap_dir / "ic_launcher_monochrome.png")
        save_png(render_squircle_icon(master, splash_px, radius_ratio=0.23, content_scale=0.96), mipmap_dir / "launch_image.png")

    if preview_path is not None:
        build_preview_sheet(master, preview_path)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("master", type=Path, help="Path to square polished white-background master icon image.")
    parser.add_argument(
        "--repo",
        type=Path,
        default=Path(__file__).resolve().parents[1],
        help="Repository root (defaults to parent of tool/).",
    )
    parser.add_argument(
        "--preview",
        type=Path,
        default=None,
        help="Optional scratch path to write a multi-mask Light/Dark preview contact sheet.",
    )
    args = parser.parse_args()
    generate_all(args.master, args.repo, args.preview)
    print(f"Generated all white-BG icons from {args.master} into {args.repo}")


if __name__ == "__main__":
    main()
