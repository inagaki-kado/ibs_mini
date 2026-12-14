#!/usr/bin/env python3
"""score.html 用の数字・英字フォント「IBC Score Heavy Italic」を作る。

板橋ベイブレード会の独自デザイン（公式の書体・ロゴをなぞったものではない）。
太い角ばった線で組み、外側の角を斜めに切り落とし、全体を 12° 傾ける。
収録: 0-9, A-Z（小文字は大文字と同じ形）, 空白 - . , : / % ! + ' #

使い方（fontTools と shapely が要る）:
    python3 -m venv /tmp/fontenv && /tmp/fontenv/bin/pip install fonttools shapely
    /tmp/fontenv/bin/python _make_hud_font.py
出力: font/IBCScore-HeavyItalic.ttf
"""
import math
import os

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from shapely import affinity
from shapely.geometry import LineString, MultiPolygon, Polygon, box
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

UPM = 1000
CAP = 700          # 文字の高さ
S = 150            # 線の太さ
C = 120            # 角の切り落とし
SLANT = 12         # 傾き（度）
M1, M2 = (CAP - S) / 2, (CAP + S) / 2   # 横棒（中）の下端・上端
TRACK = 40         # 字間（左右に 20 ずつ足す）
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'font', 'IBCScore-HeavyItalic.ttf')


class G:
    """1文字ぶんの部品を集める。x0..x1 が文字の外枠（左右の余白は 40）。"""

    def __init__(self, adv=600):
        self.adv = adv
        self.x0, self.x1 = 40, adv - 40
        self.parts, self.cuts = [], []

    # --- 部品 ---
    def r(self, x0, y0, x1, y1):
        self.parts.append(box(x0, y0, x1, y1)); return self

    def left(self, y0=0, y1=CAP):  return self.r(self.x0, y0, self.x0 + S, y1)
    def right(self, y0=0, y1=CAP): return self.r(self.x1 - S, y0, self.x1, y1)
    def top(self, x0=None, x1=None):    return self.r(self.x0 if x0 is None else x0, CAP - S, self.x1 if x1 is None else x1, CAP)
    def bottom(self, x0=None, x1=None): return self.r(self.x0 if x0 is None else x0, 0, self.x1 if x1 is None else x1, S)
    def mid(self, x0=None, x1=None):    return self.r(self.x0 if x0 is None else x0, M1, self.x1 if x1 is None else x1, M2)

    def line(self, a, b, w=S * 1.12):
        """斜めの線。太さは見た目が縦線とそろうよう少し太くし、外枠で切る。"""
        g = LineString([a, b]).buffer(w / 2, cap_style='flat', join_style='mitre')
        self.parts.append(g.intersection(box(self.x0, 0, self.x1, CAP))); return self

    # --- 角の切り落とし（外側の角だけ） ---
    def cut(self, *corners, c=C):
        for k in corners:
            x = self.x0 if 'L' in k else self.x1
            y = CAP if 'T' in k else 0
            dx = c if 'L' in k else -c
            dy = -c if 'T' in k else c
            ox = -5 if 'L' in k else 5
            oy = 5 if 'T' in k else -5
            self.cuts.append(Polygon([(x + ox, y + oy), (x + dx, y + oy), (x + ox, y + dy)]))
        return self

    def geom(self):
        g = unary_union(self.parts)
        for c in self.cuts:
            g = g.difference(c)
        return g


