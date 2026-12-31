package dust {
    public final class Fighter {
        public var id:int,name:String,body:Motor,pilot:BotPilot,post:Motor,enemy:Fighter;
        public var hp:Number,maxHP:Number;
        public var alpha:Boolean,hero:Boolean,infected:Boolean,ascended:Boolean;
        public var active:Boolean=true,out:Boolean=false,marked:Boolean=false;
        public var protect:Number=0,respawn:Number=0,fall:Number=0,hit:Number=0,slow:Number=0,slowFactor:Number=1;
        public var yaw:Number=0,attack:Number=0,span:Number=0,delayed:Number=0,reload:Number=0,rest:Number=0;
        public var check:Number=0,ammo:int=30,botCode:String,cool:Number=0,skill:Number=0;
        public var toxin:Number=0,vanish:Number=0,posture:Number=0;
        public var kills:int=0,down:int=0,infects:int=0,points:int=0,roundPoints:int=0;
        public var damage:int=0,roundDamage:int=0,chain:int=0,streak:Number=0;
        public var credited:Number=0,creditTime:Number=-50;
        public var attackYaw:Number=0,melee:Boolean=false,heavy:Boolean=false,clawed:int=0;
        public var view:Object;
        private static const NAMES:Array=["我","高隼","沉潮","弧光","银杉","南十字","砾岩","渡鸦",
            "影刃","寒汀","火绒","青藤","极昼","弦音","疾风","北港"];
        public function Fighter(index:int,world:CollisionWorld,nav:BotNav) {
            id=index;name=NAMES[id];body=new Motor(world);post=new Motor(world);
            if (index!=0) pilot=new BotPilot(nav,body,index);
            view={id:id,protect:0,attack:0,dead:0,hit:0,reload:0,crouch:0};
            form(false);
        }
        public function form(mutant:Boolean,leader:Boolean=false,finalForm:Boolean=false,life:int=0):void {
            active=true;out=false;
            infected=body.infected=mutant;
            alpha=body.alpha=mutant && leader;
            hero=!mutant && leader;body.meleeOnly=hero;
            ascended=body.ascended=finalForm;
            maxHP=hp=life>0 ? life : hero ? 7000 : !infected ? 100 :
                alpha ? (ascended ? 40000 : 11000) : ascended ? 4880 : 4000;
            protect=1.2;vanish=0;respawn=fall=hit=slow=toxin=attack=delayed=reload=cool=skill=0;
            rest=.36;slowFactor=1;check=0;enemy=null;
            credited=0;creditTime=-50;melee=false;
            if (pilot) pilot.reset();
            if (mutant) chain=0;
        }
        public function tick(dt:Number):void {
            if (protect>0) protect-=dt;
            if (vanish>0) vanish-=dt;
            if (hit>0) hit-=dt*5.8;
            if (slow>0) slow-=dt;
            if (toxin>0) toxin-=dt;
            if (skill>0) skill-=dt;
            if (cool>0) cool-=dt;
            if (streak>0) {streak-=dt;if (streak<=0) chain=0;}
            if (attack>0) attack=Math.max(0,attack-dt);
            if (rest>0) rest-=dt;
            if (!active) fall=Math.min(1,fall+dt*1.48);
        }
        public function award(n:int):void {roundPoints+=n;points+=n;}
        public function pose(world:CollisionWorld):Object {
            var v:Object=view;
            v.x=body.x;v.y=body.y;v.z=body.z;v.yaw=yaw;
            v.vx=body.vx;v.vy=body.vy;v.vz=body.vz;
            v.ascended=ascended;v.skill=skill;v.vanish=vanish;
            v.infected=infected;v.alpha=alpha;v.hero=hero;v.airborne=!body.grounded;
            v.attack=attack>0 ? 1-attack/span : 0;
            v.blade=melee;v.heavy=heavy;v.bash=!melee && !infected && !hero && span>.5;v.code=botCode;
            v.contact=infected?(heavy?.205/.57:.145/.42):hero?.27/.73:melee?.25/.66:.45/.73;
            v.dead=active ? 0 : fall;v.hit=Math.max(0,hit);
            v.reload=reload>0 ? 1-Math.min(1,reload/1.8) : 0;
            v.crouch=body.tuckRatio;v.protect=Math.max(0,protect);
            v.floorY=body.grounded ? body.y : world.ground(body.x,body.y+.02,body.z);
            return v;
        }
    }
}
