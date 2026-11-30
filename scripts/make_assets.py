"""Generate static social preview and PWA icons for the portfolio.

Run with the bundled Python:
  python scripts/make_assets.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
ASSETS.mkdir(parents=True, exist_ok=True)

PAPER = "#F3F0E8"
INK = "#141414"
ORANGE = "#E13E1B"
MUTED = "#625D53"
LINE = "#D8D2C5"

FONT_CN = "C:/Windows/Fonts/msyhbd.ttc"
FONT_CN_REG = "C:/Windows/Fonts/msyh.ttc"
FONT_LATIN = "C:/Windows/Fonts/seguisb.ttf"
FONT_MONO = "C:/Windows/Fonts/consola.ttf"


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


def draw_tracked(draw, xy, text, fnt, fill, tracking=0):
    x, y = xy
    for char in text:
        draw.text((x, y), char, font=fnt, fill=fill)
        x += draw.textlength(char, font=fnt) + tracking


def make_og() -> None:
    width, height = 1200, 630
    image = Image.new("RGB", (width, height), PAPER)
    draw = ImageDraw.Draw(image)

    # subtle editorial grid
    for x in range(0, width, 80):
        draw.line([(x, 0), (x, height)], fill="#E8E3D8", width=1)
    for y in range(0, height, 80):
        draw.line([(0, y), (width, y)], fill="#EAE5DB", width=1)

    # left content
    draw_tracked(draw, (64, 56), "YUAN CHONGMIN / PORTFOLIO 2027", font(FONT_MONO, 16), MUTED, 2)
    draw.text((64, 104), "袁崇闵", font=font(FONT_CN, 104), fill=INK)
    draw.text((68, 228), "前端开发 / 交互设计", font=font(FONT_CN_REG, 32), fill=ORANGE)

    draw.rectangle([64, 292, 128, 296], fill=ORANGE)
    draw.text(
        (64, 330),
        "把复杂的想法，",
        font=font(FONT_CN_REG, 34),
        fill=INK,
    )
    draw.text(
        (64, 382),
        "做成简单的界面。",
        font=font(FONT_CN_REG, 34),
        fill=INK,
    )

    draw_tracked(
        draw,
        (64, 540),
        "HTML · CSS · JAVASCRIPT · REACT / LEARNING",
        font(FONT_MONO, 15),
        MUTED,
        1,
    )
    draw_tracked(
        draw,
        (64, 570),
        "OPEN TO INTERNSHIP · CHENGDU, CN",
        font(FONT_MONO, 15),
        ORANGE,
        1,
    )

    # right poster
    poster = Image.new("RGBA", (330, 420), ORANGE)
    pd = ImageDraw.Draw(poster)
    pd.text((24, 22), "PORTFOLIO", font=font(FONT_MONO, 14), fill=INK)
    pd.text((24, 44), "/ 2027", font=font(FONT_MONO, 14), fill=INK)
    pd.text((24, 108), "袁", font=font(FONT_CN, 190), fill=INK)
    pd.text((24, 326), "YUAN", font=font(FONT_MONO, 17), fill=INK)
    pd.text((24, 350), "CHONGMIN", font=font(FONT_MONO, 17), fill=INK)
    pd.text((250, 350), "27", font=font(FONT_CN, 38), fill=INK)
    pd.rectangle([24, 392, 306, 394], fill=INK)

    rotated = poster.rotate(-3.5, expand=True, resample=Image.Resampling.BICUBIC)
    image.paste(rotated, (820, 94), rotated)

    # black offset card behind is approximated with a rectangle before paste
    draw.rectangle([846, 120, 1176, 540], fill=INK)
    image.paste(rotated, (820, 94), rotated)

    image.save(ASSETS / "og.png", optimize=True)

    # small crop for square avatars / PWA icons
    icon = Image.new("RGB", (512, 512), ORANGE)
    d = ImageDraw.Draw(icon)
    d.polygon(
        [(120, 112), (200, 112), (256, 200), (312, 112), (392, 112), (300, 272), (300, 400), (212, 400), (212, 272)],
        fill=INK,
    )
    for size, name in [(512, "icon-512.png"), (192, "icon-192.png"), (180, "apple-touch-icon.png")]:
        icon.resize((size, size), Image.Resampling.LANCZOS).save(ASSETS / name, optimize=True)

    print("generated:", ASSETS / "og.png", ASSETS / "icon-192.png", ASSETS / "icon-512.png")


if __name__ == "__main__":
    make_og()
