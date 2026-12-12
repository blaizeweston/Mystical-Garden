"""Silhouettes for the 24 cultivated species. Growth reveals new organs, not a scaled copy."""
from math import cos, sin, pi, tau
from botany import O, Z, V, Plant, around, mix, pt, ray

BARK = ['442d22', '895031', 'c58449']
STEM = ['324328', '698536', 'c2cb5d']
LEAF = ['224037', '4c873e', 'b5d458']
TEAL = ['133946', '218987', '89e2bd']
SAGE = ['263d42', '4b8b76', 'c7e8a5']
GOLD = ['a74416', 'ffc537', 'fff4a1']
ROSE = ['6b142b', 'e43f55', 'ffa486']
ICE = ['144e79', '54bde5', 'd2ffff']
DUSK = ['291938', '673272', 'c68acc']
IVORY = ['88734e', 'e9d690', 'fff7d6']


def seed(p, palette, shape):
    # A dark split testa with a light hilum. Crest marks survive burial in soil.
    top = .12 + .012 * (shape % 4)
    lobes = 3 + shape%3
    p.lathe(Z*.068, [(-.09,.055),(-.04,.152),(.025,.16),(.105,.102),(top,.054)],
            ['39251e','975733',palette[1]], lobes*4, lobes=lobes, flute=.13, squash=.77)
    p.bead(Z*(.068+top), .056, palette[1], palette[-1], h=.044, n=8)
    for a in around(lobes, shape*.7):
        p.stem([pt(a,.153,.044),pt(a,.126,.144),pt(a,.046,top+.064)],
               [.017,.014,.006],['8f5236',palette[2]],4)
        p.leaf(Z*.03, a, .21, top*.64, .06, ['4f3024',palette[0],palette[2]],
               arch=.008, cup=.42, bend=.34)


def seed_heads():
    p = Plant()
    for a in around(3):
        tip = pt(a, .12, .15)
        p.stem([Z*-.09, tip], .022, STEM)
        p.bead(tip, .075, '905029','ffdb75',h=.13, lobes=3, n=9, flute=.2)
    return p


def sprout(p, palette, shape):
    h = .21 + .025*(shape % 5)
    neck = pt(shape, .045, h)
    p.stem([Z*-.02, -ray(shape)*.035+Z*.12, neck], .039, STEM)
    for i, a in enumerate(around(2, shape*.94)):
        p.leaf(neck, a, .255-.045*i, .04+.08*i, .115, [LEAF[0],LEAF[1],palette[-1]],
               arch=.062, roll=.25, bend=.28, spread=.52)
    p.leaf(neck, shape+.8, .089, .19, .078, palette, arch=.022, twist=.68, cup=.6)


def stalk(p, top, colors=STEM, thickness=.04, sway=.055):
    path = [V((sway*sin(t*pi*2), .04*sin(t*pi), 0)) + top*t for t in (0,.22,.46,.7,1)]
    p.stem(path, thickness, colors)
    return path


def bud(p, at, palette, size=.105):
    p.bead(at, size, palette[0], palette[1], h=size*1.48, n=10, lobes=5, flute=.075)
    p.rosette(at-Z*size, 5, size*.86, size*1.81, size*.49, [LEAF[0], LEAF[1], palette[2]],
              arch=-.02, cup=.5, steps=3)


def heart(p, at, radius, palette=GOLD, count=8):
    p.bead(at, radius, palette[0], palette[1], h=radius*.76, n=10)
    for a in around(count):
        p.bead(at+pt(a, radius*.71, radius*.55), radius*.21, palette[1], palette[2], n=5)


def thorn_bloom(p, grown, c):
    tip = Z*(.83 if grown else .49)
    cane = stalk(p, tip, ['493324','6e8029','b74a43'], .056)
    for i, a in enumerate(around(5)):
        at = cane[1+i%3]
        p.leaf(at, a, .4 if grown else .28, .1, .1, LEAF, lobes=.28, steps=7, twist=.49)
        p.thorn(at, a+1.8, .132, .106, .042, ['712330','ffd798'])
    if not grown:
        bud(p, tip, c)
        return
    p.rosette(tip-Z*.045, 7, .46, .06, .063, ['435420','893331','ea8750'], arch=-.1)
    p.rosette(tip, 9, .395, .09, .126, c, arch=.065, twist=.55, bend=.29)
    p.rosette(tip+Z*.026, 6, .24, .2, .112, c, start=.3, arch=-.038, twist=.5)
    heart(p, tip+Z*.09, .104)


