#!/usr/bin/env python3
"""Derive Verengai's branding assets from the master logo.

`verengai-logo.png` is a gold "V" mark above a "Verengai" wordmark, both on a near-black rounded
square with a gold border. That rounded square is the problem: Android's adaptive icon masks whatever
it is given, so handing it the full logo yields a rounding inside a rounding with the mark shrunken in
the middle. We therefore cut the V away from its background and recompose it over a flat colour,
leaving the launcher to supply the only shape.

Run from the project root:  python3 tool/prep_branding.py
"""

import os
from collections import deque

from PIL import Image, ImageFilter

SRC = "verengai-logo.png"
OUT = "assets/branding"

NEAR_BLACK = (14, 14, 16)          # #0E0E10, the logo's own background
BORDER_MARGIN = 0.06               # fraction of the master to drop, cutting through the gold frame
ALPHA_FLOOR, ALPHA_CEIL = 35, 150  # luminance mapped to transparent .. opaque
SOLID_AT = 110                     # alpha counted as "solid" when tracing connected shapes
DILATE = 7                         # odd kernel; regrows the antialiased fringe of kept shapes


def luminance_rows(img, threshold=90):
    """Count bright pixels per row - used to find the gap between the mark and the wordmark."""
    w, h = img.size
    px = img.load()
    return [sum(1 for x in range(w) if max(px[x, y][:3]) > threshold) for y in range(h)]


