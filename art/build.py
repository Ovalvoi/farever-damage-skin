"""Build the game atlas, its metrics and the showcase sprite sheet.

    python art/build.py        (needs Pillow, numpy and scipy)
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageColor, ImageDraw, ImageFont

from glyphs import DIGITS, HEIGHT, STRETCH, digit_mask
from letters import LETTERS, TEXT_BODY, letter, sized_font
from render import SS, bleed, burst, color_mask, sparkle, sticker

HERE = Path(__file__).resolve().parent
BODY = 72        # digit height in atlas pixels
BIG = 88         # the oversized leading digit
PAD = 34         # room for rims and flames
WORD_BODY = 64
GAP = 2
ATLAS_WIDTH = 1024

# Fill stops were sampled from classic screenshots: hot at the top, light at the bottom.
CLASSIC = {"rim": 5.6, "outline": 5.6, "rim_rgb": (255, 253, 244), "outline_rgb": (14, 8, 10)}
FLAME = {"height": 24, "stops": [(0, (74, 16, 120)), (0.25, (150, 36, 190)), (0.7, (255, 92, 196)), (1, (255, 170, 120))]}
NUMBERS = {
    "normal": {**CLASSIC, "white_holes": True, "fill": [(0, (240, 48, 28)), (0.3, (249, 98, 36)), (0.55, (251, 145, 22)), (0.8, (249, 196, 8)), (1, (250, 222, 20))]},
    # Drawn larger in the game, with rims as thick as those of normal digits.
    "critical": {**CLASSIC, "rim": 4.6, "outline": 4.6,
                 "fill": [(0, (218, 28, 44)), (0.25, (228, 36, 72)), (0.5, (236, 40, 114)), (0.75, (250, 62, 178)), (1, (254, 80, 212))]},
    "heal": {**CLASSIC, "white_holes": True, "fill": [(0, (40, 238, 250)), (0.25, (28, 196, 250)), (0.5, (24, 144, 246)), (0.75, (8, 80, 248)), (1, (14, 36, 225))]},
    "violet": {**CLASSIC, "rim": 4.4, "outline": 5.0, "rim_rgb": (255, 222, 112), "outline_rgb": (48, 8, 84), "flame": FLAME,
               "fill": [(0, (52, 18, 128)), (0.4, (112, 34, 190)), (0.75, (200, 48, 214)), (1, (255, 96, 208))]},
}
WORDS = {
    "critical": {**NUMBERS["violet"], "fill": [(0, (96, 24, 190)), (0.5, (190, 40, 210)), (1, (255, 92, 190))], "rim_rgb": (255, 244, 252)},
    "miss": {**CLASSIC, "fill": [(0, (84, 28, 190)), (0.35, (126, 40, 200)), (0.7, (198, 40, 212)), (1, (222, 34, 204))]},
    "guard": {**CLASSIC, "outline_rgb": (70, 34, 6), "fill": [(0, (214, 118, 10)), (0.45, (248, 180, 30)), (1, (255, 238, 130))]},
    "resist": {**CLASSIC, "outline_rgb": (16, 62, 10), "fill": [(0, (54, 156, 20)), (0.5, (124, 208, 28)), (1, (220, 250, 80))]},
    "heal": {**CLASSIC, "outline_rgb": (14, 84, 48), "fill": [(0, (64, 190, 110)), (0.5, (124, 226, 150)), (1, (214, 255, 218))]},
    "counter": {**CLASSIC, "outline_rgb": (44, 0, 4), "fill": [(0, (124, 4, 12)), (0.5, (206, 18, 28)), (1, (255, 92, 70))]},
}
# The damage types of the game's own data (sheet "affinity") as (top, bottom) colors. The mod reads them from atlas.json.
TYPES = {
    "Raw": ("#4e5566", "#ccd4e4"), "Physical": ("#e2481a", "#ffc81e"), "Magic": ("#4a22d8", "#b8a0ff"),
    "Fire": ("#d00c0c", "#ff8a14"), "Water": ("#0a5c9e", "#3ed2ec"), "Nature": ("#14782a", "#a4ea48"),
    "Wind": ("#158a74", "#a8f8dc"), "Chaos": ("#78085e", "#ff3cae"), "Light": ("#e09a10", "#fff8c0"),
    "Cheese": ("#f0a800", "#fff06a"), "Shadow": ("#1e103c", "#7c58b8"), "Spark": ("#2456f0", "#98e4ff"),
    "Honey": ("#8e4200", "#ffac14"), "Flower": ("#d83a86", "#ffc4e0"), "Lava": ("#4c0606", "#ff4c12"),
    "Violence": ("#6a0414", "#ea2c48"), "Earth": ("#5c3a1c", "#cca264"), "Electric": ("#c8b400", "#f8ff5a"),
    "Ice": ("#58a8e4", "#e6fcff"),
}
# Colors of everything else on the screen, as (top, bottom). The mod picks them by name.
TEXT_COLORS = {
    "taken": ("#8c0410", "#ff4a38"), "taken violet": ("#4a1496", "#d06aff"),
    "started": ("#b00a14", "#ff6a4a"), "ended": ("#14802c", "#a6f060"), "message": ("#c08a3c", "#fff6da"),
    "dodge": ("#1276c8", "#a4f2ff"), "block": ("#d07a0a", "#ffee82"), "immune": ("#2c8c18", "#dcfa50"),
    "timer": ("#3c8cc8", "#e2f8ff"), "xp": ("#5a0ad2", "#c88cff"), "rested xp": ("#1440c8", "#7cc0ff"),
}
GAME_WORDS = ("critical", "miss", "guard", "resist")


def digit(char, style, pixels):
    mask = digit_mask(char, pixels * SS, PAD * SS)
    image = sticker(mask, PAD * SS, pixels * SS, style, seed=ord(char))
    return trim(image, PAD, PAD + pixels, round(DIGITS[char][0] * STRETCH * pixels / HEIGHT, 2))


def tint_layers(char, pixels):
    """A digit in three layers, so the game can color it: rims, the fill in white, and a white fade from the top."""
    mask = digit_mask(char, pixels * SS, PAD * SS)
    width = round(DIGITS[char][0] * STRETCH * pixels / HEIGHT, 2)
    white = {**CLASSIC, "white_holes": True, "fill": [(0, (255, 255, 255)), (1, (255, 255, 255))]}
    rim = sticker(mask, PAD * SS, pixels * SS, white, seed=ord(char))
    layers = {"rim": rim}
    for name in ("fill", "fade"):
        layers[name] = color_mask(mask, PAD * SS, pixels * SS, fades=name == "fade")
    return {name: trim(image, PAD, PAD + pixels, width) for name, image in layers.items()}


def trim(image, left, baseline, width):
    """Crop to visible pixels while keeping the fill's left edge and baseline."""
    box = image.getchannel("A").getbbox()
    return {"image": image.crop(box), "ox": left - box[0], "oy": baseline - box[1], "advance": width}