def moss(p, grown, c, grave=False):
    size = .425 if grown else .28
    for i, a in enumerate(around(9 if grown else 5)):
        tuft = pt(a, size*.65, .094)
        p.bead(tuft, size*.41, '1d382b', '79935c' if grave else '93b749', h=.13)
        p.rosette(tuft+Z*.068, 5, size*.37, .105+.024*sin(i*4), .044, SAGE if grave else LEAF,
                  start=a, arch=.05, steps=3)
    for i, a in enumerate(around((6 if grave else 4) if grown else 2, .6)):
        z = (.61 if grave else .81) - .19*(i%3) + .055*sin(i*5) if grown else .38-.09*i
        at = pt(a, .085 + i*.043, z)
        p.stem([O, pt(a+.6,.135,z*.45), at], .035, SAGE if grave else STEM)
        if grave:
            # Sloped bone-white sporophyte hoods and carmine gills.
            p.lathe(at, [(-.115,.05),(-.06,.1),(.02,.109),(.18,.027)],
                    ['9c2848','7e6a62',c[1],c[-1]], 9, axis=(Z+ray(a)*.42), lobes=3, flute=.15)
        else:
            r = .153 if grown and i == 0 else .104 if grown else .073
            p.lathe(at,[(-1.35*r,.27*r),(-.52*r,.91*r),(.36*r,r),(1.07*r,.44*r),(1.3*r,.15*r)],
                    ['537326',c[1],c[2],c[1],'778a29'], 18, lobes=6, stripe=.17, flute=.115)
            p.rosette(at-Z*r, 5, r*1.14, r*.82, r*.31, LEAF, steps=3, arch=-.025)


def cap(p, grown, c, dew=False):
    for i, a in enumerate(around(3 if grown else 2, -.74)):
        size = ([.38,.225,.175] if grown else [.199,.121])[i]
        foot = pt(a, .13 if i==0 else .305 if grown else .168, 0)
        top = foot + pt(a+.86,.068,size*(1.45 if dew else 1.83))
        p.stem([foot, foot.lerp(top,.38)+pt(a+.8,.069,0), top],
               [size*.31,size*.205,size*.245], ['5e4840',c[1],'fff4ca'],8)
        if dew:
            # Upturned blue cup holding one large pearl of water.
            profile = [(-.23,.24),(.035,.72),(.4,1),(.51,.935),(.22,.58),(.115,.06)]
            colors = ['24605c', c[1], 'd6fff9', c[1], c[0]]
            p.bead(top+Z*size*.45,size*.355,'0e74aa','cdffff',h=size*.405,n=10)
            p.bead(top+pt(-1.12,size*.25,size*.71),size*.077,'99fafa','ffffff')
        else:
            profile = [(-.13,.25),(-.083,.78),(.01,1),(.135,.945),(.49,.6),(.68,.17)]
            colors = ['633357','dfbced','f0d7ff',c[1],c[0],c[1]]
            for j,b in enumerate(around(9)):
                p.bead(top+pt(b,size*.697,size*.352),size*(.065+.044*(j%2)),
                       'be83d9','ffdfeb',n=5)
                p.stem([top+pt(b,size*.89,0),top+pt(b,size*.74,-size*(.43+.17*sin(5*b)))],
                       [size*.088,.008],['d796e5','ffd4ca'],4)
        p.lathe(top, [(z*size,r*size) for z,r in profile], colors, 24, lobes=8,
                flute=.051, rim=.064, stripe=.11)
    p.rosette(Z*.04, 8,.45 if grown else .28,.096,.074,TEAL if dew else SAGE,bend=.43)


