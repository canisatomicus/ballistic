#!/usr/bin/env python3
"""Generates src/gen_kernel.inc (cycle-exact sprite positioning lines) and
src/gen_tables.inc (trig, HUD glyphs, AI firing table) for Ballistic."""
import math, os, sys
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src')

# ---------------------------------------------------------------- kernel lines
# A full-width (asymmetric) playfield needs six PF writes per scanline, each in
# its own window. To reposition a sprite on such a line the RESPx strobe has to
# be threaded between them, so there is one pre-scheduled line per position.
# Windows are (earliest, latest) cycle on which the store may complete.
PF = [('PF0L', 'PF0', 0, 22), ('PF1L', 'PF1', 0, 28), ('PF2L', 'PF2', 1, 38),
      ('PF0R', 'PF0', 29, 49), ('PF1R', 'PF1', 39, 54), ('PF2R', 'PF2', 50, 65)]

def schedule(sprite, resp, end, exact, sky=None, skywin=(0, 22)):
    """Depth-first search for an instruction order meeting every window.
    Each queue keeps its own order; a load..store pair is never split by
    another user of A."""
    miss = [('lda (mp%d),y' % sprite, 5, None), ('sta ENAM%d' % sprite, 3, None)]
    dey = [('dey', 2, None)]
    pf = []
    for src, reg, lo, hi in PF:
        pf += [('lda %s,x' % src, 4, None), ('sta %s' % reg, 3, (lo, hi))]
    queues = [[(op, c, skywin if op.startswith('sta') else None) for op, c in sky or []],
              [('lda #0', 2, None), ('sta GRP%d' % sprite, 3, (0, 22))],
              pf, dey + miss if sprite == 0 else miss + dey]
    sizes = tuple(map(len, queues)); seen = set()
    def go(t, pos, busy, done):
        # busy: queue whose value is in A; done: RESP strobed
        if pos == sizes and done and (t == end or (not exact and t <= end)): return []
        if t >= end or (not done and t + 3 > resp): return None
        key = (t, pos, busy, done)
        if key in seen: return None
        seen.add(key)
        opts = []
        if not done and t + 3 == resp: opts.append(('sta RESP%d' % sprite, 3, pos, busy, True))
        for q, ops in enumerate(queues):
            if pos[q] == sizes[q] or busy not in (None, q): continue
            op, c, w = ops[pos[q]]
            if w and not w[0] <= t + c <= w[1]: continue
            b = None if op.startswith('sta') or op == 'dey' else q
            opts.append((op, c, pos[:q] + (pos[q]+1,) + pos[q+1:], b, done))
        opts += [('nop', 2, pos, busy, done), ('bit $80', 3, pos, busy, done)]
        for op, c, p2, b2, d2 in opts:
            r = go(t + c, p2, b2, d2)
            if r is not None: return [op] + r
        return None
    return go(0, (0, 0, 0, 0), None, resp is None)

# Line 0 of each band also sets the sky colour, inside horizontal blanking.
SKY_OPS = [[('lda (skyp),y', 5), (st, c)] for st, c in (('sta COLUBK', 3), ('sta.w COLUBK', 4))]

def best(s, p):
    """Sky change in horizontal blanking if possible, else as late as possible on
    the line (the band edge then sits one scanline lower); prefer exact columns."""
    for win in [(0, 22)] + [(k, 71) for k in range(71, 40, -1)]:
        for tol in (1, 2):
            for c in [None] if p == 0 else range(23, 72):
                if c and abs(3*c - 63 - 8*p) > tol: continue
                for sky in SKY_OPS if s == 0 else [None]:
                    code = schedule(s, c, 71 if s == 0 else 70, s == 0, sky, win)
                    if code:
                        if win[0] or tol > 1: print('  line %d position %d: column off by <=%d, sky at %s' % (s, p, tol, win))
                        return code
    raise AssertionError((s, p))

def kernel():
    o = []
    for s in (0, 1):
        for p in range(0, 19):
            code = best(s, p)
            o.append('V%d_%d' % (s, p))
            if s == 0: o.append('\tsta WSYNC')
            o += ['\t' + x for x in code]
            o.append('\tjmp (ptr1)' if s == 0 else '\tjmp Line2')
    o.append('\tALIGN_FIT 80')
    for s in (0, 1):
        names = ['V%d_%d' % (s, p) for p in range(19)] + ['FieldDone']
        for half, ch in (('Lo', '<'), ('Hi', '>')):
            o.append('V%d%s' % (s, half))
            o += ['\t.byte %s%s' % (ch, n) for n in names]
    open(OUT + '/gen_kernel.inc', 'w').write('\n'.join(o) + '\n')

# --------------------------------------------------------------------- tables
SY, SX = 205, 238        # sin/cos scale; x is squeezed for the 2600's wide pixels
GRAV = 4
N = 91                   # angle index 0..90 = 0..180 degrees
sinT = [round(SY * math.sin(math.radians(2*a))) for a in range(N)]
cosT = [round(SX * abs(math.cos(math.radians(2*a)))) for a in range(N)]