def word_mask(text, pixels):
    font = ImageFont.truetype(str(HERE / "LuckiestGuy-Regular.ttf"), round(pixels * SS * 1.36))
    letters, x = [], PAD * SS
    for index, char in enumerate(text):
        box = font.getbbox(char, anchor="ls")
        letters.append((char, x - box[0], (1 if index % 2 else -1) * pixels * SS * 0.035))
        x += box[2] - box[0] + pixels * SS * 0.13
    height = -font.getbbox("H", anchor="ls")[1]
    image = Image.new("L", (round(x + PAD * SS), round(height + 2 * PAD * SS)), 0)
    draw = ImageDraw.Draw(image)
    for char, left, lift in letters:
        draw.text((left, PAD * SS + height + lift), char, font=font, fill=255, anchor="ls")
    return np.array(image) > 127, height


def word(text):
    style = WORDS[text]
    mask, height = word_mask(text.upper(), WORD_BODY)
    image = decorate(text, sticker(mask, PAD * SS, height, style, seed=3))
    return trim(image, PAD, PAD + height // SS, image.width - 2 * PAD)


def shield(width, height):
    n = SS
    image = Image.new("RGBA", (width * n, height * n), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)

    def outline(inset):
        w, h, i = width * n, height * n, inset * n
        return [(w / 2, i), (w - i, h * 0.16 + i * 0.4), (w - i * 1.1, h * 0.56), (w / 2, h - i * 1.3), (i * 1.1, h * 0.56), (i, h * 0.16 + i * 0.4)]
    for inset, colour in ((1, (40, 34, 48)), (5, (214, 222, 236)), (11, (120, 132, 158)), (15, (64, 98, 168))):
        draw.polygon(outline(inset), fill=colour + (255,))
    return image.resize((width, height), Image.LANCZOS)


def cross(size):
    image = Image.new("RGBA", (size * SS, size * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    s = size * SS
    for inset, colour in ((0, (14, 84, 48, 255)), (0.1, (236, 255, 238, 255))):
        draw.rounded_rectangle((s * (0.28 + inset), s * inset, s * (0.72 - inset), s * (1 - inset)), s * 0.06, fill=colour)
        draw.rounded_rectangle((s * inset, s * (0.28 + inset), s * (1 - inset), s * (0.72 - inset)), s * 0.06, fill=colour)
    return image.resize((size, size), Image.LANCZOS)


def decorate(text, image):
    """Small accents that belong to one word each."""
    w, h = image.size
    canvas = Image.new("RGBA", image.size, (0, 0, 0, 0))
    if text == "guard":
        canvas.alpha_composite(shield(round(h * 0.82), h - 8), ((w - round(h * 0.82)) // 2, 4))
    canvas.alpha_composite(image)
    if text == "heal":
        canvas.alpha_composite(cross(30), (w - 40, 8))
    if text in ("resist", "critical"):
        canvas.alpha_composite(sparkle(30), (4, h - 46))
        canvas.alpha_composite(sparkle(26), (w - 34, 14))
    return canvas


def sprites():
    result = {}
    for name, style in NUMBERS.items():
        for char in DIGITS:
            if char == "-" or (char == "+" and name != "heal"):
                continue  # Only the damage you take has a minus, and that is always colored. Only healing has a plus.
            result[f"{name}/{char}"] = digit(char, style, BODY)
            if char.isdigit():
                result[f"{name}/big/{char}"] = digit(char, style, BIG)
    for char in DIGITS:
        if char == "+":
            continue
        for size, pixels in (("", BODY), ("big/", BIG)) if char.isdigit() else (("", BODY),):
            for layer, sprite in tint_layers(char, pixels).items():
                result[f"{layer}/{size}{char}"] = sprite
    for text in WORDS:
        result[f"word/{text}"] = word(text)
    font = sized_font()
    for char in LETTERS:
        for layer, (image, left, baseline, width) in letter(char, font).items():
            result[f"text/{layer}/{char}"] = trim(image, left, baseline, width)
    flash = burst(176)
    result["burst"] = {"image": flash, "ox": flash.width // 2, "oy": flash.height // 2, "advance": 0}
    return result


def pack(items):
    """Shelf packing, tallest first. Returns the atlas and a rectangle per sprite."""
    order = sorted(items, key=lambda k: (-items[k]["image"].height, k))
    places, x, y, shelf = {}, GAP, GAP, 0
    for key in order:
        w, h = items[key]["image"].size
        if x + w + GAP > ATLAS_WIDTH:
            x, y, shelf = GAP, y + shelf + GAP, 0
        places[key] = (x, y)
        x, shelf = x + w + GAP, max(shelf, h)
    atlas = Image.new("RGBA", (ATLAS_WIDTH, y + shelf + GAP), (0, 0, 0, 0))
    for key, place in places.items():
        atlas.paste(items[key]["image"], place)
    metrics = {key: {"x": places[key][0], "y": places[key][1], "w": items[key]["image"].width, "h": items[key]["image"].height,
                     "ox": items[key]["ox"], "oy": items[key]["oy"], "advance": items[key]["advance"]} for key in sorted(items)}
    return bleed(atlas), metrics


def showcase(items):
    """Transparent sheet: one row per set, for slicing or sharing."""
    rows = [[items[f"{name}/{c}"]["image"] for c in "0123456789"] for name in NUMBERS]
    rows.append([items[f"word/{t}"]["image"] for t in WORDS])
    rows.append([items["burst"]["image"], sparkle(64), sparkle(44), sparkle(28), sparkle(44, (255, 130, 210))])
    cell, gap = 112, 24
    width = max(max(sum(i.width + gap for i in r) for r in rows[4:]), cell * 10) + gap
    sheet = Image.new("RGBA", (width, sum(max(i.height for i in r) + gap for r in rows) + gap), (0, 0, 0, 0))
    y = gap
    for index, row in enumerate(rows):
        tall, x = max(i.height for i in row), gap
        for image in row:
            step = width // 10 if index < len(NUMBERS) else image.width + gap
            left = x + (step - image.width) // 2 - gap // 2 if index < len(NUMBERS) else x
            sheet.alpha_composite(image, (max(0, left), y + tall - image.height))
            x += step
        y += tall + gap
    return sheet


def tinted(sprite, color):
    """What the game does with a layer: multiply it by one color."""
    data = np.array(sprite["image"], float)
    data[..., :3] *= np.array(ImageColor.getrgb(color)) / 255
    return Image.fromarray(data.round().astype(np.uint8), "RGBA")


def type_chart(items, columns=5, digits="1234"):
    """The color of every damage type, put together from the same layers as in the game."""
    cell_w, cell_h, font = 300, 162, ImageFont.truetype(str(HERE / "LuckiestGuy-Regular.ttf"), 26)
    rows = -(-len(TYPES) // columns)
    chart = Image.new("RGBA", (columns * cell_w, rows * cell_h), (46, 50, 62, 255))
    draw = ImageDraw.Draw(chart)
    for index, (name, (top, bottom)) in enumerate(TYPES.items()):
        left, base = index % columns * cell_w + 30, index // columns * cell_h + 108
        draw.text((index % columns * cell_w + cell_w // 2, base + 22), name, font=font, fill="white", anchor="mt")
        for place, char in enumerate(digits):
            size = "big/" if place == 0 else ""
            for layer, color in (("rim", "#ffffff"), ("fill", bottom), ("fade", top)):
                sprite = items[f"{layer}/{size}{char}"]
                chart.alpha_composite(tinted(sprite, color), (round(left) - sprite["ox"] + 12, base - sprite["oy"] + place % 2 * 7))
            left += sprite["advance"] - BODY * 0.1
    return chart


def numeric(colors):
    return {name: {"top": int(top[1:], 16), "bottom": int(bottom[1:], 16)} for name, (top, bottom) in colors.items()}


def text_chart(items, lines):
    """Words in the colors of the game's messages, put together from the same layers as in the game."""
    chart = Image.new("RGBA", (1500, 20 + 84 * -(-len(lines) // 2)), (46, 50, 62, 255))
    for index, (text, color) in enumerate(lines):
        top, bottom = TEXT_COLORS[color]
        for layer, tint in (("rim", "#ffffff"), ("fill", bottom), ("fade", top)):
            left, base = 30 + index % 2 * 760, 74 + index // 2 * 84
            for place, char in enumerate(text):
                if char == " ":
                    left += TEXT_BODY * 0.4
                    continue
                sprite = items[f"text/{layer}/{char}"]
                chart.alpha_composite(tinted(sprite, tint), (round(left) - sprite["ox"], base - sprite["oy"] + (1 if place % 2 else -1)))
                left += sprite["advance"] + TEXT_BODY * 0.08
    return chart


CHART_LINES = [("COMBAT STARTED", "started"), ("COMBAT ENDED", "ended"), ("DODGED!", "dodge"), ("PERFECT BLOCK!", "block"),
               ("IMMUNE", "immune"), ("+5 SECONDS", "timer"), ("+120 XP", "xp"), ("+240 XP", "rested xp"),
               ("COMBAT TERMINÉ", "ended"), ("WALKA ROZPOCZĘTA", "started")]


def main():
    items = sprites()
    type_chart(items).save(HERE / "damage-types.png", optimize=True)
    text_chart(items, CHART_LINES).save(HERE / "texts.png", optimize=True)
    showcase(items).save(HERE / "sprite-sheet.png", optimize=True)
    used = {k: v for k, v in items.items() if not k.startswith("word/") or k[5:] in GAME_WORDS}
    atlas, metrics = pack(used)
    atlas.save(HERE / "atlas.png", optimize=True)
    document = {"width": atlas.width, "height": atlas.height, "body": BODY, "big": BIG, "textBody": TEXT_BODY,
                "types": numeric(TYPES), "texts": numeric(TEXT_COLORS),
                "glyphs": metrics}
    (HERE / "atlas.json").write_text(json.dumps(document, indent=1) + "\n", encoding="utf-8", newline="\n")
    print(f"{len(metrics)} sprites, atlas {atlas.width}x{atlas.height}")


if __name__ == "__main__":
    main()
