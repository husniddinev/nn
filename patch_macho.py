import struct, sys
p = sys.argv.pop()
lib = b"/Library/Application Support/Apple/SystemProfiler/m1_spoof.dylib\x00"
lib += b"\x00" * ((8 - len(lib) % 8) % 8)
csz = 24 + len(lib)
d = bytearray(open(p, "rb").read())
magic, _, _, _, ncmds, scmds, _, _ = struct.unpack_from("<IIIIIIII", d, 0)
assert magic == 0xfeedfacf, hex(magic)
off, fsec = 32, 0xffffffff
for _ in range(ncmds):
    cmd, sz = struct.unpack_from("<II", d, off)
    if cmd == 0x19:
        nsects, = struct.unpack_from("<I", d, off + 64)
        for s in range(nsects):
            soff, = struct.unpack_from("<I", d, off + 72 + s * 80 + 48)
            if 0 < soff < fsec: fsec = soff
    off += sz
assert 32 + scmds + csz <= fsec
lc = struct.pack("<IIIIII", 0x0c, csz, 24, 2, 0x10000, 0x10000) + lib
d[32 + scmds : 32 + scmds + csz] = lc
struct.pack_into("<II", d, 16, ncmds + 1, scmds + csz)
open(p, "wb").write(d)
