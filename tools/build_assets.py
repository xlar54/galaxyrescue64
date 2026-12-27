"""Draws every graphic in SUPER GALAXY RESCUE 64 and writes src/gen/art.bin + src/gen/art.asm.
All art is generated here (Pillow only); nothing is imported from other games."""
import math, os, random
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GEN = os.path.join(ROOT, "src", "gen"); os.makedirs(GEN, exist_ok=True)
blob = bytearray(); defs = []
def add(name, data):
    defs.append("%s = ART + $%04x" % (name, len(blob))); blob.extend(data)
BAYER = [[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]
def bay(x, y): return (BAYER[y & 3][x & 3] + .5) / 16

# ---------------------------------------------------------------- font (chars 32-95)
F = """0000000000 00005F0000 0007000700 1C3E2A3E1C 402F7F2F40 7F7F7F7F7F 4141414141 0005030000
001C224100 0041221C00 14083E0814 08083E0808 0050300000 0808080808 0060600000 2010080402
3E4141413E 00427F4000 6251494946 2241494936 1F10107F10 2F49494931 3E49494932 0171090503
3649494936 264949493E 0036360000 0056360000 0814224100 1414141414 0041221408 0201510906
3E415D5D1E 7E0909097E 7F49494936 3E41414122 7F4141413E 7F49494941 7F09090901 3E41495938
7F0808087F 41417F4141 204041413F 7F08142241 7F40404040 7F0204027F 7F0204087F 3E4141413E
7F09090906 3E4151215E 7F09192946 2649494932 01017F0101 3F4040403F 1F2040201F 3F4038403F
6314081463 0304780403 6151494543 007F414100 0204081020 0041417F00 0402010204 4040404040""".split()
glyph = {}
font = bytearray()
for i, g in enumerate(F):
    cols = bytes.fromhex(g); rows = []
    for y in range(7):
        rows.append([(cols[x] >> y) & 1 for x in range(5)])
    glyph[chr(32 + i)] = rows
    for y in range(8):
        b = 0
        if y < 7:
            for x in range(5):
                if rows[y][x]: b |= 0xC0 >> x if i not in (3, 4) else 0x80 >> x
        if i in (5, 6): b = (0xFE if i == 5 else (0xFE if y in (0, 6) else 0x82)) if y < 7 else 0
        font.append(b)
add("font", font)

# ---------------------------------------------------------------- rock texture 64x64, 0-15
rnd = random.Random(77)
pts = [(rnd.random()*64, rnd.random()*64, rnd.random()) for _ in range(46)]
tex = bytearray()
for y in range(64):
    for x in range(64):
        ds = []
        for px, py, pv in pts:
            dx = (x - px + 32) % 64 - 32; dy = (y - py + 32) % 64 - 32
            ds.append((math.hypot(dx * 1.5, dy), dx, dy, pv))
        ds.sort(); a, b = ds[0], ds[1]
        v = 7 + 4 * a[3] - (a[1] * .7 + a[2] * 1.0) * .6
        if b[0] - a[0] < 1.2: v = 0
        tex.append(max(0, min(15, int(v))))
add("rocktex", tex)

# ---------------------------------------------------------------- software sprites (colours 0-3)
sprites = []
def grid(w, h): return [[0] * w for _ in range(h)]
def outline(g, c=1):
    h, w = len(g), len(g[0]); o = grid(w + 2, h + 2)
    for y in range(h + 2):
        for x in range(w + 2):
            def at(a, b): return g[b][a] if 0 <= a < w and 0 <= b < h else 0
            v = at(x - 1, y - 1)
            if not v and any(at(x - 1 + i, y - 1 + j) for i, j in ((1,0),(-1,0),(0,1),(0,-1))): v = c
            o[y][x] = v
    return o
def asc(t): return [[0 if c == "." else int(c) for c in r] for r in t.split()]
def spr(name, g):
    w = (len(g[0]) + 3) // 4; h = len(g); d = bytearray()
    for c in range(w):
        for y in range(h):
            b = 0
            for i in range(4):
                x = c * 4 + i; b = b << 2 | (g[y][x] if x < len(g[y]) else 0)
            d.append(b)
    sprites.append((name, w, h, len(blob))); blob.extend(d)
def draw(w, h, fn, ss=8):
    """Draw in a w x h multicolour-pixel space at ss x supersampling, take the majority."""
    im = Image.new("L", (w * ss, h * ss), 0); fn(ImageDraw.Draw(im), ss); g = grid(w, h); px = im.load()
    for y in range(h):
        for x in range(w):
            n = [0] * 4
            for j in range(0, ss, 2):
                for i in range(0, ss, 2): n[px[x*ss+i, y*ss+j]] += 1
            g[y][x] = max(range(4), key=lambda k: n[k])
    return g

spr("RUN0", outline(asc(".33. .33. 333. .333 .33. .33. 3..3 3..3")))
spr("RUN1", outline(asc(".33. .33. .33. 3333 .33. .33. .33. .3..")))
spr("WAVE0", outline(asc(".33. .33. 3333 .33. .33. .33. .33. .33.")))
spr("WAVE1", outline(asc("3333 3333 .33. .33. .33. .33. .33. .33.")))
# people falling clear of a wreck
spr("FLOAT0", outline(asc("..33.. 3.33.3 .3333. ..33.. ..33.. ..33.. .3..3. .3..3.")))
spr("FLOAT1", outline(asc("..33.. ..33.. 333333 ..33.. ..33.. ..33.. ..33.. .3..3.")))
for f in range(3):               # force field: a shell of drifting facets
    W, H = 34, 34; g = grid(W, H)
    for y in range(H):
        for x in range(W):
            X, Y = (x - 16.5) / 16.5, (y - 16.5) / 16.5; d = math.hypot(X, Y); t = math.atan2(Y, X)
            if .9 < d <= 1.0: g[y][x] = 3 if math.sin(t * 5 + f * 2.094) > .1 else 2
            elif .8 < d <= .9 and (x + y + f) % 3 == 0: g[y][x] = 2
    spr("FIELD%d" % f, g)

def bomb(r):
    g = grid(8, 12)
    for y in range(12):
        for x in range(8):
            d = math.hypot((x - 3.5) * 2, y - 5.5) + r.random() * 1.2
            g[y][x] = 3 if d < 2.8 else 2 if d < 4.6 else 1 if d < 5.8 else 0
    return g
spr("BOMB0", bomb(random.Random(1))); spr("BOMB1", bomb(random.Random(2)))
spr("SHOT", asc("3333 3333")); spr("ESHOT", asc(".22. 2332 2332 .22."))
def bolt(w, h, a):               # plasma: a white-hot core in a glowing sheath, a = slope
    g = grid(w, h)
    for y in range(h):
        for x in range(w):
            X, Y = (x - (w-1)/2) * 2, y - (h-1)/2; c, n = math.cos(a), math.sin(a)
            u, v = X*c + Y*n, abs(Y*c - X*n); L = math.hypot(w*c, h/2*n) * .95 if w > 6 and h > 8 else max(w, h/2) * .98; t = 1 - (u / L) ** 2 if abs(u) < L else 0
            g[y][x] = 3 if t > 0 and v < 1.3 * t ** .5 else 2 if t > 0 and v < 2.6 * t ** .5 else 1 if t > .1 and v < 3.4 and bay(x, y) < .4 else 0
    return g
spr("PLAS0", bolt(16, 7, 0)); spr("PLAS1", bolt(4, 24, math.pi/2)); spr("PLAS2", bolt(12, 20, -math.pi/4)); spr("PLAS3", bolt(12, 20, math.pi/4))
def egg(p, s):                   # our bomb: finned, nose down
    p.polygon([(0,0),(3*s,4*s),(6*s,0),(5*s,6*s),(1*s,6*s)], fill=1); p.ellipse((.5*s,3*s,5.5*s,14*s), fill=1); p.ellipse((1.2*s,4*s,4.8*s,13*s), fill=2)
    p.rectangle((1.5*s,5*s,2.6*s,10*s), fill=3); p.rectangle((1*s,8*s,5*s,9*s), fill=1)
spr("EGG", draw(6, 14, egg))
spr("CHECK", outline(asc(".......3 ......33 .....33. 3...33.. 33.33... .333.... ..3.....")))
g = grid(24, 40)
for y in range(40):
    for x in range(24):
        if (x < 1 or x > 22 or y < 2 or y > 37) and (x < 6 or x > 17) and (y < 10 or y > 29): g[y][x] = 3
spr("TARGET", g)

for f in range(6):
    r = random.Random(100 + f); W, H = 24, 36
    lob = [(r.random()*6.28, r.random()*(3+f*1.5), 5+r.random()*4) for _ in range(9)]; g = grid(W, H)
    for y in range(H):
        for x in range(W):
            X, Y = (x - 11.5) * 2, (y - 17.5); v = -9
            for a, dist, rad in lob:
                s = [.7, 1.1, 1.3, 1.35, 1.3, 1.15][f]
                v = max(v, rad * s - math.hypot(X - math.cos(a)*dist, Y - math.sin(a)*dist + f*.8))
            v += (bay(x, y) - .5) * 2.5; heat = v - [0, 0, 1.5, 3, 5, 6.5][f]
            if v > 0 and not (f >= 4 and bay(x, y) < (f - 3) * .28): g[y][x] = 3 if heat > 5 else 2 if heat > 2 else 1
    spr("BOOM%d" % f, g)

def crawler(f):
    def d(p, s):
        p.rounded_rectangle((1*s, 9*s, 18*s, 14*s-1), 2*s, fill=1)
        for i in range(4): p.ellipse(((2+i*4+f)*s, 10*s, (4.6+i*4+f)*s, 13.3*s), fill=2)
        p.polygon([(3*s,9*s),(5*s,4*s),(14*s,4*s),(17*s,9*s)], fill=2); p.rectangle((5*s,4*s,14*s,5*s), fill=3)
        p.rectangle((8*s,6*s,11*s,8*s), fill=3); p.line((10*s,4*s,10*s,0), fill=1, width=2*s-1)
    return outline(draw(20, 14, d))
spr("CRAWL0", crawler(0)); spr("CRAWL1", crawler(1))

def pod(p, s):
    p.ellipse((1*s, 0, 31*s, 44*s), fill=1); p.ellipse((2*s, 1*s, 30*s, 43*s), fill=2)
    p.pieslice((4*s, 3*s, 22*s, 34*s), 180, 262, fill=3); p.ellipse((6*s, 6*s, 26*s, 40*s), fill=2)
    p.rectangle((0, 19*s, 32*s, 24*s), fill=1)
    for x in (6, 22): p.rectangle((x*s, 10*s, (x+4)*s-1, 14*s-1), fill=3)
    p.rectangle((13*s, 9*s, 19*s-1, 22*s), fill=1)
g = draw(32, 22, pod); spr("POD", g)
def rubble(p, s):                # what a bomb leaves of a camp: broken shell, slabs, bent beams
    P = lambda *a: [v * s for v in a]
    p.polygon(P(0,18, 2,13, 7,11, 12,8, 18,10, 24,8, 30,12, 34,13, 36,18), fill=1)
    p.line(P(12,12, 17,1), fill=1, width=int(1.4*s)); p.line(P(24,12, 21,3), fill=1, width=int(1.4*s))
    p.polygon(P(1,17, 2,5, 6,1, 8,4, 11,12, 9,17), fill=1); p.polygon(P(2.4,16, 3.2,6, 5.8,3, 8.6,13, 8,16), fill=3); p.polygon(P(5.6,16, 6.4,7, 9,14, 8.4,16), fill=2)
    p.polygon(P(26,17, 27,10, 31,4, 34,7, 35,17), fill=1); p.polygon(P(27.6,16, 28.6,10.6, 31,6, 31.4,16), fill=2); p.polygon(P(31,16, 31.2,7, 33,9, 33.6,16), fill=3)
    for a in ((9,13,16,14,15,17.4,8,17), (16,10.4,22,10,24,13.6,18,14.6), (20,15,27,14.4,26,17.4,19,17.4), (12,10,15,10,15.6,12.4,12,12.6)):
        p.polygon(P(*a), fill=2); p.polygon(P(a[0],a[1], a[2],a[3], a[2]-.4,a[3]+1.6, a[0]+.3,a[1]+1.6), fill=3)
spr("RUIN", draw(36, 18, rubble))
for f in range(2):               # meteorite: a pitted rock, glowing at the edges
    r = random.Random(80 + f); q = grid(14, 22)
    for y in range(22):
        for x in range(14):
            X, Y = (x - 6.5) * 2, y - 10.5; a = math.atan2(Y, X) + f * 1.6; d = math.hypot(X, Y) / (9.2 + 1.2 * math.sin(a*3) + .7 * math.sin(a*5 + 1))
            pit = any(math.hypot(X - 5*math.cos(b + f*1.6), Y - 5*math.sin(b + f*1.6)) < c for b, c in ((.4, 2.3), (2.6, 2.8), (4.6, 1.9)))
            if d < 1: q[y][x] = 3 if d > .8 and bay(x, y) < .7 else 1 if pit or X + Y > 5 else 2
            elif d < 1.15 and r.random() < .5: q[y][x] = 3
    spr("MET%d" % f, q)
spr("DOOR", asc("3333 3333 3333 3223 3223 3333 3333 3333 3333 3333"))
def tower(p, s):
    p.polygon([(5*s,46*s),(7*s,14*s),(13*s,14*s),(15*s,46*s)], fill=1)
    for y in range(16, 46, 6): p.line((7*s,y*s,14*s,(y+6)*s), fill=2, width=s)
    p.rounded_rectangle((2*s,6*s,18*s,15*s), s, fill=2); p.rectangle((3*s,8*s,17*s,12*s), fill=3)
    p.rectangle((7*s,8*s,8*s-1,12*s), fill=1); p.rectangle((12*s,8*s,13*s-1,12*s), fill=1); p.rectangle((9.5*s,0,10.5*s,6*s), fill=1)
spr("TOWER", draw(20, 46, tower))
def pad(p, s):
    p.rectangle((0, 0, 56*s, 2*s-1), fill=3); p.rectangle((0, 2*s, 56*s, 5*s-1), fill=2)
    for x in range(0, 56, 8): p.polygon([(x*s,2*s),((x+4)*s,2*s),((x+2)*s,5*s),((x-2)*s,5*s)], fill=1)
    p.rectangle((0, 5*s, 56*s, 8*s), fill=1)
spr("PAD", draw(56, 8, pad))
def deck(p, s):                  # landing deck beside each habitat
    p.rectangle((0, 0, 36*s, 2*s-1), fill=3); p.rectangle((0, 2*s, 36*s, 4*s-1), fill=1)
    for x in range(1, 36, 6): p.rectangle((x*s, 2*s, (x+3)*s-1, 4*s-1), fill=2)
    p.rectangle((0, 4*s, 36*s, 5*s), fill=1)
spr("DECK", draw(36, 5, deck))
def door(p, s):
    p.polygon([(0,22*s),(0,6*s),(6*s,0),(24*s,0),(28*s,6*s),(28*s,22*s)], fill=1)
    p.polygon([(1*s,22*s),(1*s,6*s),(6*s,1*s),(23*s,1*s),(27*s,6*s),(27*s,22*s)], fill=2)
    p.rectangle((1*s,6*s,27*s,7*s-1), fill=3); p.rectangle((8*s,10*s,16*s,22*s), fill=3); p.rectangle((19*s,10*s,24*s,14*s), fill=1)
spr("CRADLE", draw(28, 22, door))
def mast(p, s):
    p.line((4*s,30*s,4*s,2*s), fill=1, width=s); p.line((1*s,30*s,4*s,12*s,7*s,30*s), fill=1, width=s)
    p.pieslice((0,2*s,9*s,16*s), 200, 290, fill=2); p.rectangle((3.5*s,0,4.5*s,2*s), fill=3)
spr("MAST", draw(9, 30, mast))
def crystal(p, s):
    for x, t, b in ((2,8,5),(5,0,9),(9,5,12)):
        p.polygon([(x*s,t*s),(b*s,18*s),((x-2)*s,18*s)], fill=1); p.polygon([(x*s,(t+1)*s),((x+.8)*s,18*s),((x-1)*s,18*s)], fill=3); p.polygon([(x*s,(t+3)*s),((x+2)*s,18*s),((x+.6)*s,18*s)], fill=2)
spr("CRYSTAL", draw(12, 18, crystal))
def snag(p, s):
    for q in ((6,26,6,8),(6,16,1,6),(6,12,11,2),(3,10,3,3),(9,7,12,8),(6,8,4,0)): p.line([v*s for v in q], fill=1, width=int(1.3*s))
spr("SNAG", draw(13, 26, snag))
g = grid(52, 76)
for y in range(76):
    for x in range(52):
        X, Y = (x - 25.5) * 2, y - 37.5; R = 31; d = math.hypot(X, Y)
        if d < R:
            nz = math.sqrt(R*R - d*d) / R; l = (-X*.62 - Y*.45) / R + nz * .55 + .10*math.sin((Y + X*.3)*.45)
            q = l * 3.1 + bay(x, y) - .5; g[y][x] = max(0, min(3, int(q + .3)))
        u = X * .95 + Y * .32; v = Y * .95 - X * .32; e = math.hypot(u, v * 4.2)
        if 37 < e < 50 and not (d < R and v < 0) and not 42 < e < 44: g[y][x] = 3 if bay(x, y) < .4 else 2
spr("PLANET", g)
# ---------------------------------------------------------------- the evacuation rocket and its launch
RW, RH = 40, 96
def rocket(p, s):
    P = lambda *a: [v * s for v in a]
    def wide(y):                             # half width of the hull: needle nose, full waist, drawn-in tail
        return 9.6 * (1 - (1 - y/46) ** 1.7) if y < 46 else 9.6 if y < 66 else 9.6 - (y - 66) * .11
    def hull(a, b, f, y0=0, y1=90):          # part of the hull from a to b (-1 left edge, 1 right edge)
        ys = [y0 + k * .5 for k in range(int((y1 - y0) * 2) + 1)]
        p.polygon([((20 + wide(y) * a) * s, y * s) for y in ys] + [((20 + wide(y) * b) * s, y * s) for y in reversed(ys)], fill=f)
    for m in (0, 1):                         # swept fins, each ending in an engine
        X = lambda *a: [(40 - v if m and k % 2 == 0 else v) * s for k, v in enumerate(a)]
        p.polygon(X(12, 46, 5, 62, 0, 76, 0, 90, 12, 84), fill=1); p.polygon(X(12, 50, 6, 64, 1.5, 77, 1.5, 87, 12, 81), fill=2)
        p.line(X(12, 49, 6, 63, 1.8, 76), fill=3 if not m else 1, width=int(1.3*s))
        p.polygon(X(5.5, 62, 2.5, 72, 2, 88, 9, 88, 8.5, 72), fill=1); p.polygon(X(5.5, 66, 3.6, 73, 3.2, 87, 7.8, 87, 7.4, 73), fill=2)
        p.rectangle(P(*((4, 73, 5.2, 87) if not m else (32.6, 73, 33.8, 87))), fill=3)
        p.polygon(X(3, 88, 8, 88, 10.5, 96, .5, 96), fill=1); p.polygon(X(4, 89, 6, 89, 6.5, 95.5, 2.2, 95.5), fill=2)
    p.polygon(P(14, 88, 26, 88, 29, 96, 11, 96), fill=1); p.polygon(P(15.5, 89, 19, 89, 19, 95.5, 13.2, 95.5), fill=2)
    hull(-1, 1, 1); hull(-.86, .86, 2, 3, 89); hull(-.66, -.3, 3, 9, 88); hull(.52, .9, 1, 8, 89)
    hull(-.9, .9, 3, 28, 33); hull(-1, 1, 1, 26.6, 28); hull(-1, 1, 1, 33, 34.4); hull(-1, 1, 1, 70, 71.5)
    for y in (39, 49, 59):                   # portholes
        p.ellipse(P(18, y, 23, y+7), fill=1); p.ellipse(P(19, y+1.5, 21.4, y+4.5), fill=3)
    p.rectangle(P(17, 75, 24, 89), fill=1); p.rectangle(P(18, 77, 22.9, 89), fill=3)      # hatch
g = draw(RW, RH, rocket); spr("ROCKET", g)
def hangar(p, s):                   # its hangar, open: a lit frame round a dark hall
    p.rectangle((0, 0, 14*s, 26*s), fill=3); p.rectangle((1*s, 1.6*s, 13*s-1, 25*s), fill=1)
    p.line((1*s, 1.6*s, 5*s, 8*s), fill=2, width=s//2); p.line((13*s, 1.6*s, 9*s, 8*s), fill=2, width=s//2)
    p.rectangle((5*s, 8*s, 9*s, 9*s), fill=2); p.rectangle((2*s, 22*s, 12*s, 23*s), fill=2)
    for x in (3, 6, 9): p.rectangle((x*s, 23*s, (x+1.6)*s, 25*s), fill=3)
spr("BAY", draw(14, 26, hangar))
def missile(a):                  # 16x16 hires, turned by a eighths
    def d(p, s):
        t = a * math.pi / 4; c, n = math.cos(t), math.sin(t)
        R = lambda q: [((8 + x*c - y*n) / 2 * s, (8 + x*n + y*c) * s) for x, y in q]
        p.polygon(R([(-2.6, -4), (0, -8), (2.6, -4), (2.6, 4), (5, 7.5), (-5, 7.5), (-2.6, 4)]), fill=1)
        p.polygon(R([(-1.8, -4), (0, -7), (1.8, -4), (1.8, 5), (-1.8, 5)]), fill=3); p.polygon(R([(-2, 1), (2, 1), (2, 3.6), (-2, 3.6)]), fill=2)
    return d
for a in range(8): spr("MIS%d" % a, draw(8, 16, missile(a)))
def turret(load):
    def d(p, s):
        if load: p.polygon([(6*s,12*s),(6*s,4*s),(8*s,0),(10*s,4*s),(10*s,12*s)], fill=3); p.rectangle((6*s,6*s,10*s,7.9*s), fill=2)
        p.polygon([(1*s,18*s),(3*s,11*s),(13*s,11*s),(15*s,18*s)], fill=1); p.polygon([(2.5*s,17*s),(4*s,12*s),(12*s,12*s),(13.5*s,17*s)], fill=2)
        for x in (4, 11): p.rectangle((x*s,5*s,(x+1)*s-1,12*s), fill=1)
        p.rectangle((5*s,13*s,7*s,15*s), fill=3)
    return d
spr("TUR0", draw(16, 18, turret(0))); spr("TUR1", draw(16, 18, turret(1)))
rlo, rhi = [], []                # columns solid for 8 rows from each row: cells there can be recoloured freely
for y in range(RH):
    lo, hi = 99, 0
    if y + 8 <= RH:
        ok = [all(g[y+j][x] for j in range(8)) for x in range(RW)]
        a = b = 20
        if ok[20]:
            while a > 0 and ok[a-1]: a -= 1
            while b < RW-1 and ok[b+1]: b += 1
            lo, hi = a, max(0, b - 2)
    rlo.append(lo); rhi.append(hi)
for f in range(3):               # three plumes: white core, orange, red rim
    W, H = RW, 60; g = grid(W, H); r = random.Random(40 + f)
    for cx, top, ln, rad in ((5.25, 0, 40, 4.6), (34.75, 0, 40, 4.6), (20, 0, 58, 7.5)):
        ln -= [0, 7, 3][f]; ph = r.random() * 6
        for y in range(int(ln)):
            t = y / ln; w = rad * (.75 + .45 * math.sin(min(1, t * 3) * math.pi / 2)) * (1 - t ** 2.2) + .5 * math.sin(y * .9 + ph)
            for x in range(W):
                d = abs(x - cx) / max(.3, w) + (bay(x, y) - .5) * .35 + t * .25
                k = 3 if d < .55 else 2 if d < .85 else 1 if d < 1.08 else 0
                g[y][x] = max(g[y][x], k)
    spr("FLAME%d" % f, g)
for f, (W, H) in enumerate(((12, 16), (20, 26), (28, 34), (28, 34))):   # billowing smoke
    r = random.Random(70 + f); g = grid(W, H)
    lob = [(math.cos(k*1.047)*.56, math.sin(k*1.047)*.54, .36 + r.random()*.08) for k in range(6)] + [(0, -.05, .5)]
    for y in range(H):
        for x in range(W):
            X, Y = (x+.5)/W*2-1, (y+.5)/H*2-1; best = None
            for a, b, rad in lob:
                q = rad*rad - (X-a)**2 - (Y-b)**2
                if q > 0 and (best is None or q > best[0]): best = (q, (X-a)/rad, (Y-b)/rad)
            if best and not (f == 3 and bay(x, y) < .5):
                l = math.sqrt(best[0])*1.1 - best[1]*.45 - best[2]*.75 - X*.2 - Y*.35 + (bay(x, y)-.5)*.35
                g[y][x] = 3 if l > .62 else 2 if l > .12 else 1
    spr("SMOKE%d" % f, g)
W, H = 160, 30; g = grid(W, H)   # the planet's curve, seen from space
for y in range(H):
    for x in range(W):
        X = (x - 79.5) * 2; d = y - 2 - (486 - math.sqrt(486*486 - X*X))
        if d >= 0:
            n = math.sin(x*.21 + y*.5) + math.sin(x*.083 - y*.3 + 1)
            g[y][x] = 3 if d < 1.5 else 2 if d/15 + n*.12 + (x-60)/400 < bay(x, y)*.9+.05 else 1
        elif d > -2 and bay(x, y) < .3: g[y][x] = 2
spr("LIMB", g)

# ---------------------------------------------------------------- hardware sprites: the ship
# class map at 48x21 hires pixels: 0 clear, 1 dark (mc 01), 2 body colour (mc 10), 3 light (mc 11), 4 black (hires)
# 24 frames: side*8 (0 none, 1 thrusting left, 2 right) + main drive*4 + running-light phase
S = 8
def ship(side, main, ph):
    im = Image.new("L", (48*S, 21*S), 0); p = ImageDraw.Draw(im)
    P = lambda *a: [v * S for v in a]
    if main:                         # drive glow under the belly
        p.ellipse(P(13, 14, 35, 21), fill=2); p.ellipse(P(17, 15, 31, 20.4), fill=3)
    if side:
        d = 1 if side == 1 else -1; e = [22.8, 23.8][ph & 1]
        p.ellipse(P(*sorted((24+d*17, 24+d*e))[:1], 6, *sorted((24+d*17, 24+d*e))[1:], 14), fill=3)
    for x in (15, 30): p.rectangle(P(x, 16, x+3, 20), fill=4)            # landing pads
    p.ellipse(P(3, 1, 45, 18.6), fill=4); p.ellipse(P(4.2, 2, 43.8, 17.6), fill=2)
    p.chord(P(4.2, 2, 43.8, 17.6), 18, 162, fill=1)                     # shaded belly
    p.ellipse(P(10, 2.6, 34, 7.4), fill=3)                               # sheen on the crown
    p.ellipse(P(17, 3.6, 31, 8.4), fill=4); p.ellipse(P(18.6, 4.8, 29.4, 7.2), fill=1); p.rectangle(P(20, 5, 23, 6), fill=3)
    p.rectangle(P(4, 9.4, 44, 12.4), fill=4)                             # dark band with running lights
    for k in range(-1, 6):
        x = 5 + k * 8 + ph * 2
        if 4.5 < x < 41: p.rectangle(P(x, 10, x + 2, 11.9), fill=3)
    return im.rotate({0: 0, 1: 7, 2: -7}[side], Image.NEAREST, center=(24*S, 10*S))
def hw(im):
    """-> 4 sprites: hires left/right (black), multicolour left/right"""
    px = im.load(); out = bytearray()
    def cnt(x0, x1, y):
        n = [0]*5
        for j in range(0, S, 2):
            for i in range(x0*S, x1*S, 2): n[px[i, y*S+j]] += 1
        return n
    for left in (0, 24):
        for y in range(21):
            v = 0
            for x in range(left, left + 24):
                n = cnt(x, x+1, y); v = v << 1 | (n[4] * 2 >= sum(n))
            out += v.to_bytes(3, "big")
        out.append(0)
    for left in (0, 24):
        for y in range(21):
            v = 0
            for x in range(left, left + 24, 2):
                n = cnt(x, x+2, y); k = 0
                if n[1]+n[2]+n[3] and n[0] * 2 < sum(n): k = max((1,2,3), key=lambda c: n[c])
                v = v << 2 | k
            out += v.to_bytes(3, "big")
        out.append(0)
    return out
fr = bytearray()
for side in (0, 1, 2):
    for main in (0, 1):
        for ph in range(4): fr += hw(ship(side, main, ph))
add("shipframes", fr)
far = bytearray()                # the ship going into the hangar: five sizes, far end last
for k in (.8, .62, .46, .32, .2):
    im = ship(0, 1, 0); n = Image.new("L", im.size, 0); w, h = int(im.width*k), int(im.height*k)
    n.paste(im.resize((w, h), Image.NEAREST), ((im.width-w)//2, int(10*S - 10*S*k))); far += hw(n)
with open(os.path.join(GEN, "dock.bin"), "wb") as f: f.write(far)

def mc24(fn):
    g = draw(12, 21, fn); out = bytearray()
    for r in g:
        v = 0
        for c in r: v = v << 2 | c
        out += v.to_bytes(3, "big")
    return out + b"\0"
def wasp(f):      # patrol drone: disc with a sweeping eye
    def d(p, s):
        p.ellipse((0, 4*s, 12*s, 16*s), fill=1); p.ellipse((1*s, 5*s, 11*s, 13*s), fill=2); p.chord((2*s,5*s,10*s,12*s), 190, 330, fill=3)
        p.rectangle((2*s, 10*s, 10*s, 12*s), fill=1); x = [2, 4, 7, 4][f]; p.rectangle((x*s, 10*s, (x+2)*s, 12*s), fill=3)
        p.line((3*s, 16*s, 2*s, 20*s), fill=1, width=s); p.line((9*s, 16*s, 10*s, 20*s), fill=1, width=s)
    return d
def dart(f):      # hunter: spinning cross of blades
    def d(p, s):
        a = f * math.pi / 8
        for k in range(4):
            t = a + k * math.pi / 2; X, Y = 6 + math.cos(t)*5.6, 10.5 + math.sin(t)*10; n = t + .5
            p.polygon([(6*s, 10.5*s), (X*s, Y*s), ((6+math.cos(n)*3)*s, (10.5+math.sin(n)*6)*s)], fill=2)
        p.ellipse((3.5*s, 6*s, 8.5*s, 15*s), fill=1); p.ellipse((4.5*s, 8*s, 7.5*s, 13*s), fill=3)
    return d
dr = bytearray()
for f in range(4): dr += mc24(wasp(f))
for f in range(4): dr += mc24(dart(f))
for f in range(4):
    r = random.Random(f + 9); g = bytearray()
    for y in range(21):
        v = 0
        for x in range(12):
            dd = math.hypot((x-5.5)*2, y-10) + r.random()*4; R = [7, 11, 13, 13][f]
            k = 0 if dd > R or dd < [0, 0, 4, 9][f] else 3 if dd < R*.45 else 2 if dd < R*.8 else 1
            v = v << 2 | k
        g += v.to_bytes(3, "big")
    dr += g + b"\0"
add("droneframes", dr)

# ---------------------------------------------------------------- sector palettes
def sky(stops):
    """stops = [(line, colour)...]; ordered line dither between neighbouring colours"""
    o = []; pat = [0, 4, 2, 6, 1, 5, 3, 7]
    for y in range(160):
        for (a, ca), (b, cb) in zip(stops, stops[1:] + [(161, stops[-1][1])]):
            if a <= y < b: o.append(cb if (y - a) / (b - a) * 1.6 - .3 > (pat[y & 7] + .5) / 8 else ca); break
    return o
def rows(spans):
    o = []
    for n, v in spans: o += [v] * n
    assert len(o) == 20, len(o); return o
LV = [
 (sky([(0,0),(14,6),(38,4),(62,10),(86,7),(104,7),(120,8),(132,2),(144,0)]),
  rows([(8,0xBC),(4,0x9A),(2,0x98),(3,0x98),(3,0x28)]), rows([(17,1),(3,7)])),
 (sky([(0,0),(20,6),(52,14),(80,3),(100,1),(118,14),(134,6),(146,0)]),
  rows([(8,0xBE),(4,0x6E),(5,0x6E),(3,0xBE)]), rows([(20,1)])),
 (sky([(0,0),(16,11),(44,5),(74,13),(100,7),(118,5),(132,11),(144,0)]),
  rows([(8,0xBC),(4,0xB5),(5,0xB5),(3,0x9D)]), rows([(17,1),(3,7)])),
 (sky([(0,11),(24,12),(60,15),(92,1),(112,15),(128,11),(142,0)]),
  rows([(8,0xBC),(4,0xBC),(5,0x9C),(3,0x28)]), rows([(17,1),(3,7)])),
 (sky([(0,0),(22,9),(46,2),(74,8),(98,7),(114,8),(126,2),(142,0)]),
  rows([(8,0x98),(4,0x92),(5,0x92),(3,0x28)]), rows([(16,1),(4,7)])),
 # title, then galaxy map
 (sky([(0,0),(92,0),(112,6),(132,4),(150,6),(159,0)]), rows([(20,0xBC)]), rows([(20,1)])),
 (sky([(0,0)]), rows([(20,0xBC)]), rows([(20,1)])),
]
pal = bytearray()
for s, r, c in LV: pal += bytes(s) + bytes(r) + bytes(c)
add("palettes", pal)

# ---------------------------------------------------------------- full-screen pictures: title and galaxy map
class Pic:
    def __init__(s): s.g = grid(160, 160); s.a = [0xBC] * 800
    def put(s, g, x0, y0, col, clear=True):
        px = [(x0+x, y0+y, k) for y, l in enumerate(g) for x, k in enumerate(l) if k and 0 <= x0+x < 160 and 0 <= y0+y < 160]
        cells = {(x >> 2, y >> 3) for x, y, k in px}
        for cx, cy in cells:
            if s.a[cy*40+cx] != col and clear:       # another object's pixels would change colour here
                for y in range(cy*8, cy*8+8):
                    for x in range(cx*4, cx*4+4): s.g[y][x] = 0
            s.a[cy*40+cx] = col
        for x, y, k in px: s.g[y][x] = k
    def data(s):
        o = bytearray()
        for c in range(40):
            for y in range(160): o.append(sum(s.g[y][c*4+i] << (6-2*i) for i in range(4)))
        return o + bytes(s.a)
def planet(R, kind, ring=False):
    W, H = R*2 + (R if ring else 2), R*2 + 4; g = grid(W, H); r = random.Random(kind)
    spots = [(r.uniform(-.8,.8), r.uniform(-.8,.8), r.uniform(.1,.3)) for _ in range(9)]
    for y in range(H):
        for x in range(W):
            X, Y = (x - W/2 + .5) * 2 / R, (y - H/2 + .5) / R; d = math.hypot(X, Y)
            if d < 1:
                nz = math.sqrt(1 - d*d); l = -X*.55 - Y*.5 + nz*.65
                f = {0: .3*math.sin(Y*9 + math.sin(X*4)), 1: .25*math.sin(X*7 + Y*5) * math.cos(Y*8), 2: .35*math.sin(X*5 + 1.5*math.sin(Y*5)),
                     3: 0, 4: .3*math.sin(X*8 - Y*6 + 2*math.sin(Y*3))}[kind]
                if kind == 3: f = -.45 * any(math.hypot(X-a, Y-b) < c for a, b, c in spots)
                q = 1 + (l + f) * 1.7 + (bay(x, y) - .5) * .9; g[y][x] = max(1, min(3, int(q + .3)))
                if kind == 4 and abs(math.sin(X*4 + math.sin(Y*7)*1.2)) < .13 and l > -.1: g[y][x] = 3
            if ring:
                u = X*.96 + Y*.28; v = Y*.96 - X*.28; e = math.hypot(u, v*4.4)
                if 1.22 < e < 1.75 and not (d < 1 and v < 0) and not 1.42 < e < 1.5: g[y][x] = 3 if bay(x, y) < .45 else 2
    return g
def words(t, cw, px, py, slant, frac=.5):
    W, H = int(len(t)*cw + 8), int(7*py + 5); K = 4; im = Image.new("L", (W*K, H*K), 0); d = ImageDraw.Draw(im); g = grid(W, H)
    for i, ch in enumerate(t):
        for y in range(7):
            for x in range(5):
                if glyph[ch][y][x]:
                    X = 2 + i*cw + x*px + (6-y)*slant; Y = 2 + y*py
                    d.rounded_rectangle((X*K, Y*K, (X+px*1.18)*K, (Y+py*1.12)*K), 4, fill=1)
    q = im.load()
    for y in range(H):
        for x in range(W):
            if sum(q[x*K+i, y*K+j] for i in range(K) for j in range(K)) >= 8: g[y][x] = 3 if y / H + (bay(x, y) - .5) * .5 < frac else 2
    return [[g[y][x] or int(any(0 <= x+i < W and 0 <= y+j < H and g[y+j][x+i] for i in (-1,0,1) for j in (-2,-1,0,1,2))) for x in range(W)] for y in range(H)]
def flying(h, deg, W, H, keep=True):     # the big rocket at another size and angle, square pixels in, colour classes out
    K = 8; im = Image.new("L", (RW*K, (RH+36)*K), 0); d = ImageDraw.Draw(im)
    for cx, ln, w in ((5.25, 22, 4), (34.75, 22, 4), (20, 34, 7)):
        d.ellipse(((cx-w)*K, (94-ln)*K, (cx+w)*K, (96+ln)*K), fill=2); d.ellipse(((cx-w*.55)*K, (94-ln)*K, (cx+w*.55)*K, (94+ln*.7)*K), fill=3)
    b = Image.new("L", im.size, 0); rocket(ImageDraw.Draw(b), K); im.paste(b, (0, 0), b.point(lambda v: 255 if v else 0))
    k = h / RH; im = im.resize((max(1, int(RW*2*k*K)), int((RH+36)*k*K)), Image.NEAREST)
    n = Image.new("L", (W*K, H*K), 0); n.paste(im, ((W*K-im.width)//2, (H*K-int(RH*k*K))//2)); return n.rotate(deg, Image.NEAREST, center=(W*K/2, H*K/2))
T = Pic()
T.put(planet(66, 2), -40, 92, 0x5D)
T.put(planet(17, 4), 60, 100, 0x28); T.put(planet(9, 3), 91, 96, 0xBC)
im = flying(56, -38, 96, 92); px = im.load(); g = grid(48, 92)
for y in range(92):
    for x in range(48):
        n = [0]*4
        for j in range(0, 8, 2):
            for i in range(0, 16, 2): n[px[x*16+i, y*8+j]] += 1
        g[y][x] = max(range(4), key=lambda k: n[k])
T.put(g, 110, 78, 0x28)
T.put(words("SUPER", 16, 2.7, 2.3, .35), 38, 1, 0x4E)
T.put(words("GALAXY", 25.3, 4.6, 3.85, .55), 2, 24, 0x28)
T.put(words("RESCUE", 16.6, 3.0, 4.0, .5), 5, 57, 0x63); T.put(words("64", 19, 3.4, 4.0, .5), 114, 57, 0x87)
M = Pic()
for y in range(160):                    # the galaxy: two arms winding out of a bright core
    for x in range(160):
        X, Y = (x - 80) * 2, (y - 80) * 1.55; d = math.hypot(X, Y) + .1; a = math.atan2(Y, X)
        arm = .5 + .5 * math.cos(2 * (a - 2.6 * math.log(d / 6))); v = arm ** 2 * math.exp(-d / 95) * 1.25 + 1.5 * math.exp(-d / 13)
        n = v + (bay(x, y) - .5) * .8
        M.g[y][x] = 3 if n > 1.35 else 2 if n > .85 else 1 if n > .55 else 0
for c in range(40):
    for q in range(20):
        d = math.hypot((c*4 + 2 - 80) * 2, (q*8 + 4 - 80) * 1.55); M.a[q*40+c] = 0x4A if d < 32 else 0x64 if d < 85 else 0x6E
MINI = {"A":"757 55","H":"557 55","O":"755 57","M":"577 55","E":"747 47","V":"555 52","S":"747 17","P":"757 44","R":"757 65","I":"722 27","F":"747 44","L":"444 47","K":"556 55","N":"577 75","G":"745 57","X":"552 55","Y":"552 22"," ":"000 00"}
def mini(t, z=1):
    g = grid(len(t)*4*z + z, 5*z + 2)
    for i, ch in enumerate(t):
        for y, h in enumerate(MINI[ch].replace(" ", "")):
            for x in range(3):
                if int(h) >> (2-x) & 1:
                    for j in range(z):
                        for k in range(z): g[1+y*z+j][(i*4+x)*z+1+k] = 3
    return g
WP = [(17,124,"HOME",0xCF), (24,46,"VESPER",0x98), (62,26,"RIME",0x6E), (76,116,"MIREFALL",0x5D), (112,46,"PALL",0xBC), (140,112,"KILN",0x28)]
paths, legs = [], []
for i in range(6):
    a, b = WP[i], WP[(i+1) % 6]; mx, my = (a[0]+b[0])/2, (a[1]+b[1])/2; bend = [(-10,0),(0,-14),(-16,10),(-14,-10),(18,-12),(0,56)][i]
    c = (mx + bend[0], my + bend[1]); f = lambda t: tuple((1-t)**2*a[k] + 2*t*(1-t)*c[k] + t*t*b[k] for k in (0, 1))
    away = lambda q, w: math.hypot((q[0]-w[0])*2, q[1]-w[1])
    t0 = next(k/400 for k in range(400) if away(f(k/400), a) > 21); t1 = next(k/400 for k in range(400, 0, -1) if away(f(k/400), b) > 21)
    q = [f(t0 + (t1-t0)*k/47) for k in range(48)]; paths.append(q); legs.append(math.degrees(math.atan2(-(q[-1][0]-q[0][0])*2, -(q[-1][1]-q[0][1]))))
for i, (x, y, n, col) in enumerate(WP):
    if i: g = planet(15, i-1, i == 4)
    else:                               # home: a wheel station
        g = grid(16, 30)
        for v in range(30):
            for u in range(16):
                X, Y = (u-7.5)*2, v-14.5; d = math.hypot(X, Y)
                g[v][u] = (3 if X+Y < -4 else 2) if 11 < d < 14.5 else 3 if d < 4 else 1 if d < 11 and (abs(X) < 1.6 or abs(Y) < 1.2) else 1 if 9.6 < d <= 11 else 0
    M.put(g, x - len(g[0])//2, y - len(g)//2, col); m = mini(n); M.put(m, max(0, min(160-len(m[0]), x - len(m[0])//2)), y + 17, col)
m = mini("GALAXY MAP", 2); M.put(m, 78, 3, 0x6E)
for q in paths:
    for k in range(0, 48, 4):
        x, y = int(q[k][0]), int(q[k][1])
        if not M.g[y][x]: M.g[y][x] = 2
add("mappath", bytes(int(v) for q in paths for pt in q for v in pt))
ships = (b"".join(bytes(hw(flying(17, a, 48, 21).point(lambda v: {0:0, 1:1, 2:2, 3:3}.get(v, 0)))) for a in legs))

def lz(d):                       # 0 end; 1-127 literals; 128+n: copy n+3 bytes from a 16-bit distance back
    out = bytearray(); lit = bytearray(); at = {}; i = 0; n = len(d)
    def flush():
        while lit: k = lit[:127]; out.append(len(k)); out.extend(k); del lit[:127]
    while i < n:
        best = (0, 0); key = bytes(d[i:i+3])
        for j in reversed(at.get(key, ())[-64:]):
            k = 3
            while k < 130 and i + k < n and d[j+k] == d[i+k]: k += 1
            if k > best[0]: best = (k, i - j)
            if k == 130: break
        step = best[0] if best[0] >= 4 else 1
        if step > 1: flush(); out.append(128 + step - 3); out.extend(best[1].to_bytes(2, "little"))
        else: lit.append(d[i])
        for q in range(i, i + step): at.setdefault(bytes(d[q:q+3]), []).append(q)
        i += step
    flush(); out.append(0); return out
scr = bytes(T.data() + M.data())
for name, d in (("art", blob), ("dock", bytes(far) + ships), ("screens", scr)):
    z = lz(d); print("%s: %d -> %d bytes" % (name, len(d), len(z)))
    with open(os.path.join(GEN, name + ".lz"), "wb") as f: f.write(z)
C64 = [(0,0,0),(255,255,255),(136,57,50),(103,182,189),(139,63,150),(85,160,73),(64,49,141),(191,206,114),(139,84,41),(87,66,0),(184,105,98),(80,80,80),(120,120,120),(148,224,137),(120,105,196),(159,159,159)]
def shot(P, bgl):
    im = Image.new("RGB", (640, 320))
    for y in range(160):
        for x in range(160):
            a = P.a[(y >> 3)*40 + (x >> 2)]; c = C64[[bgl[y], a >> 4, a & 15, 1][P.g[y][x]]]
            for i in range(8): im.putpixel((x*4 + i % 4, y*2 + i // 4), c)
    return im
prev = Image.new("RGB", (640, 640)); prev.paste(shot(T, LV[5][0]), (0, 0)); prev.paste(shot(M, LV[6][0]), (0, 320))
os.makedirs(os.path.join(ROOT, "private", "temp"), exist_ok=True); prev.save(os.path.join(ROOT, "private", "temp", "screens.png"))
MAPTAB = "mapx .byte %s\nmapy .byte %s\n" % (",".join(str(w[0]) for w in WP[1:]), ",".join(str(w[1]) for w in WP[1:]))

with open(os.path.join(GEN, "art.bin"), "wb") as f: f.write(blob)
with open(os.path.join(GEN, "art.asm"), "w") as f:
    f.write("; generated by tools/build_assets.py\n" + "\n".join(defs) + "\n")
    for i, (n, w, h, o) in enumerate(sprites): f.write("S_%s = %d\n" % (n, i * 2))
    f.write(MAPTAB)
    f.write("rocklo .byte %s\nrockhi .byte %s\n" % (",".join(map(str, rlo)), ",".join(map(str, rhi))))
    f.write("NSPR = %d\nsprofs .word %s\nsprw .word %s\nsprh .word %s\n" % (len(sprites),
        ",".join("<>(ART+$%x)" % s[3] for s in sprites), ",".join(str(s[1]) for s in sprites), ",".join(str(s[2]) for s in sprites)))
# contact sheet for checking the art by eye
pc = [(60,60,90),(20,20,30),(200,110,40),(250,250,240)]
sheet = Image.new("RGB", (960, 1200), (60,60,90)); X = Y = 4; mh = 0
for n, w, h, o in sprites:
    if X + w*16 > 950: X = 4; Y += mh + 6; mh = 0
    for c in range(w):
        for y in range(h):
            for i in range(4):
                k = pc[blob[o + c*h + y] >> (6-2*i) & 3]
                for a in range(4):
                    for b in range(2): sheet.putpixel((X+(c*4+i)*4+a, Y+y*2+b), k)
    X += w*16 + 8; mh = max(mh, h*2)
Y += mh + 8
for i, f in enumerate([0, 1, 4, 8, 13, 16]):
    d = fr[f*256:f*256+256]; ox = 4 + i*156
    for t in range(2):
        for y in range(21):
            m = int.from_bytes(d[128+t*64+y*3:131+t*64+y*3], "big"); hh = int.from_bytes(d[t*64+y*3:t*64+3+y*3], "big")
            for x in range(24):
                c = [(60,60,90),(80,80,80),(110,220,220),(255,255,255)][m >> (22 - x//2*2) & 3]
                if hh >> (23-x) & 1: c = (0,0,0)
                for a in range(9): sheet.putpixel((ox+(t*24+x)*3+a%3, Y+y*3+a//3), c)
Y += 40
for i in range(12):
    for y in range(21):
        m = int.from_bytes(dr[i*64+y*3:i*64+y*3+3], "big")
        for x in range(24):
            c = [(60,60,90),(80,80,80),(200,50,50),(255,255,255)][m >> (22-x//2*2) & 3]
            for a in range(4): sheet.putpixel((120+i*56+x*2+a%2, Y+50+y*2+a//2), c)
os.makedirs(os.path.join(ROOT, "private", "temp"), exist_ok=True); sheet.save(os.path.join(ROOT, "private", "temp", "sheet.png"))
print("art: %d bytes, %d sprites" % (len(blob), len(sprites)))
