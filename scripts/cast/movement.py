"""Poses and weight transfer for the second version. Durations are invariant."""
from .locomotion import Solo,lift_angle
from .perform import *

class Movement(Solo):
    def biome(self,key,t):
        a=super().biome(key,t)
        if self.kind=='wind':
            a['tilt']-=4.67*a['intensity']*(1-a['gait'])
            a['angle']-=6.11*(1-a['fall'])
            a['lean']+=9.43*(1-a['fall'])*(1-a['low'])
            a['pitch']-=2.63*(1-a['fall'])
            if key in ('dodge','hit','light','heavy','whirl','shell','serum'):
                # These clips have absolute spine keys. Restore the runner's
                # hunched preparation in the lead-in and release only.
                edge=1.-lift(t,.02,.213,.786,.98)
                a['lean']+=10.77*edge
                a['drop']+=5.17*edge
                a['pitch']-=2.81*edge
            if key=='whirl':
                speed=cos(2*t*tau)
                a['drive']=speed
                a['angle']=mix(a['angle'],a['angle']*.3-18.64*speed,a['power'])
                a['tilt']+=8.91*speed*a['power']
                a['drop']+=4.73*a['pose']-3.91*a['power']
                a['lean']+=5.44*a['power']
                a['fore']+=6.91*a['pose']
                a['pitch']-=4.17*a['power']
        if self.kind=='choir':
            a['drop']+=3.87*(1-a['fall'])*(1-a['gait'])
            a['lean']+=2.87*(1-a['fall'])
            a['angle']+=6.83*(1-a['fall'])*(1-a['gait'])
            if key=='howl':
                shock=strike(t,.305,.468,.674)
                a['shock']=shock
                a['drop']+=8.24*a['wind']+7.21*a['power']-3.76*shock
                a['lean']+=5.71*a['wind']-8.73*shock+6.31*a['power']
                a['fore']+=8.74*a['pose']
                a['pitch']+=5.72*a['power']-6.74*shock
                a['angle']+=4.67*a['power']
        if self.kind=='vine':
            a['angle']+=16.74*(1-a['gait'])*(1-a['fall'])
            a['tilt']+=4.61*(1-a['gait'])*(1-a['fall'])
            a['lean']+=11.63*(1-a['gait'])*(1-a['fall'])
            a['pitch']-=6.41*(1-a['fall'])
            if key=='snare':
                cast=strike(t,.241,.386,.512)
                kick=strike(t,.394,.496,.693)
                a['cast']=cast
                a['kick']=kick
                a['angle']-=9.81*a['pose']
                a['lean']+=3.04*cast-16.34*kick-8.71*a['power']+7.94*a['wind']
                a['fore']+=8.11*cast-6.63*kick
                a['drop']+=11.17*a['wind']+5.21*kick
                a['pitch']-=11.11*cast-17.24*kick
        if self.kind=='eclipse':
            rooted=(1-a['gait'])*(1-a['fall'])
            attack=a['power'] if key in ('beam','switch') else 0
            a['lean']+=rooted*6.9+attack*7.68
            a['tilt']+=rooted*2.64-attack*6.74
            a['drop']+=rooted*4.6+attack*5.8
            a['angle']+=rooted*5.15+attack*8.3
            a['pitch']-=rooted*3.27
        if self.kind in ('silk','orchid'):
            quiet=(1-a['fall'])*(1-a['gait'])*(1-a['low'])
            if self.kind=='silk':
                a['angle']-=quiet*18.41
                a['lean']+=quiet*6.78
                a['tilt']-=quiet*6.07
                a['drop']+=quiet*4.63
                a['pitch']+=quiet*2.76
                if key=='fade':
                    phase=lift(t,.19,.46,.64,.91)
                    a['angle']-=phase*33.82
                    a['lateral']+=phase*14.67
                    a['pitch']-=phase*8.31
                    a['fore']+=phase*7.16
                    a['drop']+=phase*6.27
                    a['lean']+=phase*6.44
            if self.kind=='orchid':
                a['angle']+=quiet*23.41
                a['lean']-=quiet*11.46
                a['tilt']+=quiet*5.91
                a['drop']-=quiet*4.11
                a['pitch']-=quiet*3.21
                if key=='gate':
                    a['angle']-=17.44*a['power']
                    a['tilt']+=6.41*a['wind']-4.94*a['power']
                    a['pitch']+=3.98*a['power']
                    a['fore']+=a['power']*8.21
                    a['lateral']+=14.37*lift(t,.294,.471,.581,.894)
                    a['lean']+=7.41*a['power']
        if self.kind=='matron':
            brace=(1-a['fall'])*(1-a['gait'])
            a['lean']+=9.88*brace
            a['tilt']-=5.31*brace
            a['drop']+=5.34*brace
            a['angle']-=11.17*brace
            if key in ('ward','shell'):
                a['fore']+=a['power']*10.74
                a['lean']+=a['power']*20.31
                a['drop']+=a['power']*9.13
                a['pitch']+=a['power']*12.64
                a['angle']-=a['pose']*11.31
        if self.kind=='iron':
            a['angle']+=6.15*(1-a['gait'])*(1-a['fall'])
            a['lean']-=3.64*(1-a['fall'])
            if key=='block':
                squat=lift(t,.54,.68,.768,.945)
                a['squat']=squat
                a['angle']+=19.41*a['pose']
                a['low']=squat*.71
                a['drop']+=-8.83*a['pose']+25.64*squat
                a['fore']+=2.91*a['pose']-6.77*squat
                a['lean']+=8.11*squat
                a['tilt']-=4.91*a['power']
                a['pitch']-=5.51*a['power']
        return a
    def footwork(self,a,s,pos,r,roll,out,toe):
        k=a['key']
        if self.kind=='eclipse':
            weight=(1-a['gait'])*(1-a['fall'])
            pos.x+=s*(4.91 if s<0 else 6.9)*weight*self.h
            pos.y-=s*4.7*weight*self.h
            out+=s*4.1*weight
        planted=(1-a['gait'])*(1-a['fall'])*(1-a['low'])
        if self.kind=='wind':
            pos.x-=s*3.31*self.h*planted
            pos.y-=s*6.17*self.h*planted
            if k=='whirl':
                # Pivot about the forefoot, with alternating ankle heights
                # and a high recovery knee. Silent endpoints match guard.
                front=.5-.5*s*a['drive']
                stride=a['power']
                swing=sin(pi*front)**1.6*stride
                desired=mix(27.04,-24.61,front)
                pos.y=mix(pos.y,desired*self.h,stride)
                pos.x+=s*2.93*swing*self.h
                r+=(mix(32.,-7.,front)*stride+14.11*swing)
                toe-=27.*(1-front)*stride
                pos.z+=(lift_angle(r)+13.86*swing)*self.sk.b.legs
                out-=s*7.77*stride
        if self.kind=='choir':
            pos.x+=s*5.13*self.h*planted
            pos.y+=s*8.17*self.h*planted
            out+=s*3.64*planted
        if self.kind=='vine':
            pos.x+=s*2.41*self.h*planted
            pos.y+=s*7.63*self.h*planted
            if k=='snare' and s<0:
                r+=10.41*a['wind']+16.63*a['cast']
                toe-=r
                pos.z+=lift_angle(r)*self.sk.b.legs
        if self.kind=='silk':
            pos.x-=s*2.48*self.h*planted
            pos.y-=s*4.9*self.h*planted
            out-=9.73*planted
            if k=='fade':
                step=lift(a['t'],.177,.358,.63,.93) if s>0 else lift(a['t'],.35,.516,.816,.972)
                pos.x+=(15.04 if s>0 else 9.27)*step*self.h
                lift_foot=4*step*(1-step)
                pos.z+=(6.81 if s>0 else 4.27)*lift_foot*self.h
                r+=21.41*lift_foot
                toe-=18.74*lift_foot
        if self.kind=='orchid':
            pos.x-=s*6.71*self.h*planted
            pos.y+=s*4.33*self.h*planted
            out+=s*5.43*planted
            if k=='gate':
                # The rear boot pushes off last and swings through on landing.
                step=lift(a['t'],.253,.44,.57,.831) if s>0 else lift(a['t'],.361,.541,.616,.917)
                pos.x+=step*(11.34 if s>0 else -13.43)*self.h
                pos.y+=step*(-6.48 if s>0 else 13.67)*self.h
                pos.z+=step*(8.76 if s>0 else 17.46)*self.h
                r+=step*(19.6 if s>0 else 38.16)
                toe-=13.4*step
        return pos,(r,roll,out),toe
    def bend(self,a,s,shoulder,pole):
        # A fixed pole can line up with the hand when it swings past the hip
        # and flip the elbow through more than 90 degrees in one frame.
        bends={'whirl':(45.,51.,-12.),'snare':(45.,20.,0.),'fade':(45.,36.,9.)}
        if a['key'] not in bends:return pole
        x,y,z=bends[a['key']]
        aim=shoulder+V((s*x,y,z))*self.reach
        return pole.lerp(aim,a['pose'])

    def stance(self,a,s,q):
        # Start every clip in its own resting guard, including both ends
        # of a throw or slash. Base gait and crouch are layered afterwards.
        guard=a['intensity'];breath=a['breath']
        front=s>0;k=self.kind
        def blend(t,*dest):
            for i,d in enumerate(dest):
                q[i]=mix(q[i],d,clamp(t))
        if k=='eclipse':
            if front:blend(guard,19.3,43+2*breath,-17.38+1.8*breath,68.,8,14,.19)
            else:blend(guard,18.6,36.7+breath,-32.3+breath,41.,-17.,8,.39)
        if k=='wind':
            if front:blend(guard,9.81,32.67+breath,-28.71+breath,44.,-7.,17.,.33)
            else:blend(guard,14.06,5.81-breath,-42.17+breath,24.,-17.,-9.,.4)
        if k=='choir':
            if front:blend(guard,15.8,31.67+breath,-27.64+breath,63.,31.,23.,.71)
            else:blend(guard,13.04,29.74-breath,-23.91+breath,73.,13.,19.,.68)
        if k=='vine':
            if front:blend(guard,18.11,23.63+breath,-38.61+breath,51.,15.,-5.,.41)
            else:blend(guard,16.47,33.91-breath,-18.41+breath,89.,-27.,19.,.29)
        if k=='silk':
            if front:blend(guard,9.81,45.17+breath,-19.47+breath,81.,-42.,14.,.21)
            else:blend(guard,21.14,8.47-breath,-27.36+breath,54.,-19.,-14.,.41)
        if k=='orchid':
            if front:blend(guard,6.41,16.61-breath,-38.4+breath,26.,-4.,7.,.42)
            else:blend(guard,13.74,34.06+breath,-7.73+breath,117.,37.,21.,.23)
        if k=='matron':
            if front:blend(guard,14.13,45.96+breath,-17.41+breath,75.,-64.,-27.,.76)
            else:blend(guard,25.4,19.77-breath,2.11+breath,119.,-71.,-47.,.75)
        if k=='iron':
            if front:blend(guard,11.,23.16+breath,-31.71+1.84*breath,61.,-17.,11,.64)
            else:blend(guard,8.21,39.23+breath,-8.01+1.41*breath,112.,19.,17.,.46)
        return q

    def gesture(self,a,s,q):
        key=a['key'];t=a['t'];front=s>0
        k=self.kind
        f=a['power'];wind=a['wind'];pulse=a['pose']
        def blend(t,*dest):
            for j,d in enumerate(dest):
                q[j]=mix(q[j],d,clamp(t))
        if k=='eclipse':
            if key in ('beam','switch'):
                if not front:
                    blend(f,3.67,60.16 if key=='beam' else 49.6,-1.6,73.2,-16.8,4.25,.53)
                else:blend(f,24.5,4.7,-27.2,53.,-13,-21,.48)
        if k=='wind':
            if key=='whirl':
                c=s*a['drive']
                blend(pulse,21.41-1.91*c,7.23+c*40.44,-21.17+16.34*c,
                      49.16+c*41.67,-26.-11.*c,-8.,.29-.11*c)
        if k=='choir':
            if key=='howl':
                blend(wind,1.61,34.86+1.51*s,-29.06+s*4.11,61.,-17.,28.,.94)
                blend(f,23.61+s*4.81,1.71-11.61*a['shock']+s*4.07,-29.61-4.37*a['shock'],
                      34.,-17.,8.,.976)
        if k=='vine':
            if key=='snare':
                blend(wind,1.81,32.61+2.71*s,-3.34-6.67*s,101.,-18.,19.,.51)
                blend(max(f,a['cast']),23.11+7.43*s,11.91+s*7.31-16.34*a['cast'],
                    -27.84-6.11*s+8.23*a['kick'],53.,-17.-12.*s,-14.,.29)
        if k=='silk':
            if key=='fade':
                if front:
                    blend(wind,11.37,34.71,-16.63,104.,-31.,27.,.36)
                    blend(f,13.71,51.46,-13.18,83.,-39.,12.,.17)
                else:
                    blend(wind,11.04,29.37,-21.03,81.,-61.,19.,.42)
                    blend(f,23.91,-29.34,-24.01,19.,13.,-17.,.36)
        if k=='orchid':
            if key=='gate':
                if front:
                    blend(wind,1.17,30.37,-12.67,111.,-43.,16.,.27)
                    blend(f,24.04,47.18,4.13,113.,-62.,-7.,.049)
                else:
                    blend(wind,2.61,24.71,-6.61,131.,41.,31.,.51)
                    blend(f,-4.14,16.98,-32.76,64.,21.,36.,.37)
        if k=='matron':
            # Keep each hook in its own cutting plane. The handedness is
            # reversed by the wrist basis, not by remapping the world axes.
            if key in ('ward','shell'):
                if front:
                    blend(wind,1.07,35.11,-16.61,73.,-43.,-2.,.86)
                    blend(f,9.61,56.61,1.46,84.,-56.,30.,.77)
                else:
                    blend(wind,21.44,17.33,-1.14,123.,-73.,-14.,.94)
                    blend(f,23.11,-2.86,16.71,135.,-77.,-33.,.86)
        if k=='iron':
            if key=='block':
                squat=a['squat']
                if not front:
                    blend(pulse,1.61,45.11,3.26,155.,43.,17.,.77)
                    blend(f,-5.74,50.78,6.33-4.83*squat,147.,39.,27.,.74)
                else:
                    blend(pulse,7.,19.11,-23.1,102.,11.,14.,.63)
                    blend(f,-5.62,28.17,-15.74-8.07*squat,93.,-18.7,12.,.69)
        return q

    def extra(self,p,a):
        super().extra(p,a)
        if self.kind=='orchid':
            t=a['t'];g=a['gait'];phase=a['phase'];breath=a['breath']
            flow=lift(t,.361,.584,.734,.942) if a['key']=='gate' else 0.
            trailing=sin(phase*tau-.64)*g
            p.turn('Crown',(.87*breath+2.14*g+2.71*flow,
                    -1.16*trailing+flow*.91,1.17*g+flow*2.51))
            for s,k in SIDES:
                p.turn('Drape'+k,(6.53*g+9.91*flow,2.81*breath+3.91*s*trailing,
                                   -s*7.31*flow+3.17*g+breath*.76))
