#!/usr/bin/env python3
"""Measures how the watch B edge clock sits against the display's own corners.

Reads the spike's stills (simctl screenshots with --mask=alpha, so the display's rounded corners are
transparent) and, for each still, reports:
  - the display mask's corner (rows from the top until the mask spans the full width),
  - where the edge stroke's centre sits from the display edge at the top middle and on the
    diagonals into each corner, in points (@2x),
  - whether any stroke pixels fall outside the mask (cut off by the corners).
It also writes a contact sheet of the four corners, enlarged, for each still.

usage: edge_fit.py <stills dir> <out dir>
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

SCALE = 2.0  # Series 11 watches render @2x
COLORS = {"walking": (0x4F, 0x66, 0xBE), "coral": (0xC2, 0x3D, 0x54)}


def stroke_mask(rgb, color, tol=38):
    d = np.abs(rgb.astype(int) - np.array(color)).sum(axis=2)
    return d < tol


def first_run_centre(line):
    """Centre index of the first run of True in a 1-D boolean array, or None."""
    idx = np.flatnonzero(line)
    if idx.size == 0:
        return None
    start = idx[0]
    end = start
    while end + 1 < line.size and line[end + 1]:
        end += 1
    return (start + end) / 2.0


def analyse(path):
    im = Image.open(path).convert("RGBA")
    a = np.array(im)
    rgb, alpha = a[:, :, :3], a[:, :, 3]
    h, w = alpha.shape
    name = os.path.basename(path)
    tint = "coral" if any(k in name for k in ("missed", "sound")) else "walking"
    s = stroke_mask(rgb, COLORS[tint]) & (alpha > 200)
    # Where the display mask reaches the full width, counted from the top.
    full_rows = [y for y in range(h // 2) if (alpha[y] > 128).all()]
    corner_rows = full_rows[0] if full_rows else None
    # The radius of the circle that best fits the mask's top-left corner (a continuous corner fits a
    # slightly larger circle than its straight edges suggest).
    firsts = []
    for y in range(0, h // 3):
        row = np.flatnonzero(alpha[y] > 128)
        firsts.append(row[0] if row.size else w)
    firsts = np.array(firsts, float)
    best = None
    for r in np.arange(20, 160, 0.5):
        ys = np.arange(0, int(r))
        if ys.size == 0 or ys[-1] >= firsts.size:
            continue
        model = r - np.sqrt(np.maximum(r * r - (r - ys - 0.5) ** 2, 0))
        err = float(np.mean((model - firsts[ys]) ** 2))
        if best is None or err < best[0]:
            best = (err, r)
    fit_r = None if best is None else round(best[1] / SCALE, 1)
    # Top middle: the stroke's centre, measured down from the top edge.
    top_mid = first_run_centre(s[:40, w // 2 - 6])  # just left of the tick
    out = {"file": name, "px": [w, h], "mask_corner_rows_px": None if corner_rows is None else int(corner_rows),
           "mask_corner_pt": None if corner_rows is None else round(corner_rows / SCALE, 1),
           "mask_fit_radius_pt": fit_r,
           "top_mid_centre_pt": None if top_mid is None else float(round((top_mid + 0.5) / SCALE, 2))}
    # Diagonals into each corner: from the corner pixel inwards at 45 degrees. The mask boundary is
    # the first opaque pixel; the stroke centre is the first run of stroke pixels after it.
    diag = {}
    for cname, (x0, y0, dx, dy) in {"top_left": (0, 0, 1, 1), "top_right": (w - 1, 0, -1, 1),
                                     "bottom_right": (w - 1, h - 1, -1, -1), "bottom_left": (0, h - 1, 1, -1)}.items():
        n = min(w, h) // 3
        xs = x0 + dx * np.arange(n)
        ys = y0 + dy * np.arange(n)
        al = alpha[ys, xs] > 128
        st = s[ys, xs]
        edge = int(np.flatnonzero(al)[0]) if al.any() else None
        c = first_run_centre(st)
        if edge is None or c is None:
            diag[cname] = None
            continue
        # Steps along a diagonal are sqrt(2) px long.
        diag[cname] = float(round((c - edge + 0.5) * math.sqrt(2) / SCALE, 2))
    out["diagonal_gap_pt"] = diag
    # Stroke pixels the corners cut off: progress colour right against the transparent mask.
    k = np.ones((3, 3), bool)
    near_clear = np.zeros_like(alpha, bool)
    clear = alpha < 64
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            near_clear |= np.roll(np.roll(clear, dy, 0), dx, 1)
    out["stroke_px_touching_mask"] = int((s & near_clear).sum())
    out["stroke_px"] = int(s.sum())
    return out, im


def corners_sheet(im, label, zoom=4, box=70):
    w, h = im.size
    tiles = [im.crop((0, 0, box, box)), im.crop((w - box, 0, w, box)),
             im.crop((0, h - box, box, h)), im.crop((w - box, h - box, w, h))]
    sheet = Image.new("RGBA", (box * zoom * 4 + 30, box * zoom + 28), (40, 40, 46, 255))
    d = ImageDraw.Draw(sheet)
    d.text((6, 6), label, fill=(255, 255, 255, 255))
    for i, t in enumerate(tiles):
        bg = Image.new("RGBA", t.size, (40, 40, 46, 255))
        bg.alpha_composite(t)
        sheet.paste(bg.resize((box * zoom, box * zoom), Image.NEAREST), (i * (box * zoom + 10), 24))
    return sheet


def main():
    src, dst = sys.argv[1], sys.argv[2]
    os.makedirs(dst, exist_ok=True)
    rows = []
    for f in sorted(os.listdir(src)):
        if not f.endswith(".png") or "nomask" in f:
            continue
        r, im = analyse(os.path.join(src, f))
        rows.append(r)
        corners_sheet(im, f).save(os.path.join(dst, f.replace(".png", "-corners.png")))
    json.dump(rows, open(os.path.join(dst, "edge_fit.json"), "w"), indent=1)
    for r in rows:
        print(r["file"], "mask radius", r["mask_fit_radius_pt"], "pt; top", r["top_mid_centre_pt"], "pt; diagonals",
              r["diagonal_gap_pt"], "; stroke px at the mask", r["stroke_px_touching_mask"], "of", r["stroke_px"])


if __name__ == "__main__":
    main()
