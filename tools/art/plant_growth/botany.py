"""Small Blender modelling vocabulary. Local Z up. Dimensions in metres.
Colours are sRGB art swatches, converted to linear COLOR_0 on export.
"""
from functools import lru_cache
from math import cos, sin, tau, pi
from mathutils import Vector as V

Z = V((0, 0, 1))
O = V((0, 0, 0))


def ray(a):
    return V((cos(a), sin(a), 0))


def pt(a, radius, z):
    return ray(a) * radius + Z * z


@lru_cache(None)
def swatch(code):
    return V(tuple(i / 255 for i in bytes.fromhex(code.lstrip('#'))))


def rgb(c):
    return swatch(c) if isinstance(c, str) else c


def mix(c, end, t):
    return rgb(c).lerp(rgb(end), t)


def ramp(stops, t):
    p = max(0, min(1, t)) * (len(stops) - 1)
    i = min(int(p), len(stops) - 2)
    return mix(stops[i], stops[i + 1], p - i)


def around(n, start=0):
    return (start + i * tau / n for i in range(n))


class Plant:
    def __init__(self):
        self.points, self.faces, self.colors = [], [], []

    def vertex(self, point, color):
        self.points.append(tuple(point))
        # Gently lift the low values on shaded, overlapping whorls.
        self.colors.append(tuple(.084 + .873*max(0, min(1, f)) for f in rgb(color)) + (1,))
        return len(self.points) - 1

    def bridge(self, a, b, closed=True):
        for i in range(len(a) if closed else len(a) - 1):
            j = (i + 1) % len(a)
            self.faces.append((a[i], a[j], b[j], b[i]))

    def stem(self, path, radius, color, n=6, flutes=0):
        """Parallel transport a taper along bent, hanging or climbing stems."""
        last = None
        u = None
        for k, p in enumerate(path):
            tangent = (path[min(k + 1, len(path)-1)] - path[max(0, k-1)]).normalized()
            if u is None or abs(tangent.dot(u)) > .995:
                u = tangent.orthogonal().normalized()
            v = tangent.cross(u).normalized()
            u = v.cross(tangent)
            t = k / (len(path) - 1)
            width = radius[k] if isinstance(radius, list) else radius * (1 - .52 * t)
            col = ramp(color, t)
            ring = [self.vertex(p + (u*cos(a)+v*sin(a))*width*(1+flutes*cos(3*a+k*.46)),
                                col * (.92 + .09*cos(a*3+k*.46))) for a in around(n)]
            if last:
                self.bridge(last, ring)
            else:
                self.faces.append(tuple(reversed(ring)))
            last = ring
        self.faces.append(tuple(ring))

    def lathe(self, pos, profile, colors, n=10, *, axis=Z, lobes=0, flute=0,
              rim=0, squash=1, phase=0, stripe=.05):
        """A hand-shaped vertical section, optionally with fluted, scalloped edges."""
        axis = axis.normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        last = None
        for i, (z, radius) in enumerate(profile):
            t = i / (len(profile)-1)
            row = []
            for a in around(n, phase):
                f = cos(a*lobes)
                d = (u*cos(a) + v*sin(a)*squash)*radius*(1+flute*f)
                tint = ramp(colors, t) * (1 + stripe*f if lobes else 1)
                row.append(self.vertex(pos + d + axis*(z+rim*radius*f), tint))
            if last:
                self.bridge(last, row)
            else:
                self.faces.append(tuple(reversed(row)))
            last = row
        self.faces.append(tuple(row))

    def bead(self, pos, r, base, tip, *, h=None, n=7, axis=Z, **kw):
        h = h or r
        self.lathe(pos, [(-.93*h,.32*r),(-.48*h,.88*r),(.27*h,r),(.75*h,.7*r),(.98*h,.23*r)],
                   [base, tip], n, axis=axis, **kw)

    def leaf(self, pos, angle, reach, rise, width, palette, *, arch=.06,
             twist=0, bend=0, spread=.78, cup=.22, steps=5, pleat=0,
             vein=.23, lobes=0, notch=0, roll=0):
        """Folded, narrow-keeled blade or petal with a coloured rib and curled lip."""
        last = None
        for k in range(steps + 1):
            t = k/steps
            a = angle + bend*t
            bulge = sin(pi*t)
            size = width*(.045 + .955 * bulge**spread) * (1-lobes*(k%2))
            turn = roll + twist*t
            tangent = ray(a+pi/2)*cos(turn) + Z*sin(turn)
            center = pos + pt(a, reach*t, rise*t + arch*bulge)
            col = ramp(palette, t)
            row = []
            for j in (-1, -.14, 0, .14, 1):
                edge = abs(j)
                curl = cup*edge**2 + .07*(j == 0) + pleat*sin(11*t+2*j)*edge
                p = center + tangent*(j*size) + Z*(curl*size)
                p -= ray(a)*(notch*(1-edge)*t**5)
                tint = mix(col, palette[-1], vein*(1-t*.5)) if not j else col*(.84 + .21*edge)
                row.append(self.vertex(p, tint))
            if last:
                # Span first then length points down; reverse for upper face.
                self.bridge(row, last, False)
            last = row

    def rosette(self, pos, count, reach, rise, width, palette, *, start=0, **kw):
        for i, a in enumerate(around(count, start)):
            self.leaf(pos, a, reach*(1+.09*sin(5*i)), rise + .06*reach*cos(3*i),
                      width*(1+.11*sin(3*i)), palette, **kw)

    def thorn(self, pos, angle, r, dz, size, color):
        self.stem([pos, pos+pt(angle,r*.6,dz*.25), pos+pt(angle,r,dz)],
                  [size, size*.54, .002], color, 5)
