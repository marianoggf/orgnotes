#!/usr/bin/env python3
"""Writes app/assets/stylesheets/condor.css: the condor that flies over the Andes at the foot of every page
("Térmica", picked from 10 proposals, decision 66).

The condor is a small 3D model (body, tail, ruff, bare head, broad wings with six fingers and the pale band) seen in
three quarters and projected onto the landscape's drawing. Its flight is a timeline: it glides in, circles up a
thermal twice, banked into the turn and bigger when it comes closer, and leaves with two wingbeats. Each moment is
projected and written as CSS keyframes, `d: path(...)` for each of its seven parts and `transform` for where it is,
so the browser plays it with no script. The condor controller only says when it flies.

Run it again after changing the bird or the flight: `python3 script/condor.py`.
"""
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
R = math.radians


def smooth(a, b, t):
    if t <= a:
        return 0.0
    if t >= b:
        return 1.0
    u = (t - a) / (b - a)
    return u * u * (3 - 2 * u)


def lerp(a, b, u):
    return a + (b - a) * u


# ---------------------------------------------------------------- the bird, in its own frame
# x forward, y up, z out along the right wing. Units: the landscape's viewBox.
K = 1.2
WR, HR = 1.5 + 12.5 * K, 1.5 + 19.5 * K
LE = [(4, 1.5), (5, 1.5 + 6.5 * K), (4.5, WR), (2.5, HR)]
TE = [(-7, 1.5), (-8, 1.5 + 6.5 * K), (-7.5, WR), (-5.5, HR)]
FING_L = [6.5, 8.5, 9.5, 9, 8, 6]
FING_FAN = [2.2, 1.0, -0.2, -1.4, -2.6, -3.8]
BAND = [(-2.8, 2.2), (-3.2, 1.5 + 6.5 * K), (-3.4, WR), (-6.9, WR), (-7.4, 1.5 + 6.5 * K), (-6.5, 2.2)]


def wing_planform():
    """The right wing's outline as (x, z): leading edge out, the six fingers, trailing edge back."""
    pts = list(LE)
    x0, x1 = 2.5, -5.5
    n = len(FING_L)
    for i in range(n):
        xa = lerp(x0, x1, i / n)
        xb = lerp(x0, x1, (i + 1) / n)
        mid = (xa + xb) / 2
        if i > 0:
            pts.append((xa, HR + 1.8))
        pts.append((mid + FING_FAN[i], HR + FING_L[i] * 1.1))
    pts += list(reversed(TE))
    return pts


WING = wing_planform()


def wing_point(x, z, pose):
    e1, e2, e3, s = R(pose['e1']), R(pose['e2']), R(pose['e3']), R(pose['sweep'])
    yroot = 1.2

    def seg0(x, z):
        return (x, yroot + (z - 1.5) * math.sin(e1), 1.5 + (z - 1.5) * math.cos(e1))

    def seg1(x, z):
        b = seg0(x, WR)
        d = z - WR
        a = e1 + e2
        return (b[0] - d * math.sin(s), b[1] + d * math.sin(a) * math.cos(s), b[2] + d * math.cos(a) * math.cos(s))

    def seg2(x, z):
        b = seg1(x, HR)
        d = z - HR
        a = e1 + e2 + e3
        s2 = s + R(4)
        return (b[0] - d * math.sin(s2), b[1] + d * math.sin(a) * math.cos(s2), b[2] + d * math.cos(a) * math.cos(s2))

    if z <= WR:
        return seg0(x, z)
    if z <= HR + .01:
        return seg1(x, z)
    return seg2(x, z)


def spine():
    keys = [(-10, 1.7), (-7, 2.6), (-4, 3.1), (-1, 3.3), (2, 3.2), (5, 2.5), (7.5, 1.8)]
    out = []
    for i in range(len(keys) - 1):
        (xa, ra), (xb, rb) = keys[i], keys[i + 1]
        for k in range(2):
            u = k / 2
            out.append((lerp(xa, xb, u), lerp(ra, rb, u)))
    out.append(keys[-1])
    return out


