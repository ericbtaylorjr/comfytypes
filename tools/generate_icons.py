# Redraws the textures: python3 tools/generate_icons.py Media
import math, struct, sys
N, SS = 64, 4
W = 3.5   # half stroke width, shared by every icon

def seg(x, y, ax, ay, bx, by):
    dx, dy = bx-ax, by-ay
    t = max(0, min(1, ((x-ax)*dx + (y-ay)*dy) / (dx*dx+dy*dy)))
    return math.hypot(x-ax-t*dx, y-ay-t*dy)

def close(x, y):
    return min(seg(x,y,16,16,48,48), seg(x,y,48,16,16,48)) <= W

def cog(x, y):
    r, a = math.hypot(x-32, y-32), math.atan2(y-32, x-32)
    tooth = math.cos(8*a) > 0.25
    return 9 <= r <= (27 if tooth else 21)

def body(x, y):
    # rounded rectangle with a keyhole
    qx, qy = max(abs(x-32)-13, 0), max(abs(y-42)-8, 0)
    return math.hypot(qx, qy) <= 6 and math.hypot(x-32, y-41) > 4.5

def shackle(x, y, cx, right_end):
    if y <= 22: return abs(math.hypot(x-cx, y-22) - 11) <= W
    return seg(x,y,cx-11,22,cx-11,30) <= W or seg(x,y,cx+11,22,cx+11,right_end) <= W

def lock(x, y):   return body(x, y) or shackle(x, y, 32, 30)
def unlock(x, y): return body(x, y) or shackle(x, y - -3, 32, 23)

def grip(x, y):
    return min(seg(x,y,10,56,56,10), seg(x,y,32,56,56,32), seg(x,y,52,56,56,52)) <= W

icons = dict(close=close, cog=cog, lock=lock, unlock=unlock, grip=grip)

def render(f):
    return [[round(255*sum(f(i+(a+.5)/SS, j+(b+.5)/SS) for a in range(SS) for b in range(SS))/SS**2)
             for i in range(N)] for j in range(N)]

images = {k: render(f) for k, f in icons.items()}
for name, img in images.items():
    with open(f'{sys.argv[1]}/{name}.tga', 'wb') as f:
        # uncompressed 32-bit, top-left origin
        f.write(struct.pack('<BBBHHBHHHHBB', 0,0,2,0,0,0,0,0,N,N,32,0x28))
        f.write(b''.join(struct.pack('4B',255,255,255,a) for row in img for a in row))

