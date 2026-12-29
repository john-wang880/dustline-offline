"""Local lens corrections shared by the two 24 fps foreground formats."""
from contextlib import contextmanager

OVERRIDES={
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