def find_gap(rows, lo_frac=0.40, hi_frac=0.85):
    """Return the row where the mark ends: the middle of the quietest band below it."""
    h = len(rows)
    lo, hi = int(h * lo_frac), int(h * hi_frac)
    band = rows[lo:hi]
    quiet = max(1, max(band) // 12)
    best_start = best_len = run_start = run_len = 0
    for i, count in enumerate(band):
        if count <= quiet:
            if run_len == 0:
                run_start = i
            run_len += 1
            if run_len > best_len:
                best_len, best_start = run_len, run_start
        else:
            run_len = 0
    return lo + best_start + best_len // 2


def cut_out(img):
    """Gold on near-black becomes gold on transparent, using brightness as the alpha channel."""
    img = img.convert("RGB")
    w, h = img.size
    src = img.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = out.load()
    span = ALPHA_CEIL - ALPHA_FLOOR
    for y in range(h):
        for x in range(w):
            r, g, b = src[x, y]
            lum = max(r, g, b)
            if lum <= ALPHA_FLOOR:
                continue
            alpha = 255 if lum >= ALPHA_CEIL else int((lum - ALPHA_FLOOR) * 255 / span)
            dst[x, y] = (r, g, b, alpha)
    return out


def isolate_mark(img, min_blob=400):
    """Keep only the self-contained shapes, discarding the clipped border.

    Cropping inside the logo's border still clips its rounded corners, leaving gold arcs that would
    otherwise dominate the bounding box and shove the mark off centre. Those arcs run off the edge of
    the crop; the artwork does not. So every connected shape is labelled, and the ones touching the
    edge are discarded along with any speck too small to be part of the design.

    Two details matter. Connectivity is traced over *solid* gold only: the border carries a soft halo
    that reaches the mark, and tracing at a low threshold lets the fill cross that halo and swallow
    the mark's left arm. And this must run on the full interior, where all four edges really are
    border - running it on a crop that bisects the mark would seed the fill from the mark's own cut
    edge and erase it. The kept mask is dilated afterwards so antialiased fringes survive.
    """
    w, h = img.size
    px = img.load()

    solid = bytearray(w * h)
    for y in range(h):
        row = y * w
        for x in range(w):
            if px[x, y][3] >= SOLID_AT:
                solid[row + x] = 1

    label = [0] * (w * h)
    keep_flags = {}
    current = 0
    for start in range(w * h):
        if not solid[start] or label[start]:
            continue
        current += 1
        size = 0
        touches = False
        queue = deque([start])
        label[start] = current
        while queue:
            i = queue.popleft()
            x, y = i % w, i // w
            size += 1
            if x == 0 or y == 0 or x == w - 1 or y == h - 1:
                touches = True
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < w and 0 <= ny < h:
                    j = ny * w + nx
                    if solid[j] and not label[j]:
                        label[j] = current
                        queue.append(j)
        keep_flags[current] = (not touches) and size >= min_blob

    keep = Image.new("L", (w, h), 0)
    kp = keep.load()
    kept = dropped = 0
    for y in range(h):
        row = y * w
        for x in range(w):
            lab = label[row + x]
            if not lab:
                continue
            if keep_flags[lab]:
                kp[x, y] = 255
                kept += 1
            else:
                dropped += 1
    keep = keep.filter(ImageFilter.MaxFilter(DILATE))

    kp = keep.load()
    for y in range(h):
        for x in range(w):
            if not kp[x, y]:
                px[x, y] = (0, 0, 0, 0)

    print(f"  {current} shapes: kept {kept} px, dropped {dropped} px")
    return img


def alpha_rows(img):
    """Count opaque pixels per row of an RGBA image."""
    w, h = img.size
    px = img.load()
    return [sum(1 for x in range(w) if px[x, y][3] > 40) for y in range(h)]


def centred(mark, canvas_size, target_box):
    """Scale `mark` to fit `target_box` and centre it on a transparent square canvas."""
    scale = min(target_box / mark.width, target_box / mark.height)
    sized = mark.resize((max(1, round(mark.width * scale)), max(1, round(mark.height * scale))),
                        Image.LANCZOS)
    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    canvas.paste(sized, ((canvas_size - sized.width) // 2, (canvas_size - sized.height) // 2), sized)
    return canvas


def silhouette(img, colour=(255, 255, 255)):
    """Flatten to a single colour, keeping the alpha - Android 13 themed icons are monochrome."""
    solid = Image.new("RGBA", img.size, colour + (0,))
    solid.putalpha(img.getchannel("A"))
    return solid


def main():
    master = Image.open(SRC).convert("RGB")
    w, h = master.size
    inset = round(min(w, h) * BORDER_MARGIN)
    interior = master.crop((inset, inset, w - inset, h - inset))

    cleaned = isolate_mark(cut_out(interior))
    gap = find_gap(alpha_rows(cleaned))
    mark = cleaned.crop((0, 0, cleaned.width, gap))
    mark = mark.crop(mark.getbbox())
    print(f"master {w}x{h} -> interior {interior.size}, mark ends at y={gap}, mark {mark.size}")

    # Adaptive icon foreground. The launcher masks a 108dp square down to a 66dp safe zone, and
    # flutter_launcher_icons wraps the drawable in a further 16% inset of its own. Sizing the mark at
    # 95% of the canvas lands it at 0.95 x 0.68 = 65% once that inset applies - filling the safe zone
    # instead of floating small inside it.
    centred(mark, 1024, 972).save(f"{OUT}/icon_foreground.png")

    # Android 13 themed icon: same geometry, single colour.
    silhouette(centred(mark, 1024, 972)).save(f"{OUT}/icon_mono.png")

    # Android 12+ splash: 1152 canvas whose visible area is the middle 768 circle. 600 keeps the
    # mark inside that circle rather than inside its bounding square.
    centred(mark, 1152, 600).save(f"{OUT}/splash_icon_1152.png")

    # Legacy launcher icon and pre-Android-12 splash: the mark over the logo's own near-black.
    legacy = Image.new("RGBA", (1024, 1024), NEAR_BLACK + (255,))
    fg = centred(mark, 1024, 720)
    legacy.paste(fg, (0, 0), fg)
    legacy.save(f"{OUT}/icon_legacy.png")

    # In-app artwork: the whole logo, small enough to bundle.
    master.resize((512, 512), Image.LANCZOS).save(f"{OUT}/logo_512.png")

    # The mark alone, for the empty-library state.
    centred(mark, 512, 460).save(f"{OUT}/mark_512.png")

    print("wrote:", ", ".join(sorted(os.listdir(OUT))))


if __name__ == "__main__":
    main()
