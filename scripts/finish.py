"""Generate the tileable material maps for Archive 16's optional close-up renderer.

No source images. Filtered periodic noise, sawn rings, stitches and small marks.
Length scale in metres, heights in millimetres. Base colour is an sRGB multiplier.
"""
import argparse,sys,json
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates,gaussian_filter
from PIL import Image
from ledger import ROOT

OUT=ROOT/'integration/dustline/finish'

class Tile:
    def __init__(self,n,seed=53172):
        self.n=n
        self.rng=np.random.default_rng(seed)
        self.y,self.x=np.mgrid[0:n,0:n]/n
        self.shape=(n,n)
    def noise(self,kx,ky):
        # Periodic, anisotropic signal with smoothly filtered derivatives.
        field=self.rng.standard_normal((ky,kx))
        a=map_coordinates(field,[self.y*ky,self.x*kx],order=3,mode='grid-wrap')
        return (a-a.mean())/a.std()
    def fbm(self,periods,falloff=.56):
        signal=sum(self.noise(x,y)*falloff**i for i,(x,y) in enumerate(periods))
        return signal/signal.std()
    @staticmethod
    def clamp(a):
        return np.clip(a,0.,1.)
    def polish(self,amount):
        a=self.rng.standard_normal(self.shape)
        for _ in range(amount):
            cx,cy=self.rng.integers(self.n,size=2)
            theta=self.rng.uniform(-np.pi/2,np.pi/2) if self.rng.random()>.46 else self.rng.normal()*.082
            span=self.rng.uniform(2.,.067*self.n)
            v=np.arange(-span,span,.35)
            t=np.cos(v/span*np.pi/2)
            m=np.rint(cx+v*np.cos(theta)).astype(int)%self.n
            n=np.rint(cy+v*np.sin(theta)+np.sin(v/span*1.23)*self.rng.normal()*.58).astype(int)%self.n
            a[n,m]+=t*self.rng.uniform(.8,4.)
        return np.maximum(gaussian_filter(a,.57,mode='wrap')-.41,0.)
    def metal(self):
        field=self.fbm([(5,5),(12,10),(23,23),(69,43),(128,128)])
        marks=self.polish(129)
        wash=self.clamp(self.noise(9,6)*.31-.21)
        roll=self.fbm([(16,144),(41,288),(96,390)])
        pitting=self.clamp((self.noise(238,238)-1.86)*1.71)
        tone=.843+.019*field+.019*roll+.068*marks-.095*pitting-.059*wash
        color=np.stack((tone+.019*wash,tone+.004*wash,tone-.011*wash),-1)
        height=.014*field+.007*roll-.037*marks-.053*pitting
        rough=.85+wash*.16+roll*.038-.12*marks+.083*pitting+.024*field
        return color,height,rough,.183
    def wood(self):
        x=self.x;y=self.y;w=np.pi*2
        knot=np.zeros_like(x);tone=np.zeros_like(x)
        for u,v,s in [(.354,.285,.057),(.835,.719,.069),(.088,.911,.031),(.618,.053,.028)]:
            vx=np.sin(np.pi*(x-u))/np.pi;vy=np.sin(np.pi*(y-v))/np.pi
            r=(vx/s*.472)**2+(vy/s*1.39)**2
            drift=np.sin(w*(y-v))/(2*np.pi)
            knot+=drift*np.exp(-r)*1.79
            tone+=.2*np.exp(-r*6.9)+.038*np.sin(np.sqrt(r)*17)*np.exp(-r*1.5)
        low=self.fbm([(4,6),(5,13),(7,19),(18,36)],.52)
        warp=y+.0129*low+.0045*np.sin(w*(3*x+6*y))+.0016*self.noise(14,34)+knot
        warp+=.00054*self.noise(113,95)
        rings=.5+.5*np.sin(w*(27*warp+.168*np.sin(w*(3*x+13*y))+.07*low))
        stripes=self.fbm([(11,122),(33,231),(73,306)],.68)
        stripe=map_coordinates(stripes,[warp*self.n,x*self.n],order=1,mode='grid-wrap')
        cells=self.clamp((stripe-1.4)*.72)
        cut=self.polish(42)
        pin=self.rng.random(self.shape)
        torch=(.84-.226*rings**3.1+.052*stripe-.101*cells+.035*low-.037*pin-tone+.04*cut)
        rgb=np.stack([torch+.055,torch*.974,torch*.843],-1)
        return rgb,.051*stripe-.082*cells-.034*rings+.012*pin-.015*cut,.784+.146*rings-.06*stripe+.057*low,.293
    def cloth(self):
        x=self.x;y=self.y;w=np.pi*2
        plain=.54*self.noise(11,11)+.46*self.noise(35,35)
        fuzz=self.rng.standard_normal(self.shape)
        a=82*x+2*y+.088*self.noise(5,5)
        b=78*y-2*x+.064*self.noise(8,8)
        ca=np.cos(a*w);cb=np.cos(b*w)
        over=.5+.5*np.tanh(3.6*np.sin((a+.32)*np.pi)*np.sin((b+.22)*np.pi))
        cord=(ca*over+cb*(1-over))*.74+.26*(ca+cb)
        crease=np.maximum(np.cos(w*(10*x+2*y))**46,np.cos(w*(10*y-2*x))**46)
        light=.811+.078*cord+.046*plain+.033*fuzz+.064*crease
        return light,.075*cord+.012*fuzz+.037*crease,.949+.046*plain-.033*cord,.124
    def rubber(self):
        w=2*np.pi
        x=self.x;y=self.y
        dot=self.noise(92,92)
        grit=self.noise(237,237)
        field=self.noise(5,7)
        a=np.sin(w*34*(x+y));b=np.cos(w*34*(x-y))
        grooves=np.maximum(self.clamp((a-.56)*2.4),self.clamp((b-.56)*2.4))
        shade=.836+.032*field+.029*dot+.021*grit-.108*grooves
        return shade,.025*dot+.008*grit-.052*grooves,.891+.028*field+.039*grit+.068*grooves,.154

def produce(dest,n=512):
    dest.mkdir(parents=True,exist_ok=True)
    spec={}
    for i,key in enumerate(('wood','metal','cloth','rubber')):
        tile=Tile(n,70216+i*7)
        diffuse,bump,rough,width=getattr(tile,key)()
        def slope(axis):
            return (np.roll(bump,-1,axis=axis)-np.roll(bump,1,axis=axis))*(n*.0005/width)
        vec=np.stack([-slope(1),slope(0),np.ones_like(bump)],-1)
        normal=.5+.5*vec/np.linalg.norm(vec,axis=2,keepdims=True)
        for channel,image in [('color',diffuse),('normal',normal),('rough',rough)]:
            path=dest/(key+'-'+channel+'.png')
            pixels=np.rint(np.clip(image,0,1)*255).astype(np.uint8)
            assert pixels.std()>2 and np.isfinite(image).all()
            Image.fromarray(pixels).save(path)
            with Image.open(path) as im:
                assert np.array_equal(np.asarray(im),pixels)
        spec[key]={'width_m':width,'resolution':n}
        print('TILE',key,n,'x',n,'pitch',width,'m',flush=True)
    (dest/'tiles.json').write_text(json.dumps(spec,indent=2)+'\n')

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,default=OUT)
    p.add_argument('--size',type=int,default=512)
    a=p.parse_args()
    produce(a.out,a.size)
