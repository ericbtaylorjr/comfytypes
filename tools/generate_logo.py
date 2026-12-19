# Shrinks assets/logo.png to the in-game addon list icon: python3 tools/generate_logo.py
import struct, zlib
data = open('assets/logo.png', 'rb').read()
pos, idat = 8, b''
while pos < len(data):
    n, kind = struct.unpack('>I4s', data[pos:pos+8])
    body = data[pos+8:pos+8+n]
    if kind == b'IHDR': w, h = struct.unpack('>II', body[:8]); assert body[8:13] == bytes([8, 6, 0, 0, 0])
    if kind == b'IDAT': idat += body
    pos += 12 + n
raw, stride, prev, rows = zlib.decompress(idat), w*4, bytearray(w*4), []
for y in range(h):
    f, line = raw[y*(stride+1)], bytearray(raw[y*(stride+1)+1:(y+1)*(stride+1)])
    for i in range(stride):
        a, b, c = line[i-4] if i >= 4 else 0, prev[i], prev[i-4] if i >= 4 else 0
        p = a + b - c
        paeth = a if abs(p-a) <= abs(p-b) and abs(p-a) <= abs(p-c) else b if abs(p-b) <= abs(p-c) else c
        line[i] = (line[i] + (0, a, b, (a+b)//2, paeth)[f]) & 255
    rows.append(line); prev = line
N = 64
out = bytearray()
for j in range(N):
    for i in range(N):
        xs, ys = range(i*w//N, (i+1)*w//N), range(j*h//N, (j+1)*h//N)
        r, g, b, a = (sum(rows[y][x*4+c] for y in ys for x in xs) // (len(xs)*len(ys)) for c in range(4))
        out += bytes((b, g, r, a))
open('Media/logo.tga', 'wb').write(struct.pack('<BBBHHBHHHHBB', 0,0,2,0,0,0,0,0,N,N,32,0x28) + out)
