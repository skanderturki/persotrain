"""Google Play store graphics for PersoTrain.

Writes to docs/play-store/:
  icon-512.png              512 x 512 app icon (full square; Play rounds it)
  feature-graphic-1024x500.png

The dumbbell matches the launcher icon (measured from the 192 px
mipmap-xxxhdpi/ic_launcher.png). Run:  python tool/make_store_graphics.py
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

BG = (28, 28, 30)
LIME = (198, 244, 50)
WHITE = (255, 255, 255)
MUTED = (174, 174, 178)
OUT = Path(__file__).resolve().parent.parent / "docs" / "play-store"


def dumbbell(draw, cx, cy, s):
    """The launcher-icon dumbbell, centred on (cx, cy); s = scale vs 192 px."""

    def box(x0, y0, x1, y1, fill, r):
        draw.rounded_rectangle(
            [cx + (x0 - 96) * s, cy + (y0 - 96) * s, cx + (x1 - 96) * s, cy + (y1 - 96) * s],
            radius=r * s,
            fill=fill,
        )

    box(66, 90, 126, 102, LIME, 2)  # bar
    for x0, x1, y0, y1 in [(29, 45, 72, 120), (47, 66, 56, 137)]:
        box(x0, y0, x1, y1, WHITE, 5)  # left plates
        box(192 - x1, y0, 192 - x0, y1, WHITE, 5)  # right plates (mirrored)


def font(size, bold=False):
    for name in (["seguisb.ttf", "segoeuib.ttf"] if bold else ["segoeui.ttf"]) + ["arial.ttf"]:
        try:
            return ImageFont.truetype(f"C:/Windows/Fonts/{name}", size)
        except OSError:
            continue
    return ImageFont.load_default()


def icon():
    # Rendered at 4x and scaled down for smooth edges.
    big = 2048
    im = Image.new("RGB", (big, big), BG)
    dumbbell(ImageDraw.Draw(im), big / 2, big / 2, big / 192 * 1.1)
    im.resize((512, 512), Image.LANCZOS).save(OUT / "icon-512.png")


def feature():
    k = 2  # supersample
    w, h = 1024 * k, 500 * k
    im = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(im)
    dumbbell(d, 250 * k, 250 * k, 2.1 * k)
    d.text((470 * k, 150 * k), "PersoTrain", font=font(96 * k, bold=True), fill=WHITE)
    d.text((474 * k, 275 * k), "Weight · Gym · Boxing", font=font(40 * k), fill=LIME)
    d.text((474 * k, 335 * k), "Private. Science-based. On your phone.", font=font(30 * k), fill=MUTED)
    im.resize((1024, 500), Image.LANCZOS).save(OUT / "feature-graphic-1024x500.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    icon()
    feature()
    print("wrote", OUT)
