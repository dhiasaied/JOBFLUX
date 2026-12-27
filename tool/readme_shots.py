"""Copies the chosen screens into docs/screenshots after tool/screens_test.dart
has drawn them: python tool/readme_shots.py"""
import pathlib
from PIL import Image

out = pathlib.Path("docs/screenshots")
out.mkdir(parents=True, exist_ok=True)
names = "welcome home search person pipeline sequence queue write call interview analytics ask_answer colours fig_home harbour_home dark_home dark_pipeline wide_home wide_pipeline".split()
for n in names:
    im = Image.open(f"build/screens/{n}.png").convert("RGB")
    w = 1280 if n.startswith("wide_") else 780
    if im.width > w:
        im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.save(out / f"{n}.png", optimize=True)