def vel(a, f): return (cosT[a] * f) >> 5, (sinT[a] * f) >> 5

def landing(a, f, dy):
    """x distance (colour clocks) when the shell descends through gun height."""
    vx, vy = vel(a, f); x = 0; y = 4 * 256
    ty = (dy * 4 + 2) * 256
    while True:
        x += vx; y += vy; vy -= GRAV
        if vy < 0 and y <= ty: return x / 256.0
        if y < -100 * 256: return None

AI_ANGLES = (32, 36)
def ai(a):
    t = []
    for dy in range(-14, 15, 2):
        for dx in range(1, 18):
            best = min(range(4, 64), key=lambda f: abs((landing(a, f, dy) or 0) - 8*dx))
            t.append(best)
    return t

F = {'0':'75557','1':'26227','2':'71747','3':'71717','4':'55711','5':'74717',
     '6':'74757','7':'71111','8':'75757','9':'75717',' ':'00000','P':'75744','C':'74447','o':'00000'}
def glyph(two):
    a, b = F[two[0]], F[two[1]]
    return [(int(a[r]) << 5) | (int(b[r]) << 1) for r in (4, 3, 2, 1, 0)]   # bottom first

def emit(name, vals):
    o = [name]
    for i in range(0, len(vals), 16):
        o.append('\t.byte ' + ','.join(str(v & 255) for v in vals[i:i+16]))
    return o

def tables():
    o = []
    g = []; idx = {}
    def add(s):
        if s not in idx: idx[s] = len(g); g.extend(glyph(s))
        return idx[s]
    tens = [add(('%3d' % (2*a))[0:2]) for a in range(N)]
    ones = []
    for a in range(N):
        k = 'd%d' % ((2*a) % 10)
        if k not in idx:
            idx[k] = len(g); gl = glyph(k[1] + ' ')
            g.extend([gl[0], gl[1], gl[2], gl[3] | 4, gl[4] | 4])            # digit + degree dot
        ones.append(idx[k])
    for s in ('  ', 'P1', 'P2', 'P3', 'P4', 'CP'): add(s)
    assert len(g) <= 256
    o += ['\tALIGN_FIT %d' % len(g)] + emit('Glyphs', g)
    o += ['GL_BLANK = <(Glyphs+%d)' % idx['  '], 'GL_CP = <(Glyphs+%d)' % idx['CP']]
    gl = lambda nm, v: [nm] + ['\t.byte <(Glyphs+%d)' % x for x in v]
    o += gl('LabelGl', [idx['P%d' % i] for i in (1, 2, 3, 4)])
    for nm, t in (('TensT', tens), ('OnesT', ones), ('SinT', sinT), ('CosT', cosT)):
        o += ['\tALIGN_FIT %d' % N] + (gl if nm in ('TensT', 'OnesT') else emit)(nm, t)
    for nm, t in (('DotX', [round(9*math.cos(math.radians(2*a))) for a in range(N)]),
                  ('DotY', [round(7*math.sin(math.radians(2*a))) for a in range(N)])):
        open(OUT + '/gen_%s.inc' % nm.lower(), 'w').write('\n'.join(emit(nm, t)) + '\n')
    base, mask = [], []
    for c in range(40):
        h, k = (0, c) if c < 20 else (60, c - 20)
        if k < 4: base.append(h); mask.append(0x10 << k)
        elif k < 12: base.append(h + 20); mask.append(0x80 >> (k - 4))
        else: base.append(h + 40); mask.append(1 << (k - 12))
    o += emit('ColBase', base) + emit('ColMask', mask)
    # force bar, right half of the screen, 1..16 columns
    bars = [[], [], []]
    for l in range(1, 17):
        b = [0, 0, 0]
        for c in range(l):
            i = {0: 0, 20: 1, 40: 2}[base[c]]; b[i] |= mask[c]
        for i in range(3): bars[i].append(b[i])
    for i in range(3): o += emit('Bar%d' % i, bars[i])
    for i, a in enumerate(AI_ANGLES): o += emit('AiForce%d' % i, ai(a))
    o += ['AI_A0 = %d' % AI_ANGLES[0], 'AI_A1 = %d' % AI_ANGLES[1], 'GRAV = %d' % GRAV]
    open(OUT + '/gen_tables.inc', 'w').write('\n'.join(o) + '\n')

def sky():
    # bands bottom to top; 4 flash levels, each stored twice (y before/after dey)
    ramp = [0x76, 0x76, 0x76, 0x74, 0x74, 0x84, 0x84, 0x82, 0x80, 0x80]
    t = []
    for c in ramp:
        for l in range(4): t += [(c & 0xF0) | min(14, (c & 15) + 2*l)] * 2
    open(OUT + '/gen_sky.inc', 'w').write('\n'.join(emit('SkyT', t)) + '\n')

if __name__ == '__main__':
    kernel(); tables(); sky()
