#!/usr/bin/env python3
"""
Generate shared stylized texture atlases and comic flame mask for Kadim Mühürler v0.5.0:
  - models/enemies/obsidian_skeleton_atlas.png (512x512 RGB)
  - models/dungeon/astral_dungeon_atlas.png    (512x512 RGB)
  - models/hands/stylized_flame_atlas.png      (256x256 RGBA)
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

REPO = "/home/antigravity/kadim-muhurler-godot"


def hex_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def lerp_rgb(c0, c1, t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(round(c0[0] + (c1[0] - c0[0]) * t)),
        int(round(c0[1] + (c1[1] - c0[1]) * t)),
        int(round(c0[2] + (c1[2] - c0[2]) * t)),
    )


def remap_cell_grid(src_path: str, dst_path: str, cell_map: dict, out_size: int = 512) -> None:
    """Preserve per-cell vertical gradient & edge highlight strip while recoloring each 8x4 swatch."""
    src = Image.open(src_path).convert("RGB")
    sw, sh = src.size
    dst = Image.new("RGB", (out_size, out_size))
    s_px = src.load()
    d_px = dst.load()
    cw_s, ch_s = sw / 8.0, sh / 4.0
    cw_d, ch_d = out_size / 8.0, out_size / 4.0

    # Precompute min/max luminance per cell so highlight strips are preserved faithfully
    cell_bounds = {}
    for row in range(4):
        for col in range(8):
            lmin, lmax = 255.0, 0.0
            x0, x1 = int(col * cw_s) + 1, int((col + 1) * cw_s) - 1
            y0, y1 = int(row * ch_s) + 1, int((row + 1) * ch_s) - 1
            for y in range(y0, y1, 4):
                for x in range(x0, x1, 4):
                    r, g, b = s_px[x, y]
                    lum = 0.299 * r + 0.587 * g + 0.114 * b
                    if lum < lmin:
                        lmin = lum
                    if lum > lmax:
                        lmax = lum
            if lmax - lmin < 4.0:
                lmax = lmin + 4.0
            cell_bounds[(row, col)] = (lmin, lmax)

    for py in range(out_size):
        row = min(3, int(py / ch_d))
        sy = min(sh - 1, int((py + 0.5) * sh / out_size))
        for px in range(out_size):
            col = min(7, int(px / cw_d))
            sx = min(sw - 1, int((px + 0.5) * sw / out_size))
            r, g, b = s_px[sx, sy]
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            lmin, lmax = cell_bounds[(row, col)]
            t = max(0.0, min(1.0, (lum - lmin) / (lmax - lmin)))
            dark_hex, light_hex = cell_map[(row, col)]
            c0, c1 = hex_rgb(dark_hex), hex_rgb(light_hex)
            # Subtle bottom-half preservation for special split cell (3,7) in skeleton atlas
            if "skeleton" in os.path.basename(dst_path) and (row, col) == (3, 7):
                local_y = (py - row * ch_d) / ch_d
                if local_y > 0.58:
                    d_px[px, py] = lerp_rgb(hex_rgb("#d49e2a"), hex_rgb("#ffe67a"), t)
                    continue
            d_px[px, py] = lerp_rgb(c0, c1, t)

    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    dst.save(dst_path, "PNG", optimize=True)
    print(f"SAVED {dst_path} ({out_size}x{out_size})")


def build_skeleton_atlas() -> None:
    # Astral Guardian Obsidian Palette (matched to astral_guardian_concept.jpg)
    # (dark_bottom, light_top)
    OBSIDIAN_DARK = ("#121626", "#2a3350")
    OBSIDIAN_MID = ("#181d2e", "#364060")
    OBSIDIAN_BONE = ("#1b2136", "#424f74")
    GOLD_TRIM = ("#9f7426", "#f2cf74")
    GOLD_BRIGHT = ("#c49432", "#ffdf82")
    INDIGO_CLOTH = ("#1e1b3a", "#4a3880")
    CRIMSON_ROYAL = ("#2f1c4d", "#6a42a8")
    FORGED_STEEL = ("#3a465e", "#788ba8")
    DARK_IRON = ("#151928", "#353f5e")
    CAVITY = ("#090b14", "#1b2136")

    cell_map = {
        # Row 0: skin/tan, orange, black, grey, dark grey, browns/wood
        (0, 0): GOLD_TRIM,
        (0, 1): GOLD_BRIGHT,
        (0, 2): CAVITY,
        (0, 3): FORGED_STEEL,
        (0, 4): DARK_IRON,
        (0, 5): GOLD_TRIM,     # Leather/straps/weapon handles -> antique gold-bronze
        (0, 6): ("#7b5820", "#d4a84f"),
        (0, 7): OBSIDIAN_MID,
        # Row 1: icy steel, bone, bone, metal, dark iron, wood/brown, red cloth
        (1, 0): FORGED_STEEL,
        (1, 1): OBSIDIAN_BONE, # Main skeleton bone -> glossy obsidian-indigo!
        (1, 2): OBSIDIAN_BONE,
        (1, 3): FORGED_STEEL,
        (1, 4): DARK_IRON,
        (1, 5): GOLD_TRIM,     # Weapon trim / staff fittings
        (1, 6): ("#7f5b22", "#d9ad54"),
        (1, 7): CRIMSON_ROYAL, # Warrior/rogue cloth accents -> royal astral violet
        # Row 2: bone, blue cloth, dark red cloth, browns, greys, greyscale ramp
        (2, 0): OBSIDIAN_BONE,
        (2, 1): INDIGO_CLOTH,  # Mage robes / blue cloth -> deep astral indigo
        (2, 2): CRIMSON_ROYAL,
        (2, 3): GOLD_TRIM,     # Shield wood/trim -> brushed antique gold
        (2, 4): ("#7c5820", "#cfa24a"),
        (2, 5): OBSIDIAN_MID,
        (2, 6): OBSIDIAN_DARK,
        (2, 7): ("#20273e", "#8e9fc2"),
        # Row 3: lavender, gold/orange/cyan emissive accents, bone/skin, gold
        (3, 0): INDIGO_CLOTH,
        (3, 1): GOLD_BRIGHT,
        (3, 2): GOLD_BRIGHT,
        (3, 3): ("#2b88c9", "#8eeaff"),
        (3, 4): ("#9c4208", "#ffb347"),
        (3, 5): GOLD_TRIM,
        (3, 6): GOLD_BRIGHT,
        (3, 7): ("#2c3652", "#cbd8f2"),
    }
    remap_cell_grid(
        "/tmp/km_model_sources/weapons/skeleton_texture.png",
        os.path.join(REPO, "models/enemies/obsidian_skeleton_atlas.png"),
        cell_map,
        512,
    )


def build_dungeon_atlas() -> None:
    # Desaturated twilight slate-steel & antique brushed temple gold (matched to ss.png!)
    SLATE_DARK = ("#222836", "#3b4456")
    SLATE_MID = ("#2f3748", "#505b70")
    SLATE_LIGHT = ("#3b4456", "#647188")
    SLATE_HIGH = ("#4c576c", "#8190a8")
    TEMPLE_GOLD = ("#a68034", "#ecd07c")
    ANTIQUE_BRONZE = ("#6b5228", "#caa24e")
    CAVITY = ("#141925", "#272e3e")
    TWILIGHT_BLUE = ("#26324a", "#4e6284")

    cell_map = {
        (0, 0): SLATE_DARK,
        (0, 1): SLATE_LIGHT,
        (0, 2): ANTIQUE_BRONZE,
        (0, 3): CAVITY,
        (0, 4): SLATE_DARK,
        (0, 5): SLATE_MID,
        (0, 6): TEMPLE_GOLD,
        (0, 7): SLATE_DARK,
        (1, 0): SLATE_HIGH,
        (1, 1): TEMPLE_GOLD,
        (1, 2): SLATE_LIGHT,
        (1, 3): TWILIGHT_BLUE,
        (1, 4): TWILIGHT_BLUE,
        (1, 5): SLATE_LIGHT,
        (1, 6): SLATE_MID,
        (1, 7): TEMPLE_GOLD,
        (2, 0): TWILIGHT_BLUE,
        (2, 1): SLATE_MID,
        (2, 2): SLATE_MID,
        (2, 3): ANTIQUE_BRONZE,
        (2, 4): TEMPLE_GOLD,
        (2, 5): TEMPLE_GOLD,
        (2, 6): TWILIGHT_BLUE,
        (2, 7): TEMPLE_GOLD,
        (3, 0): SLATE_HIGH,
        (3, 1): SLATE_MID,
        (3, 2): SLATE_MID,
        (3, 3): SLATE_MID,
        (3, 4): SLATE_MID,
        (3, 5): SLATE_MID,
        (3, 6): SLATE_MID,
        (3, 7): SLATE_MID,
    }
    remap_cell_grid(
        os.path.join(REPO, "models/dungeon/floor_tile_large_dungeon_texture.png"),
        os.path.join(REPO, "models/dungeon/astral_dungeon_atlas.png"),
        cell_map,
        512,
    )


def poly_flame_main(w: float, h: float, inset: float = 0.0, sway: float = 0.0) -> list[tuple[float, float]]:
    """Build organic S-curved stylized comic flame tongue polygon in normalized [0..1] UV coords (y=0 top, y=1 bottom)."""
    # Points defined clockwise from bottom-center -> left -> top curling tip -> right -> bottom-center
    pts = [
        (0.50, 0.94 - inset * 0.10),
        (0.32 + inset * 0.16, 0.92 - inset * 0.10),
        (0.18 + inset * 0.24, 0.80 - inset * 0.06),
        (0.14 + inset * 0.26, 0.64),
        (0.19 + inset * 0.24, 0.48 + inset * 0.08),
        (0.16 + inset * 0.22, 0.36 + inset * 0.14), # left side lick crest
        (0.27 + inset * 0.18, 0.46 + inset * 0.12), # valley between left tongue & main spire
        (0.29 + inset * 0.16, 0.32 + inset * 0.16),
        (0.37 + inset * 0.12 + sway * 0.03, 0.18 + inset * 0.22),
        (0.51 + sway * 0.06, 0.05 + inset * 0.32), # main curling tip!
        (0.54 + sway * 0.04, 0.16 + inset * 0.24),
        (0.62 - inset * 0.06, 0.27 + inset * 0.18),
        (0.61 - inset * 0.08, 0.41 + inset * 0.14), # valley before right lick
        (0.75 - inset * 0.16, 0.31 + inset * 0.18), # right side curl tip
        (0.78 - inset * 0.20, 0.46 + inset * 0.12),
        (0.84 - inset * 0.24, 0.63),
        (0.80 - inset * 0.24, 0.80 - inset * 0.06),
        (0.66 - inset * 0.16, 0.92 - inset * 0.10),
    ]
    # Catmull-Rom smooth subdivision for razor-clean comic curves
    smooth = []
    n = len(pts)
    steps = 8
    for i in range(n):
        p0 = pts[(i - 1) % n]
        p1 = pts[i]
        p2 = pts[(i + 1) % n]
        p3 = pts[(i + 2) % n]
        for s in range(steps):
            t = s / float(steps)
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * (
                (2.0 * p1[0])
                + (-p0[0] + p2[0]) * t
                + (2.0 * p0[0] - 5.0 * p1[0] + 4.0 * p2[0] - p3[0]) * t2
                + (-p0[0] + 3.0 * p1[0] - 3.0 * p2[0] + p3[0]) * t3
            )
            y = 0.5 * (
                (2.0 * p1[1])
                + (-p0[1] + p2[1]) * t
                + (2.0 * p0[1] - 5.0 * p1[1] + 4.0 * p2[1] - p3[1]) * t2
                + (-p0[1] + 3.0 * p1[1] - 3.0 * p2[1] + p3[1]) * t3
            )
            smooth.append((x * w, y * h))
    return smooth


def build_flame_atlas() -> None:
    S = 512
    # Channels: R=inner yellow core, G=mid orange flame, B=outer vermilion silhouette, A=SDF cutout field
    outer = Image.new("L", (S, S), 0)
    d_out = ImageDraw.Draw(outer)
    d_out.polygon(poly_flame_main(S, S, inset=0.0, sway=0.35), fill=255)
    # Floating tiny comic spark wisp near top-left and top-right
    d_out.ellipse((S * 0.25, S * 0.17, S * 0.30, S * 0.25), fill=255)
    d_out.polygon([(S * 0.72, S * 0.17), (S * 0.755, S * 0.24), (S * 0.725, S * 0.28), (S * 0.70, S * 0.22)], fill=255)

    # Smooth SDF-like field from outer silhouette
    sdf_blur = outer.filter(ImageFilter.GaussianBlur(radius=16))
    # Combine crisp shape + smooth edge halo
    mid = Image.new("L", (S, S), 0)
    d_mid = ImageDraw.Draw(mid)
    d_mid.polygon(poly_flame_main(S, S, inset=0.22, sway=0.22), fill=255)
    mid = mid.filter(ImageFilter.GaussianBlur(radius=6))

    core = Image.new("L", (S, S), 0)
    d_core = ImageDraw.Draw(core)
    d_core.polygon(poly_flame_main(S, S, inset=0.45, sway=0.08), fill=255)
    d_core.ellipse((S * 0.35, S * 0.62, S * 0.65, S * 0.90), fill=255)
    core = core.filter(ImageFilter.GaussianBlur(radius=7))

    # Strictly nest mid inside outer and core inside mid to eliminate channel bleed
    out_px = outer.load()
    mid_blur = mid.filter(ImageFilter.GaussianBlur(radius=6))
    core_blur = core.filter(ImageFilter.GaussianBlur(radius=6))
    m_px = mid_blur.load()
    c_px = core_blur.load()
    for py in range(S):
        for px in range(S):
            ov = out_px[px, py]
            mv = min(m_px[px, py], ov)
            m_px[px, py] = mv
            c_px[px, py] = min(c_px[px, py], mv)

    # Build RGB + SDF Alpha at 512 then downsample to 256 for crisp anti-aliasing
    rgba = Image.merge("RGBA", (core_blur, mid_blur, outer.filter(ImageFilter.GaussianBlur(radius=2)), sdf_blur))
    rgba = rgba.resize((256, 256), Image.Resampling.LANCZOS)
    out_path = os.path.join(REPO, "models/hands/stylized_flame_atlas.png")
    rgba.save(out_path, "PNG", optimize=True)
    print(f"SAVED {out_path} (256x256 RGBA)")


if __name__ == "__main__":
    build_skeleton_atlas()
    build_dungeon_atlas()
    build_flame_atlas()
