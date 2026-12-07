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


def make_radial_feather_mask(size: int, inner_ratio: float = 0.35, outer_ratio: float = 0.47) -> Image.Image:
    """Create a smooth radial alpha mask: 255 inside inner_ratio*size, fading to 0 at outer_ratio*size."""
    # Image.radial_gradient produces 0 at center (128, 128) and ~255 at corners (~181 px from center).
    # In Pillow's 256x256 radial gradient, value v corresponds to distance d = v * 128 / 255 from center
    # along the half-width (since v == 255 around edge radius 128).
    grad = Image.radial_gradient("L")
    inner_v = inner_ratio * 2.0 * 255.0
    outer_v = outer_ratio * 2.0 * 255.0
    span = max(outer_v - inner_v, 1.0)

    def _lut(v: int) -> int:
        if v <= inner_v:
            return 255
        if v >= outer_v:
            return 0
        t = (v - inner_v) / span
        # Smoothstep interpolation for zero banding.
        s = t * t * (3.0 - 2.0 * t)
        return int(round(255.0 * (1.0 - s)))

    feathered = grad.point(_lut)
    return feathered.resize((size, size), Image.Resampling.BICUBIC)


def render_squircle_icon(master: Image.Image, size: int, radius_ratio: float = 0.225) -> Image.Image:
    """Resize master and clip with a clean rounded-squircle alpha mask."""
    resized = master.resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")
    resized.putalpha(make_squircle_mask(size, radius_ratio=radius_ratio))
    return resized


def render_round_icon(master: Image.Image, size: int) -> Image.Image:
    """Resize master and clip with a circular alpha mask."""
    resized = master.resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")
    resized.putalpha(make_circle_mask(size))
    return resized


def render_edge_extended_backdrop(master: Image.Image, size: int) -> Image.Image:
    """Build a seamless ambient gradient backdrop matching the outer field of master."""
    base = master.resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")
    # Extract outer field via strong blur, plus gentle zoom-in so no central dark petal shadow bleeds sharply.
    crop_pad = int(round(size * 0.08))
    blurred = base.filter(ImageFilter.GaussianBlur(radius=max(4.0, size * 0.14)))
    # Blend blurred master with a subtle radial sampling of outer corner/edge luminance.
    edge_only = blurred.crop((crop_pad, crop_pad, size - crop_pad, size - crop_pad)).resize(
        (size, size), Image.Resampling.BICUBIC
    )
    return edge_only.filter(ImageFilter.GaussianBlur(radius=max(3.0, size * 0.08)))


def render_adaptive_foreground(master: Image.Image, size: int, content_scale: float = 0.82) -> Image.Image:
    """Scale master into center of 108dp adaptive canvas with seamless edge color and radial feather."""
    # Start from edge-extended RGB instead of black so semi-transparent feather pixels never darken.
    canvas = render_edge_extended_backdrop(master, size).convert("RGBA")
    inner_size = int(round(size * content_scale))
    inner = master.resize((inner_size, inner_size), Image.Resampling.LANCZOS).convert("RGBA")
    offset = (size - inner_size) // 2
    canvas.paste(inner, (offset, offset))
    # inner_size half-width is content_scale / 2 (= 0.41 at 0.82). Keep outer_ratio slightly inside it,
    # while staying well outside Android's visible 72/108 aperture (radius 0.333).
    half_inner = content_scale * 0.5
    feather = make_radial_feather_mask(size, inner_ratio=0.335, outer_ratio=half_inner - 0.01)
    canvas.putalpha(feather)
    return canvas


def render_maskable_icon(master: Image.Image, size: int, content_scale: float = 0.82) -> Image.Image:
    """Pad master into safe zone over seamlessly matched backdrop for PWA maskable icons."""
    bg = render_edge_extended_backdrop(master, size)
    fg = render_adaptive_foreground(master, size, content_scale=content_scale)
    bg.alpha_composite(fg)
    return bg.convert("RGB")


def save_png(img: Image.Image, path: Path) -> None:
    """Create parent directories and save an optimized PNG."""
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, format="PNG", optimize=True)


def render_adaptive_composite(master: Image.Image, size: int) -> Image.Image:
    """Compose adaptive background + foreground cropped to Android's 72/108 visible aperture."""
    full_px = int(round(size * 108.0 / 72.0))
    bg = render_edge_extended_backdrop(master, full_px)
    fg = render_adaptive_foreground(master, full_px, content_scale=0.82)
    bg.alpha_composite(fg)
    crop = (full_px - size) // 2
    return bg.crop((crop, crop, crop + size, crop + size))


