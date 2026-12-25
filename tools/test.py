#!/usr/bin/env python3
"""Regression tests: runs the real ROM in the headless emulator."""
import contextlib, ctypes, io, multiprocessing, os, re, random, sys
from collections import Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from emu import Emu
HUM = [2, 3, 4, 1, 2, 1]; TEAMS = [2, 3, 4, 2, 3, 3]
AIM, CHARGE, FLY, BOOM, WAIT, LAUNCH = 1, 2, 3, 4, 5, 6

def start(mode=0, warm=10, fire=False):
    e = Emu(); e.frame(warm)
    for _ in range(mode): e.switch(2, 1); e.frame(3); e.switch(2, 0); e.frame(3)
    assert e.sc[124] == mode
    if fire: e.fire(0, 1); e.frame(3); e.fire(0, 0)
    else: e.switch(1, 1); e.frame(3); e.switch(1, 0)
    for _ in range(400):
        e.frame()
        if e.sc[125] == 2: break
    assert e.sc[125] == 2; e.frame(8); e.lines = []; return e
guns = lambda e: [e.v('slots', k) for k in range(18)]
team = lambda e, t: [k+1 for k, g in enumerate(guns(e)) if g & 0x80 and (g >> 5) & 3 == t]
def timing(e): assert set(e.lines) <= {262}, Counter(e.lines); assert not e.i('late_n').value; assert not e.i('wp_n').value, 'RAM corrupted by %x:%x' % (e.i('wp_bank').value, e.i('wp_pc').value)
def top(e): return e.i('vis_last').value + 1 - 160      # first battlefield line

def t_setup():
    for m in range(6):
        for w in (10, 23, 47):
            e = start(m, w, fire=w == 23)
            for t in range(4): assert len(team(e, t)) == (4 if t < TEAMS[m] else 0)
            for k, g in enumerate(guns(e)):
                if g: r = g & 31; assert e.solid(2*k+2, r-1) and not e.solid(2*k+2, r), 'gun sits on ground'
            timing(e)

def t_picture():
    """Every terrain cell is drawn where the bitmap says; sprites land on their gun."""
    e = start()
    for k in range(18): e.poke('slots', 0, k)
    e.frame(40); base = top(e)
    for row in range(1, 20):
        for col in range(40):
            px = e.fb[(base + (19-row)*8 + 5)*160 + col*4 + 1]
            assert (px >> 4 not in (7, 8, 9)) == e.solid(col, row), (col, row, hex(px))
    for t in (0, 1):
        for p in range(1, 19):
            for r in (14, 15):
                for k in range(18): e.poke('slots', 0, k)
                e.poke('slots', 0x80 | t << 5 | r, p-1); e.poke('cur', p, t); e.poke('fall', (p+8) % 18); e.frame(12)
                c = (0x1C, 0x46)[t]; xs = [x for x in range(160) if e.fb[(base + (19-r)*8 + 6 + t)*160 + x] == c]
                assert xs and len(xs) <= 8 and abs(xs[0] - 8*p) <= 2 and xs[-1] <= 8*p+9, (t, p, r, xs)