SPINE = spine()
TAIL = [(-9, 2.2), (-16, 3.8), (-17.2, 1.3), (-17.2, -1.3), (-16, -3.8), (-9, -2.2)]
RUFF = [(7.6, 0.6, 2.4)]
HEAD = [(10.8, 1.0, 1.55), (12.4, 0.6, .95), (13.4, 0.1, 0.55)]


class View:
    def __init__(self, st):
        self.psi, self.th, self.ph, self.al = R(st['heading']), R(st['pitch']), R(st['roll']), R(st['cam'])

    def p(self, v):
        x, y, z = v
        # roll about x (positive lowers the +z wing)
        c, s = math.cos(self.ph), math.sin(self.ph)
        y, z = y * c - z * s, y * s + z * c
        # pitch about z (positive raises the nose)
        c, s = math.cos(self.th), math.sin(self.th)
        x, y = x * c - y * s, x * s + y * c
        # heading about y (0 = moving right on screen, 90 = coming toward the viewer)
        c, s = math.cos(self.psi), math.sin(self.psi)
        X, Z = x * c - z * s, x * s + z * c
        Y = y
        # camera, tilted to look down by al
        c, s = math.cos(self.al), math.sin(self.al)
        up = Y * c - Z * s
        depth = Z * c + Y * s
        return (X, -up, depth)


def f(v):
    s = f'{v:.1f}'
    return '0' if s in ('-0.0', '0.0') else s.replace('.0', '') if s.endswith('.0') else s


def poly(pts):
    return 'M' + ' L'.join(f'{f(a)} {f(b)}' for a, b, _ in pts) + 'Z'


def circles(cs):
    out = []
    for (cx, cy, _), r in cs:
        out.append(f'M{f(cx - r)} {f(cy)} a{f(r)} {f(r)} 0 1 0 {f(2 * r)} 0 a{f(r)} {f(r)} 0 1 0 {f(-2 * r)} 0Z')
    return ' '.join(out)


def wing_parts(pose, side, view):
    sgn = 1 if side == 'r' else -1
    w = [view.p(tuple(a * b for a, b in zip(wing_point(x, z, pose), (1, 1, sgn)))) for x, z in WING]
    b = [view.p(tuple(a * b for a, b in zip(wing_point(x, z, pose), (1, 1, sgn)))) for x, z in BAND]
    mid = view.p(tuple(a * b for a, b in zip(wing_point(-1, WR + 2, pose), (1, 1, sgn))))
    return poly(w), poly(b), mid[2]


def draw(st):
    """The seven paths, back to front: back wing, its band, body, ruff, head, front wing, its band."""
    v = View(st)
    pose = st['pose']
    rw, rb, rd = wing_parts(pose, 'r', v)
    lw, lb, ld = wing_parts(pose, 'l', v)
    front_r = rd >= ld
    body = circles([(v.p((x, 0, 0)), r) for x, r in SPINE]) + ' ' + poly([v.p((x, 0.4, z)) for x, z in TAIL])
    ruff = circles([(v.p((x, y, 0)), r) for x, y, r in RUFF])
    head = circles([(v.p((x, y, 0)), r) for x, y, r in HEAD])
    if front_r:
        parts = [lw, lb, body, ruff, head, rw, rb]
    else:
        parts = [rw, rb, body, ruff, head, lw, lb]
    return parts, front_r


ROLES = ['bw', 'bb', 'body', 'ruff', 'head', 'fw', 'fb']

# ---------------------------------------------------------------- wing poses
GLIDE = dict(e1=6, e2=2, e3=13, sweep=6)


