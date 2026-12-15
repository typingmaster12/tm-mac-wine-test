import struct, zlib

def make_png(path, w, h, draw_fn):
    pixels = [[ (245,245,248,255) for _ in range(w)] for _ in range(h)]
    draw_fn(pixels, w, h)
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            r,g,b,a = pixels[y][x]
            raw += bytes([r,g,b,a])
    def chunk(tag, data):
        c = tag + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c))
    sig = b"\x89PNG\r\n\x1a\n"
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 9)
    with open(path, "wb") as f:
        f.write(sig)
        f.write(chunk(b"IHDR", ihdr))
        f.write(chunk(b"IDAT", idat))
        f.write(chunk(b"IEND", b""))

def draw(px, w, h):
    cy = h//2
    x0, x1 = 275, 355
    thickness = 7
    for x in range(x0, x1):
        for t in range(-thickness, thickness):
            y = cy + t
            if 0 <= y < h:
                px[y][x] = (60,120,220,255)
    for i in range(30):
        for t in range(-(30-i), (30-i)):
            x = x1 + i
            y = cy + t
            if 0 <= x < w and 0 <= y < h:
                px[y][x] = (60,120,220,255)

make_png("/tmp/dmg-bg-raw.png", 600, 400, draw)
print("done")
