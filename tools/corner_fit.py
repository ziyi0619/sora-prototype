#!/usr/bin/env python3
"""Fits the display's corner from a --mask=alpha screenshot, as an Apple continuous corner
(UIKit's smooth rounded rect, which SwiftUI's .continuous follows) and as a plain circle.
usage: corner_fit.py <png> [scale=2]"""
import sys
import numpy as np
from PIL import Image

def bez(p0, p1, p2, p3, n=200):
    t = np.linspace(0, 1, n)[:, None]
    return (1-t)**3*p0 + 3*(1-t)**2*t*p1 + 3*(1-t)*t**2*p2 + t**3*p3

def continuous_profile(r):
    """Top-left corner of a continuous rounded rect as (x, y) points, from the top edge down."""
    # PaintCode's reconstruction of UIBezierPath(roundedRect:cornerRadius:) (iOS 7+), mirrored to top-left.
    P = lambda x, y: np.array([x * r, y * r])
    segs = [
        (P(1.52866483, 0), P(1.08849323, 0), P(0.86840689, 0), P(0.66993427, 0.06549600)),
        (P(0.66993427, 0.06549600), P(0.66993427, 0.06549600), P(0.63149399, 0.07491100), P(0.63149399, 0.07491100)),
        (P(0.63149399, 0.07491100), P(0.37282392, 0.16905899), P(0.16906013, 0.37282401), P(0.07491100, 0.63149399)),
        (P(0.07491100, 0.63149399), P(0.06549600, 0.66993427), P(0.06549600, 0.66993427), P(0.06549600, 0.66993427)),
        (P(0.06549600, 0.66993427), P(0, 0.86840701), P(0, 1.08849299), P(0, 1.52866483)),
    ]
    return np.vstack([bez(*s) for s in segs])

def first_x(alpha, rows):
    out = []
    for y in rows:
        idx = np.flatnonzero(alpha[y] > 127)
        out.append(idx[0] if idx.size else alpha.shape[1])
    return np.array(out, float)

im = np.array(Image.open(sys.argv[1]).convert('RGBA'))
scale = float(sys.argv[2]) if len(sys.argv) > 2 else 2.0
alpha = im[:, :, 3]
h, w = alpha.shape
rows = np.arange(0, h // 3)
fx = first_x(alpha, rows)   # px from the left edge where the display starts, per row
best_c, best_o = None, None
for r_pt in np.arange(30, 80, 0.25):
    r = r_pt * scale
    prof = continuous_profile(r)           # x, y in px
    ys = rows + 0.5
    xs = np.interp(ys, prof[:, 1], prof[:, 0], left=prof[0, 0], right=0)
    m = ys < 1.53 * r
    err = float(np.mean((xs[m] - (fx[m]))**2))
    if best_c is None or err < best_c[0]: best_c = (err, r_pt)
    # circle
    xc = np.where(ys < r, r - np.sqrt(np.maximum(r*r - (r - ys)**2, 0)), 0)
    m2 = ys < r
    e2 = float(np.mean((xc[m2] - fx[m2])**2))
    if best_o is None or e2 < best_o[0]: best_o = (e2, r_pt)
print(f"{sys.argv[1]}: {w}x{h}px; continuous corner r = {best_c[1]} pt (rms {best_c[0]**0.5/scale:.2f} pt); circle r = {best_o[1]} pt (rms {best_o[0]**0.5/scale:.2f} pt)")
