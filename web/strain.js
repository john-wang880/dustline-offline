/* Deterministic, headless skill demonstrations. Seconds and game units.
   Art and code are independent. The provenance sheet distinguishes observed
   timings from chosen values. There is no live game connection. */
(() => {
  'use strict';
  const max = Math.max, min = Math.min, limit = (v,a,b) => max(a,min(b,v));
  const remaining=(until,t)=>max(0,Math.round((until-t)*1000)/1000);
  const mix=(a,b,t)=>a+(b-a)*t;
  const yes=(t,until)=>t+1e-7<until;
  const round=x=>Math.round(x*1000)/1000;
  class Example {
    constructor(book,code,options={}){
      if(!book||!Object.hasOwn(book.strains,code))throw Error('请选择八种终极变异条目之一');
      this.book=book;this.r=book.rules;this.e=book.estimates;
      this.time=0;this.history=[];this.stage=0;
      this.actor=book.strains[code];this.id=code;
      this.late=code==='V008'||!!options.late;
      this.withSerum=options.withSerum!==false;
      this.crouched=!!options.crouched;this.stationary=!!options.stationary;
      this.canRevive=true;this.cureUntil=this.protection=this.fade=this.haste=0;
      this.restAt=this.r.restDelay;
      this.rayAmmo=this.id==='V008'?this.e.beamCapacity:0;this.rayAt=0;
      this.maxHP=this.healthLimit;
      this.hp=limit(Math.round(options.hp??this.maxHP),1,this.maxHP);
      this.energy=100;this.shield=false;this.ready=0;this.active=0;
      this.intangible=0;this.rebirth=0;this.slow=0;this.bound=0;
      this.shell=false;this.shellBreak=0;this.safeSince=0;
      this.serum=0;this.human=false;this.full=false;
      this.weapon='claw';this.points=0;this.swingReady=0;this.busy=0;
      this.ally={maxHP:4000,hp:options.allyHP??2360,position:options.allyAt??12};
      this.position=0;this.transfer=null;
    }
    log(kind,text,details={}){
      const item={kind,time:round(this.time),text,...details};
      this.history.push(item);
      if(this.history.length>300)this.history.shift();
      return item;
    }
    get healthLimit(){
      return Math.round((this.withSerum?this.actor.health:this.actor.baseHealth)*(this.late&&this.id!=='V008'?this.e.lateHealth:1));
    }
    get alive(){return this.hp>0&&!this.human}
    get activeNow(){return yes(this.time,this.active)}
    get phase(){return yes(this.time,this.intangible)}
    get boost(){return this.late&&this.id!=='V008'?this.e.lateAttack:1}
    get curing(){return yes(this.time,this.cureUntil)}
    get move(){
      if(this.human)return yes(this.time,this.haste)?this.e.humanSpeed:1;
      if(!this.alive||this.transfer||this.curing)return 0;
      let speed=this.late?this.e.lateWalk:1;
      if(this.id==='V001'){
        const f=limit((1-this.hp/this.maxHP)/(1-this.e.windLowFraction),0,1);
        speed*=this.activeNow?mix(this.r.windFull,this.r.windLowActive,f):mix(1,this.r.windLow,f);
      }
      if(this.id==='V005'&&this.shield)speed*=this.e.shieldSpeed;
      if(this.id==='V006'&&this.phase)speed*=this.e.gateSpeed;
      if(this.id==='V007'&&this.activeNow)speed*=this.e.wardSpeed;
      return round(speed);
    }
    get visibility(){
      if(this.human)return yes(this.time,this.fade)?this.r.ghostOpacity:1;
      return this.alive&&(this.id==='V004'&&this.activeNow||yes(this.time,this.rebirth))?this.r.ghostOpacity:1;
    }
    get numeric(){
      return {health:this.hp,max:this.maxHP,speed:this.move,jump:this.late?this.e.lateJump:1,
        vision:this.visibility,light:Math.round(this.actor.light*this.boost),
        heavy:Math.round(this.actor.heavy*this.boost),energy:round(this.energy),
        cooldown:remaining(this.ready,this.time),status:remaining(this.active,this.time),
        phase:remaining(this.intangible,this.time),revive:remaining(this.rebirth,this.time),
        slow:remaining(this.slow,this.time),disarm:remaining(this.bound,this.time),
        serum:remaining(this.serum,this.time),immune:this.shell,ward:this.shield,
        collision:!this.phase,allyHP:this.ally.hp,weapon:this.weapon,points:this.points,
        late:this.late,position:this.position,human:this.human,restocked:this.full,
        withSerum:this.withSerum,crouched:this.crouched,stationary:this.stationary,canRevive:this.canRevive,
        curing:remaining(this.cureUntil,this.time),protection:remaining(this.protection,this.time),
        fade:remaining(this.fade,this.time),haste:remaining(this.haste,this.time),
        restIn:this.stationary&&this.alive&&this.hp<this.maxHP?remaining(this.restAt,this.time):0,
        rayAmmo:this.rayAmmo,rayIn:remaining(this.rayAt,this.time),
        targetSpeed:yes(this.time,this.slow)?this.e.howlSpeed:1};
    }
    finalStage(seconds=this.r.ultimateAt){
      if(!Number.isFinite(seconds)||seconds<0||seconds>this.r.ultimateAt||this.late||!this.alive)return false;
      const ratio=this.hp/this.maxHP;
      if(this.curing||yes(this.time,this.serum))this.log('expiry','进入终极时刻，解药失效');
      this.cureUntil=this.serum=0;
      this.late=true;this.maxHP=this.healthLimit;
      this.hp=max(1,Math.round(this.maxHP*ratio));
      this.safeSince=this.time;
      this.log('late','进入终极时刻，末段倍率为试算值');
      return true;
    }
    evolve(){
      if(!this.alive||this.id!=='V007'||!this.late)return false;
      this.actor=this.book.strains.V008;this.id=this.actor.id;
      this.hp=this.maxHP=this.healthLimit;this.weapon='claw';
      this.active=this.ready=this.serum=this.swingReady=0;this.shield=false;
      this.rayAmmo=this.e.beamCapacity;this.rayAt=0;
      this.log('evolve','进化为终极母体');
      return true;
    }
    arm(button){
      if(!this.alive||this.id!=='V008'||![2,3].includes(button))return false;
      this.weapon=button===2?'beam':'claw';
      this.log('switch',button===2?'切换死亡射线':'切回近战');
      return true;
    }
    revive(){
      if(this.alive||this.human||!this.canRevive)return false;
      this.hp=this.maxHP;this.active=this.intangible=this.ready=this.swingReady=0;
      this.rebirth=this.time+this.r.respawnHidden;
      this.energy=100;this.safeSince=this.time;this.shell=false;
      this.restAt=this.time+this.r.restDelay;
      if(this.id==='V008'){this.rayAmmo=this.e.beamCapacity;this.rayAt=0}
      this.log('revive','重生隐身 '+this.r.respawnHidden+' 秒');
      return true;
    }
    infect(){
      if(!this.alive)return false;
      if(!this.late&&!this.curing&&this.id!=='V007'&&this.id!=='V008'){
        this.serum=this.time+this.r.serum;
        this.log('serum','解药可用时间刷新至 '+this.r.serum+' 秒');
      }
      return true;
    }
    recover(){
      if(!this.alive||this.late||this.curing||this.transfer||!yes(this.time,this.serum))return false;
      this.serum=0;this.cureUntil=this.time+this.r.antidoteTime;
      this.log('cure','开始使用解药 · '+this.r.antidoteTime+' 秒');
      return true;
    }
    _complete(){
      this.human=this.full=true;this.shield=this.shell=false;
      this.active=this.intangible=this.rebirth=this.shellBreak=this.cureUntil=this.serum=0;this.transfer=null;
      this.protection=this.time+this.e.humanGrace;
      this.fade=this.time+this.e.humanFade;this.haste=this.time+this.e.humanBoost;
      this.log('recover','变回人类，武器和弹药恢复到初始状态');
    }
    rest(value=true){
      if(!this.alive)return false;
      if(this.stationary!==!!value){
        this.stationary=!!value;
        this.restAt=this.time+this.r.restDelay;
        this.log('rest',this.stationary?'停止移动，准备恢复':'移动，中断恢复');
      }
      return true;
    }
    heal(value){
      if(!this.alive)return 0;
      let old=this.hp;this.hp=limit(this.hp+max(0,value),0,this.maxHP);
      return this.hp-old;
    }
    use(o={}){
      if(!this.alive||this.transfer||this.curing||yes(this.time,this.ready))return false;
      const a=this.actor,k=a.ability;
      if(k==='beam')return this.arm(this.weapon==='beam'?3:2);
      if(k==='gate'){
        const ally=o.ally??this.ally;
        if(!ally||!Number.isFinite(ally.hp)||!Number.isFinite(ally.maxHP)||ally.hp<=0||
          ally.hp>ally.maxHP||!Number.isFinite(ally.position)||o.aimed===false)return false;
        this.transfer={at:this.time+this.e.gateWindup,to:ally};
        this.ready=this.time+a.cooldown;
        this.log('gate','已锁定队友，准备传送');
        return true;
      }
      if(k==='block'){
        if(!this.shield&&this.energy<=.00001)return false;
        this.shield=!this.shield;
        this.log('block',this.shield?'正面盾展开':'正面盾收起');
        return true;
      }
      this.ready=this.time+(a.cooldown||0);
      if(k==='howl'){
        const hit=(o.distance??0)<=this.r.howlRadius;
        if(hit){this.slow=this.time+a.seconds;this.points+=this.r.howlScore}
        this.log(k,hit?'范围内减速 '+a.seconds+' 秒':'目标在咆哮范围外',{hit});
      }else if(k==='snare'){
        const hit=o.hit!==false&&!o.wall;
        const damage=hit&&o.hero?this.r.snareHero:0;
        if(hit&&!o.hero){this.bound=this.time+a.seconds;this.points+=this.r.snareScore}
        this.log(k,!hit?'缠绕弹未命中':damage?'英雄 −'+damage:'主副武器封锁 '+a.seconds+' 秒',{hit,damage});
      }else{
        const len=a.seconds||this.e.wardSeconds;
        this.active=this.time+len;
        this.log(k,a.caption+' '+len+' 秒');
      }
      return true;
    }
    strike(o={}){
      if(!this.alive||this.transfer||this.curing||yes(this.time,this.swingReady))return false;
      const ray=this.weapon==='beam',strong=!!o.heavy;
      if(ray){
        if(!this.rayAmmo)return false;
        this.rayAmmo--;
        if(!this.rayAt)this.rayAt=this.time+this.e.beamRefill;
      }
      const reach=this.e.clawReach*((this.id==='V006'&&strong)?1.16:1);
      const hit=!o.wall&&o.hit!==false&&(ray||(o.distance??1)<=(strong?reach:reach*.89));
      this.swingReady=this.time+(ray?this.e.beamWait:strong?this.e.heavyWait:this.e.lightWait);
      const damage=hit&&o.hero?(ray?this.e.beamHero:Math.round(this.actor[strong?'heavy':'light']*this.boost)):0;
      const infection=hit&&!o.hero;
      const label=ray?'死亡射线':strong?'重击':'轻击';
      const result=this.log(ray?'beam':strong?'heavy':'light',
        label+(!hit?o.wall?'被掩体挡住':'未命中':infection?'感染普通目标':' · 英雄 −'+damage),
        {damage,hit,infection});
      if(infection)this.infect();
      return result;
    }
    ratio(type='bullet',facing='front',part=0){
      if(this.id==='V007'&&this.activeNow)return this.r.wardRatio;
      if(this.shield&&facing==='front'){
        if(part===2&&!this.crouched)return 1;
        if(type==='sniper')return this.r.shieldSniper;
        if(type==='flame')return this.r.shieldFlame;
        if(type==='bolt')return part===1?this.r.shieldBoltHead:this.r.shieldBoltBody;
        if(type==='frost')return part===1?this.r.shieldFrostHead:this.r.shieldFrostChest;
        if(type==='heroSword')return 0;
        if(type==='heroBomb')return this.r.shieldHeroBomb;
        if(type==='knife')return this.e.shieldKnife;
        if(type==='bullet')return this.r.shieldRatio;
      }
      return 1;
    }
    hurt(n,o={}){
      if(!this.alive||!Number.isFinite(n)||n<0)return false;
      const scale=this.ratio(o.type,o.facing,o.part),blocked=scale<1;
      const loss=Math.round(n*scale);
      const immune=this.shell;
      if(loss>0){
        this.hp=max(0,this.hp-loss);
        this.safeSince=this.time;this.restAt=this.time+this.r.restDelay;
        // A second hit during the grace period does not extend it.
        if(this.shell&&!this.shellBreak)this.shellBreak=this.time+this.r.shellLinger;
      }
      if(!this.hp){
        this.transfer=null;this.shell=false;this.shellBreak=this.cureUntil=this.rayAt=0;
        this.canRevive=o.type!=='knife'&&o.type!=='heroSword';
        this.shield=false;this.serum=this.active=this.rebirth=this.intangible=0;
      }
      return this.log('hit',(blocked?'格挡 · ':'')+'−'+loss+(immune?' · 免击退':'')+(!this.hp?' · 倒下':''),
        {loss,blocked,immune,scale});
    }
    advance(dt){
      if(!Number.isFinite(dt)||dt<0||dt>3600)throw Error('时长超出范围');
      const finish=this.time+dt;
      while(yes(this.time,finish)){
        const t=this.time;
        let next=finish;
        if(this.transfer)next=min(next,this.transfer.at);
        if(this.cureUntil)next=min(next,this.cureUntil);
        if(this.rayAt)next=min(next,this.rayAt);
        if(this.stationary&&this.alive&&this.hp<this.maxHP)next=min(next,this.restAt);
        if(this.shield)next=min(next,t+this.energy/this.e.shieldDrain);
        if(this.shellBreak)next=min(next,this.shellBreak);
        if(this.alive&&this.late&&!this.shell)next=min(next,this.safeSince+this.r.shellWait);
        next=max(t,next);
        this.time=next;
        if(this.alive&&this.id==='V005'){
          const speed=this.shield?-this.e.shieldDrain:this.e.shieldRefill;
          this.energy=limit(this.energy+speed*(next-t),0,100);
          if(this.energy<1e-6&&this.shield){this.energy=0;this.shield=false;this.log('energy','能量耗尽，护盾收起')}
        }
        if(this.cureUntil&&!yes(next,this.cureUntil))this._complete();
        if(this.rayAt&&!yes(next,this.rayAt)){
          this.rayAmmo=min(this.rayAmmo+1,this.e.beamCapacity);
          this.rayAt=this.rayAmmo<this.e.beamCapacity?next+this.e.beamRefill:0;
        }
        if(this.transfer&&!yes(next,this.transfer.at)){
          const ally=this.transfer.to;this.transfer=null;
          if(ally.hp>0){
            this.position=ally.position;this.restAt=next+this.r.restDelay;
            const a=this.heal(this.r.heal),b=min(this.r.heal,ally.maxHP-ally.hp);
            ally.hp+=b;this.intangible=this.active=next+this.e.gateDuration;
            this.log('phase','传送完成 · 自身 +'+a+' / 队友 +'+b,{self:a,other:b});
          }else this.log('cancel','队友已倒下，传送取消');
        }
        if(this.stationary&&this.alive&&this.hp<this.maxHP&&!yes(next,this.restAt)){
          const gain=this.heal(max(1,Math.round(this.maxHP*this.e.restFraction)));
          this.restAt=next+1;
          this.log('regen','静止恢复 +'+gain,{gain});
        }
        if(this.shellBreak&&!yes(next,this.shellBreak)){
          this.shell=false;this.shellBreak=0;this.log('break','能量外壳消失');
        }
        if(this.alive&&this.late&&!this.shell&&!yes(next,this.safeSince+this.r.shellWait)){
          this.shell=true;this.log('shell','能量外壳就绪，免击退');
        }
      }
      this.time=finish;
      return this;
    }
  }
  globalThis.ArchiveStrain={Example};
})();
