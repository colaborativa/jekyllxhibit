# tools/azebuche/dither.py  —  python dither.py src/azebuche/raw src/azebuche/dithered
# Turns each photo into an 640x480 1-bit PNG (Floyd–Steinberg), white transparent.
# Runs automatically on every build (_plugins/azebuche.rb); only new or changed photos are processed.
import sys, pathlib
from PIL import Image, ImageOps, ImageFilter
src, dst = map(pathlib.Path, sys.argv[1:3]); dst.mkdir(parents=True, exist_ok=True)
for f in sorted(src.iterdir()):
    if f.suffix.lower() not in {".jpg", ".jpeg", ".png", ".webp"}: continue
    out = dst / (f.stem + ".png")
    if out.exists() and out.stat().st_mtime >= f.stat().st_mtime: continue
    im = ImageOps.exif_transpose(Image.open(f)).convert("L")
    # crop biased to the top so heads in portraits survive; sharpen so faces hold up as 1-bit
    im = ImageOps.fit(im, (640, 480), centering=(0.5, 0.3)); im = ImageOps.autocontrast(im, cutoff=1)
    im = im.filter(ImageFilter.UnsharpMask(2, 80, 2))
    bw = im.convert("1")  # Floyd–Steinberg
    p = Image.new("P", im.size); p.putpalette([0,0,0, 255,255,255] + [0]*762)
    p.paste(bw.convert("L").point(lambda v: 1 if v else 0))
    p.save(out, optimize=True, transparency=1)
    print(out, out.stat().st_size // 1024, "KB")