def fern(p, grown, c, ghost=False):
    # Fire spreads broad, serrated fans. Ghost fronds trail like thin fish bones.
    for i, a in enumerate(around(6 if grown else 4, .14)):
        length = (.45 + .09*cos(i*3)) * (1 if grown else .64)
        h = (.71+.16*sin(4*i)) * (1 if grown else .55)
        tip = h * (.46 if ghost else .93)
        count = 8 if grown else 5
        path = []
        for k in range(count+1):
            t = k/count
            path.append(pt(a+.34*t, length*t**1.45, tip*t+h*sin(pi*t)*(.82 if ghost else .3)))
        p.stem(path, .027, c, 5)
        for j, joint in enumerate(path[2:-1]):
            t = (j+2)/count
            for side in (-1,1):
                p.leaf(joint, a+.3+side*(1.24-.52*t), length*(.44-.24*t),
                       -.14*t if ghost else .14*(1-t)+.05, .032 if ghost else .056,
                       c, arch=.015, twist=.34*side, steps=3, spread=.7)
        p.leaf(path[-1], a+.34, .11, -.18 if ghost else .15, .037, c, steps=4)
    # A coiled fiddlehead above the feathery crown.
    z = .97 if grown else .53
    curl = [O, pt(2,.076,z*.44)]
    for i in range(14):
        t = i/13
        r = (.161-.118*t) * (1 if grown else .66)
        curl.append(V((-.06+cos(t*tau)*r,0,z+sin(t*tau)*r)))
    p.stem(curl, .041, c)
    p.bead(curl[-1], .052,c[1],c[2])


def vine(p, grown, c, kind):
    p.rosette(Z*.035, 7, .42 if grown else .3, .14, .075, SAGE if kind=='whisper' else LEAF,
              arch=.091, bend=.5, twist=.35)
    h = .95 if grown else .49
    for i, a in enumerate(around(2 if kind!='blood' else 3, .4)):
        path = []
        for j in range(14):
            t = j/13
            if kind == 'cinder':
                at = pt(a+t*5.6, .04+.19*sin(t*2.63), h*t)
            elif kind == 'blood':
                at = pt(a+.57*t,.08+.36*t,h*(.36*t+.58*sin(t*pi)))
            else:
                at = pt(a+t*3.3, .042+.32*t,h*(1.02*t+.16*sin(2.7*t)))
            path.append(at)
        p.stem(path, .061 if kind != 'whisper' else .034, c, 7, .16)
        for j in (3, 6, 9, 12):
            angle = a + j*(.4 if kind=='cinder' else .12)
            at = path[j]
            if kind == 'whisper':
                # Long pendant bracts with upturned lips.
                p.leaf(at,angle,.223,-.184,.088,c,arch=.057,bend=.87,twist=1.17,spread=.57)
            else:
                p.thorn(at,angle,.122,.132,.056,[c[0], c[2]])
                p.leaf(at,angle+2.34,.162,.094,.064,c,twist=.48,arch=.04,steps=4)
        at = path[-1]
        if kind == 'whisper':
            p.stem([at]+[at+pt(a+3.3+t*.52, .118, t*.018) for t in range(10)],.021,c)
            if grown:
                p.rosette(at,4,.133,.14,.05,c,arch=-.02)
        elif kind == 'blood':
            p.bead(at,.092 if grown else .059,'710925','fa3656',h=.13 if grown else .084)
            if grown:
                for b in around(3):
                    p.bead(at+pt(b,.08,.05),.052,'560f2b','ff7974')
        elif grown:
            p.rosette(at,5,.134,.248,.062,c,arch=-.072,twist=.63)
            p.bead(at+Z*.093,.072,'ed6017','fff18c',h=.116)


def reeds(p, grown, c, sun=False):
    # A single radiant spike versus a forked thicket, with lightning-shaped awns.
    p.rosette(O, 12 if grown else 7,.49 if grown else .31,.37 if grown else .27,.054,
              LEAF if sun else TEAL,arch=.185,bend=.52,twist=.54)
    if sun:
        stem = Z*(1.18 if grown else .63)
        p.stem([O,Z*.3,stem], .071, STEM, 8)
        count = 22 if grown else 9
        for i in range(count):
            t = i/count
            p.leaf(stem*(.25+.65*t), i*2.4, (.32-.205*t)*(1 if grown else .66),
                   .24 if grown else .133, .09*(1-.34*t), c if grown else LEAF,
                   arch=-.065, twist=.53, bend=.53, cup=.6)
        p.bead(stem,.096 if grown else .064,c[0],c[-1],h=.162 if grown else .091,n=10,lobes=5,flute=.18)
        return
    for i,a in enumerate(around(6 if grown else 3)):
        at = pt(a,.11+.042*i,(1.016-.105*(i%4))*(1 if grown else .53))
        p.stem([O,at*.44-ray(a)*.06,at], .031, ['183c42',c[0],c[1]])
        p.bead(at,.061,c[0],c[2],h=.17 if grown else .082,axis=(Z+ray(a)*.21))
        if grown:
            p.stem([at+Z*.09,at+pt(a,.082,.211),at+pt(a,.025,.211),at+pt(a,.078,.33)],
                   [.016,.012,.012,.002], [c[1],'d8fbff'], 4)