def glyphs():
    d = {}
    L, R = 40, 560
    # ---------- 数字（すべて同じ幅：点数がずれないように） ----------
    d['0'] = G().left().right().top().bottom().cut('TL', 'BR')
    # 0 は中に斜線（O と見分ける）
    d['0'].parts.append(LineString([(L + S - 30, S - 30), (R - S + 30, CAP - S + 30)]).buffer(30, cap_style='flat').intersection(box(L + S, S, R - S, CAP - S)))
    # 1 は左上に腕を出す（I と見分ける。I は上下に横棒）
    d['1'] = G().r(250, 0, 400, CAP).r(90, CAP - S, 250, CAP)
    d['1'].cuts.append(Polygon([(85, CAP + 5), (175, CAP + 5), (85, CAP - 85)]))
    d['2'] = G().top().right(M1, CAP).mid().left(0, M2).bottom().cut('TL', 'BR')
    d['3'] = G().top().right().mid(L + 110).bottom().cut('TL', 'BL')
    d['4'] = G().left(M1, CAP).mid().right().cut('TL')
    # 5 は上の角を四角いまま、ふくらみの右上を切る（S は4つの角を全部切る）
    d['5'] = G().top().left(M1, CAP).mid().right(0, M2).bottom().cut('BL')
    d['5'].cuts.append(Polygon([(R + 5, M2 + 5), (R - C, M2 + 5), (R + 5, M2 - C)]))
    d['6'] = G().top().left().mid().right(0, M2).bottom().cut('TL', 'BR')
    d['7'] = G().top().right().cut('TL')
    d['8'] = G().left().right().top().mid().bottom().cut('TL', 'BR')
    d['9'] = G().top().right().mid().left(M1, CAP).bottom().cut('TL', 'BR')
    # ---------- 英字 ----------
    d['A'] = G().left().right().top().mid().cut('TL')
    d['B'] = G().left().right().top().mid().bottom().cut('TR', 'BR')
    d['B'].cuts.append(Polygon([(R + 5, M1 - 60), (R - 115, M1 + 20), (R - 115, M2 - 20), (R + 5, M2 + 60)]))   # 右の中央に深い刻み（小さいサイズでも 8 と見分ける）
    d['C'] = G().left().top().bottom().cut('TL', 'BL')
    d['D'] = G().left().right().top().bottom().cut('TR', 'BR', c=160)
    d['E'] = G().left().top().mid(x1=R - 70).bottom().cut('TL', 'BL')
    d['F'] = G().left().top().mid(x1=R - 70).cut('TL')
    d['G'] = G().left().top().bottom().right(0, M2).mid(x0=330).cut('TL', 'BR')
    d['H'] = G().left().right().mid()
    gi = G(adv=400); d['I'] = gi.r(125, 0, 275, CAP).r(40, CAP - 120, 360, CAP).r(40, 0, 360, 120)
    d['J'] = G().right().bottom().left(0, M1 + 40).cut('BL')
    d['K'] = G().left().line((L + S - 20, 350), (R + 40, CAP + 40)).line((L + S + 40, 380), (R + 40, -40))
    d['L'] = G().left().bottom()
    gm = G(adv=720); d['M'] = gm.left().right().line((gm.x0 + 40, CAP), (360, 300)).line((gm.x1 - 40, CAP), (360, 300)).cut('TL', 'TR')
    d['N'] = G().left().right().line((L + 30, CAP + 30), (R - 30, -30))
    d['O'] = G().left().right().top().bottom().cut('TL', 'TR', 'BL', 'BR')
    d['P'] = G().left().top().mid().right(M1, CAP).cut('TR')
    d['Q'] = G().left().right().top().bottom().cut('TL', 'TR', 'BL').line((330, 260), (R + 60, -60))
    d['R'] = G().left().top().mid().right(M1, CAP).cut('TR').line((330, M2), (R + 30, -60))
    d['S'] = G().top().left(M1, CAP).mid().right(0, M2).bottom().cut('TL', 'TR', 'BL', 'BR')   # 角を全部切る（上が四角い 5 と見分ける）
    d['T'] = G().top().r(225, 0, 375, CAP)
    d['U'] = G().left().right().bottom().cut('BL', 'BR')
    d['V'] = G().line((L + 20, CAP + 60), (300, -40), w=S * 1.25).line((R - 20, CAP + 60), (300, -40), w=S * 1.25)
    gw = G(adv=720); d['W'] = gw.left().right().bottom().r(285, 0, 435, CAP - 160).cut('BL', 'BR')
    d['X'] = G().line((L, CAP + 60), (R, -60)).line((R, CAP + 60), (L, -60))
    d['Y'] = G().line((L, CAP + 60), (300, 300)).line((R, CAP + 60), (300, 300)).r(225, 0, 375, 340)
    d['Z'] = G().top().bottom().line((R - 20, CAP - S + 20), (L + 20, S - 20), w=S * 1.25)
    # ---------- 記号 ----------
    d['space'] = G(adv=300)
    gh = G(adv=420); d['hyphen'] = gh.mid()
    gp = G(adv=240); d['period'] = gp.r(gp.x0, 0, gp.x0 + S, S)
    gc = G(adv=240); d['comma'] = gc.r(gc.x0, 0, gc.x0 + S, S)
    gc.parts.append(Polygon([(gc.x0 + 20, 0), (gc.x0 + S, 0), (gc.x0 + 40, -130), (gc.x0 - 30, -130)]))
    gco = G(adv=240); d['colon'] = gco.r(gco.x0, 0, gco.x0 + S, S).r(gco.x0, 420, gco.x0 + S, 420 + S)
    gs = G(adv=460); gs.x1 = 420; d['slash'] = gs.line((gs.x0, -20), (gs.x1, CAP + 20))
    gpc = G(adv=720)
    d['percent'] = gpc.r(40, 470, 230, CAP).r(490, 0, 680, 230).line((140, -20), (580, CAP + 20), w=S * 0.75)
    d['percent'].cuts.append(box(80, 510, 190, CAP - 40)); d['percent'].cuts.append(box(530, 40, 640, 190))
    ge = G(adv=240); d['exclam'] = ge.r(ge.x0, 230, ge.x0 + S, CAP).r(ge.x0, 0, ge.x0 + S, S)
    gpl = G(adv=560); d['plus'] = gpl.r(gpl.x0, M1, gpl.x1, M2).r(205, 120, 355, CAP - 120)
    gq = G(adv=220); d['quotesingle'] = gq.r(gq.x0, 470, gq.x0 + 120, CAP)
    gn = G(adv=640)
    d['numbersign'] = gn.r(40, 170, 600, 290).r(40, 410, 600, 530).r(150, 40, 270, 660).r(370, 40, 490, 660)
    return d