def t_edges():
    """Every scanline of the field shows exactly the bitmap, wherever the sprites are
    repositioned: no stale playfield bits, and row colours change only at line starts."""
    rnd = random.Random(1); e = start(); base = top(e); bad = Counter()
    for k in range(4): e.poke('st', 0, k)
    for p in range(1, 19):
        for t in (0, 1):
            for rep in range(3):
                for k in range(120): e.sc[k] = rnd.choice((0, 255, rnd.randrange(256)))
                for k in range(18): e.poke('slots', 0, k)
                for r in range(2, 20, 2): e.poke('slots', 0x80 | t << 5 | r, (p-1+(r//2)*(rep*5)) % 18)
                e.poke('st', 0, 0); e.sc[125] = 0; e.sc[126] = 0; e.frame(14)   # menu state: nothing falls
                for ln in range(160):
                    row = 19 - ln//8; line = e.fb[(base+ln)*160:(base+ln+1)*160]; land = set()
                    for x, c in enumerate(line):
                        if c in COL or (ln == 0 and c == 0): continue   # (sky may start late on the top line)
                        sky = c >> 4 in (7, 8, 9)
                        if sky == e.solid(x//4, row): bad['terrain', ln % 16, x//4] += 1
                        if not sky: land.add(c)
                    if len(land) > 1: bad['colour', ln % 16] += 1
    assert not bad, sorted(bad.items())

def t_sky():
    """Ten sky bands, clean edges whatever column the top gun is in, flash on blasts."""
    e = start(); base = top(e)
    for k in range(120): e.sc[k] = 0                        # no terrain
    for k in range(18): e.poke('slots', 0, k)
    e.frame(60)
    want = [0x80, 0x80, 0x82, 0x84, 0x84, 0x74, 0x74, 0x76, 0x76, 0x76]; worst = 0
    for p in range(0, 19):
        for k in range(18): e.poke('slots', 0, k)
        if p:
            for b in range(5): e.poke('slots', 0x80 | 2*b+2, (p-1+b*4) % 18)
        e.frame(12); e.poke('sfx0', 0); e.frame(2); sky = set(want)
        for b in range(10):
            for ln in range(16):
                row = [c for c in e.fb[(base+b*16+ln)*160:(base+b*16+ln+1)*160] if c >> 4 in (7, 8, 9)]
                bad = sum(c != want[b] for c in row)
                if ln: assert not bad, (p, b, ln, bad)
                elif bad: worst = max(worst, min(bad, len(row)-bad)); assert set(row) <= {want[b], want[b-1] if b else 0}
    print('   widest band-edge notch: %d px, first line only' % worst); assert worst <= 16
    e.poke('sfx0', 31); e.frame(); assert e.fb[(base+5)*160+80] == 0x86
    timing(e)

COL = (0x1C, 0x46, 0xAC, 0x0E)
def shown(e):
    """positions of the guns visible, in the right colour, in the last frame"""
    base = top(e); s = set()
    for k, g in enumerate(guns(e)):
        if g:
            row = (base + (19-(g & 31))*8 + 7)*160; x = 8*(k+1)
            if sum(c == COL[(g >> 5) & 3] for c in e.fb[row+x-2:row+x+10]) >= 4: s.add(k+1)
    return s

def t_flicker():
    """Every gun is drawn in every frame until craters crowd a band; then it takes turns."""
    for m in range(6):
        for w in range(10, 60, 4):
            e = start(m, w); n = {k+1 for k, g in enumerate(guns(e)) if g}
            bands = Counter((g & 31) >> 1 for g in guns(e) if g); assert max(bands.values()) <= 2, bands
            for _ in range(12): e.frame(); assert shown(e) == n, (m, w, n - shown(e))
            timing(e)
    for crowd in (3, 4, 5, 6):                # crowded band: all still get seen
        e = start(2)
        for k in range(18): e.poke('slots', 0, k)
        for k in range(crowd): e.poke('slots', 0x80 | (k % 4) << 5 | 14, 2+2*k)
        e.poke('st', 0, 0); seen = Counter()
        for _ in range(64): e.frame(); seen.update(shown(e))
        print('   %d guns in one band: visible %s of 64 frames' % (crowd, sorted(seen.values()))); assert len(seen) == crowd

def t_shellpos():
    """Frame length and paddle timing must not depend on where shells are."""
    e = start(2)
    for k in range(120): e.sc[k] = 0
    for k in range(18): e.poke('slots', 0, k)
    for p in range(4): e.poke('st', LAUNCH, p)
    e.frame(14)
    for x in range(0, 160, 3):
        for k in range(18): e.poke('slots', 0, k)
        for p in range(4): e.poke('st', FLY, p); e.poke('xh', x, p); e.poke('yh', 70, p)
        for n in ('vxl', 'vxh', 'vyl', 'vyh'):
            for p in range(4): e.poke(n, 0, p)
        e.frame(2); base = top(e); row = list(e.fb[(base+18)*160:(base+20)*160]); px = {i % 160 for i, c in enumerate(row) if c in COL}
        assert px and all(abs(q-x) <= 3 or abs(q-x) >= 157 for q in px), (x, px)
    timing(e); assert len(set(e.lines)) == 1

def t_paddle():
    for p in range(4):
        e = start(2); seen = []
        for v in range(0, 240, 6): e.pad[p] = v; e.frame(8); seen.append(e.sc[120+p])
        assert seen == sorted(seen) and seen[0] == 0 and seen[-1] == 90 and max(b-a for a, b in zip(seen, seen[1:])) <= 4, seen

def t_force():
    e = start(); e.fire(0, 1); f = []
    for _ in range(200):
        e.frame()
        if e.v('st') == CHARGE: f.append(e.v('vyl'))
    assert min(f) == 0 and max(f) == 63 and all(abs(a-b) <= 1 for a, b in zip(f, f[1:])); assert f.index(63) < 70
    timing(e)

def shoot(e, p, force, mx=600):
    e.fire(p, 1)
    while not (e.v('st', p) == CHARGE and e.v('vyl', p) >= force): e.frame()
    e.fire(p, 0)

def t_flight():
    """All four players in the air at once, parabolic path, round robin, craters."""
    e = start(2)
    for p in range(4): e.pad[p] = 60+25*p
    e.frame(10)
    for p in range(4): e.fire(p, 1)
    e.frame(45)
    for p in range(4): e.fire(p, 0)
    both = 0; path = []
    for _ in range(60):
        e.frame(); both = max(both, sum(e.v('st', p) == FLY for p in range(4)))
        if e.v('st', 1) == FLY: path.append((e.v('yh', 1)*256+e.v('yl', 1)))
    assert both == 4
    d = [b-a for a, b in zip(path, path[1:])]; assert set(a-b for a, b in zip(d, d[1:])) == {4}, 'constant gravity'
    timing(e)

def t_roundrobin():
    e = start(); order = []; e.pad[0] = 100
    for _ in range(6):
        while e.v('st') != AIM: e.frame()
        order.append(e.v('cur'))
        mine = team(e, 0); shoot(e, 0, 62)
        while e.v('st') in (CHARGE, LAUNCH, FLY, BOOM): e.frame()
        left = team(e, 0)
        if e.sc[125] != 2 or not left: break
        exp = next((g for g in left if g > order[-1]), left[0])
        assert e.v('cur') == exp, (order, left, e.v('cur'))

def t_blast():
    """Zero force falls back on the gun: it dies, and takes the ground with it."""
    e = start(); e.pad[0] = 95; e.frame(12); g = e.v('cur'); r = e.v('slots', g-1) & 31
    shoot(e, 0, 1); n = len(team(e, 0))
    for _ in range(90): e.frame()
    assert g not in team(e, 0) and len(team(e, 0)) < n
    assert all(not e.solid(c, q) for c in (2*g, 2*g+1) for q in range(max(1, r-2), r+1)) and e.solid(2*g, 0)

def t_games(modes=range(6)):
    """Complete random games in every mode; the picture must never lose sync."""
    lo_v = lo_o = 9999; sp = 255
    for m in modes:
        ends = []; wins = Counter()
        for seed in range(SEEDS):
            rnd = random.Random(seed); e = start(m, 10+seed*5); e.switch(0x40, seed & 1); hold = [0]*4
            for f in range(15000):
                for p in range(HUM[m]):
                    if hold[p] == 0: hold[p] = -rnd.randint(5, 60); e.fire(p, 0); e.pad[p] = rnd.randint(20, 200)
                    elif hold[p] == -1: hold[p] = rnd.randint(10, 100); e.fire(p, 1)
                    else: hold[p] += 1 if hold[p] < 0 else -1
                e.frame()
                if e.sc[125] == 3: break
            else: raise AssertionError('game never ended')
            timing(e); ends.append(f//60); wins[next((p+1 for p in range(4) if e.v('st', p)), 'draw')] += 1
            lo_v = min(lo_v, e.slack[e.sym['TIMV']] - 64*e.sym['TIMP']); lo_o = min(lo_o, e.slack[e.sym['TIMO']]); sp = min(sp, e.i('min_sp').value)
            for p in range(4): e.fire(p, 0)
            e.frame(80); e.fire(0, 1); e.frame(3); assert e.sc[125] == 1, 'fire restarts'
        print('   game %d: %d-%d s, winners %s' % (m+1, min(ends), max(ends), dict(wins)))
    print('   spare cycles: vblank %d, overscan %d; lowest SP $%02X' % (lo_v, lo_o, sp))
    assert lo_v > 0 and lo_o > 0 and sp >= Emu().sym['skyp'] + 1

SEEDS = int(sys.argv[1]) if len(sys.argv) > 1 else 8
def job(j):
    n, a = j; out = io.StringIO()
    with contextlib.redirect_stdout(out):
        try: globals()[n](*a); print('ok  ', n[2:], *a)
        except Exception as x: print('FAIL', n[2:], *a, type(x).__name__, x)
    return out.getvalue()

if __name__ == '__main__':
    Emu()                                   # build the emulator once, before going parallel
    jobs = [(n, ()) for n in list(globals()) if n.startswith('t_') and n != 't_games']
    jobs += [('t_games', ([m],)) for m in range(6)]
    with multiprocessing.Pool(max(1, min(6, multiprocessing.cpu_count() // 2))) as pool:
        res = []
        for r in pool.imap(job, jobs, chunksize=1): res.append(r); print(r, end='', flush=True)
    sys.exit(sum('FAIL' in r for r in res))