def pad(p, a, width, height, color):
    # A radial folded lily pad with an open slit and a pale, scalloped margin.
    center = pt(a,width*.79,height)
    p.stem([O,center],.027,TEAL)
    rings = []
    for i in range(15):
        angle = a-pi+.25+i*(tau-.5)/14
        edge = pt(angle,width*(.9+.06*sin(i*5)),.025*cos(i*3))
        rings.append([p.vertex(center+edge*u+Z*(u*u*.048), rgb*(1+.09*(i%2)))
                      for u,rgb in ((.05,mix(color[0],color[1],.13)),(.88,mix(color[0],color[1],.86)),(1,mix(color[1],color[2],.65)))])
        if i:
            p.bridge(rings[-2], rings[-1], False)


def water_flower(p, grown, c, tide=False):
    r = .31 if grown else .21
    for i,a in enumerate(around(4 if tide else 3)):
        pad(p,a,r,.07+i*.045,TEAL if tide else SAGE)
    at = Z*((.48 if tide else .555) if grown else .335)
    p.stem([O,at],.042,TEAL)
    if not grown:
        bud(p,at,c,.118)
        return
    if tide:
        for i in range(2):
            p.rosette(at+Z*(.04*i), 5, .5-i*.19,.144,.104, c,
                      arch=-.1+i*.16,start=.65*i,twist=.6,bend=.62)
        p.bead(at+Z*.11,.136,'1191ac','dcffff',h=.13)
        # Let the dew sit in the scoop of each curved outer petal.
        for i,a in enumerate(around(5)):
            t = .76
            reach = .5*(1+.09*sin(5*i))*t
            z = (.144+.03*cos(3*i))*t-.1*sin(pi*t)+.032
            p.bead(at+pt(a+.62*t,reach,z),.047,'399fc5','ddffff')
    else:
        for i in range(3):
            p.rosette(at+Z*(.032*i),9-i*2,.48-i*.124,.09+i*.118,.139-i*.02,
                      c, start=i*.45, arch=-.025, cup=.47, twist=.18)
        heart(p,at+Z*.095,.103)


def orchid(p, grown, c, hush=False):
    p.rosette(Z*.052, 7,.49 if grown else .31,.19,.099,SAGE if hush else LEAF,
              bend=.64,twist=.74,arch=.152)
    for i,a in enumerate((-.63, 2.6) if grown else (-.63,)):
        tip = pt(a,.186+i*.06,.917-i*.34 if grown else .49)
        stalk(p,tip, DUSK if hush else STEM, sway=.084)
        if not grown:
            bud(p,tip,c)
            continue
        r = .37-i*.123
        if hush:
            # Cowl, long lateral sepals and hanging lower lip.
            p.leaf(tip,pi/2,r*.66,.05,r*.84,c,arch=r*.67,spread=.57,roll=.07,pleat=.09,steps=8)
            for side in (-1,1):
                p.leaf(tip,pi/2+side*1.57,r*1.22,.137,r*.46,c,arch=.078,roll=-side*.46,
                       bend=-side*.47,twist=side*.7,pleat=.16)
                p.leaf(tip,pi/2+side*1.31,r*.76,.188,r*.138,['351a47','a85bac','ffd5ec'],arch=.023)
                p.leaf(tip,pi/2+side*.58,r*.67,-r*.79,r*.26,c,arch=.045,twist=side*.74)
            p.bead(tip+pt(-pi/2,.045,.026),r*.27,'350f45','d7a0ff')
            p.leaf(tip,-pi/2,r*.74,-.118,r*.32,['381441','8e45af','f9c6ff'],
                   spread=.56,notch=.049,arch=.012)
        else:
            p.rosette(tip,5,r*1.08,.075,r*.29,c,arch=.055,twist=.34,start=-pi/2)
            p.rosette(tip+Z*.024,5,r*.55,.139,r*.24,IVORY,arch=-.025,start=-.95)
            p.leaf(tip,-pi/2,r*.69,-.12,r*.29,ROSE,arch=.025,notch=.05,spread=.53)
            heart(p,tip+Z*.07,r*.22,ROSE,5)