CHARS = {'space': ' ', 'hyphen': '-', 'period': '.', 'comma': ',', 'colon': ':', 'slash': '/',
         'percent': '%', 'exclam': '!', 'plus': '+', 'quotesingle': "'", 'numbersign': '#'}


def polys(g):
    if g.is_empty:
        return []
    if isinstance(g, Polygon):
        return [g]
    if isinstance(g, MultiPolygon):
        return list(g.geoms)
    return [p for p in getattr(g, 'geoms', []) if isinstance(p, Polygon)]


def draw(geom):
    pen = TTGlyphPen(None)
    for p in polys(geom):
        p = orient(p.simplify(0.5), sign=-1.0)   # 外側は時計回り・穴は反時計回り（TrueType の決まり）
        for ring in [p.exterior, *p.interiors]:
            pts = [(round(x), round(y)) for x, y in ring.coords[:-1]]
            pts = [pt for i, pt in enumerate(pts) if pt != pts[i - 1]]
            if len(pts) < 3:
                continue
            pen.moveTo(pts[0])
            for pt in pts[1:]:
                pen.lineTo(pt)
            pen.closePath()
    return pen.glyph()


def main():
    d = glyphs()
    shear = math.tan(math.radians(SLANT))
    order = ['.notdef'] + list(d.keys())
    glyf, metrics, cmap = {}, {}, {}
    nd = G(); nd.r(60, 0, 540, CAP); nd.cuts.append(box(130, 70, 470, CAP - 70))
    for name, g in [('.notdef', nd), *d.items()]:
        geom = g.geom()
        if not geom.is_empty:
            geom = affinity.translate(affinity.skew(geom, xs=SLANT, origin=(0, 0)), xoff=TRACK / 2 - CAP * shear / 2)
        glyf[name] = draw(geom)
        xs = [x for p in polys(geom) for x, _ in p.exterior.coords]
        metrics[name] = (g.adv + TRACK, round(min(xs)) if xs else 0)
    for name in d:
        ch = CHARS.get(name, name)
        cmap[ord(ch)] = name
        if ch.isalpha():
            cmap[ord(ch.lower())] = name   # 小文字は大文字と同じ形
    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder(order)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyf)
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=900, descent=-200)
    fb.setupNameTable({
        'familyName': 'IBC Score', 'styleName': 'Heavy Italic',
        'copyright': 'Itabashi Beyblade Club. Original design.',
        'uniqueFontIdentifier': 'IBCScore-HeavyItalic', 'fullName': 'IBC Score Heavy Italic',
        'psName': 'IBCScore-HeavyItalic', 'version': 'Version 1.000',
    })
    fb.setupOS2(sTypoAscender=900, sTypoDescender=-200, sTypoLineGap=0, usWinAscent=920, usWinDescent=220,
                usWeightClass=900, fsSelection=0x01, sxHeight=CAP, sCapHeight=CAP)
    fb.setupPost(italicAngle=-SLANT)
    fb.setupHead(unitsPerEm=UPM, macStyle=0x02)
    fb.save(OUT)
    print('saved', OUT, len(d), 'glyphs')


if __name__ == '__main__':
    main()
