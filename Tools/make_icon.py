"""Draws the placeholder app icon (1024x1024, no alpha). Replace with a designed icon before launch."""
import sys
from PIL import Image, ImageDraw

S = 1024
img = Image.new("RGB", (S, S), (246, 241, 234))
d = ImageDraw.Draw(img)
d.rounded_rectangle([112, 170, 912, 860], radius=90, fill=(201, 174, 143))
d.rounded_rectangle([140, 198, 884, 832], radius=70, fill=(184, 153, 122))
cols = [((233, 167, 160), (168, 90, 82)), ((157, 191, 158), (78, 122, 80)), ((111, 143, 184), (51, 82, 122))]
for i, (fill, line) in enumerate(cols):
    x0 = 180 + i * 226
    d.rounded_rectangle([x0, 250, x0 + 200, 790], radius=40, fill=(251, 248, 243))
    for k in range(3):
        y1 = 760 - k * 150
        d.rounded_rectangle([x0 + 18, y1 - 128, x0 + 182, y1], radius=34, fill=fill)
        d.rounded_rectangle([x0 + 34, y1 - 118, x0 + 166, y1 - 100], radius=9, fill=tuple(min(255, c + 40) for c in fill))
        d.arc([x0 + 70, y1 - 170, x0 + 130, y1 - 96], 20, 160, fill=line, width=8)
img.save(sys.argv[1] if len(sys.argv) > 1 else "AppIcon.png")