def build_preview_sheet(master: Image.Image, preview_path: Path) -> None:
    """Render an inspection sheet across Light/Dark wallpapers and Circle/Squircle/Rounded masks at 192/96/48px."""
    sizes = [192, 96, 48]
    adaptive_composite = render_adaptive_composite(master, 512)
    masks = [
        ("Adaptive Circle", lambda img, s: render_round_icon(adaptive_composite, s)),
        ("Adaptive Squircle", lambda img, s: render_squircle_icon(adaptive_composite, s, 0.28)),
        ("Legacy Rounded", lambda img, s: render_squircle_icon(img, s, 0.22)),
    ]
    themes = [
        ("Light (#F8FAFC)", (248, 250, 252, 255)),
        ("Dark (#0F172A)", (15, 23, 42, 255)),
    ]

    pad = 28
    col_w = 230
    row_h = 248
    header_h = 46
    width = pad * 2 + len(masks) * col_w
    height = pad * 2 + len(themes) * (header_h + len(sizes) * row_h)

    sheet = Image.new("RGBA", (width, height), (236, 238, 245, 255))
    draw = ImageDraw.Draw(sheet)

    y = pad
    for theme_name, bg_color in themes:
        panel_h = header_h + len(sizes) * row_h
        draw.rounded_rectangle(
            (pad, y, width - pad, y + panel_h),
            radius=20,
            fill=bg_color,
        )
        text_color = (15, 23, 42, 255) if bg_color[0] > 128 else (241, 245, 249, 255)
        draw.text((pad + 18, y + 14), theme_name, fill=text_color)
        row_y = y + header_h
        for sz in sizes:
            for idx, (mask_name, fn) in enumerate(masks):
                cx = pad + idx * col_w + col_w // 2
                cy = row_y + 106
                icon = fn(master, sz)
                sheet.alpha_composite(icon, (cx - sz // 2, cy - sz // 2))
                draw.text((cx - 46, row_y + 216), f"{mask_name} {sz}px", fill=text_color)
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
            master = raw.crop((left, top, left + side, top + side)).convert("RGBA")
        else:
            master = raw.convert("RGBA")

    # 1. Flutter in-app & Download Page assets
    master_512 = master.resize((512, 512), Image.Resampling.LANCZOS).convert("RGB")
    save_png(master_512, repo_root / "assets" / "icon" / "app_icon.png")
    save_png(master_512, repo_root / "docs" / "app-icon.png")

    favicon_64 = render_squircle_icon(master, 64, radius_ratio=0.24)
    save_png(favicon_64, repo_root / "docs" / "favicon.png")
    save_png(favicon_64, repo_root / "web" / "favicon.png")

    # 2. Flutter Web PWA icons
    save_png(master.resize((192, 192), Image.Resampling.LANCZOS).convert("RGB"), repo_root / "web" / "icons" / "Icon-192.png")
    save_png(master_512, repo_root / "web" / "icons" / "Icon-512.png")
    save_png(render_maskable_icon(master, 192), repo_root / "web" / "icons" / "Icon-maskable-192.png")
    save_png(render_maskable_icon(master, 512), repo_root / "web" / "icons" / "Icon-maskable-512.png")

    # 3. Android launcher, round, adaptive layers, and pre-API-31 splash image
    res_dir = repo_root / "android" / "app" / "src" / "main" / "res"
    for density, scale in ANDROID_DENSITIES.items():
        mipmap_dir = res_dir / f"mipmap-{density}"
        legacy_px = int(round(48 * scale))
        adaptive_px = int(round(108 * scale))
        splash_px = int(round(96 * scale))

        save_png(render_squircle_icon(master, legacy_px, radius_ratio=0.22), mipmap_dir / "ic_launcher.png")
        save_png(render_round_icon(master, legacy_px), mipmap_dir / "ic_launcher_round.png")
        save_png(render_adaptive_foreground(master, adaptive_px, content_scale=0.82), mipmap_dir / "ic_launcher_foreground.png")
        save_png(render_edge_extended_backdrop(master, adaptive_px).convert("RGB"), mipmap_dir / "ic_launcher_background.png")
        save_png(render_squircle_icon(master, splash_px, radius_ratio=0.23), mipmap_dir / "launch_image.png")

    if preview_path is not None:
        build_preview_sheet(master, preview_path)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("master", type=Path, help="Path to square polished master icon image.")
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
    print(f"Generated all icons from {args.master} into {args.repo}")


if __name__ == "__main__":
    main()
