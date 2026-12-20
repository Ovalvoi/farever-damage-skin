"""Original digit outlines, drawn on a 100-unit tall grid (y grows downward).

Each glyph is (advance width, solid paths, hole paths). Counters are small on
purpose: the white rim grows into them and leaves the dots seen in the classic
look.
"""
import re

import numpy as np
from PIL import Image, ImageDraw

HEIGHT = 100
STRETCH = 1.14  # the classic digits are nearly as wide as they are tall


def ellipse(cx, cy, rx, ry):
    k = 0.5523
    return (f"M {cx - rx} {cy} C {cx - rx} {cy - ry * k} {cx - rx * k} {cy - ry} {cx} {cy - ry} "
            f"C {cx + rx * k} {cy - ry} {cx + rx} {cy - ry * k} {cx + rx} {cy} "
            f"C {cx + rx} {cy + ry * k} {cx + rx * k} {cy + ry} {cx} {cy + ry} "
            f"C {cx - rx * k} {cy + ry} {cx - rx} {cy + ry * k} {cx - rx} {cy} Z")


SIX = "M 40 0 L 71 0 C 58 11 50 21 47 31 C 64 31 77 45 77 65 C 77 87 60 100 38 100 C 15 100 0 86 0 63 C 0 38 17 14 40 0 Z"
NINE = "M 37 100 L 6 100 C 19 89 27 79 30 69 C 13 69 0 55 0 35 C 0 13 17 0 39 0 C 62 0 77 14 77 37 C 77 62 60 86 37 100 Z"

DIGITS = {
    "0": (78, [ellipse(39, 50, 39, 50)], [ellipse(39, 50, 12.5, 26)]),
    "1": (48, ["M 0 16 L 22 0 L 48 0 L 48 100 L 17 100 L 17 37 L 3 40 Z"], []),
    "2": (74, ["M 2 33 C 2 11 18 0 37 0 C 58 0 72 11 72 30 C 72 47 60 57 49 71 L 74 71 L 72 100 L 0 100 L 0 80 "
               "C 18 63 40 46 41 34 C 41 25 30 26 29 38 Z"], []),
    "3": (72, ["M 5 0 L 67 0 L 68 20 L 50 37 C 64 42 72 52 72 67 C 72 88 56 100 34 100 C 18 100 6 95 0 88 "
               "L 6 65 C 16 73 39 77 39 66 C 39 57 28 56 15 57 L 13 42 L 30 26 L 5 26 Z"], []),
    "4": (80, ["M 32 0 L 67 0 L 67 56 L 80 56 L 80 80 L 67 80 L 67 100 L 36 100 L 36 80 L 0 80 L 0 59 Z"],
          ["M 37 36 L 37 57 L 25 57 Z"]),
    "5": (74, ["M 8 0 L 69 0 L 69 25 L 35 25 L 34 35 C 57 32 74 44 74 66 C 74 88 57 100 34 100 C 19 100 7 96 0 89 "
               "L 6 65 C 16 74 41 78 41 66 C 41 56 24 55 4 61 Z"], []),
    "6": (77, [SIX], [ellipse(39, 65, 7, 8)]),
    "7": (74, ["M 1 0 L 74 0 L 74 18 C 60 41 51 66 47 100 L 12 100 C 16 72 26 47 39 28 L 1 28 Z"], []),
    "8": (75, [ellipse(37.5, 27, 32, 27), ellipse(37.5, 70, 37.5, 30), "M 14 36 L 61 36 L 61 60 L 14 60 Z"],
          [ellipse(37.5, 28, 6, 6.5), ellipse(37.5, 70, 7.5, 7.5)]),
    "9": (77, [NINE], [ellipse(38, 35, 7, 8)]),
    ",": (26, ["M 2 74 L 26 74 L 26 96 C 24 108 16 116 4 118 C 8 110 9 106 8 100 L 2 100 Z"], []),
    "+": (56, ["M 18 28 L 40 26 L 40 44 L 56 43 L 55 66 L 40 67 L 40 84 L 17 85 L 17 68 L 0 69 L 1 46 L 18 45 Z"], []),
    "-": (44, ["M 2 42 L 44 40 L 42 66 L 0 68 Z"], []),
    ".": (26, [ellipse(13, 87, 13, 13)], []),
}


def flatten(path, steps=18):
    tokens = re.findall(r"[MLCZ]|-?\d+\.?\d*", path)
    points, i, command = [], 0, None
    while i < len(tokens):
        if tokens[i].isalpha():
            command = tokens[i]
            i += 1
            continue
        count = {"M": 2, "L": 2, "C": 6}[command]
        values = [float(v) for v in tokens[i:i + count]]
        i += count
        if command != "C":
            points.append(tuple(values))
            continue
        p0, p1, p2, p3 = (np.array(p) for p in (points[-1], values[:2], values[2:4], values[4:]))
        for t in np.linspace(0, 1, steps + 1)[1:]:
            points.append(tuple((1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * p3))
    return points


def digit_mask(char, pixels, pad):
    """Boolean fill mask of one digit whose body is `pixels` tall, with `pad` pixels on every side."""
    width, solids, holes = DIGITS[char]
    k = pixels / HEIGHT
    bottom = 120 if char == "," else HEIGHT
    image = Image.new("L", (round(width * k * STRETCH) + 2 * pad, round(bottom * k) + 2 * pad), 0)
    draw = ImageDraw.Draw(image)
    for paths, value in ((solids, 255), (holes, 0)):
        for path in paths:
            draw.polygon([(x * k * STRETCH + pad, y * k + pad) for x, y in flatten(path)], fill=value)
    return np.array(image) > 127
