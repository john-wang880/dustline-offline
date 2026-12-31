"""Joint-local accessories. The same pose stream drives several silhouettes."""
import numpy as np

from actors_claws import Hand, BRASS, HOT, LAVA, ONYX, PLATE, RIDGE, SCAR


def attach(mesh, bone, hand, group=0):
    raw = np.vstack(hand.vertices)
    xyz, normal, rgba = raw[:, :3], raw[:, 3:6], raw[:, 6:10]
    mask = np.zeros((len(xyz), 4))
    mask[:, 0] = 1.
    mask[:, 3] = raw[:, 11]
    weights = np.zeros((len(xyz), 2), "<f4")
    weights[:, 0] = 1.
    indices = np.asarray(hand.indices).reshape(-1, 3)
    mesh.add(xyz,normal,rgba,mask,np.full_like(weights,bone,dtype="<u4"),weights,
             indices,group)


def mutant_gear(mesh, alpha):
    """Break up the shoulder and skull outlines without changing hitboxes."""
    width = 1.27 if alpha else 1.
    for s in (-1, 1):
        arm = 9 if s < 0 else 12
        bracer = Hand(0)
        bracer.sweep([(0,-.26,0,.066*width), (0,-.29,0,.067*width),
                      (0,-.33,0,.06*width)], ONYX, 9, ridge=.086)
        bracer.sweep([(0,-.284,0,.068*width),(0,-.295,0,.068*width)], HOT, 9)
        attach(mesh,arm+1,bracer)

        # One variant retains the fractured containment plate and rivets.
        if s < 0:
            pad = Hand(0)
            pad.sweep([(s*.021,.12*width,.004,.043,.081),
                       (s*.044,.081*width,0,.113*width,.145*width),
                       (s*.056,-.009,0,.129*width,.139*width),
                       (s*.068,-.064*width,-.012,.111*width,.118*width)],
                      ONYX, 10, ridge=.086)
            pad.sweep([(s*.055,.024,0,.138*width,.15*width),
                       (s*.054,.008,0,.138*width,.147*width)], BRASS, 10)
            for z in (-.072,.031):
                pad.sweep([(s*.068,.078,z,.047),(s*.121,.125,z,.028),
                           (s*.206,.19,z+.047,.001)], PLATE, 6, axis=(0,0,1))
            attach(mesh,arm,pad,1)

        # A second variant has a crown of horns and outward-facing quills.
        crest = Hand(0)
        crest.sweep([(s*.056,.17,-.006,.052,.062), (s*.087,.218,.012,.042,.065),
                     (s*.123,.281,.029,.028,.032),
                     (s*(.139 if alpha else .165),.383 if alpha else .324,.064,.001)],
                    PLATE, 7, axis=(0,0,1), ridge=.14,
                    palette=[0x392125,0x47333C,0x9C593D,0xFFBE69])
        attach(mesh,2,crest,2)
        quills = Hand(0)
        for j in range(2):
            base = (.066+j*.084)
            quills.sweep([(s*.027,-base,0,.041*width),
                          (s*.082*width,-base+.017,.03,.025*width),
                          (s*.151*width,-base+.053,.093,.001)], SCAR, 6, axis=(0,1,0))
        attach(mesh,arm+1,quills,2)

        # The third variant has an asymmetrical jaw clamp and a neck guard.
        jaw = Hand(0)
        jaw.sweep([(s*.077,.126,-.041,.025),(s*.067,.073,-.105,.022),
                   (s*.049,.036,-.137,.019),(s*.021,.008,-.147,.006)], ONYX, 6)
        jaw.sweep([(s*.066,.085,-.126,.01), (s*.059,.046,-.147,.006)], LAVA, 5)
        attach(mesh,2,jaw,3)
        collar = Hand(0)
        collar.sweep([(s*.109,.57,-.067,.048),(s*.141,.664,-.007,.047),
                      (s*.17,.744,.081,.006)], RIDGE, 6)
        attach(mesh,1,collar,3)
    if alpha:
        # The mother is readable at range, independent of randomly worn gear.
        spine = Hand(0)
        for i in range(3):
            y = .452+i*.082
            spine.sweep([(0,y,.122,.071),(0,y+.051,.207,.052),
                         (0,y+.142,.288,.004)], PLATE, 8)
        spine.sweep([(0,.322,-.19,.011),(0,.419,-.212,.042),
                     (0,.513,-.206,.014)], HOT, 7)
        attach(mesh,1,spine)


def flare(mesh, joint, group):
    """The sampled muzzle socket collapses to one point outside a shot."""
    light = Hand(0)
    light.sweep([(0,0,0,.014),(.047,0,0,.057),(.217,0,0,.0004)],
                (0xFFCB57,0.,1.),8,axis=(0,1,0),ridge=.27,
                palette=[0xFFC25B,0xFFF4CD,0xF25708])
    for i in range(5):
        u = 2*np.pi*i/5
        dy, dz = np.sin(u), np.cos(u)
        light.sweep([(.032,0,0,.019),(.052,.036*dy,.036*dz,.021),
                     (.115,.099*dy,.099*dz,.0001)],(0xFFB721,0.,1.),4,
                    axis=(0,dz,-dy),palette=[0xFFFAE9,0xFFC55D,0xE64106])
    attach(mesh,joint,light,group)
