import sys, os
from PIL import Image

HOME = os.path.expanduser("~")
SHOTS = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HOME, "Zomboid", "Screenshots")
RECTS = sys.argv[2] if len(sys.argv) > 2 else os.path.join(HOME, "Zomboid", "Lua", "TCA_head_templates.txt")
OUT = sys.argv[3] if len(sys.argv) > 3 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "head_templates")

os.makedirs(OUT, exist_ok=True)
count = 0
with open(RECTS, encoding="utf-8") as f:
    for line in f:
        parts = line.split()
        if len(parts) < 7:
            continue
        name = parts[0]
        x, y, w, h, sw, sh = (float(v) for v in parts[1:7])
        src = os.path.join(SHOTS, name)
        if not os.path.exists(src):
            print("introuvable :", src)
            continue
        img = Image.open(src).convert("RGB")
        kx = img.width / sw
        ky = img.height / sh
        box = (round(x * kx), round(y * ky), round((x + w) * kx), round((y + h) * ky))
        crop = img.crop(box)
        if crop.size != (int(w), int(h)):
            crop = crop.resize((int(w), int(h)), Image.LANCZOS)
        crop.save(os.path.join(OUT, name))
        count += 1
        print(name, box)
print(count, "gabarit(s) dans", OUT)
