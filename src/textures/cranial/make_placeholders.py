import os, sys, math
import numpy as np, cv2, cairo
OUT = sys.argv[1] if len(sys.argv) > 1 else "art"
TEMPLATE = sys.argv[2] if len(sys.argv) > 2 else "head_top_2048.png"
os.makedirs(OUT, exist_ok=True)
CX, CY, SIZE = 0, 211, 100
S = 1024
K = S / SIZE
FINAL = 512
SKULL = (23.5, 31)
SAW = (19.5, 26.5)
BRAIN = (17.5, 24)
INC_Y = 211
rng = np.random.default_rng(7)
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
ux = xx / K + CX - SIZE / 2
uy = yy / K + CY - SIZE / 2

def noise(scale, seed):
    r = np.random.default_rng(seed)
    out = np.zeros((S, S), np.float32); amp = 1; tot = 0
    while scale >= 2:
        n = max(2, int(S / scale))
        out += amp * cv2.resize(r.random((n, n)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC)
        tot += amp; amp *= .55; scale /= 2
    return out / tot - .5

def ell(r, grow=0):
    return np.sqrt(((ux - CX) / (r[0] + grow)) ** 2 + ((uy - CY) / (r[1] + grow)) ** 2)

def cover(d, r):
    return np.clip((1 - d) * r * K + .5, 0, 1)

def rgba(rgb, a):
    return np.dstack([np.clip(rgb, 0, 1), np.clip(a, 0, 1)]).astype(np.float32)

def blank():
    return np.zeros((S, S, 4), np.float32)

def over(dst, src):
    a = src[..., 3:]; b = dst[..., 3:]
    oa = a + b * (1 - a)
    rgb = (src[..., :3] * a + dst[..., :3] * b * (1 - a)) / np.maximum(oa, 1e-6)
    return np.dstack([rgb, oa])

def tint(col, v):
    return np.array(col, np.float32)[None, None] * v[..., None]

def strokes(lines, width, col, alpha=1, blur=0):
    surf = cairo.ImageSurface(cairo.FORMAT_A8, S, S); c = cairo.Context(surf)
    c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    for pts in lines:
        w = width
        if isinstance(pts, tuple): pts, w = pts
        c.set_line_width(w * K)
        for i, (x, y) in enumerate(pts):
            (c.move_to if i == 0 else c.line_to)((x - CX + SIZE / 2) * K, (y - CY + SIZE / 2) * K)
        c.stroke()
    m = np.ndarray((S, surf.get_stride()), np.uint8, surf.get_data())[:, :S].astype(np.float32) / 255
    if blur: m = cv2.GaussianBlur(m, (0, 0), blur * K)
    return rgba(np.broadcast_to(np.array(col, np.float32), (S, S, 3)), m * alpha)

def wiggle(p, q, n, amp, seed):
    r = np.random.default_rng(seed); out = []
    dx, dy = q[0] - p[0], q[1] - p[1]; l = math.hypot(dx, dy)
    for i in range(n + 1):
        t = i / n; k = amp * (r.random() * 2 - 1) if 0 < i < n else 0
        out.append((p[0] + dx * t - dy / l * k, p[1] + dy * t + dx / l * k))
    return out

def vessels(start, ang, length, width, seed, limit, depth=0):
    r = np.random.default_rng(seed); out = []; x, y = start; pts = [(x, y)]
    n = int(length / .9)
    for i in range(n):
        ang += r.normal(0, .22); x += math.cos(ang) * .9; y += math.sin(ang) * .9
        if ((x - CX) / limit[0]) ** 2 + ((y - CY) / limit[1]) ** 2 > .96: break
        pts.append((x, y))
        if depth < 3 and i > 2 and r.random() < .17:
            out += vessels((x, y), ang + r.choice([-1, 1]) * r.uniform(.5, .9), length * .55, width * .65, int(r.integers(1e9)), limit, depth + 1)
    if len(pts) > 1: out.append((pts, width))
    return out

def bone(seed, col=(.80, .74, .60)):
    v = 1 + noise(220, seed) * .28 + noise(24, seed + 1) * .22
    return tint(col, v)

def dome(r, power=2.6, low=.42):
    return 1 - (1 - low) * np.clip(ell(r), 0, 1) ** power

def flap(front):
    sgn = 1 if front else -1
    edge = CY + sgn * (SKULL[1] + 15.5)
    root = CY + sgn * (SKULL[1] - 4.5)
    ang = np.arctan2(sgn * (uy - root), ux)
    wob = noise(90, 31 + front) * 5 + noise(18, 41 + front) * 1.6
    half = 21 - 5 * np.clip(sgn * (uy - root) / 20, 0, 1) ** 2 + wob
    d = np.minimum(half - np.abs(ux), np.minimum(sgn * (edge - uy) + wob, sgn * (uy - root)))
    a = np.clip(d * K + .5, 0, 1)
    v = .92 + noise(60, 51 + front) * .75 + noise(10, 61 + front) * .35
    depth = np.clip(d / 5, 0, 1)
    rgb = tint((.55, .33, .32), v * (.55 + .5 * depth))
    fat = np.clip(noise(26, 71 + front) * 4 - .35, 0, .7)[..., None]
    rgb = rgb * (1 - fat) + np.array((.66, .54, .42), np.float32) * fat
    rim = np.clip(1 - np.abs(d - .55) / .55, 0, 1)[..., None]
    rgb = rgb * (1 - rim) + np.array((.70, .65, .57), np.float32) * rim
    lay = rgba(rgb, a)
    sh = cv2.GaussianBlur(a, (0, 0), 1.3 * K)
    shadow = rgba(np.zeros((S, S, 3), np.float32) + np.array((.07, .02, .02)), sh * .55)
    out = over(shadow, lay)
    ves = vessels((CX - 6, root + sgn * 2), sgn * math.pi / 2, 16, .55, 5 + front, (21, SKULL[1] + 14))
    ves += vessels((CX + 7, root + sgn * 2), sgn * math.pi / 2, 16, .5, 15 + front, (19, SKULL[1] + 14))
    vv = strokes(ves, .5, (.36, .10, .13), .7); vv[..., 3] *= a
    return over(out, vv)

def base_flaps():
    return over(flap(False), flap(True))

def skull_top(lim=None):
    r = lim or SKULL
    rgb = bone(3) * dome(SKULL, 3)[..., None]
    stain = np.clip(noise(120, 9) * 2.4, 0, .55)[..., None]
    rgb = rgb * (1 - stain) + rgb * np.array((.86, .62, .55), np.float32) * stain
    lay = rgba(rgb, cover(ell(r), min(r)))
    sut = [wiggle((CX, 202 + 18), (CX, 190), 34, .7, 1), wiggle((-22, 225), (0, 220), 26, .7, 2), wiggle((22, 225), (0, 220), 26, .7, 3), wiggle((-17, 183), (0, 190), 22, .8, 4), wiggle((17, 183), (0, 190), 22, .8, 5)]
    a = lay[..., 3].copy()
    for w, al, b in ((1.1, .35, .5), (.32, .85, 0)):
        s = strokes(sut, w, (.27, .17, .11), al, b); s[..., 3] *= a; lay = over(lay, s)
    return lay

def muscle(side):
    d = np.sqrt(((ux - side * 24) / 7) ** 2 + ((uy - 215) / 15) ** 2)
    a = np.clip((1 - d) * 3, 0, 1) * cover(ell(SKULL), 23)
    fib = .85 + .35 * np.sin(uy * 5 + noise(40, 80) * 12) * .5 + noise(30, 81) * .4
    return rgba(tint((.50, .20, .19), fib) * dome(SKULL, 3)[..., None], a * .9)

def opened():
    im = base_flaps()
    sh = rgba(np.zeros((S, S, 3), np.float32), cv2.GaussianBlur(cover(ell(SKULL), 23), (0, 0), 1.4 * K) * .5)
    im = over(over(im, sh), skull_top())
    return over(over(im, muscle(-1)), muscle(1))

def rim_cut(im):
    inner = cover(ell(SAW), SAW[0]); outer = cover(ell(SAW, 1.9), SAW[0])
    v = .95 + noise(8, 90) * .9
    im = over(im, rgba(tint((.80, .62, .48), v), outer))
    d = ell(SAW, .95); line = np.clip(1 - np.abs(d - 1) * SAW[0] / .45, 0, 1)
    im = over(im, rgba(tint((.50, .20, .16), v), line * .75))
    return over(im, rgba(tint((.10, .03, .03), np.ones((S, S), np.float32)), inner))

def inner_shadow(im, k=.85, w=3.2):
    m = cover(ell(SAW), SAW[0]); soft = cv2.GaussianBlur(1 - m, (0, 0), w * K)
    return over(im, rgba(np.zeros((S, S, 3), np.float32) + np.array((.06, .01, .02)), np.clip(soft * 1.7, 0, 1) * k * m))

def gyri():
    size = 300; r = np.random.default_rng(12)
    a = r.random((size, size)).astype(np.float32) - .5
    for _ in range(46):
        b = cv2.GaussianBlur(a, (0, 0), 2.6) - cv2.GaussianBlur(a, (0, 0), 4.6)
        a = np.tanh(a * .55 + b * 5.5)
    a = cv2.GaussianBlur(a, (0, 0), .9)
    big = cv2.resize(a, (int(S * .78),) * 2, interpolation=cv2.INTER_CUBIC)
    o = (S - big.shape[0]) // 2; out = np.zeros((S, S), np.float32); out[o:o + big.shape[0], o:o + big.shape[1]] = big
    warp = noise(90, 14) * 60
    return cv2.remap(out, xx + warp, yy + np.roll(warp, 77, 1), cv2.INTER_LINEAR)

def brain():
    h = gyri(); r = BRAIN
    wob = noise(60, 23) * .07
    d = ell(r) + wob
    notch = np.clip(1 - np.abs(ux - CX) / 1.5, 0, 1) * np.clip((np.abs(uy - CY) - 20) / 4, 0, 1)
    d = d + notch * .16
    a = cover(d, r[0])
    fis = np.exp(-((ux - CX + noise(50, 25) * 1.5) / .85) ** 2)
    hh = h * .5 + .5; hh = np.clip(hh * 1.7, 0, 1) * (1 - fis)
    gx = cv2.Sobel(cv2.GaussianBlur(hh, (0, 0), 2), cv2.CV_32F, 1, 0) + cv2.Sobel(cv2.GaussianBlur(hh, (0, 0), 2), cv2.CV_32F, 0, 1)
    v = .42 + .6 * hh ** .7 + gx * .55
    rgb = tint((.74, .60, .57), v * dome(r, 3.2, .45))
    deep = (1 - hh)[..., None] ** 2 * .6
    rgb = rgb * (1 - deep) + np.array((.34, .10, .12), np.float32) * deep
    im = rgba(rgb, a)
    ves = []
    for i, (x, y, g) in enumerate([(-2, 222, 2.6), (2, 224, .5), (-2, 210, 3.0), (2, 208, .1), (-2, 198, 3.6), (2, 196, -.5), (-2, 230, 2.2), (2, 203, .3)]):
        ves += vessels((x, y), g, 17, .6, 100 + i, r)
    s = strokes(ves, .5, (.40, .07, .12), .55); s[..., 3] *= a
    return over(im, s)

def dura():
    m = cover(ell(SAW), SAW[0])
    v = .95 + noise(100, 33) * .35 + noise(14, 34) * .14
    under = cv2.GaussianBlur(brain()[..., :3].mean(2), (0, 0), 1.1 * K)
    rgb = tint((.73, .66, .64), v * dome(SAW, 3, .5)) * (.78 + .4 * under)[..., None]
    im = rgba(rgb, m)
    ves = []
    for i, (x, y, g) in enumerate([(-17, 219, -.5), (17, 219, 3.6), (-16, 204, -.2), (16, 204, 3.4)]):
        ves += vessels((x, y), g, 19, .8, 200 + i, SAW)
    sinus = strokes([[(CX, 186), (CX, 236)]], 2.2, (.36, .30, .42), .55, .6); sinus[..., 3] *= m
    s = strokes(ves, .6, (.52, .14, .17), .75); s[..., 3] *= m
    im = over(over(im, sinus), s)
    shine = np.exp(-(((ux + 8) / 5) ** 2 + ((uy - 200) / 9) ** 2)) * .22
    return over(im, rgba(np.ones((S, S, 3), np.float32), shine * m))

def dura_edge():
    out = blank()
    ang = np.arctan2((uy - CY) / SAW[1], (ux - CX) / SAW[0])
    tri = np.abs(np.sin(2 * ang)) ** .8
    width = 1.0 + 2.4 * tri + noise(30, 44) * 2.5
    d = (1 - ell(SAW)) * SAW[0]
    a = np.clip((width - d) * K + .5, 0, 1) * cover(ell(SAW), SAW[0])
    sh = cv2.GaussianBlur(a, (0, 0), .9 * K) * cover(ell(SAW), SAW[0])
    v = .85 + noise(30, 45) * .5
    edge = np.clip(1 - np.abs(width - d - .4) / .4, 0, 1)
    rgb = tint((.66, .55, .53), v + edge * .25)
    return over(over(out, rgba(np.zeros((S, S, 3), np.float32), sh * .6)), rgba(rgb, a))

def empty_base():
    m = cover(ell(SAW), SAW[0])
    h = np.full((S, S), .52, np.float32)
    def pit(x, y, rx, ry, k):
        nonlocal h
        h -= k * np.exp(-(((ux - x) / rx) ** 2 + ((uy - y) / ry) ** 2) ** 1.5)
    for s in (-1, 1):
        pit(s * 7.5, 226.5, 7, 6, .10); pit(s * 10.5, 212, 7.5, 6.5, .28); pit(s * 7.5, 195, 7.5, 7.5, .22)
    pit(0, 199.5, 3.4, 4.2, .62); pit(0, 213.5, 2, 1.8, .22)
    for s in (-1, 1):
        pit(s * 3, 218.5, .9, .8, .3); pit(s * 5, 209.5, 1, .8, .3); pit(s * 6, 203.5, 1, .9, .3)
    gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=5); gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=5)
    v = np.clip(h * 1.45 - (gx * .35 + gy * .55) * .35, .05, 1.05) + noise(30, 66) * .16
    rgb = tint((.76, .62, .52), v)
    blood = np.clip(noise(110, 67) * 3, 0, .7)[..., None]
    rgb = rgb * (1 - blood) + rgb * np.array((.75, .34, .32), np.float32) * blood
    return rgba(rgb, m)