def flap_pose(t, bouts, flex=0.0):
    """bouts: list of (start, beats, beat_seconds, depth). Outside them, a glide with the tips flexing a little."""
    for start, beats, beat, depth in bouts:
        end = start + beats * beat
        if start <= t <= end:
            p = (t - start) / beat
            w = smooth(start, start + 0.35 * beat, t) * (1 - smooth(end - 0.35 * beat, end, t)) * depth
            sn, cs = math.sin(2 * math.pi * p), math.cos(2 * math.pi * p)
            return dict(e1=6 + w * 36 * sn, e2=2 - w * 14 * cs, e3=13 - w * 10 * sn, sweep=6 + w * 16 * max(0.0, cs)), \
                w * 1.4 * sn
    g = dict(GLIDE)
    g['e3'] += flex * math.sin(t * 2 * math.pi / 5.3)
    g['e1'] += flex * 0.5 * math.sin(t * 2 * math.pi / 8.1)
    return g, 0.0


def in_bout(t, bouts):
    return any(s - 0.05 <= t <= s + n * b + 0.05 for s, n, b, _ in bouts)


# ---------------------------------------------------------------- flights
def turn_at(p, u):
    h0, h1 = R(p['h0']), R(p['h1'])
    h = lerp(h0, h1, u)
    sign = 1 if h1 > h0 else -1
    r = p['r']
    X = p['x0'] + r * (math.sin(h) - math.sin(h0)) * sign
    Z = -r * (math.cos(h) - math.cos(h0)) * sign
    y = p['y0'] + Z * p.get('ky', .12) + p.get('climb', 0) * u
    sc = p['s0'] * (1 + Z * p.get('kz', .0018))
    return X, y, sc, Z


def chain(start, items):
    """Segments one after another, each starting where the last ended: ('line', t1, (x, y, s), opts) or
    ('turn', t1, opts)."""
    segs, t0, (x, y, sc) = [], 0, start
    for it in items:
        if it[0] == 'line':
            _, t1, b, o = it
            segs.append((t0, t1, 'line', dict(o, a=(x, y, sc), b=b)))
            x, y, sc = b
        else:
            _, t1, o = it
            o = dict(o, x0=x, y0=y, s0=sc)
            segs.append((t0, t1, 'turn', o))
            x, y, sc, _ = turn_at(o, 1)
        t0 = t1
    return segs
class Flight:
    """A condor's path: piecewise in time. seg = (t0, t1, kind, params)."""

    def __init__(self, cycle, segs, bouts, cam, scale, rock=5, rock_period=7, flex=3, delay=0, beat_samples=14):
        self.cycle, self.segs, self.bouts, self.cam, self.scale = cycle, segs, bouts, cam, scale
        self.rock, self.rock_period, self.flex, self.delay = rock, rock_period, flex, delay
        self.beat_samples = beat_samples

    def state(self, t):
        t0, t1, kind, p = self.segs[-1]
        for s in self.segs:
            if s[0] <= t <= s[1]:
                t0, t1, kind, p = s
                break
        if t > self.segs[-1][1]:
            t0, t1, kind, p = self.segs[-1]
            t = t1
        u = (t - t0) / (t1 - t0) if t1 > t0 else 0
        rock = self.rock * math.sin(2 * math.pi * t / self.rock_period)
        if kind == 'line':
            (xa, ya, sa), (xb, yb, sb) = p['a'], p['b']
            x, y, sc = lerp(xa, xb, u), lerp(ya, yb, u) + p.get('wave', 0) * math.sin(2 * math.pi * t / p.get('wave_period', 13)), lerp(sa, sb, u)
            right = xb >= xa
            heading = p.get('yaw', 24) if right else 180 - p.get('yaw', 24)
            pitch = p.get('pitch', 0)
            roll = (p.get('show', 8) + rock) * (1 if right else -1)
        elif kind == 'turn':
            # A real turn: the heading sweeps from h0 to h1 at a fixed radius; coming toward the viewer it gets
            # lower and bigger, going away higher and smaller. Banked into the turn.
            x, y, sc, z = turn_at(p, u)
            heading = lerp(p['h0'], p['h1'], u)
            pitch = 0
            sign = 1 if p['h1'] > p['h0'] else -1
            bump = smooth(0, .1, u) * (1 - smooth(.9, 1, u))
            roll = p.get('bank', 22) * sign * bump + lerp(p.get('r0', 8), p.get('r1', 8), u) + rock
        elif kind == 'ridge':
            pts = p['pts']
            xs = lerp(pts[0][0], pts[-1][0], u)
            for i in range(len(pts) - 1):
                if pts[i][0] <= xs <= pts[i + 1][0]:
                    k = (xs - pts[i][0]) / (pts[i + 1][0] - pts[i][0])
                    k = k * k * (3 - 2 * k)
                    y = lerp(pts[i][1], pts[i + 1][1], k) - p['above']
                    slope = (pts[i + 1][1] - pts[i][1]) / (pts[i + 1][0] - pts[i][0])
                    dk = 6 * k * (1 - k)
                    break
            x, sc = xs, p['s']
            heading = p.get('yaw', 24)
            pitch = -math.degrees(math.atan(slope * dk)) * .6
            roll = rock + pitch * .5
        pose, bob = flap_pose(t, self.bouts, self.flex)
        return dict(x=x, y=y + bob, s=sc * self.scale, heading=heading, pitch=pitch, roll=roll, cam=self.cam, pose=pose)

    def times(self):
        end = self.segs[-1][1]
        ts = set()
        t = 0.0
        while t <= end + 1e-9:
            ts.add(round(t, 3))
            turning = any(s[2] in ('turn', 'ridge') and s[0] <= t <= s[1] for s in self.segs)
            t += 0.4 if turning else 0.8
        for s, n, b, _ in self.bouts:
            k = 0
            while k * b / self.beat_samples <= n * b:
                ts.add(round(s + k * b / self.beat_samples, 3))
                k += 1
        for s in self.segs:
            ts.add(round(s[0], 3))
            ts.add(round(s[1], 3))
        return sorted(t for t in ts if 0 <= t <= end)


