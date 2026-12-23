"""Ko-fi banners for the README, same design as in M-powerplay-FX, text as outlines so it looks the same everywhere.
usage: npm pack @fontsource/saira, unpack, then: python3 scripts/kofi.py package/files
needs: fonttools brotli segno; writes docs/kofi.svg and docs/kofi.cs.svg"""
import sys, os, segno
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
URL = 'https://ko-fi.com/martinfilip'; F = {}
def fonts(w):
    if w not in F: F[w] = [TTFont('%s/saira-%s-%d-normal.woff2' % (sys.argv[1], p, w)) for p in ('latin', 'latin-ext')]
    return F[w]
def text(s, x, y, size, col, w=600, right=False):
    r = []
    for c in s:
        f = next(f for f in fonts(w) if ord(c) in f.getBestCmap())
        r.append((f.getGlyphSet(), f.getBestCmap()[ord(c)], size / f['head'].unitsPerEm))
    if right: x -= sum(g[n].width * k for g, n, k in r)
    d = ''
    for g, n, k in r:
        p = SVGPathPen(g, ntos=lambda v: '%.1f' % v); g[n].draw(TransformPen(p, (k, 0, 0, -k, x, y))); d += p.getCommands(); x += g[n].width * k
    if not right: assert x < 575, (s, x)
    return '<path fill="%s" d="%s"/>' % (col, d)
def cup(x, y, s, col): return '<g transform="translate(%g %g) scale(%g)" fill="none" stroke="%s" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="9.500" width="12" height="10" rx="3" fill="%s" stroke="none"/><path d="M16 11.500h1.500a2.700 2.700 0 0 1 0 5.400H16"/><path stroke-width="1.600" d="M8 3c-1.200 1.500 1.200 2.300 0 4M12 3c-1.200 1.500 1.200 2.300 0 4"/></g>' % (x, y, s, col, col)
q = [list(r) for r in segno.make(URL, error='l', micro=False).matrix]; N = len(q); P = 4.6; X, Y = 611, 26
for name, T, L, B in (
    ('kofi.svg', 'This project runs on coffee', 'Free for everyone. If it gave you a great picture, buy me one.', 'Support Me'),
    ('kofi.cs.svg', 'Tenhle projekt běží na kafe', 'Je zadarmo pro všechny. Udělal ti radost? Kup mi jedno.', 'Podpoř mě')):
    o = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 760 167" width="760" height="167" role="img" aria-label="Support this project on Ko-fi, ko-fi.com/martinfilip"><rect width="760" height="167" rx="14" fill="#161b26"/>',
         text(T, 28, 48, 27, '#ffb21e', 700), text(L, 28, 76, 17, '#c5d2e0', 500),
         '<rect x="22" y="98" width="548" height="46" rx="8" fill="#ffb21e"/>', cup(32, 107, 1.2, '#101318'), text(B, 70, 129, 21, '#101318', 700), text('ko-fi.com/martinfilip', 534, 129, 19, '#101318', 600, True), '<path d="M546 113l8 8-8 8" fill="none" stroke="#101318" stroke-width="3"/>',
         '<rect x="%g" y="%g" width="%g" height="%g" rx="8" fill="#fff"/>' % (X - 12, Y - 12, N * P + 24, N * P + 24), '<path fill="#000" shape-rendering="crispEdges" d="%s"/>' % ''.join('M%.1f %.1fh%.1fv%.1fh-%.1fz' % (X + i * P, Y + j * P, P, P, P) for j in range(N) for i in range(N) if q[j][i]), '</svg>']
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'docs', name), 'w').write('\n'.join(o))
