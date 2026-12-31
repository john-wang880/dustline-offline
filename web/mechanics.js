/* Offline game-stat demonstration, no external game data or scripts.
   Times are seconds, distances are relative target bands and score units
   follow the public catalogue. The derived relationships are estimates. */
(() => {
  'use strict';
  const clamp=(a,lo,hi)=>Math.max(lo,Math.min(hi,a));
  const ok=(n,until)=>n+1e-7>=until;
  const near=(a,b)=>Math.abs(a-b)<1e-7;
  const round=n=>Math.round(n*1000)/1000;
  const select=(o,k,d)=>Object.hasOwn(o,k)?o[k]:d;
  const mods={match:100,bio:2000,challenge:1300,mech:1950,head:100,chicken:100};
  const names={A097:'觉醒',A113:'龙威',A118:'狂热',A120:'能量风暴',A121:'暴怒',C035:'烈风'};
  const keyOf=n=>'H'+String(n).padStart(3,'0');
  const energyFor=(id,mode)=>{
    if (['bio','challenge'].includes(mode)&&id==='A097') return 20;
    if (mode==='challenge'&&id==='C035') return 120;
    if (['bio','challenge','mech'].includes(mode)&&id==='A118')return mode==='challenge'?20:10;
    if (['bio','challenge','mech'].includes(mode)&&id==='A120')return 22;
    if (['bio','challenge','mech','chicken'].includes(mode)&&id==='A113')return 25;
    if (['bio','challenge','mech'].includes(mode)&&id==='A121')return Infinity;
    return 0;
  };
  function stock(w,mode,opts={}){
    const t=w.timing,v=w.values,f=w.features||{},classic=opts.goldProfile==='2016';
    const m=(classic&&f.classicMag)||w.mag,base=(classic&&f.classicReserve)||w.reserve;
    // One copy of each distinct named bonus. Thunder counts additional
    // copies separately because the published 180 / 230 already includes one.
    const items=new Set([w.id,...(Array.isArray(opts.bag)?opts.bag:[])]);
    const bio=mode==='bio',ch=mode==='challenge',mg=w.kind==='machine';
    const moon=['A124','B037','C036','D018'];
    const limited=new Set(opts.temporary||[]);
    const slots=Array.isArray(opts.moonIds)?new Set([...opts.moonIds,w.id]):items;
    const explicit=Array.isArray(opts.moonIds)||moon.some(k=>k!==w.id&&slots.has(k));
    const set=explicit?moon.filter(k=>slots.has(k)&&!limited.has(k)).length:
      Math.max(0,clamp(Math.floor(+opts.set||1),1,4)-Number(limited.has(w.id)));
    const thunder=mg?clamp(Math.floor(+opts.thunder||0),0,4):0;
    const hasMag=Boolean(opts.magazine),hasBio=Boolean(bio&&opts.bioMag);
    const add=(Number(hasMag)+Number(hasBio))*(t.load==='pool'?100:m);
    let total=m,res=base;
    if(t.load==='pool')total+=add+thunder*50;
    else if (!['none','single'].includes(t.load)) {
      if(w.id==='A086'&&bio){
        const one=hasMag&&hasBio?v.bioBothPerHand:hasMag?v.bioMagPerHand:
            v.bioReservePerHand+(hasBio?v.bioBothPerHand-v.bioMagPerHand:0);
        res=2*one;
      }else if(hasMag&&hasBio&&v.withBoth)res=v.withBoth;
      else if(hasMag&&v.withMag)res=v.withMag+(hasBio?m:0);
      else if(hasBio&&v.withBio)res=v.withBio;
      else res+=add;
      if(w.kind==='rifle'){
        res+=(v.personalReserve||0)+(items.has('A113')?5:0)+(items.has('A120')?5:0);
      }
      if(w.kind==='sniper'&&items.has('A078'))res+=5;
      if(w.kind==='shotgun'&&items.has('A097'))
        res+=clamp(Math.floor(+opts.shotgunBonus||0),0,999);
      res+=thunder*50;
      if(bio&&w.id==='A069')res+=m;
      if(ch&&w.id==='A097')res+=2*m;
      if(w.moon&&set>=2)res+=m;
    }
    const special=['grenade','underbarrel'].includes(w.secondary)?
       (bio?v.bioSecondary||5:ch?v.challengeSecondary||v.secondary||1:v.secondary||1):0;
    return {total,res,set,special};
  }
  class Bench {
    constructor(data,id,mode='match',opts={}){
      if(!data.weapons[id]||!Object.hasOwn(mods,mode))throw Error('不支持的模式或武器');
      this.data=data;this.id=id;this.w=data.weapons[id];this.mode=mode;
      this.tm=this.w.timing;this.val=this.w.values;this.opts=opts;this.features=this.w.features||{};
      this.bio=mode==='bio';this.ch=mode==='challenge';this.mech=mode==='mech';
      this.melee=this.w.kind==='melee';this.thrown=this.w.kind==='thrown';
      this.leftRight=this.w.leftRight;
      this.rateEnergy=energyFor(id,mode);
      this.serial=0;this.events=[];this.recent=[];this.markers=[];this.trace=[];
      this.clock=0;this.next=0;this.side=0;this.ready=0;this.sinceHit=-20;
      this.held=false;this.rHeld=false;this.heldAt=0;this.rAt=0;this.aimAt=0;
      this.chargeStart=-1;this.firing=false;this.burst=0;this.burstMode=false;
      this.sawStart=-1;this.sawEnergy=1;this.firstEmptyUsed=false;
      this.seriesCount=0;this.lastShotAt=-10;this.seriesMode='auto';
      this.metres=clamp(+opts.metres||0,0,5000);
      this.braced=false;this.spinLock=false;this.showReady=0;
      this.grenadeOffset=clamp(+opts.grenadeOffset||0,0,500);this.friendly=!!opts.friendly;
      this.zoom=0;this.ice=false;this.spool=0;this.pair=0;this.combo=0;
      this.heat=0;this.kick=0;this.combined=!!opts.combined&&id==='C035';
      this.bonusUntil=0;this.allyUntil=0;this.armor=!!opts.armor;
      this.wall=!!opts.wall;this.behind=!!opts.behind;this.moving=!!opts.moving;
      this.part=clamp(Math.floor(+opts.part||0),0,3);
      this.distance=clamp(Math.floor(+opts.distance||0),0,2);
      this.targets=clamp(Math.floor(+opts.targets||1),1,7);
      this.autoReload=opts.autoReload!==false;
      this.ideal=opts.ideal!==false;this.isBoss=!!opts.boss;
      this.seed=(opts.seed??(0x3105+Number(id.slice(1))*449))>>>0;
      this.energy=0;this.awake=0;this.galeReserve=0;this.quickThrow=false;this.rage=0;this.rageMode=false;this.vital=+opts.health||65;
      this.armed=true;this.dot=0;this.pin=-1;this.lastStrike=-10;
      this.killsBase=opts.kills||0;
      this.stats={shots:0,spent:0,returned:0,picked:0,subshots:0,magSpent:0,hits:0,damage:0,kills:0,head:0,blade:0,instant:0,reloads:0,skills:0};
      this.basicHP=Math.max(1,+opts.hp||mods[mode]);
      this.mutant=this.bio?(opts.mutant||''):'';
      this.facing=opts.facing||'front';this.late=!!opts.late;
      this.withSerum=opts.withSerum!==false;this.stationary=!!opts.stationary;this.crouched=!!opts.crouched;
      this.targetMax=this.basicHP;this.hp=this.targetMax;
      this.disableUntil=0;this.slowUntil=0;
      this.targetId=0;this.effects={};this.loading=null;this.pending=0;
      this.gold=null;this.classic=opts.goldProfile==='2016';
      if(this.classic&&this.features.originalTiming)this.tm=this.features.originalTiming;
      if(this.classic&&id==='A127')this.tm={...this.tm,reload:2.44,swap:.75};
      let {total,res,set,special}=stock(this.w,mode,opts);
      if(data.gold&&(opts.goldPieces!=null||opts.goldIds!=null)){
        const profile=this.classic?'2016':'strong';
        const ids=opts.goldIds??ArchiveGold.loadout(data.gold,id,opts.goldPieces,profile);
        const g=new ArchiveGold.Bench(data.gold,ids,mode,{profile,hp:this.vital,temporary:opts.temporary??[]});
        if(!g.error&&g.ids.includes(id)){
          this.gold=g;const bonus=g.stock(id);
          total+=bonus.extraPool;res+=bonus.extraReserve;
        }
      }
      this.max=total;this.ammo=total;this.reserve=res;this.extra=special;this.set=set;
      this.arms=[Math.ceil(total/2),Math.floor(total/2)];
      this.handUntil=[0,0];this.comboUntil=0;this.comboKills=0;
      this.capacity=[...this.arms];
      this.backup=res;this.totalStart=total+res;
      this.clearTarget();
      if(opts.charged)this.prime();
    }
    get name(){return this.w.name}
    get buff(){return this.clock+1e-7<this.bonusUntil}
    get free(){return this.id==='A113'&&this.buff}
    get speed(){
      const pace=this.buff&&this.id==='A113'&&this.ch?1.5:this.buff&&this.id==='A118'?1.4:1;
      if(this.braced)return 0;
      const drag=this.features.motorLatch&&this.spinLock?.72:this.id==='A110'&&this.chargeStart>=0?.78:1;
      const scaled=(this.gold?.active?pace*(this.gold.effect.speed??1):pace)*drag;
      return !ok(this.clock,this.slowUntil)?scaled*this.data.mutation.estimates.howlSpeed:scaled;
    }
    get flight(){
      const aid=this.mech&&(this.id==='A115'||this.opts.road||this.opts.bag?.includes('A115'));
      return {time:aid?2:1,speed:aid?1.3:1};
    }
    get charge(){
      return this.tm.charge&&this.chargeStart>=0?clamp((this.clock-this.chargeStart)/this.tm.charge,0,1):0;
    }
    get stage(){
      if(!this.w.potential||this.opts.temporary?.includes(this.id))return 0;
      const n=this.killsBase+this.stats.kills;
      const steps=this.features.potential?.stages||[200,600,2000];
      return steps.filter(threshold=>n>=threshold).length;
    }
    get visual(){
      if(this.awake>0)return 'H003';
      if(this.w.potential) {
        const split=this.id==='C035'&&this.combined,full=this.id==='A117'&&this.charge>=.9999;
        if(this.stage)return keyOf(this.w.potential+this.stage-1+((split||full)?3:0));
        if(split)return 'H001';
        if(full)return 'H002';
      }
      return this.id;
    }
    get score(){
      return this.w.changed&&(this.combined||this.charge>=.9999)?this.w.changed:this.w.score;
    }
    traceRecord(rows){
      if(!rows?.length||this.clock-this.lastShotAt>.32+1e-7)return null;
      for(const f of rows){
        if(!(f.band&(1<<this.distance))||(f.scope>=0&&f.scope!==Number(this.zoom>0)))continue;
        if(f.move>=0&&f.move!==Number(this.moving))continue;
        if(f.mode==='any'||f.mode===this.seriesMode)return f;
      }
      return null;
    }
    get pattern(){return this.traceRecord(this.w.cluster)?.count||0}
    // Timing and ordering follow the matching observation. Width, centring,
    // envelope and return-to-neutral are estimates in the offline target space.
    recoilPath(c,steady){
      const n=this.seriesCount;
      const shape=c.shape;
      let start=c.start||Math.max(2,this.pattern+1);
      let end=c.end||c.settle||c.turn||Math.max(6,start+2);
      if(shape==='upLate'&&!c.start)start=5;
      end=Math.max(start+1,end);
      const top=c.settle||end;
      const n0=Math.max(0,n-top);
      const phase=n0*.78;
      const fade=clamp((.32-(this.clock-this.lastShotAt))/.14,0,1);
      const span=(5.2+12*(1-steady))*(this.zoom?.5:1)*(1+this.distance*.14);
      const u=clamp((n-Math.max(1,start-1))/Math.max(1,end-Math.max(1,start-1)),0,1);
      let lift=u*(2-u);
      let side=Math.sin(phase)*.24;
      let width=n>=top?.64:.78;
      if(shape.startsWith('T')||shape==='upperSides'||shape==='sways'){
        const sign=shape.startsWith('Tleft')?-1:1;
        side=sign*Math.sin(phase)*(shape==='Twide'?.96:.67);
        if(shape==='TupperDense')width*=.77;
      }else if(c.turn||shape==='sevenLeft'){
        side=-Math.min(1,n0*.21);
      }else if(shape==='P'){
        side=(1-Math.cos(phase))*.46;
        lift-=.21*Math.sin(phase);
      }else if(shape==='line'||shape==='nearLine'||shape==='wavyLine'){
        side=Math.sin(n*.62)*lift*.52;
        lift*=shape==='wavyLine'?.34:.15;
      }else if(shape==='upperRight')side=lift*.7;
      else if(shape==='upLeftRight')side=-Math.sin(phase)*.61;
      else if(shape==='upStrong')lift*=1.34;
      else if(shape==='upperLine')side=Math.sin(phase)*.52;
      else if(shape==='upTight'||shape==='upperCluster')width*=.77;
      return {x:span*side*fade,y:span*lift*fade,width:1-(1-width)*fade};
    }
    get aim(){
      const s=this.score;
      const focus=Math.min(1,(s.accuracy??65)/100+(this.braced?.16:0));
      const steady=Math.min(1,(s.stability??70)/100+(this.braced?.2:0));
      const scoped=this.zoom>0||(!this.classic&&this.ch&&this.features.equalHip);
      const scale=scoped?this.w.kind==='sniper'?.22:.55:(this.w.kind==='sniper'?4.9:1);
      const burst=this.burstMode?(this.id==='A019'?.55:.72):1;
      const base=(.85+22*(1-focus)**1.35)*scale*burst;
      const running=this.moving&&!this.features.aimWhileMoving&&!this.braced;
      const spread=base*(running?1.85:1)*(1+.25*this.distance)+this.heat*(1-steady)*3.2;
      const grouped=this.seriesCount>0&&this.seriesCount<=this.pattern;
      const tight=grouped?(running?.68:.34):1;
      const curve=this.traceRecord(this.w.curves);
      const path=curve&&this.seriesCount>0?this.recoilPath(curve,steady):null;
      const scatter=clamp(spread*tight*(path?.width??1),1,65);
      const fade=path?clamp((.32-(this.clock-this.lastShotAt))/.14,0,1):0;
      const drift=((path?.y??0)+(1-fade)*this.kick)*tight;
      const lateral=((path?.x??0)+(1-fade)*Math.sin(this.heat*1.4)*this.kick*.25)*tight;
      return {scatter,drift,lateral,scope:this.zoom};
    }
    get rate(){
      if(this.burstMode&&this.burst===0)return 1/(this.val.burstInterval||.4);
      if(this.combined)return this.tm.rate*this.score.speed/this.w.score.speed;
      return this.zoom?this.tm.aimRate:this.tm.rate;
    }
    get loadTime(){
      if(this.loading?.first)return this.loading.span;
      if(this.features.firstEmptyFactor&&!this.firstEmptyUsed&&this.ammo===0)return round(this.tm.reload*this.features.firstEmptyFactor);
      return this.burstMode?(this.val.burstReload||this.tm.reload):this.tm.reload;
    }
    get rangeMetres(){return this.metres||[1.5,20,40][this.distance]}
    get sawRunning(){return this.sawStart>=0&&ok(this.clock,this.sawStart+this.val.sawWarm)}
    stopSaw(){this.sawStart=-1}
    pickup(){
      if(this.mode!=='chicken'||this.id[0]!=='A'||this.tm.load==='pool')return false;
      const extra=Math.min(5,Math.max(0,this.backup-this.reserve));
      if(!extra)return false;
      this.reserve+=extra;this.stats.picked+=extra;
      this.log('supply','拾取补给 · 备弹 +'+extra,{amount:extra});
      return true;
    }
    get canUse(){return this.rateEnergy>0}
    get galeLeft(){
      if(this.id!=='C035'||!this.ch)return 0;
      return this.energy>=100?this.features.galeUses:this.galeReserve;
    }
    get blastScale(){return this.classic?1:(this.features.blastRadius||1)}
    get inspect(){
      const {kills,head,damage,blade,instant}=this.stats;
      return {kills,headRate:kills?Math.round(head*100/kills):0,damage,blade,instant,
        kept:this.gold?this.gold.stock(this.id).noDrop:this.w.retained,stage:this.stage,name:this.name};
    }
    clearTarget(){
      this.enemyStart=this.clock;
      this.enemy=this.mutant?new ArchiveStrain.Example(this.data.mutation,this.mutant,{late:this.late,withSerum:this.withSerum,stationary:this.stationary,crouched:this.crouched}):null;
      this.targetMax=this.enemy?.maxHP??this.basicHP;
      this.hp=this.targetMax;this.targetId++;this.effects={};
      this.dot=0;
    }
    syncEnemy(){
      if(!this.enemy)return;
      this.enemy.advance(Math.max(0,this.clock-this.enemyStart-this.enemy.time));
      this.hp=this.enemy.hp;
      this.targetMax=this.enemy.maxHP;
    }
    get disarmed(){return !this.thrown&&!this.melee&&!ok(this.clock,this.disableUntil)}
    shieldType(power=0){
      if(this.id==='A056')return 'bolt';
      if(this.id==='A078')return 'flame';
      if(this.id==='A110'&&power>=.9999)return 'frost';
      return this.w.kind==='sniper'?'sniper':'bullet';
    }
    enemyFactor(alternate=false,power=0){
      if(!this.enemy)return 1;
      return this.enemy.ratio(this.thrown?'bomb':this.melee||alternate?'knife':this.shieldType(power),this.behind?'back':this.facing,this.part);
    }
    activateEnemy(){
      if(!this.enemy)return false;
      this.syncEnemy();
      const e=this.enemy;
      const done=e.use({distance:[1.5,6,14][this.distance],wall:this.wall});
      if(!done)return this.wait(e.transfer?'正在传送':e.numeric.cooldown?'对手技能冷却中':'对手能量不足');
      this.log('enemy',e.actor.term+' · '+e.history.at(-1).text);
      if(e.numeric.disarm>0){
        this.disableUntil=this.clock+e.numeric.disarm;
        if(this.disarmed){
          this.stop();this.zoom=0;this.chargeStart=-1;this.burst=0;
          this.cancel('burst');this.cancel('swing');this.pending=0;
          this.cancelLoad();
        }
      }
      if(e.numeric.slow>0)this.slowUntil=this.clock+e.numeric.slow;
      return true;
    }
    enemyEvolve(){
      if(!this.enemy||!this.enemy.evolve())return false;
      this.syncEnemy();this.log('enemy','母体进化 · 终极母体');return true;
    }
    target(values={}){
      if(values.hp!=null){this.basicHP=Math.max(1,+values.hp||100)}
      if(this.bio&&values.mutant!=null)this.mutant=values.mutant;
      if(values.facing!=null)this.facing=values.facing;
      if(values.late!=null)this.late=!!values.late;
      if(values.metres!=null)this.metres=clamp(+values.metres||0,0,5000);
      for(const k of ['withSerum','stationary','crouched'])if(values[k]!=null)this[k]=!!values[k];
      this.disableUntil=this.slowUntil=0;
      for(const k of ['armor','wall','moving','behind','boss','part','distance','targets','ideal'])
        if(values[k]!=null)this[k==='boss'?'isBoss':k]=values[k];
      if(this.braced)this.moving=false;
      if(values.grenadeOffset!=null)this.grenadeOffset=clamp(+values.grenadeOffset||0,0,500);
      if(values.friendly!=null)this.friendly=!!values.friendly;
      this.clearTarget();
    }
    rand(){this.seed=(Math.imul(1664525,this.seed)+1013904223)>>>0;return this.seed/4294967296}
    log(type,message,info={}){
      const event={n:++this.serial,time:round(this.clock),type,message,...info};
      this.trace.push(event);this.trace=this.trace.slice(-400);
      this.recent.unshift(event);this.recent.length=Math.min(10,this.recent.length);
      return event;
    }
    wait(label='动作未结束'){this.log('lock',label);return false}
    push(delay,key,f){
      this.events.push({at:this.clock+delay,key,f});
      this.events.sort((a,b)=>a.at-b.at);
    }
    cancel(key){this.events=this.events.filter(e=>e.key!==key)}
    effect(key,duration){this.effects[key]=Math.max(this.effects[key]||0,this.clock+duration)}
    primer(){
      if(!this.canUse)return false;
      this.energy=100;this.galeReserve=0;
      if(this.id==='A121')this.rage=this.val.maxRage;
      return true;
    }
    prime(){
      if(!this.primer())return this.wait('当前模式没有可预充的技能');
      this.log('setup','演示用预充完成');return true;
    }
    incoming(delay=.65){
      this.pin=this.clock+delay;
      this.cancel('incoming');this.log('warning','来袭倒计时');
      this.push(delay,'incoming',()=>{
        const attack=this.pin;
        this.push(.18,'incoming',()=>{
          if(this.pin===attack){this.vital=Math.max(0,this.vital-12);this.log('warning','未反击，生命减少 12');this.pin=-1}
        });
      });
    }
    incEnergy(n){
      if(!this.canUse||this.buff||this.awake||this.galeLeft>0)return;
      if(this.id==='A121'){
        if(this.rage===this.val.maxRage)return;
        this.energy+=n;
        if(this.energy>=99.999){
          this.energy=Math.max(0,this.energy-100);this.rage++;
          if(this.rage>=this.val.maxRage)this.energy=0;
          this.log('ready','暴怒弹 '+this.rage+'／'+this.val.maxRage);
        }
      }else{
        const before=this.energy;
        this.energy=Math.min(100,this.energy+n);
        if(this.energy>=99.999){this.energy=100;if(before<99.999)this.log('ready',names[this.id]+'就绪')}
      }
    }
    earn(n){
      const add=Math.min(Math.max(0,this.max-this.ammo),n);
      this.stats.returned+=add;this.ammo+=add;
      if(add)this.log('supply','当前弹匣 +'+add,{amount:add});
    }
    finishKill(hit){
      const s=this.stats;s.kills++;
      if(this.ch){
        this.comboKills=this.clock<=this.comboUntil+1e-7?this.comboKills+1:1;
        this.comboUntil=this.clock+3;
        if(this.comboKills>=2)this.log('chain','COMBO ×'+this.comboKills);
      }
      if(hit.head)s.head++;
      if(hit.blade)s.blade++;
      if(this.id==='A078'){
        this.earn(this.bio?(this.val.killBio||5):(this.val.killNormal||1));
        if(this.zoom&&this.clock-this.aimAt<.32){s.instant++;this.log('honour','瞬狙记录 +1')}
      }
      if(this.id==='A120'&&hit.head)this.earn(this.val.regen);
      if(this.id==='C035')this.incEnergy(this.features.galeKillCharge);
      if(!this.classic&&!this.ch&&this.features.healBack&&hit.blade&&this.behind&&this.vital>0){
        const heal=Math.max(0,Math.min(this.features.healBack,(this.opts.healthMax||100)-this.vital));
        this.vital+=heal;
        if(heal)this.log('heal','背刺击破 · 生命 +'+heal,{amount:heal});
      }
      const ashes=this.w.moon&&this.set>=3&&(!this.isBoss||this.opts.ashesImmune===false);
      this.log('kill',ashes?'击破 · 灰烬':hit.head?'击破 · 爆头':hit.blade?'击破 · 近战':'目标击破',{ashes});
    }
    impact(amount,label,opts={}){
      let points=Math.max(0,Math.round(amount));
      if(this.enemy){
        this.syncEnemy();
        const type=opts.blade?'knife':this.thrown||label.includes('爆炸')?'bomb':label==='撕裂'?'effect':this.shieldType(opts.power);
        const hit=this.enemy.hurt(points,{type,part:opts.region??this.part,facing:this.behind?'back':this.facing});
        if(hit){
          points=hit.loss;
          if(hit.blocked)label+=' · 减伤';
          if(hit.immune)label+=' · 免击退';
        }
      }
      const n=clamp(opts.count||1,1,this.targets);
      if(points>0){
        this.stats.hits++;
        this.stats.damage+=points*n;
        this.hp=Math.max(0,this.hp-points);
      }
      if(this.enemy?.shell&&opts.status){
        const status={...opts.status};
        delete status['击飞'];delete status['击退'];
        opts={...opts,status};
      }
      for(const [key,sec] of Object.entries(opts.status||{}))this.effect(key,sec);
      const affected=opts.status?Object.keys(opts.status).join('、'):'';
      this.log('impact',label+(points?'  −'+points:'')+(n>1?' × '+n:'')+(affected?' · '+affected:''),{amount:points,targets:n,label,affected});
      if(!this.hp){this.finishKill(opts);this.clearTarget()}
      return points;
    }
    hitValue(alt=false,power=0){
      let key=alt?'alt':'h';
      if(this.bio)key=alt?'altM':(this.armor&&this.w.dmg.ma?'ma':'m');
      else if(this.armor)key=alt?'altA':'a';
      if(!alt&&!this.bio&&this.wall&&!this.melee&&!this.thrown)key=this.armor?'wa':'wall';
      if(this.melee&&this.behind)key='back'+(alt?'Alt':'')+(this.bio?'M':'');
      const d=this.w.dmg,part=this.thrown?0:this.part;
      let score=(d[key]||d.h)[part];
      if(this.id==='A110'&&!alt){
        const f=this.features,start=d[this.bio?'m':'h'][part],full=d[this.bio?'fullM':'full'][part];
        score=this.ch?start*(f.challengeBase+(f.challengeMax-f.challengeBase)*power):start+(full-start)*power;
        if(this.wall){
          if(power+1e-7<f.wallAt)return 0;
          const ratio=f.wallStart+(f.wallEnd-f.wallStart)*(power-f.wallAt)/(1-f.wallAt);
          score*=ratio;
          // The two actual leg pairs take precedence over interpolation.
          if(!this.ch&&!this.bio&&part===2){
            if(near(power,f.wallAt))score=26;
            if(near(power,1))score=78;
          }
        }
      }else{
        if(this.wall&&this.bio&&!this.melee&&!this.thrown&&!alt)
          score*=d.wall[part]/Math.max(1,d.h[part]);
        if(power>0&&d.full){
        const full=d[this.bio?'fullM':'full'][part];
        const src=d[this.bio?'m':'h'][part];
        let endpoint=full*score/Math.max(src,1);
        if(this.wall)endpoint=Math.min(full,endpoint*1.7);
          score=score+(endpoint-score)*power;
        }
        if(this.ch&&this.w.modes.challenge)score*=1.52;
      }
      if(this.bio&&this.w.modes.bio&&!this.w.values.m&&!alt)score*=1.33;
      if(this.id==='A124'&&this.bio&&this.set>=4)score*=1.72;
      if(this.id==='D015'&&this.bio&&this.classic)score=this.val.classicBio??342;
      if(this.mode==='head'&&part===1)score*=1.18;
      if(!this.melee&&!alt&&!this.thrown){
        if(this.gold?.active)score*=this.gold.effect.damage??1;
        const k=this.w.kind==='sniper'?.025:this.w.pellets>1?.26:this.w.kind==='smg'?.16:.09;
        score*=1-k*this.distance;
        if(this.features.helmetRange&&this.mode==='match'&&this.armor&&!this.wall&&part===1&&this.rangeMetres<=this.features.helmetRange)
          score=Math.max(score,this.features.helmetFloor);
      }
      return Math.round(score);
    }

    mark(projectiles,scale=1){
      let hits=0;
      const {scatter,drift,lateral}=this.aim;
      for(let i=0;i<projectiles;i++){
        const a=2*Math.PI*this.rand(),r=Math.sqrt(this.rand())*scatter;
        const spread=scale*(projectiles>1?1.85:1);
        const x=r*Math.cos(a)*spread+lateral;
        const y=r*Math.sin(a)*spread-drift;
        const hit=this.ideal||Math.hypot(x,y)<(this.part===1?8:16);
        this.markers.push({x,y,hit,t:this.clock,serial:this.stats.shots});
        if(hit)hits++;
      }
      this.markers=this.markers.slice(-88);
      return hits;
    }
    spend(hand=0){
      if(this.free)return true;
      if(!this.ammo||(this.leftRight&&!this.arms[hand]))return false;
      this.ammo--;this.stats.spent++;
      if(this.leftRight)this.arms[hand]--;
      return true;
    }
    handLoading(hand){return (this.handUntil[hand]||0)>this.clock+1e-7}
    loadHand(hand){
      if(!this.features.independentReload||this.handUntil[hand]>0||this.arms[hand]>=this.capacity[hand]||this.reserve<=0)return false;
      const label=hand?'右手':'左手',span=this.loadTime;
      this.handUntil[hand]=this.clock+span;
      this.log('reload',label+'换弹 · '+round(span)+' 秒',{hand,span});
      this.push(span,'oneHand',()=>{
        this.handUntil[hand]=0;
        const amount=Math.min(this.capacity[hand]-this.arms[hand],this.reserve);
        if(amount<=0){this.log('switch',label+'无备弹');return}
        this.arms[hand]+=amount;this.ammo+=amount;this.reserve-=amount;
        this.stats.reloads++;
        this.log('supply',label+'装入 '+amount+' 发',{hand,amount});
      });
      return true;
    }
    reload(auto=false){
      if(this.id==='C035'){
        if(!ok(this.clock,this.ready)||this.pending)return this.wait();
        this.combined=!this.combined;
        this.ready=this.clock+(this.combined?this.features.joinSeconds:this.features.splitSeconds);this.combo=0;
        this.log('form',this.combined?'组合形态 · 范围提升':'拆分形态 · 攻速提升');return true;
      }
      if(this.loading||!ok(this.clock,this.ready)||this.pending||this.burst)return false;
      if(this.tm.load==='stream')return auto?false:this.wait('连续发射，无需手动换弹');
      if(this.melee||this.thrown||this.tm.load==='pool')return auto?false:this.wait(this.tm.load==='pool'?'连续弹池，无需换弹':'无换弹动作');
      if(this.ammo>=this.max)return auto?false:this.wait('弹匣已满');
      if(!this.reserve)return auto?false:this.wait('备弹已用尽');
      if(this.features.independentReload){
        let started=false;
        for(let j=0;j<2;j++){
          if(this.arms[j]&&(auto||(j?this.rHeld:this.held)))continue;
          if(this.loadHand(j))started=true;
        }
        return started;
      }
      this.chargeStart=-1;this.zoom=0;this.spool=0;this.braced=false;this.spinLock=false;this.rageMode=false;
      const byOne=this.tm.load==='shell',count=Math.min(this.max-this.ammo,this.reserve);
      const span=byOne?.38+count*.4:this.tm.load==='singleCycle'&&this.ammo===0?Math.max(0,this.next-this.clock):this.loadTime;
      const first=!!this.features.firstEmptyFactor&&!this.firstEmptyUsed&&this.ammo===0;
      this.loading={at:this.clock,until:this.clock+span,byOne,span,first};
      this.log('reload','换弹开始 · '+round(span)+' 秒',{span});
      const feed=()=>{
        if(!this.loading)return;
        const n=Math.min(this.max-this.ammo,this.reserve,byOne?1:this.max);
        if(this.leftRight){
          for(let j=0;j<n;j++){
            const slot=this.capacity[0]-this.arms[0]>=this.capacity[1]-this.arms[1]?0:1;
            this.arms[slot]++;
          }
        }
        this.reserve-=n;this.ammo+=n;
        if(byOne&&this.ammo<this.max&&this.reserve>0){
          this.log('feed','装入 1 发');this.push(.4,'load',feed);
        }else{
          if(this.loading.first)this.firstEmptyUsed=true;
          this.loading=null;this.stats.reloads++;
          this.log('supply','换弹完成 · '+this.ammo+'／'+this.reserve);
        }
      };
      if(span<=1e-7)feed();else this.push(byOne?.78:span,'load',feed);return true;
    }
    cancelLoad(){
      if(this.handUntil.some(t=>t>0)){
        this.handUntil.fill(0);this.cancel('oneHand');this.log('switch','已中断分手换弹');
      }
      if(!this.loading)return;
      this.loading=null;this.cancel('load');this.log('switch','已中断换弹');
    }
    swap(){
      if(this.id==='C035'&&!ok(this.clock,this.ready))return this.wait();
      this.cancelLoad();this.held=false;this.rHeld=false;this.spool=0;this.stopSaw();
      this.braced=false;this.spinLock=false;
      if(this.val.cycleSwap&&this.lastShotAt>=0)
        this.next=Math.min(this.next,this.lastShotAt+this.val.cycleSwap);
      this.burst=0;this.zoom=0;this.chargeStart=-1;this.pending=0;this.cancel('burst');this.cancel('swing');
      this.ready=this.clock+(this.burstMode?(this.val.burstSwap||this.tm.swap):this.tm.swap);
      this.log('switch','切回武器 · '+round(this.ready-this.clock)+' 秒');
    }
    swing(alt=false){
      const side=this.w.secondary,now=this.clock;
      if(!ok(now,this.ready)||this.pending||!ok(now,this.next))return false;
      const parry=alt&&side==='parry'&&this.ch&&this.pin>=0&&Math.abs(now-this.pin)<=.18+1e-7;
      const gale=alt&&side==='gale'&&this.galeLeft>0;
      const swirl=alt&&side==='spinKick'&&(this.ch||this.mode==='head')&&ok(now,this.side);
      const saw=!alt&&this.id==='C032';
      if(saw&&(!this.sawRunning||this.sawEnergy<=1e-7))return false;
      if(alt&&this.id==='C032')this.stopSaw();
      const reach=parry||gale||(alt&&this.features.altReach?this.rangeMetres<=this.features.altReach:
                  this.distance===0||(this.combined&&this.distance===1));
      const fast=this.val.lightFirst&&this.combo===1&&now-this.lastStrike<1.42;
      const wind=alt?(this.val.wind||.51):(fast?(this.val.lightNext??this.val.lightFirst):this.val.lightWind||this.val.lightFirst||.14);
      const lag=parry?.01:gale?.08:swirl?.1:saw?.05:wind;
      this.combo=fast||alt?0:1;this.lastStrike=now;
      this.pending=1;
      const until=lag+(alt?(this.val.recover||.41):(fast?(this.val.lightEnd??this.val.lightRecover??0):this.val.lightRecover||0));
      const cycle=!alt&&this.val.lightWind?until:Math.max(until,alt?this.val.bladeCycle||.4:1/this.rate);
      this.next=now+(saw?1/this.rate:swirl?1.4:gale?.68:parry?.43:cycle);
      if(parry){this.pin=-1;this.cancel('incoming');this.stats.skills++}
      if(gale){this.galeReserve=this.galeLeft-1;this.energy=0;this.stats.skills++}
      if(swirl){this.side=now+5;this.stats.skills++}
      const label=parry?'一闪':gale?'烈风':swirl?'龙卷风':saw?'锯击':alt?(this.melee?'重击':this.w.altName):'轻击';
      this.log('swing',label,{alt,lag});
      this.push(lag,'swing',()=>{
        this.pending=0;this.stats.shots++;
        if(!reach)return this.log('miss','超出近战距离');
        if(gale){
          const points=this.features.galeHit*(this.isBoss?this.features.galeBossScale:1);
          return this.impact(points,label,{count:this.targets,status:this.isBoss?{}:{'击飞':1.2}});
        }
        const value=this.hitValue(alt);
        const count=swirl?this.targets:1;
        const status=side==='lift'&&alt?{'击飞':1.2}:parry?{'反击':1.2}:{};
        const back=this.behind&&this.melee;
        this.impact(value*(parry?4:swirl?2.8:saw?.45:1),label+(back?' · 背身':''),{blade:true,head:this.part===1,status,count});
      });
      return true;
    }
    get throwDelay(){
      const delay=this.val.fuse??(this.id==='D019'?3.2:.55);
      return this.quickThrow?delay*this.features.quickFuseScale:delay;
    }
    get blastPower(){return this.classic?1:(this.features.blastPower||1)}
    doubleBlast(band,second){
      if(!second&&this.mode==='match'&&!this.armor)return (this.features.nearToFar||[96,93,86])[band];
      return this.hitValue()*[1,.70,.31][band]*(second?.65:1);
    }
    jumpBlast(){
      const offset=(this.rand()>=.5?1:-1)*(.9+2.7*this.rand()),n=this.targets;
      const gap=Math.abs([.35,1.8,3.2][this.distance]-offset);
      const band=gap<=1.1?0:gap<=2.5?1:gap<=4?2:3;
      this.lastJump={offset,band};
      this.push(.42,'second',()=>{
        if(band>2)this.log('miss','第二响 · 目标在范围外');
        else this.impact(this.doubleBlast(band,true),'第二响',{count:n});
      });
    }
    explode(){
      const uid=this.id;
      const dist=[1,.7,.31][this.distance],n=this.targets;
      if(uid==='D002'){
        const duration=this.behind?.25:2.2*dist;
        return this.impact(0,'闪光',{status:{'致盲':duration},count:n});
      }
      const fx=uid==='D016'&&this.ch?{'冻结':2,'减速':3.5}:(uid==='D017'||uid==='D009'&&!this.classic)?{'眩晕':1.15}:{};
      const points=this.hitValue()*dist*this.blastPower;
      if(uid==='D011'){
        this.impact(this.doubleBlast(this.distance,false),'第一响',{count:n});
        this.jumpBlast();
      }else this.impact(points,'爆炸',{count:n,status:fx});
    }
    throw(){
      if(this.id==='D002'&&this.ch)return this.wait('挑战模式禁用闪光弹');
      if(this.id==='D004'&&!this.bio)return this.wait('变异手雷仅限变异模式');
      if(!this.spend())return this.wait('已投出，可重置后再试');
      this.stats.shots++;
      if(this.quickThrow)this.log('throw','快速投出',{quick:true});else this.log('throw','已投出');
      this.push(this.throwDelay,'throw',()=>this.explode());return true;
    }
    automaticLoad(){
      if(this.features.independentReload&&this.autoReload&&this.reserve>0){
        if(!this.arms[0]||!this.arms[1])return this.reload(true);
        return false;
      }
      if(!this.ammo&&this.reserve>0&&this.tm.load==='stream'){
        const n=Math.min(this.max,this.reserve);
        this.ammo+=n;this.reserve-=n;
        this.log('supply','连续补入 '+n+' 发',{amount:n});
        return true;
      }
      if(!this.ammo&&!this.free&&this.reserve>0&&this.autoReload&&!this.burst&&!this.rageMode&&!this.thrown&&!this.pending)
        this.reload(true);
    }
    fire(hand=0,burstShot=false,power=this.charge){
      if(this.disarmed)return false;
      const w=this.w,uid=this.id,tm=this.tm,now=this.clock;
      const barrier=this.leftRight&&hand===1?'side':'next';
      if(this.handLoading(hand))return false;
      if(this.loading||this.pending||!ok(now,this.ready)||(!burstShot&&!ok(now,this[barrier])))return false;
      if(this.melee)return this.swing();
      if(this.thrown)return false;
      if(w.secondary==='hold'&&!this.rHeld)return this.wait('先按住右键，再按左键');
      if(tm.spin&&this.spool<1-1e-6)return false;
      const rage=this.rageMode&&this.rage>0;
      if(!rage&&!this.spend(hand)){
        if(!burstShot&&!this.held&&!this.rHeld)this.wait(this.leftRight?'该手已空，按 R 补弹':'弹药不足');
        this.automaticLoad();return false;
      }
      if(this.w.paired){hand=this.pair;this.pair=1-this.pair}
      if(rage){this.rage--;if(this.rage<=0)this.rageMode=false}
      const interval=Math.max(1/this.rate,power>0?this.features.chargedGap||0:0);
      if(!burstShot)this[barrier]=now+(this.burstMode?(this.val.burstInterval||(uid==='A019'?.29:.38)):interval);
      this.seriesCount=now-this.lastShotAt>.32+1e-7||(this.burstMode&&!burstShot)?1:this.seriesCount+1;
      this.seriesMode=this.burstMode?'burst':near(now,hand&&this.leftRight?this.rAt:this.heldAt)?'tap':'auto';
      this.lastShotAt=now;
      const awakening=this.awake>0;
      if(awakening)this.awake--;
      const tag=rage?'暴怒弹':awakening?'觉醒':this.ice?'冰霜箭':w.paired||w.leftRight?(hand?'右手':'左手'):this.burstMode?'三连发':this.free?'龙威':w.ammoType;
      this.stats.shots++;
      const bulletCount=rage?this.val.rageCount:w.pellets;
      const hits=this.mark(bulletCount,power>0?1-.63*power:1);
      this.log('fire',tag+(bulletCount>1?' · '+hits+'/'+bulletCount:''),{hand,power,hits,bulletCount,visual:awakening?'H003':this.visual});
      const heatFactor=Math.max(0,1-(this.score.stability??65)/100-(this.braced?.2:0));
      this.heat=Math.min(9,this.heat+1);this.kick=Math.min(26,this.kick+1.8*heatFactor*(this.zoom?.54:1));
      const fail=uid==='B038'&&this.rand()<.06;
      if(fail){
        this.ready=now+.92;this.log('misfire','炸膛 · 暂时无法射击');
      }else if(!hits){
        this.log('miss','散布超出目标');
      }else{
        const v=this.hitValue(false,power);
        let points=v*hits/bulletCount;
        let count=w.explosive?this.targets:1,caption=tag,status={};
        if(rage){
          const initial=this.val.rageHit,intervals=this.val.dotTotal/this.val.dot;
          points=this.mech?initial:Math.max(initial,points*.7);count=this.targets;status={'撕裂':intervals};
          const token=this.targetId;
          for(let i=1;i<=intervals;i++)this.push(i,'dot',()=>{
            if(token===this.targetId)this.impact(this.val.dot,'撕裂',{count});
          });
        }else if(awakening){points*=1.85;count=this.targets;caption='觉醒冲击';if(this.bio)status={'击飞':1.2}}
        else if(this.ice&&uid==='A110'){
          const freeze=this.rand()<this.features.iceEnd*power;
          const area=this.rand()<this.features.areaChance;
          if(area){points*=1.52;count=this.targets;caption='冰霜暴击'}
          status={'减速':2.5};if(freeze)status['冻结']=this.features.iceSeconds;
        }else if(this.ice){
          const guaranteed=uid==='A125'&&power>=.9999;
          const crit=guaranteed||this.rand()<.12+.58*power;
          if(crit){points*=1.52;count=this.targets;caption='冰霜暴击'}
          status={'减速':2.5};if(crit&&uid==='A125')status['冻结']=1.8;
        }else if(uid==='B038'&&this.ch&&this.rand()<.24){
          caption='爆炸弹';points*=1.6;count=this.targets;
        }else if(uid==='A117'||w.secondary==='tip'){
          const bonus=uid==='A117'&&(this.ch||this.bio)?2:0;
          count=Math.min(this.targets,1+Math.floor(power*3.02)+bonus);
          if(count>1)caption='贯穿';
        }
        this.impact(points,caption,{head:this.part===1,count,status,power});
        this.sinceHit=this.clock;
        if(uid==='A121'&&!rage)this.incEnergy(34);
        if(['A097','A113','A120'].includes(uid)&&!awakening)this.incEnergy(uid==='A097'?13:8);
        if(uid==='A117'&&count>1)this.log('honour','一击命中 '+count+' 个目标');
      }
      if(uid==='A117'&&this.zoom)this.chargeStart=now;
      if(!burstShot&&this.burstMode){
        this.burst=Math.min(2,this.ammo);
        const shots=this.burst;
        for(let i=1;i<=shots;i++)
          this.push(i*(uid==='A019'?.062:.081),'burst',()=>{
            this.burst--;
            this.fire(0,true,0);this.automaticLoad();
          });
      }
      this.automaticLoad();return true;
    }

    goldSkill(){
      const g=this.gold;
      if(!g||!this.id.startsWith('A')||!g.counted.includes(this.id)||!g.skill||!this.ch)
        return this.wait('需在挑战模式持有具备黄金技能的永久主武器');
      if(this.loading||this.disarmed||!ok(this.clock,this.ready))return this.wait();
      const fx=g.activate(this.targets);
      if(!fx.ok)return this.wait(fx.reason==='dead'?'当前已倒下':'黄金技能冷却中');
      this.stats.skills++;
      this.log('skill',g.snapshot().label+' · '+g.level+' 级');
      if(fx.damage&&fx.targets)this.impact(fx.damage/fx.targets,'撼地震击',{count:fx.targets,status:{'击退':.5}});
      return true;
    }
    goldPickup(ally=false){
      const g=this.gold;
      if(!g||!g.alive)return false;
      g.hp=this.vital;
      const x=g.pickup(ally);
      if(!x.ok)return this.wait(x.reason==='full'?'生命已满':'附近没有医疗包');
      this.vital=g.hp;
      this.log('heal',(ally?'队友':'自身')+'拾取医疗包 · +'+x.healed);
      return true;
    }
    goldDown(){
      if(!this.gold)return false;
      const x=this.gold.death(this.id);
      if(!x.ok)return false;
      this.stop();this.cancelLoad();this.events=[];this.comboKills=this.comboUntil=0;this.burst=this.pending=this.zoom=this.spool=0;this.braced=this.spinLock=false;
      this.chargeStart=this.pin=-1;this.bonusUntil=this.allyUntil=this.vital=0;
      this.log('down','阵亡 · '+(x.dropped?'武器掉落':'保留武器'));
      return true;
    }
    goldRevive(){
      if(!this.gold)return false;
      const x=this.gold.respawn();
      if(!x.ok)return this.wait('没有可用的免费复活次数');
      this.vital=x.hp;this.log('revive','挑战复活 · 剩余 '+x.revives+' 次');
      return true;
    }
    grenadeDamage(offset=this.grenadeOffset,friendly=this.friendly){
      const v=this.val;
      if(this.w.secondary!=='grenade')return 0;
      let amount;
      if(friendly)amount=this.armor?v.grenadeFriendArmor||0:v.grenadeFriend||0;
      else if(this.bio){
        const mother=['V007','V008'].includes(this.enemy?.id||this.mutant);
        amount=mother&&v.grenadeMother&&!this.behind?v.grenadeMother:
          !this.classic&&v.grenadeBioHigh?v.grenadeBioHigh:v.grenadeBio||390;
      }else amount=this.armor?v.grenadeArmor||52:v.grenadeHuman||96;
      return amount*(v.grenadeRadius?clamp(1-offset/v.grenadeRadius,0,1):1);
    }
    skill(){
      if(this.gold?.skill&&this.ch&&this.id.startsWith('A')&&!this.w.fSkill)return this.goldSkill();
      if(!this.canUse||!this.w.fSkill)return this.wait('该模式没有 F 技能');
      if(this.loading||!ok(this.clock,this.ready))return this.wait();
      if(this.energy<100||this.awake||this.buff)return this.wait('能量未满或技能仍在生效');
      this.energy=0;this.stats.skills++;
      if(this.id==='A113'){
        const span=this.ch?this.val.buff:8;
        this.bonusUntil=this.clock+span;
        this.allyUntil=this.ch?this.clock+this.val.team:0;
        this.log('skill','龙威 · 免耗弹 '+span+' 秒'+(this.ch?'，队友 '+this.val.team+' 秒':''));
      }else if(this.id==='A097'){
        this.awake=this.bio?1:6;
        this.log('skill','觉醒 · '+this.awake+' 次');
      }else if(this.id==='A120'){
        this.log('skill','能量风暴');
        this.impact(this.bio?1100:530,'直线贯穿',{count:this.targets});
      }
      return true;
    }
    alt(){
      const type=this.w.secondary,now=this.clock;
      if(this.loading&&!this.features.meleeDuringLoad)return this.wait('正在换弹');
      if(!ok(now,this.ready)||this.burst)return this.wait();
      if(this.features.chargePriority&&this.canUse&&this.energy>=100&&!this.awake)return this.skill();
      if(type==='quickThrow'){
        if(this.classic)return this.wait('2016 档没有快速投掷');
        if(!this.ammo)return this.wait('已投出，可重置后再试');
        this.held=false;this.quickThrow=true;
        return this.throw();
      }
      if(['heavy','lift','spinKick','parry','gale','blade','bladeFX','viper','butt'].includes(type))return this.swing(true);
      if(type==='none')return this.wait('这件武器没有单独的右键功能');
      if(type==='dual')return this.fire(1);
      if(type==='spin'&&!this.classic&&this.features.brace){
        this.braced=!this.braced;
        if(this.braced)this.moving=false;
        this.log('form',this.braced?'已架枪 · 移动锁定':'已收起支架');return true;
      }
      if(this.features.motorLatch&&type==='spin')this.spinLock=true;
      if(type==='hold'||type==='spin'){this.log('hold',type==='spin'?'预热中':this.w.altName);return true}
      if(type==='sight'||type==='zoom'||type==='scopeCharge'){
        const max=type==='zoom'?2:1;
        this.zoom=(this.zoom+1)%(max+1);
        this.aimAt=now;
        if(type==='scopeCharge')this.chargeStart=this.zoom?now:-1;
        this.log('form',this.zoom?(type==='scopeCharge'?'开镜 · 开始蓄力':'瞄准 '+this.zoom+' 档'):'退出瞄准');return true;
      }
      if(type==='burst'){
        this.burstMode=!this.burstMode;this.log('form',this.burstMode?'三连发':this.w.primary);return true;
      }
      if(type==='tip'){
        if(!this.ch)return this.wait('只有挑战模式能切换箭头');
        this.ice=!this.ice;this.log('form',this.ice?'冰霜箭':'穿透箭');return true;
      }
      if(type==='underbarrel'){
        if(!this.extra)return this.wait('下挂霰弹已用尽');
        if(!ok(now,this.side))return this.wait('下挂霰弹冷却');
        const v=this.val,bullets=v.secondaryPellets;
        this.extra--;this.side=now+1.45;this.stats.skills++;this.stats.subshots++;
        const hits=this.mark(bullets);
        this.log('skill','下挂霰弹 · '+hits+'/'+bullets+' · 余 '+this.extra,{hits,bulletCount:bullets});
        if(!hits){this.log('miss','散布超出目标');return true}
        // Hits are counted separately. A shell is not a radial explosion.
        const ref=this.distance===0?v.shellBioNearMax:this.distance===1?v.shellBioMidMax:v.shellBioMidMin;
        const h=this.bio?ref:this.hitValue()*4;
        this.impact(h*hits/bullets,'下挂霰弹',{head:this.part===1});
        return true;
      }
      if(type==='grenade'){
        if(!this.extra)return this.wait('榴弹已用尽');
        if(!ok(now,this.side))return this.wait('榴弹冷却');
        const v=this.val;
        this.extra--;this.side=now+(v.grenadeRpm?60/v.grenadeRpm:1.45);this.stats.skills++;this.stats.subshots++;
        this.log('skill','榴弹余量 '+this.extra);
        const direct=this.grenadeDamage();
        this.push(.29,'secondary',()=>this.impact(direct,'榴弹爆炸',{count:this.targets,region:this.id==='A083'?0:this.part}));
        return true;
      }
      if(type==='dash'){
        if(!this.canUse)return this.wait('当前模式不能开启狂热');
        if(this.energy<100||this.buff)return this.wait('狂热尚未就绪');
        this.energy=0;this.bonusUntil=now+this.val.duration;this.stats.skills++;
        if(this.ch)this.vital=Math.min(100,this.vital+30);
        this.log('skill','狂热 · 移速 +40%'+(this.ch?'，恢复生命':''));return true;
      }
      if(type==='rage'){
        if(!this.canUse)return this.wait('此模式未启用暴怒弹');
        if(this.rage===0)return this.wait('先攻击以储存暴怒弹');
        this.rageMode=!this.rageMode;if(this.rageMode)this.stats.skills++;
        this.log('form',this.rageMode?'暴怒弹':'常规霰弹');return true;
      }
      return false;
    }
    down(key='left'){
      if(this.gold&&!this.gold.alive)return this.wait('当前已倒下');
      if(key==='left'&&this.id==='D002'&&this.ch)return this.wait('挑战模式禁用闪光弹');
      if(key==='left'&&this.id==='D004'&&!this.bio)return this.wait('变异手雷仅限变异模式');
      if(this.disarmed&&['left','right','r','f'].includes(key))return this.wait('缠绕 · 主副武器暂时封锁');
      if(key==='right'){
        if(this.rHeld)return false;
        this.rHeld=true;this.rAt=this.clock;return this.alt();
      }
      if(key==='r')return this.reload();
      if(key==='p')return this.pickup();
      if(key==='f')return this.skill();
      if(key==='v'){
        this.log('inspect','战绩 · 击破 '+this.stats.kills+'，爆头 '+this.inspect.headRate+'%');
        if(this.features.publicInterval&&ok(this.clock,this.showReady)){
          this.log('display','第三人称战绩展示');this.showReady=this.clock+this.features.publicInterval;
        }
        return true;
      }
      if(key==='q'){this.swap();return true}
      if(this.held)return false;
      if(this.loading&&this.loading.byOne&&this.ammo>0)this.cancelLoad();
      if(this.loading||!ok(this.clock,this.ready))return this.wait();
      if(this.id==='C032'&&(this.sawEnergy+1e-7<this.features.sawRestart||this.pending||!ok(this.clock,this.next)))
        return this.wait('待锯击能量恢复至 20% 或动作结束');
      this.held=true;this.heldAt=this.clock;
      if(this.id==='C032'){
        this.sawStart=this.clock;this.next=this.clock+this.val.sawWarm;
        this.log('hold','轻锯预热');return true;
      }
      if(this.thrown){
        if(!this.ammo)return this.wait('已投出，可重置后再试');
        this.log('hold','松开投掷');return true;
      }
      if(this.tm.charge&&this.id!=='A117'){
        if(!this.ammo)return this.wait('弹药不足');
        this.chargeStart=this.clock;this.log('hold','开始蓄力');return true;
      }
      if(this.features.keepSpin)this.spinLock=true;
      if(this.tm.spin&&this.spool<.9999){this.log('hold','预热中');return true}
      if(!this.ammo&&!this.melee&&!this.free&&!this.rageMode){
        if(this.automaticLoad()||this.loading)return true;
        return this.wait('弹药不足');
      }
      return this.fire();
    }
    up(key='left'){
      if(key==='right'){this.rHeld=false;return true}
      if(key!=='left'||!this.held)return false;
      this.held=false;this.stopSaw();
      if(this.thrown&&this.ammo){this.quickThrow=false;return this.throw()}
      if(this.tm.charge&&this.id!=='A117'&&this.chargeStart>=0){
        const amount=this.charge;
        const fired=this.fire(0,false,amount);
        this.chargeStart=-1;return fired;
      }
      return true;
    }
    tap(key='left'){
      const active=this.down(key);
      this.up(key);return active;
    }
    stop(){
      this.held=this.rHeld=false;this.stopSaw();
      if(this.id!=='A117')this.chargeStart=-1;
    }
    tick(dt){
      const newTime=this.clock+dt;
      if(this.id==='C032'){
        if(this.sawRunning&&this.held){
          this.sawEnergy=Math.max(0,this.sawEnergy-dt/this.val.sawDuration);
          if(this.sawEnergy<1e-7){
            this.sawEnergy=0;this.stopSaw();this.held=false;
            this.log('hold','轻锯耗尽 · 等待恢复');
          }
        }else if(this.sawStart<0)this.sawEnergy=Math.min(1,this.sawEnergy+dt/this.val.sawRecharge);
      }
      if(this.gold&&(this.gold.cooldown||this.gold.active||this.gold.pack))this.gold.advance(dt);
      if(this.tm.spin){
        const warm=(this.held||this.rHeld||this.spinLock)&&!this.loading;
        this.spool=clamp(this.spool+dt*(warm?1:-2.6)/this.tm.spin,0,1);
      }
      if(this.canUse&&this.rateEnergy!==Infinity&&!this.buff&&!this.awake){
        const bonus=this.id==='A118'&&!this.ch&&this.clock-this.sinceHit<=1.25;
        this.incEnergy(100*dt/(bonus?this.val.surge:this.rateEnergy));
      }
      this.kick=Math.max(0,this.kick-dt*(this.moving?2.1:3.15));
      this.heat=Math.max(0,this.heat-dt*4.15);
      while(this.events[0]&&ok(newTime,this.events[0].at)){
        const e=this.events.shift();this.clock=e.at;e.f();
      }
      this.clock=newTime;
      this.syncEnemy();
      for(const [k,end] of Object.entries(this.effects))if(ok(this.clock,end))delete this.effects[k];
      if(this.held&&(this.w.automatic||this.leftRight)&&!this.burstMode&&!this.loading&&ok(this.clock,this.next))
        this.fire();
      if(this.leftRight&&this.rHeld&&!this.loading&&ok(this.clock,this.side))
        this.fire(1);
    }
    advance(delta){
      if(!(delta>=0&&Number.isFinite(delta)&&delta<=600))throw Error('无效时长');
      const until=this.clock+delta;
      // Event boundaries make the same input sequence independent of the
      // display's refresh rate. A finite increment integrates recoil and heat.
      while(this.clock<until-1e-9){
        let next=Math.min(until,this.clock+1/120);
        for(const t of [this.next,this.side,this.ready,this.bonusUntil,this.events[0]?.at])
          if(t>this.clock+1e-7&&t<next)next=t;
        this.tick(next-this.clock);
      }
      this.clock=until;
      return this;
    }
    snapshot(){
      return {id:this.id,mode:this.mode,clock:round(this.clock),visual:this.visual,ammo:this.ammo,reserve:this.reserve,
        max:this.max,arms:[...this.arms],extra:this.extra,charge:round(this.charge),energy:round(this.energy),
        handTime:this.handUntil.map(t=>round(Math.max(0,t-this.clock))),
        comboChain:this.clock<=this.comboUntil+1e-7?this.comboKills:0,
        braced:this.braced,showIn:round(Math.max(0,this.showReady-this.clock)),
        awake:this.awake,rage:this.rage,spool:round(this.spool),buff:round(Math.max(0,this.bonusUntil-this.clock)),
        ...(this.enemy?{enemy:{id:this.enemy.id,...this.enemy.numeric}}:{}),
        ...(this.id==='C035'?{gale:this.galeLeft}:{}),
        ...(this.id==='D009'?{quick:this.quickThrow,blastScale:round(this.blastScale)}:{}),
        ...(this.id==='C032'?{saw:round(this.sawEnergy),sawActive:this.sawRunning}:{}),
        ...(this.gold?{gold:{...this.gold.snapshot(),hp:this.vital}}:{}),
        status:{...this.effects},stats:{...this.stats},hp:this.hp,zoom:this.zoom,stage:this.stage,ice:this.ice,
        loading:this.loading?round(this.loading.until-this.clock):0};
    }
  }
  globalThis.ArchivePlay={Bench,stock,mods,energyFor,names};
})();