def cap():
    im = skull_top(SAW)
    d = ell(SAW); rim = np.clip(1 - np.abs((1 - d) * SAW[0] - .35) / .5, 0, 1)
    return over(im, rgba(tint((.84, .70, .54), np.ones((S, S), np.float32)), rim * .7 * im[..., 3]))

def save(name, im, box=None):
    pm = im[::-1].copy(); pm[..., :3] *= pm[..., 3:]
    small = cv2.resize(pm, (FINAL, FINAL), interpolation=cv2.INTER_AREA)
    a = small[..., 3:]; small[..., :3] = small[..., :3] / np.maximum(a, 1e-4) * (a > 1e-4)
    k = FINAL / SIZE
    if box:
        x, y, w, h = box
        x0 = round((x - CX + SIZE / 2) * k); y0 = round((y - CY + SIZE / 2) * k)
        small = small[y0:y0 + round(h * k), x0:x0 + round(w * k)]
    u8 = np.round(np.clip(small, 0, 1) * 255).astype(np.uint8)
    cv2.imwrite(os.path.join(OUT, name + ".png"), u8[..., [2, 1, 0, 3]])
    print(name, u8.shape)

if __name__ == "__main__":
    op = opened(); rim = rim_cut(op)
    save("cranial_step1_skull", op)
    save("cranial_step2_dura", inner_shadow(over(rim, dura()), .6, 2))
    br = over(inner_shadow(rim), brain())
    save("cranial_step3_brain", over(br, dura_edge()))
    save("cranial_step4_empty", over(inner_shadow(over(rim, empty_base())), dura_edge()))
    save("cranial_piece_cap", cap(), (-25, 179.75, 50, 62.5))
    save("cranial_piece_brain", brain(), (-25, 179.75, 50, 62.5))
