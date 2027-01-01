"""Dibuja las esquinas redondeadas (TGA de 32x32, blancas; el addon les da color). Uso: python3 .tools/texturas.py"""
from pathlib import Path
from PIL import Image, ImageDraw
OUT, S, N = Path(__file__).parent.parent / "media", 8, 32
def save(name, r, line=0, open_bottom=False):
    im = Image.new("L", (N * S, N * S), 0); d = ImageDraw.Draw(im); end = N * S - 1
    low = end + (r * S * 2 if open_bottom else 0)
    d.rounded_rectangle((0, 0, end, low), r * S, fill=255)
    if line:
        w = line * S
        d.rounded_rectangle((w, w, end - w, low if open_bottom else low - w), max(0, r * S - w), fill=0)
        if open_bottom: d.rectangle((w, r * S * 2, end - w, end), fill=0)
    a = im.resize((N, N), Image.LANCZOS)
    Image.merge("RGBA", (Image.new("L", (N, N), 255),) * 3 + (a,)).save(OUT / f"{name}.tga")
save("fill4", 4); save("line4", 4, 1); save("fill8", 8); save("line8", 8, 2)
save("tab", 4, 0, True); save("tabline", 4, 1, True)
