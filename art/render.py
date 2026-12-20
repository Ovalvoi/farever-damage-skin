"""Layered rendering: fill gradient, white rim, dark rim, plus bursts and flames."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import binary_fill_holes, distance_transform_edt, gaussian_filter

SS = 4  # supersampling


def gradient(stops, t):
    """Interpolate [(position, (r, g, b)), ...] over an array of positions."""
    xs = [s[0] for s in stops]
    return np.stack([np.interp(t, xs, [s[1][c] for s in stops]) for c in range(3)], -1)


def over(base, rgb, alpha):
    """Composite a layer on a straight-alpha float canvas, returning a new canvas."""
    a0, a1 = base[..., 3], alpha
    out = a1 + a0 * (1 - a1)
    safe = np.where(out > 0, out, 1)
    colour = (np.broadcast_to(rgb, base[..., :3].shape) * a1[..., None] + base[..., :3] * (a0 * (1 - a1))[..., None]) / safe[..., None]
    return np.dstack([np.where(out[..., None] > 0, colour, base[..., :3]), out])


def soften(mask, radius):
    """Round corners without changing the weight of the shape."""
    return gaussian_filter(mask.astype(float), radius) > 0.5


def flame_mask(mask, height, rng):
    """Grow tapering tongues upward from every top edge of the silhouette."""
    h, w = mask.shape
    x = np.arange(w)
    reach = np.zeros(w)
    centre = -height * 0.2
    while centre < w + height:
        size, half = height * rng.uniform(0.45, 1.0), height * rng.uniform(0.28, 0.42)
        reach = np.maximum(reach, size * np.clip(1 - np.abs(x - centre) / half, 0, 1) ** 1.25)
        centre += half * rng.uniform(1.0, 1.5)
    out = mask.copy()
    for d in range(1, int(height) + 1):
        lean = int(d * 0.22)
        column = np.roll(reach, lean) > d
        moved = np.zeros_like(mask)
        moved[:h - d, lean:] = mask[d:, :w - lean]
        out |= moved & column
    return out


def downsample(canvas):
    premultiplied = np.dstack([canvas[..., :3] * canvas[..., 3:], canvas[..., 3]])
    h, w = (canvas.shape[0] // SS) * SS, (canvas.shape[1] // SS) * SS
    small = premultiplied[:h, :w].reshape(h // SS, SS, w // SS, SS, 4).mean((1, 3))
    alpha = small[..., 3:]
    colour = np.where(alpha > 1e-4, small[..., :3] / np.maximum(alpha, 1e-4), 0)
    return Image.fromarray(np.clip(np.dstack([colour, alpha * 255]), 0, 255).round().astype(np.uint8), "RGBA")


def sticker(mask, top, body, style, rim_scale=1.0, seed=1):
    """Render a supersampled mask. `top`/`body` locate the gradient in supersampled rows."""
    mask = soften(mask, 1.6 * SS * rim_scale)
    white, dark = style["rim"] * SS * rim_scale, style["outline"] * SS * rim_scale
    outside = distance_transform_edt(~mask)
    rows = (np.arange(mask.shape[0]) - top) / body
    canvas = np.zeros(mask.shape + (4,))
    edge = outside <= white + dark
    flame = style.get("flame")
    if flame:
        rng = np.random.default_rng(seed)
        tongues = flame_mask(edge, flame["height"] * SS * rim_scale, rng)
        tongues = soften(tongues, 0.8 * SS)
        depth = distance_transform_edt(tongues) / (SS * 5.0 * rim_scale)
        canvas = over(canvas, gradient(flame["stops"], np.clip(depth, 0, 1)), tongues.astype(float))
    canvas = over(canvas, np.array(style["outline_rgb"], float), edge.astype(float))
    rim = outside <= white
    if style.get("white_holes"):
        rim = rim | binary_fill_holes(mask)
    canvas = over(canvas, np.array(style["rim_rgb"], float), rim.astype(float))
    fill = gradient(style["fill"], np.clip(rows, 0, 1))[:, None, :]
    return downsample(over(canvas, fill, mask.astype(float)))


def color_mask(mask, top, body, fades, rim_scale=1.0):
    """The fill of `sticker` alone in white, for coloring later. `fades` makes it vanish towards the bottom."""
    mask = soften(mask, 1.6 * SS * rim_scale)
    rows = np.clip((np.arange(mask.shape[0]) - top) / body, 0, 1)
    strength = (1 - rows)[:, None] if fades else 1.0
    return downsample(over(np.zeros(mask.shape + (4,)), np.array([255, 255, 255.0]), mask * strength))


def burst(size, seed=5):
    """Spiky white impact flash with a broad golden edge."""
    n = size * SS
    rng = np.random.default_rng(seed)
    count = 9
    points = []
    for i in range(count * 2):
        angle = np.pi * i / count + rng.uniform(-0.07, 0.07)
        radius = rng.uniform(0.36, 0.45) if i % 2 == 0 else rng.uniform(0.23, 0.27)
        points.append((n / 2 + np.cos(angle) * radius * n, n / 2 + np.sin(angle) * radius * n))
    image = Image.new("L", (n, n), 0)
    ImageDraw.Draw(image).polygon(points, fill=255)
    mask = np.array(image.filter(ImageFilter.GaussianBlur(SS * 0.8))) > 127
    glow = gaussian_filter(mask.astype(float), n * 0.012)
    canvas = np.zeros((n, n, 4))
    canvas = over(canvas, np.array([240, 188, 60.0]), np.clip(glow * 1.25, 0, 1) * 0.9)
    depth = np.clip(distance_transform_edt(mask) / (n * 0.06), 0, 1)
    stops = [(0, (240, 188, 48)), (0.6, (244, 198, 62)), (0.9, (255, 250, 226)), (1, (255, 255, 255))]
    return downsample(over(canvas, gradient(stops, depth), mask.astype(float)))


def sparkle(size, rgb=(255, 214, 90)):
    """Four-pointed twinkle."""
    n = size * SS
    axis = np.abs((np.arange(n) + 0.5) / n * 2 - 1)
    x, y = np.meshgrid(axis, axis)
    level = np.sqrt(x) + np.sqrt(y)
    canvas = np.zeros((n, n, 4))
    canvas = over(canvas, np.array(rgb, float), (level <= 1.0).astype(float))
    return downsample(over(canvas, np.array([255, 255, 255.0]), (level <= 0.82).astype(float)))


def bleed(image):
    """Copy edge colours under transparent pixels so bilinear filtering has no dark fringe."""
    data = np.array(image)
    empty = data[..., 3] == 0
    if empty.all():
        return image
    nearest = distance_transform_edt(empty, return_distances=False, return_indices=True)
    filled = data[..., :3][tuple(nearest)]
    return Image.fromarray(np.dstack([filled, data[..., 3]]), "RGBA")
