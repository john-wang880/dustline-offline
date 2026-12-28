"""Distinct silhouette studies of rifle families and original variants."""
from inlay import *

def ak_family():
    ak=shape()
    heavy=ak=='rpk'
    modern=ak in ('ak12','an94','q03','galil')
    special=flag('fin') or flag('core')
    drumfed=flag('drum')
    # Arched receiver cap, laminated lower housing and separate trunnion covers.
    part('机匣')
    slab([(-6.63,.57),(-5.02,7.48),(-3.7,8.03),(11.34,8.04),(16.49,7.82),(18.61,6.83),
          (18.51,1.11),(15.05,.27),(7.34,.25),(6.6,.71),(-.9,.72),(-2.01,.14)],4.16,'body',b=.26)
    box(5.87,1.07,24.02,.82,4.32,'plate',b=.13,cut=.24)
    if modern:
        slab([(-5.27,5.21),(-3.9,8.83),(17.58,8.83),(20.21,7.46),(20.21,5.26)],4.51,'plate',b=.19)
        rail(-3.6,18.91,8.88)
        panels(5.98,6.58,14.54,1.51,.13,2.26,'well',.051,.41)
        panels(9.92,6.64,6.34,1.16,.12,2.33,'steel',.041,.31)
    else:
        cx(-4.83,15.54,6.72,1.78,'body',n=24,be=.27)
        box(5.2,6.07,21.74,2.22,4.18,'body',b=.3,cut=.52)
        for x in (-2.87,3.3,10.42):cx(x,x+.33,6.7,1.872,'plate',be=.061)
        panels(10.05,5.89,10,1.27,.18,2.11,'well',.043,.48)
        panels(12.8,5.9,4.11,.86,.11,2.21,'steel',.041,.23)
    part('机匣侧件')
    panels(-3.19,3.64,3.52,3.84,.16,2.1,'plate',.053,.45)
    panels(12.28,2.55,5.17,1.38,.15,2.115,'plate',.069,.56)
    screws([(-4.23,4.58),(-3.12,2.26),(-1.18,1.77),(5.7,2.46),(15.67,4.21),(17.51,2.3),(17.5,4.85)],2.19,.251)
    cy(7.69,5.96,-3.76,-2.13,.40,'metal',16,.094)
    cy(7.69,5.96,-3.94,-3.37,.66,'steel')
    cy(-.33,4.66,2.01,2.53,.71,'steel')
    slab([(-.5,5.16),(2.4,4.75),(15.21,4.25),(16,4.88),(16.16,5.47),(1.37,5.69)],.22,'metal',2.51,.069)
    motif(4.71,3.98,9.24,2.67,2.18)
    if modern:
        butt(-4.75,4.72,'wire' if ak in ('q03','galil') else 'crane' if ak=='ak12' else 'frame',30)
    else:
        butt(-5.84,4.51,'classic',31 if not heavy else 33.2)
    grip(-.38,.92,1.04,'plain' if finish() in ('wood','walnut') else 'rib')
    guard(.09,.56,1,1.04)
    if drumfed:
        box(12.05,-1.41,7.66,4.03,3.31,'plate',b=.22,cut=.36)
        drum(12.08,-8.04,7.44,9.05,'plate','x')
    else:
        boxmag(11.74,1.13,7.49,17.63 if not heavy else 20.31,3.48,6.06 if not modern else 3.86,-1,'plate' if finish() not in ('wood','walnut') else 'metal',4,'mod' if modern else 'classic')
    part('前护木')
    tip=37.6 if not modern else (42.27 if ak=='an94' else 39.82)
    cx(15,tip+.78,5.04,1.46,'metal')
    cx(16.4,tip+.89,7.16,1.01,'metal')
    slab([(14.28,6.13),(14.14,8.91),(15.14,9.86),(19.06,9.72),(20.76,6.54),(20.79,4.46),(17.78,3.57)],4.34,'body',b=.24)
    box(16.31,9.98,6.56,.73,2.26,'metal',b=.1,cut=.15,angle=-4)
    for yy in (-.83,.83):box(13.51,10.50,1.23,1.21,.76,'metal',yy,.1,.23)
    if modern:
        box((tip+19)/2,5.06,tip-19.2,6.75,4.95,'body',b=.47,cut=.83)
        panels((tip+19)/2,5.33,tip-21.1,3.27,.21,2.45,'plate',.082,.43)
        vents(21.56,5.39,8,(tip-23)/7,.82,1.91,2.565,'well',-19)
        rail(20.32,tip-.51,8.46)
        rail(20.4,tip-.85,1.71,2.82,1.33,.51,inv=True)
    else:
        slab([(17.87,4.89),(20.66,5.22),(tip-.88,5.12),(tip,4.69),(tip-.13,2.40),(33.97,2.16),
              (31.05,1.49),(24.04,1.38),(20.23,2.22),(17.92,2.84)],4.82,'furn',b=.37)
        p=[(20.7,5.67),(20.94,7.72),(22.22,8.24),(32.52,8.24),(34.6,7.62),(35.29,5.77)]
        slab(p,4.15,'furn',b=.37)
        panels(28.11,4.83,12.74,.65,.16,2.33,'black',.051,.3)
        for j in range(3):panels(23.89+j*4.12,5.21,2.77,1.12,.22,2.27,'well',.061,.44)
        panels(27.9,2.68,11.73,.48,.148,2.39,'furn',.052,.22)
        for a in (20.04,35.22,36.95):box(a,4.99,.75,5.23,4.97,'body',b=.137,cut=.31)
    screws([(19.14,3.55),(tip-.59,4.14)],2.52,.24)
    if finish() not in NATURAL and not modern:motif(27.7,6.97,11.68,1.83,2.11)
    if finish() not in NATURAL:motif(-24,.97,11.42,3.06,2.34) if not modern else None
    part('前段')
    end=65.24 if heavy else 53.7 if ak!='an94' else 56.42
    cx(tip-.53,end+1.14,4.94,1.06 if heavy else .85,'metal')
    cx(tip,tip+3.43,7.22,.92,'metal')
    rod((tip+2.8,0,7.22),(tip+6.38,0,4.93),.95,'metal')
    cx(tip+3.18,tip+6.56,4.94,1.32,'body')
    cx(tip-1.15,end-.84,3.38,.22,'steel',n=12)
    box(end-1.77,4.89,2.63,2.78,2.67,'metal',b=.14,cut=.39)
    cx(end-4.39,end-3.76,4.94,1.01,'plate')
    sight(end-1.44,5.7,.91,4.44,'metal',ak=='type56')
    muzzle(end,4.94,5.52 if modern or heavy else 3.36,1.49 if modern else 1.21,'slot','body')
    if flag('spike'):spike(end-1.14,2.24,flag('fin') or flag('crest'),.91 if ak!='type56' else 1.05)
    if heavy:bipod(46.27,3.76,.93)
    if flag('scope'):scope(5.53,9.44,.88,'short')
    if flag('fin'):
        part('棱片装饰')
        fins(21.84,6.46,17.6,5.1,2.53)
        fins(-3.69,5.11,10.87,4.08,2.41,2)
    if flag('core'):reactor(5.15,4.22,2.68,3.92)
    if flag('crest') or finish() in ('floral','sun'):insignia(11.94,-5.19,1.87,1.48,'rose' if finish()=='floral' else 'star')