def willow(p, grown, c):
    # A bent trunk with tiers of sweeping, pendant strings.
    trunk = [O, V((.08,.025,.27)), V((-.103,.02,.59)), V((.015,0,.94))]
    if not grown:
        trunk = [v*.62 for v in trunk]
    p.stem(trunk,[.101,.067,.052,.029],['351e30','704061','9f628d'],9, .18)
    for i,a in enumerate(around(8 if grown else 5)):
        foot = trunk[2+i%2]
        tip = foot+pt(a,.421 if grown else .235, .09)
        p.stem([foot,foot.lerp(tip,.55)+Z*.126,tip],.037,c)
        p.leaf(foot,a,.306 if grown else .204,.115,.06,c,arch=.173,twist=.4)
        drop = (.34+.18*sin(i*4)) if grown else .177
        strand = [tip+pt(a+.7,.058*sin(pi*j/5),-j*drop/5) for j in range(6)]
        p.stem(strand,.017,c,4)
        for j in range(5 if grown else 3):
            at = strand[j]
            p.leaf(at, a+(1 if j%2 else -1),.103,-.187,.053,c,arch=.018,
                   twist=.78,steps=4)
        if grown:
            p.bead(tip-Z*drop,.044,c[1],'ffd7ff',h=.069)
    p.rosette(trunk[-1],6,.24,.133,.062,DUSK,arch=.071,twist=.43)


def root(p, grown, c, kind):
    size = 1 if grown else .64
    center = Z*(.352*size)
    bark = ['35202b','723358',c[1]] if kind=='eclipse' else ['372624','755338',c[1]]
    for i, a in enumerate(around(7)):
        outer = pt(a,.49,-.013)
        path = [outer,pt(a+.16,.415,.127),pt(a-.14,.25,.206),pt(a+.12,.13,.4),Z*.345]
        p.stem([at*size for at in path], [.024,.075,.098,.094,.051], bark, 8, .22)
        if grown:
            p.stem([at+Z*h for at,h in zip(path[:4],(.008,.073,.092,.077))],
                   [.006,.024,.021,.004], [bark[1],c[-1],c[1]],5)
        if kind=='iron':
            at = path[2]*size
            p.thorn(at,a,.151*size,(.34+.1*sin(i*7))*size,.093,c)
    if kind=='iron':
        p.lathe(center, [(-.11,.16),(.054,.258),(.24,.155),(.28,.055)],c, 15, lobes=5,flute=.27)
        if grown:
            for i in range(11):
                p.leaf(center+Z*(.02*i),i*2.4,.268,.256,.094,c,arch=-.075,cup=.71)
            p.rosette(center+Z*.24,5,.148,.419,.091,SAGE,arch=-.105)
    elif kind=='eclipse':
        # Two root spurs support an annular flower, almost black inside.
        disk = center+Z*(.47*size)
        for side in (-1,1):
            p.stem([center,center+V((.27*side,0,.18))*size,disk+V((.29*side,0,0))*size],
                   [.094,.071,.029], bark)
        normal = V((0,-.64,.77)).normalized()
        p.lathe(disk,[(-.114*size,.15*size),(0,.31*size),(.065*size,.28*size),(.073*size,.212*size),(.039*size,.101*size)],
                [c[0],c[1],c[2],'411a42','1c0e27'],32,axis=normal,lobes=8,flute=.035)
        if grown:
            # Recessed pollen spiral enclosed by the lit annulus.
            for j in range(13):
                a = j*2.4
                d = V((cos(a),.77*sin(a),.64*sin(a)))
                p.bead(disk+d*(.011*j)+normal*.047, .024-j*.0009, '461332', 'a33f79', n=5)
            for a in around(14):
                d = V((cos(a),.77*sin(a),.64*sin(a)))
                p.stem([disk+d*.235,disk+d*.356+normal*.043,disk+d*(.428+.057*cos(a*7))],
                       [.056,.036,.002],c,5)
    else:
        # The upper forks form a circlet with a deliberate empty centre.
        for i,a in enumerate(around(8)):
            at = center+pt(a,.27,.49+.109*(i%2))*size
            p.stem([center+pt(a,.087,-.09),center+pt(a+.11,.233,.14)*size,
                    at-Z*.128,at],[.088,.07,.046,.009],c,7,.14)
            p.thorn(at-Z*.186,a+.95,.14,.137,.04,c)
            if grown:
                link = center+pt(a+.33,.29,.27)
                p.stem([at-Z*.14,link,center+pt(a+pi/4,.27,.36)],[.024,.041,.016],c)
                p.bead(at,.043,'bd5e32','fff197')
                p.leaf(at-Z*.23,a,.216,.223,.068,LEAF,bend=.28)
        p.rosette(center, 7,.33,.13,.082,LEAF,bend=.66,twist=.58)