def frames(fl):
    """Sampled frames, with a doubled keyframe wherever the near wing swaps, so a slot never morphs between wings."""
    out = []
    prev = None
    for t in fl.times():
        st = fl.state(t)
        parts, front = draw(st)
        if prev is not None and front != prev[2]:
            a, b = prev[0], t
            for _ in range(18):
                m = (a + b) / 2
                if draw(fl.state(m))[1] == prev[2]:
                    a = m
                else:
                    b = m
            sa = fl.state(a)
            out.append((a, sa, draw(sa)[0]))
            sb = fl.state(b)
            out.append((b, sb, draw(sb)[0]))
        out.append((t, st, parts))
        prev = (t, st, front)
    return out


def css_for(name, fl):
    fr = frames(fl)
    end = fl.segs[-1][1]
    pct = lambda t: f'{100 * t / fl.cycle:.3f}'.rstrip('0').rstrip('.')
    lines = []
    pos = [f'@keyframes {name}-pos {{']
    for t, st, _ in fr:
        pos.append(f'{pct(t)}%{{transform:translate({f(st["x"])}px,{f(st["y"])}px) scale({st["s"]:.3f})}}')
    t, st, _ = fr[-1]
    pos.append(f'100%{{transform:translate({f(st["x"])}px,{f(st["y"])}px) scale({st["s"]:.3f})}}')
    pos.append('}')
    lines.append('\n'.join(pos))
    for i, role in enumerate(ROLES):
        k = [f'@keyframes {name}-{role} {{']
        last = None
        for j, (t, st, parts) in enumerate(fr):
            nxt = fr[j + 1][2][i] if j + 1 < len(fr) else None
            if parts[i] == last and parts[i] == nxt:
                continue
            k.append(f'{pct(t)}%{{d:path("{parts[i]}")}}')
            last = parts[i]
        k.append(f'100%{{d:path("{fr[-1][2][i]}")}}')
        k.append('}')
        lines.append('\n'.join(k))
    return '\n'.join(lines)


# ---------------------------------------------------------------- the thermal, the one that flies
SPEED = .55  # of the first version's 80 seconds: 44 seconds from one side to the other

