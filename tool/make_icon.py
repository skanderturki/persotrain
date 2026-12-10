"""Generate PersoTrain launcher icons: adaptive vector + legacy PNGs.

Usage (from anywhere):  python tool/make_icon.py
Requires Pillow:        pip install pillow
Edit BG / FG / ACCENT or SHAPES below, rerun, then rebuild the app.
"""
import os
import sys

from PIL import Image, ImageDraw

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(
    os.path.dirname(os.path.abspath(__file__)))
res = os.path.join(ROOT, "android", "app", "src", "main", "res")
BG = "#1C1C1E"
FG = "#FFFFFF"
ACCENT = "#C6F432"

# Shapes on the 108x108 adaptive-icon canvas (safe zone: circle r=33 at 54,54).
# (x, y, w, h, radius, color)
SHAPES = [
    (41.0, 51.5, 26.0, 5.0, 1.5, ACCENT),  # bar
    (26.0, 44.0, 7.0, 20.0, 2.5, FG),      # left outer plate
    (75.0, 44.0, 7.0, 20.0, 2.5, FG),      # right outer plate
    (33.5, 37.0, 8.0, 34.0, 3.0, FG),      # left inner plate
    (66.5, 37.0, 8.0, 34.0, 3.0, FG),      # right inner plate
]


def rrect_path(x, y, w, h, r):
    return (
        f"M{x + r},{y} h{w - 2 * r} a{r},{r} 0 0 1 {r},{r} v{h - 2 * r} "
        f"a{r},{r} 0 0 1 -{r},{r} h-{w - 2 * r} a{r},{r} 0 0 1 -{r},-{r} "
        f"v-{h - 2 * r} a{r},{r} 0 0 1 {r},-{r} z"
    )


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


paths = "\n".join(
    f'    <path android:fillColor="{c}" android:pathData="{rrect_path(x, y, w, h, r)}" />'
    for x, y, w, h, r, c in SHAPES
)
vector = f"""<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
{paths}
</vector>
"""
write(os.path.join(res, "drawable", "ic_launcher_foreground.xml"), vector)
write(
    os.path.join(res, "values", "ic_launcher_background.xml"),
    f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">{BG}</color>
</resources>
""",
)
write(
    os.path.join(res, "mipmap-anydpi-v26", "ic_launcher.xml"),
    """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
""",
)


def render(size, legacy):
    ss = 8  # supersample for smooth edges
    s = size * ss
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if legacy:
        # Legacy icons: rounded square, crop the 108 canvas to its middle 80 units.
        crop0, span = 14.0, 80.0
        d.rounded_rectangle([0, 0, s - 1, s - 1], radius=s * 0.22, fill=BG)
    else:
        crop0, span = 0.0, 108.0
        d.rectangle([0, 0, s, s], fill=BG)
    k = s / span
    for x, y, w, h, r, c in SHAPES:
        d.rounded_rectangle(
            [(x - crop0) * k, (y - crop0) * k, (x + w - crop0) * k, (y + h - crop0) * k],
            radius=r * k,
            fill=c,
        )
    return img.resize((size, size), Image.LANCZOS)


for folder, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    render(size, legacy=True).save(os.path.join(res, f"mipmap-{folder}", "ic_launcher.png"))

# Full-size preview / store-style source kept in the repo.
os.makedirs(os.path.join(ROOT, "assets", "icon"), exist_ok=True)
render(512, legacy=True).save(os.path.join(ROOT, "assets", "icon", "icon.png"))
print("icons written")