def worldseed(p, grown, c):
    # A jade seed held between woody cotyledons, with a tree already germinating.
    size = 1 if grown else .65
    center = Z*(.476*size)
    for i,a in enumerate(around(6)):
        p.stem([pt(a,.44,-.018)*size,pt(a-.1,.32,.211)*size,center],
               [.022,.087,.065],BARK,8,.2)
    p.rosette(Z*.177,7,.511*size,.129,.14,LEAF,bend=.56,twist=.36)
    p.bead(center,.23*size,'649426','fff497',h=.293*size,n=20,lobes=5,flute=.063)
    for a in around(5):
        p.stem([center-Z*.2*size,center+pt(a,.245,0)*size,center+pt(a,.189,.24)*size],
               [.055,.053,.007],c,6)
    if grown:
        # Branching veins climb the exposed seed between the ribs.
        for a in around(5, pi/5):
            p.stem([center+pt(a,r,h) for r,h in ((.19,-.158),(.216,-.062),(.221,.062),(.17,.183))],
                   [.014,.018,.013,.005],['688531','fbffad'],5)
        trunk = center+Z*.531
        p.stem([center,center+V((-.081,.032,.35)),trunk],.067,BARK)
        for i,a in enumerate(around(6)):
            at = trunk+pt(a,.253,-.083+.116*(i%2))
            p.stem([trunk-Z*.14,at],.025,BARK)
            p.rosette(at,5,.178,.117,.075,c,start=a,bend=.29,arch=.07,steps=4)
        p.rosette(trunk,6,.182,.19,.07,LEAF)


def bells(p, grown, c):
    p.rosette(Z*.055,8,.39 if grown else .27,.175,.072,TEAL,arch=.131,twist=.47)
    for i, a in enumerate(around(5 if grown else 2, .38)):
        at = pt(a,.305,.971-.097*i if grown else .581-.09*i)
        p.stem([O,pt(a-.4,.081,at.z*.51),pt(a,.102,at.z-.074),pt(a,.129,at.z+.028),
                pt(a,.19,at.z+.076),pt(a,.258,at.z+.071),at+Z*.037,at],.033,SAGE)
        if not grown:
            p.bead(at-Z*.071,.071,c[0],c[2],h=.122)
            continue
        p.lathe(at, [(-.219,.08),(-.249,.166),(-.158,.112),(-.062,.119),(.026,.056)],
                ['174f75','ddffff','9ce3f9','72cdeb','467a93'],20,lobes=5,rim=.18,flute=.13,
                axis=Z-ray(a)*.34)
        pendant = at+pt(a,.101,-.291)
        p.stem([at,pendant],.014,c,5)
        p.bead(pendant,.035,'4497dd','eeffff')
        p.rosette(at,5,.131,-.093,.035,SAGE,start=a,arch=.021,steps=3)


def mint(p, grown, c):
    for i,a in enumerate([0,2.24,-1.62] if grown else [0]):
        tip = pt(a,.103 if not i else .342,.796-.149*i if grown else .424)
        p.stem([O,tip],.034,SAGE)
        for j in range(4 if grown else 3):
            for side in (0,pi):
                p.leaf(tip*(.26+.217*j),a+side+j*1.37,.283-j*.023,.07,.141-j*.016,
                       c,arch=.058,spread=.51,lobes=.21,steps=9,vein=.62,cup=.29)
        if grown:
            for j in range(3):
                p.rosette(tip+Z*(j*.071),4,.115-j*.02,.079,.05,
                          ['1b7271','c8ece7','e6feff'],start=j*.66,arch=.028,steps=3)


def poppy(p, grown, c):
    p.rosette(Z*.043,8,.414 if grown else .23,.123,.072,SAGE,lobes=.24,steps=7,arch=.09)
    for i,a in enumerate((-.95,2.21,.53) if grown else (-1.3,)):
        at = pt(a,.144 if not i else .31,.83-i*.163 if grown else .464)
        stalk(p,at,SAGE,.031,.06)
        if i==2 or not grown:
            bud(p,at,c,.091)
            continue
        r = .327-i*.096
        p.rosette(at,5,r,.121,r*.717,c,start=a,spread=.39,pleat=.23,twist=.28,
                  cup=.31,arch=-.032,notch=.061,steps=8)
        heart(p,at+Z*.044,r*.38,['230f2e','62204c','ffba61'],11)
        p.bead(at+Z*.132,.06,'753755','ffe078')


