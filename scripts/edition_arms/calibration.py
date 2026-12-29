"""Local lens corrections shared by the two 24 fps foreground formats."""
from contextlib import contextmanager

OVERRIDES={
    'D002':{'hip':[.305,1.607,.119,.264,-.544,69.],
            'aim':[.305,1.607,.119,.271,-.544,67.]},
    'D016':{'hip':[.305,1.562,.119,.264,-.544,69.],
            'aim':[.305,1.562,.119,.271,-.544,67.]},
    'C021':{'hip':[-.519,1.633,.217,.247,.646,63.],
            'aim':[-.461,1.628,.197,.258,.612,65.]},
    'C025':{'hip':[.299,1.523,.217,.231,-.513,69.],
            'aim':[.291,1.526,.214,.219,-.518,66.]},
    'C002':{'hip':[-.409,1.581,.211,.299,.619,62.],
            'aim':[-.228,1.563,.219,.399,.334,58.]},
    'B036':{'hip':[.011,1.544,.146,.613,.028,73.],
            'aim':[.011,1.544,.146,.613,.028,68.],
            'load':[.039,1.571,.087,.701,.057,68.]},
    'A125':{'hip':[.216,1.586,-.073,.268,-.339,68.],
            'aim':[.131,1.609,-.019,.279,-.268,71.]},
    'A086':{'hip':[0.,1.503879,.083,.207,0.,74.],
            'aim':[0.,1.503879,.122,.139,0.,69.],
            'load':[.019,1.493,.093,.747,.034,72.]},

    'B013':{'load':[.022,1.551,.027,.689,.021,65.]},
    'C032':{'hip':[-.415,1.742,.441,.813,.447,58.],
            'aim':[-.292,1.737,.434,.826,.269,54.],
            'load':[-.415,1.742,.441,.813,.447,58.]},
}

def profile_for(uid,base):
    return {**base,**OVERRIDES.get(uid,{})}

@contextmanager
def calibrated(front,uid):
    """Restore the in-memory defaults even if camera sampling fails."""
    original=front.PROFILES[uid]
    try:
        profile=profile_for(uid,original)
        front.PROFILES[uid]=profile
        yield profile
    finally:
        front.PROFILES[uid]=original
