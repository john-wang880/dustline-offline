package dust {
    public final class Fighter {
        public var postId:int=-1;
        public var id:int,name:String,body:Motor,pilot:BotPilot,post:Motor,enemy:Fighter;
        public var footsteps:Number=0;
        public var aim:FireControl=new FireControl();
        public var senses:FieldSense;
        public var hp:Number,maxHP:Number;
        public var alpha:Boolean,hero:Boolean,infected:Boolean,ascended:Boolean;
        public var active:Boolean=true,out:Boolean=false,marked:Boolean=false,starter:Boolean=false;
        public var protect:Number=0,respawn:Number=0,fall:Number=0,hit:Number=0,slow:Number=0,slowFactor:Number=1;
        public var yaw:Number=0,attack:Number=0,span:Number=0,delayed:Number=0,reload:Number=0,rest:Number=0;
        public var check:Number=0,ammo:int=30,botCode:String,cool:Number=0,skill:Number=0;
        public var equipping:Number=0,equipLength:Number=0;
        public var toxin:Number=0,vanish:Number=0,posture:Number=0,wardLength:Number=3;
        public function get guarded():Boolean {return active && infected && alpha && skill>0;}
        public var kills:int=0,down:int=0,infects:int=0,points:int=0,roundPoints:int=0;
        public var damage:int=0,roundDamage:int=0,chain:int=0;
        public var pulse:TwinPulse=new TwinPulse();
        public var dose:Number=0,injection:Number=0,decide:Number=0,returns:int=0;
        public var secured:Boolean=false,followUp:Number=0;
        public var recoverClaw:Number=0,attackYaw:Number=0,melee:Boolean=false,heavy:Boolean=false,clawed:int=0;
        // Each life, infection and hero transformation creates a new target.
        public var incarnation:uint=0,lockedLife:uint=0,locked:Fighter;
        public var lifeAge:Number=0,stunned:Number=0,wind:Number=0;
        public var method:String="",view:Object;
        public function interrupt(seconds:Number):void {
            pulse.cancel();locked=null;attack=delayed=0;
            stunned=Math.max(stunned,seconds);
            rest=Math.max(rest,seconds+.15);
            check=0;
        }
        private static const NAMES:Array=["我","高隼","沉潮","弧光","银杉","南十字","砾岩","渡鸦",
            "影刃","寒汀","火绒","青藤","极昼","弦音","疾风","北港"];
        public function Fighter(index:int,world:CollisionWorld,nav:BotNav) {
            id=index;name=NAMES[id];body=new Motor(world);post=new Motor(world);
            if (index!=0) {pilot=new BotPilot(nav,body,index);senses=new FieldSense(world);}
            view={id:id,protect:0,attack:0,dead:0,hit:0,reload:0,crouch:0};
            form(false);
        }
        public function form(mutant:Boolean,leader:Boolean=false,finalForm:Boolean=false,life:int=0):void {
            var remaining:Number=infected && mutant && alpha==leader ? cool : 0;
            pulse.reset();secured=false;followUp=0;
            dose=injection=decide=0;incarnation++;locked=null;method="";
            footsteps=lifeAge=stunned=wind=equipping=equipLength=0;heavy=false;
            active=true;out=false;
            infected=body.infected=mutant;
            alpha=body.alpha=mutant && leader;
            hero=!mutant && leader;body.meleeOnly=hero;
            ascended=body.ascended=finalForm;
            maxHP=hp=life>0 ? life : hero ? 7000 : !infected ? 100 :
                alpha ? (ascended ? 40000 : 11000) : 3000;
            protect=mutant ? 0 : 1.2;vanish=0;respawn=fall=hit=slow=toxin=attack=delayed=reload=skill=recoverClaw=0;cool=remaining;
            rest=.36;slowFactor=1;check=0;enemy=null;
            melee=false;
            aim.reset();if (pilot) {pilot.reset();senses.reset();}
        }
        public function rush(cfg:Settings):Boolean {
            if (!infected || !active || out || cool>0 || stunned>0) return false;
            if (alpha) {
                skill=wardLength=cfg.ward;cool=cfg.interval;
            } else {skill=3;cool=30;}
            return true;
        }
        public static function afterTick(left:Number,dt:Number):Number {
            var next:Number=Math.max(0,left-dt);
            return Math.abs(next-Math.round(next))<.000001 ? Math.round(next) : next;
        }
        public function tick(dt:Number):void {
            lifeAge+=dt;
            if (active && ascended && alpha) pulse.tick(dt);
            if (stunned>0) stunned-=dt;
            if (protect>0) protect-=dt;
            if (vanish>0) vanish-=dt;
            if (hit>0) hit-=dt*5.8;
            if (slow>0) slow-=dt;
            if (recoverClaw>0) recoverClaw=afterTick(recoverClaw,dt);
            if (equipping>0) equipping=afterTick(equipping,dt);
            if (toxin>0) toxin-=dt;
            if (skill>0) skill=afterTick(skill,dt);
            if (cool>0) cool=afterTick(cool,dt);
            if (attack>0) attack=Math.max(0,attack-dt);
            if (rest>0) rest-=dt;
            if (!active) settle(dt);
        }
        public function settle(dt:Number):void {
            fall=Math.min(1,fall+dt*1.48);
            body.settle(dt);
        }
        public function get stride():Number {
            if (slow<=0) return 1;
            var hold:Number=Math.min(1,slow/.076);
            var damp:Number=1-Math.max(.20,slowFactor);
            if (!body.grounded) damp*=.46;
            return 1-damp*hold*hold*(3-2*hold);
        }
        public function award(n:int):void {roundPoints+=n;points+=n;}
        public function pose(world:CollisionWorld):Object {
            var v:Object=view;
            v.x=body.x;v.y=body.y;v.z=body.z;v.yaw=yaw;
            // A bot can start planning its next route on contact. Its blade
            // must first clear the victim before its shoulders turn away.
            if (pilot && active && wind>0 && attack>0 && !infected && method!="shot") {
                var follow:Number=span-attack-wind;
                var rotate:Number=CameraRig.smooth(.105,Math.min(.32,span-wind),follow);
                v.yaw=attackYaw+rotate*Math.atan2(Math.sin(yaw-attackYaw),Math.cos(yaw-attackYaw));
            }
            v.vx=body.vx;v.vy=body.vy;v.vz=body.vz;
            v.ascended=ascended;v.skill=skill;v.vanish=vanish;
            v.infected=infected;v.alpha=alpha;v.hero=hero;v.airborne=!body.grounded;
            v.attack=attack>0 ? 1-attack/span : 0;
            v.wind=locked ? delayed : 0;v.climbing=body.climbing;v.life=incarnation;
            v.blade=melee;v.heavy=heavy;v.method=method;
            v.code=melee ? "C004" : botCode;
            v.draw=equipping>0 && equipLength>0?Math.max(.001,1-equipping/equipLength):0;
            v.contact=wind>0 && span>0 ? wind/span : infected ? .36 : .45;
            v.dead=active ? 0 : Math.max(.0001,fall);v.hit=Math.max(0,hit);
            v.reload=reload>0 && equipping<=0 && !melee && !locked ? 1-Math.min(1,reload/1.8) : 0;
            v.crouch=body.tuckRatio;v.protect=Math.max(0,protect);
            v.floorY=body.grounded ? body.y : world.ground(body.x,body.y+.02,body.z);
            return v;
        }
    }
}
