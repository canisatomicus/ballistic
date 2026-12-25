"""ctypes wrapper around emu.c plus symbol access and PNG screenshots."""
import ctypes, os, re, struct, subprocess, zlib, colorsys, math
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
def _pal():
    p = []
    hues = [None, 50, 32, 18, 2, 320, 285, 255, 235, 218, 200, 175, 130, 95, 70, 40]
    for h in hues:
        for l in range(8):
            v = 0.02 + l/7*0.9
            if h is None: r = g = b = v
            else: r, g, b = colorsys.hls_to_rgb(h/360., 0.13 + l/7*0.68, 0.62)
            p += [bytes(int(255*x) for x in (r, g, b))]*2
    return p
PAL = _pal()
class Emu:
    def __init__(s, rom=None):
        so = os.path.join(ROOT, 'build', 'emu.dylib'); src = os.path.join(ROOT, 'tools', 'emu.c')
        if not os.path.exists(so) or os.path.getmtime(so) < os.path.getmtime(src):
            subprocess.check_call(['cc', '-O2', '-arch', 'x86_64', '-arch', 'arm64', '-w', '-shared', '-fPIC', '-o', so, src])
        s.l = ctypes.CDLL(so)
        d = open(rom or os.path.join(ROOT, 'build', 'ballistic.bin'), 'rb').read(); assert len(d) == 12288
        (ctypes.c_ubyte*12288).in_dll(s.l, 'rom')[:] = d
        s.ram = (ctypes.c_ubyte*128).in_dll(s.l, 'ram'); s.sc = (ctypes.c_ubyte*256).in_dll(s.l, 'sc')
        s.fb = (ctypes.c_ubyte*(160*320)).in_dll(s.l, 'fb'); s.pad = (ctypes.c_int*4).in_dll(s.l, 'paddle')
        s.slack = (ctypes.c_int*256).in_dll(s.l, 'slack')
        s.sym = {}
        for ln in open(os.path.join(ROOT, 'build', 'ballistic.sym')):
            m = re.match(r'(\S+)\s+([0-9a-f]{4})\b', ln)
            if m: s.sym[m.group(1)] = int(m.group(2), 16)
        s.i('line2_pc').value = s.sym['Line2'] + 2
        s.i('late_n').value = 0; s.i('wp_n').value = 0
        s.i('watch_pc').value = s.sym['BdWait']; s.i('watch_min').value = 1 << 20
        for n in ('swcha', 'swchb'): ctypes.c_ubyte.in_dll(s.l, n).value = 255
        s.lines = []; s.l.reset()
    def i(s, n): return ctypes.c_int.in_dll(s.l, n)
    def v(s, n, k=0): return s.ram[s.sym[n]+k-0x80]
    def poke(s, n, val, k=0): s.ram[s.sym[n]+k-0x80] = val
    def fire(s, p, on):
        c = ctypes.c_ubyte.in_dll(s.l, 'swcha'); b = [0x80, 0x40, 8, 4][p]; c.value = c.value & ~b & 255 if on else c.value | b
    def switch(s, bit, on):
        c = ctypes.c_ubyte.in_dll(s.l, 'swchb'); c.value = c.value & ~bit & 255 if on else c.value | bit
    def frame(s, n=1):
        for _ in range(n):
            r = s.l.run_frame(); s.lines.append(r)
            if s.i('bad_op').value: raise Exception('bad opcode %x' % s.i('bad_op').value)
            if r < 0: raise Exception('no vsync, pc=%x' % s.l.getpc())
    def solid(s, col, row):
        h, k = (0, col) if col < 20 else (60, col-20)
        if k < 4: o, b = h, 0x10 << k
        elif k < 12: o, b = h+20, 0x80 >> (k-4)
        else: o, b = h+40, 1 << (k-12)
        return bool(s.sc[o+row] & b)
    def shot(s, path, blend=1):
        """screenshot; blend>1 averages frames to imitate phosphor"""
        fr = []
        for k in range(blend):
            s.frame(); fr.append(bytes(s.fb))
        y0, y1 = 30, 245; rows = []
        for y in range(y0, y1):
            r = bytearray(b'\0')
            for x in range(160):
                px = [PAL[f[y*160+x]] for f in fr]
                r += bytes(max(c) if blend > 1 else c[0] for c in zip(*px))*4
            rows += [bytes(r)]*2
        raw = zlib.compress(b''.join(rows))
        ch = lambda t, d: struct.pack('>I', len(d))+t+d+struct.pack('>I', zlib.crc32(t+d) & 0xffffffff)
        open(path, 'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR', struct.pack('>IIBBBBB', 640, len(rows), 8, 2, 0, 0, 0))+ch(b'IDAT', raw)+ch(b'IEND', b''))
