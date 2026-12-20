"""The alphabet for the game's own words, in the languages whose letters the font has."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from render import SS, color_mask, sticker

FONT = str(Path(__file__).resolve().parent / "LuckiestGuy-Regular.ttf")
TEXT_BODY = 44   # height of a capital in atlas pixels
PAD = 24
RIM_SCALE = 0.62
WHITE = {"rim": 5.6, "outline": 5.6, "rim_rgb": (255, 253, 244), "outline_rgb": (14, 8, 10),
         "fill": [(0, (255, 255, 255)), (1, (255, 255, 255))]}
# English, French, German, Spanish, Polish and Portuguese.
LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ" "ÀÂÇÈÉÊËÎÏÔŒÙÛÜŸ" "ÄÖ" "ÁÍÑÓÚ" "ĄĆĘŁŃŚŹŻ" "ÃÕ" "0123456789" "!¡?+-'.,:%"


def sized_font():
    """The font at the size where a capital H is exactly one text body tall."""
    probe = ImageFont.truetype(FONT, 1000)
    return ImageFont.truetype(FONT, round(1000 * TEXT_BODY * SS / -probe.getbbox("H", anchor="ls")[1]))


def letter_mask(char, font):
    """Boolean mask of one letter. Accents above and tails below the body get room of their own."""
    left, top, right, bottom = font.getbbox(char, anchor="ls")
    above, below = max(0, -top - TEXT_BODY * SS), max(0, bottom)
    above, below = -(-above // SS) * SS, -(-below // SS) * SS
    base = PAD * SS + above + TEXT_BODY * SS
    image = Image.new("L", (right - left + 2 * PAD * SS, base + below + PAD * SS), 0)
    ImageDraw.Draw(image).text((PAD * SS - left, base), char, font=font, fill=255, anchor="ls")
    return np.array(image) > 127, base, (right - left) / SS


def letter(char, font):
    """The same three layers as a colored digit, see `tint_layers` in build.py."""
    mask, base, width = letter_mask(char, font)
    top, body = base - TEXT_BODY * SS, TEXT_BODY * SS
    images = {"rim": sticker(mask, top, body, WHITE, rim_scale=RIM_SCALE),
              "fill": color_mask(mask, top, body, fades=False, rim_scale=RIM_SCALE),
              "fade": color_mask(mask, top, body, fades=True, rim_scale=RIM_SCALE)}
    return {layer: (image, PAD, base // SS, round(width, 2)) for layer, image in images.items()}