SPECIES = {
    'thorn_bloom': (thorn_bloom, ROSE),
    'lantern_moss': (moss, ['6a9226','ecd638','ffffaa']),
    'veilcap': (cap, ['63268c','b579de','f7ceff']),
    'ember_fern': (fern, ['561725','f4511c','ffd15b']),
    'cinder_vine': (vine, ['471c20','be3e16','ffac38'],'cinder'),
    'dewcap': (cap, ['154661','28b5c8','e5ffff'], True),
    'bloodbriar': (vine, ['370d24','9f0937','ff6178'],'blood'),
    'ghost_fern': (fern, ['1c4a58','72d4bb','dffffa'], True),
    'storm_reed': (reeds, ['283262','4868cc','bcf6ff']),
    'moon_lotus': (water_flower, ['69419e','b698ee','ffefff']),
    'star_orchid': (orchid, ['a84723','ed9b32','fff0a4']),
    'void_willow': (willow, ['342048','854cb6','ebaeff']),
    'sun_spire': (reeds, GOLD, True),
    'eclipse_root': (root, ['571244','b23780','ffb5ce'], 'eclipse'),
    'worldseed': (worldseed, ['415327','a6ba42','fff5af']),
    'frostbell': (bells, ICE),
    'ironroot': (root, ['2f3937','687e79','d0dbc3'], 'iron'),
    'whispervine': (vine, ['215149','75ab71','f1ffc5'], 'whisper'),
    'mirror_mint': (mint, ['0e504e','469995','dcfff0']),
    'gravemoss': (moss, ['474c42','aaa889','f7e7bc'], True),
    'tide_lily': (water_flower, ['134880','3094bd','a6fbff'], True),
    'hush_orchid': (orchid, ['30193c','844788','eea7df'], True),
    'dream_poppy': (poppy, ['731347','e86c9b','ffc9ba']),
    'crownroot': (root, ['43291a','a57439','ffe489'], 'crown'),
}


def make(key, stage):
    p = Plant()
    draw, palette, *opts = SPECIES[key]
    shape = list(SPECIES).index(key)
    if stage == 0:
        seed(p, palette, shape)
    elif stage == 1:
        if draw == cap:
            p.stem([O,Z*.19],.058,IVORY)
            p.bead(Z*.208,.132,palette[2],palette[1],h=.109, n=10,lobes=5,flute=.067)
        elif draw == moss:
            p.bead(Z*.061,.154,LEAF[0],LEAF[1],h=.084)
            p.rosette(Z*.074,7,.208,.119,.063,LEAF,arch=.074)
            p.stem([O,Z*.26],.022,STEM)
            p.bead(Z*.272,.047,palette[0],palette[1],h=.08)
        elif draw in (fern, reeds, bells):
            p.rosette(O,5,.204,.299,.048,[TEAL[0],LEAF[1],palette[-1]],arch=.059,
                      bend=.73 if draw == fern else .19,twist=.28)
            p.leaf(O,shape,.092,.375,.055,palette,bend=.95,cup=.54)
        elif draw == water_flower:
            pad(p,shape,.16,.096,TEAL)
            pad(p,shape+pi,.133,.05,SAGE)
            p.leaf(O,shape,.08,.253,.054,palette,arch=.011,cup=.75)
        elif draw in (root, willow, worldseed):
            p.lathe(O,[(-.02,.135),(.139,.102),(.228,.039)],[BARK[0],BARK[1],palette[1]],
                    12,lobes=4,flute=.29)
            p.rosette(Z*.176,4,.18,.17,.07,palette,start=shape)
        elif draw == vine:
            p.rosette(Z*.025, 4,.235,.071,.069,LEAF,arch=.063,start=shape)
            p.stem([pt(.84*t,.077,t*.048) for t in range(9)],.039,palette)
            p.leaf(pt(6.72,.077,.384),shape,.093,.081,.058,palette,twist=.45)
        else:
            sprout(p, palette, shape)
    else:
        draw(p, stage == 3, palette, *opts)
    return p