THERMAL = Flight(1, chain((-80, 58, 1), [
    ('line', 16 * SPEED, (560, 56, 1), dict(yaw=24, show=8)),
    ('turn', 56 * SPEED, dict(h0=24, h1=744, r=105, ky=.1, kz=.0016, climb=-26, bank=22)),
    ('line', 80 * SPEED, (1700, 50, 1), dict(yaw=24, show=8)),
]), [(56 * SPEED + .4, 2, 1.7, .9)], cam=16, scale=1.05, rock=3)
THERMAL.cycle = THERMAL.segs[-1][1]

# The same flight with the wings beating the whole way, one quick deep beat a second, as when it wants to get away
# from the pointer. Only the wings are drawn again, as four more paths; while it flees they show and the gliding wings
# hide. Ten moments a beat, not fourteen, to keep the file smaller.
BEAT = 1.0
FLAPPING = Flight(THERMAL.cycle, THERMAL.segs, [(0, int(THERMAL.cycle / BEAT) + 1, BEAT, 1)], cam=16, scale=1.05,
                  rock=3, beat_samples=10)
WINGS = ['bw', 'bb', 'fw', 'fb']

STYLES = """/* The condor over the Andes at the foot of every page: "Térmica", picked from 10 proposals (decision 66).
   GENERATED by script/condor.py, which draws it in 3D and projects it; change that and run it again, not this.
   It flies only while the landscape has .is-flying, which the landscape controller sets now and then, and beats its
   wings while .is-fleeing, when the pointer comes near. The beating wings fade in over the gliding ones, and go back
   in one frame (.is-settling) at mid-beat, when the two are closest. */
.condor { display: none; }
.landscape.is-flying .condor { display: inline; animation: condor-pos DURATIONs linear both; }
ANIMATIONS
.condor path { fill: #7c8597; transition: opacity .25s; }
.landscape.is-settling .condor path { transition: none; }
.condor :is(.condor-bb, .condor-fb, .condor-bb2, .condor-fb2) { fill: #c3c9d2; }
.condor .condor-ruff { fill: #f4f4f1; }
.condor :is(.condor-bw, .condor-bb) { opacity: .92; }
.condor :is(.condor-bw2, .condor-bb2, .condor-fw2, .condor-fb2) { opacity: 0; }
.landscape.is-fleeing .condor :is(.condor-bw, .condor-bb, .condor-fw, .condor-fb) { opacity: 0; }
.landscape.is-fleeing .condor :is(.condor-bw2, .condor-bb2, .condor-fw2, .condor-fb2) { opacity: 1; }
.landscape[data-part="night"] .condor :is(.condor-bw, .condor-fw, .condor-body, .condor-head, .condor-bw2, .condor-fw2) {
  fill: #8f99b0;
}
@media (prefers-reduced-motion: reduce) { .landscape .condor { display: none; } }
"""


def main():
    d = round(THERMAL.cycle, 2)
    rules = [f'.landscape.is-flying .condor-{role} {{ animation: condor-{role} {d}s linear both; }}' for role in ROLES]
    rules += [f'.landscape.is-flying .condor-{role}2 {{ animation: condor-flap-{role} {d}s linear both; }}'
              for role in WINGS]
    head = STYLES.replace("DURATION", str(d)).replace('ANIMATIONS', '\n'.join(rules))
    flapping = [block for block in css_for('condor-flap', FLAPPING).split('\n@keyframes ')
                if block.split(' ', 1)[0] in (f'condor-flap-{role}' for role in WINGS)]
    keyframes = css_for('condor', THERMAL) + '\n' + '\n'.join('@keyframes ' + block for block in flapping)
    out = os.path.join(HERE, '..', 'app', 'assets', 'stylesheets', 'condor.css')
    with open(out, 'w') as css:
        css.write(head + keyframes + '\n')
    print(f'{os.path.relpath(out)}: a {d}s flight, gliding and with its wings beating')


if __name__ == '__main__':
    main()
