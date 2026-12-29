/* Explicit stepping keeps effect duration separate from the length of an animation. */
(() => {
 'use strict';
 const $=id=>document.getElementById(id);
 const make=(tag,text,cls='')=>{const el=document.createElement(tag);el.textContent=text;el.className=cls;return el};
 const count=n=>Number(n).toLocaleString('zh-CN',{maximumFractionDigits:3});
 function open(data,code,go,labelFor){
   const dialog=$('rules'),content=$('testBody');
   let actor,viewKey;
   const options=make('div','','test-form'),numbers=make('dl','','numbers');
   const attacks=make('div','','actiongrid'),time=make('div','','actiongrid');
   const history=make('div','','log');
   const label=make('h3',''),desc=make('p',''),limits=make('p','','muted');
   const top=make('p','每次操作单独结算。用下方按钮推进模拟时间，可观察冷却、治疗和持续状态。','muted');
   const tip=make('p','','muted');
   history.setAttribute('aria-live','polite');
   content.replaceChildren(top,numbers,options,attacks,time,tip,history,label,desc,limits);
   function check(text,id,checked){
     const wrap=make('label',''),n=make('input','');n.type='checkbox';n.checked=checked;n.id=id;
     wrap.append(n,text);options.append(wrap);return n;
   }
   const hero=check('英雄目标','targetHero',true),wall=check('掩体','behindWall',false);
   const gear=check('血清加成 · 重置','withSerum',true);
   const still=check('静止恢复','stationaryTest',false);
   const crouch=check('蹲下','crouchTest',false);
   gear.onchange=()=>reset();
   still.onchange=()=>{actor.rest(still.checked);paint()};
   crouch.onchange=()=>{actor.crouched=crouch.checked;paint()};
   const dist=make('input','');dist.type='number';dist.id='metres';dist.min='0';dist.max='30';dist.value='1';
   const input=make('label','距离');input.append(dist,'米');options.append(input);
   const dir=make('select','');dir.id='testDir';dir.setAttribute('aria-label','受击方向');
   for(const [k,v] of [['front','正面受击'],['back','背面受击'],['above','上方受击']])dir.add(new Option(v,k));
   const sample=make('select','');sample.id='testHit';sample.setAttribute('aria-label','对照攻击');
   const samples=[
     ['bullet',0,1652,'霰弹 · 胸部'],['bullet',2,1652,'霰弹 · 腿部'],
     ['sniper',0,1000,'狙击 · 胸部'],['flame',0,1294,'炎魔咆哮'],
     ['bolt',1,1740,'黄金弩箭 · 头部'],['bolt',0,1097,'黄金弩箭 · 胸部'],
     ['frost',1,1676,'寒霜满蓄 · 头部'],['frost',0,999,'寒霜满蓄 · 胸部'],
     ['heroSword',0,3000,'英雄剑'],['heroBomb',0,1200,'英雄榴弹']
   ];
   samples.forEach((r,i)=>sample.add(new Option(r[3],i)));
   options.append(dir,sample);
   sample.onchange=()=>paint();
   const op=()=>({wall:wall.checked,hero:hero.checked,distance:Math.max(0,Math.min(30,+dist.value))});
   function btn(host,id,text,fn){
     const b=make('button',text);b.id=id;b.onclick=fn;host.append(b);return b;
   }
   const action=(key,src=false)=>{if(key)viewKey=key;paint();tip.textContent=src?'操作受限，请检查状态、能量和冷却。':''};
   function perform(key,fn){
     const result=fn();action(result?key:null,!result);
   }
   const skill=btn(attacks,'castTest','',()=>perform(actor.id==='V008'?'switch':actor.actor.ability,()=>actor.use(op())));
   skill.classList.add('accent');
   const light=btn(attacks,'strikeTest','轻击',()=>perform(actor.weapon==='beam'?'beam':'light',()=>actor.strike(op())));
   const heavy=btn(attacks,'heavyTest','重击',()=>perform('heavy',()=>actor.strike({...op(),heavy:true})));
   const hit=btn(attacks,'takeTest','受击 1652',()=>{
     const [type,part,amount]=samples[+sample.value];
     const result=actor.hurt(amount,{facing:dir.value,type,part});
     action(actor.alive?'hit':'down',!result);
   });
   const late=btn(attacks,'finalTest','终极时刻',()=>perform(null,()=>actor.finalStage()));
   const evolve=btn(attacks,'evolveTest','进化',()=>perform('evolve',()=>actor.evolve()));
   const revive=btn(attacks,'reviveTest','重生',()=>perform('recover',()=>actor.revive()));
   const antidote=btn(attacks,'serumTest','使用解药',()=>perform('serum',()=>actor.recover()));
   btn(time,'shortTest','前进 0.5 秒',()=>step(.5));
   btn(time,'stepTest','前进 1 秒',()=>step(1));
   btn(time,'skipTest','前进 6 秒',()=>step(6));
   btn(time,'againTest','重置',()=>{crouch.checked=still.checked=false;sample.value=0;dir.value='front';reset()});
   const visit=btn(content,'viewTest','',()=>{
     const target=actor.id,key=viewKey;
     dialog.close();go(target,key);
   });
   visit.className='primary';
   visit.style.cssText='margin-top:13px;width:100%';
   function step(seconds){
     const was=actor.shell;
     actor.advance(seconds);action(!was&&actor.shell?'shell':null);
   }
   function reset(){
     actor=new ArchiveStrain.Example(data,code,{withSerum:gear.checked,stationary:still.checked,crouched:crouch.checked});
     viewKey=actor.actor.ability;
     actor.log('ready','选择 '+actor.actor.term+'，初始生命 '+actor.hp);
     action(viewKey);
   }
   function paint(){
     const obj=actor.actor,val=actor.numeric,ray=val.weapon==='beam',m=actor.id==='V008';
     $('testTitle').textContent=obj.term+'　技能试算';
     const cooldown=actor.alive?Math.max(0,Math.round((actor.swingReady-actor.time)*1000)/1000):0;
     const stat=[[val.human?'变回前生命':'当前生命',count(val.health)],['用时',count(actor.time)+' 秒'],['移速倍率',count(val.speed)+'×'],
       ['技能冷却',count(val.cooldown)+' 秒'],['下次攻击',count(cooldown)+' 秒'],['当前状态',val.human?'人类':val.curing?'解药使用中':!actor.alive?'倒下':val.ward?'开盾':actor.transfer?'传送中':actor.id==='V007'&&actor.activeNow?'加速护盾':val.immune?'免击退':val.phase?'相位':val.vision<1?'隐身':val.late?'终极时刻':'常规']];
     if(val.restIn)stat.push(['下次恢复',val.restIn+' 秒']);
     if(val.human)stat.push(['无敌剩余',val.protection+' 秒'],['加速剩余',val.haste+' 秒'],['武器弹药',val.restocked?'已补满':'未补满']);
     if(actor.id==='V002')stat.push(['目标移速',val.targetSpeed+'×']);
     if(m)stat.push(['射线弹药',val.rayAmmo+' / '+data.estimates.beamCapacity],['下次补充',val.rayIn?val.rayIn+' 秒':'—'],['对英雄',data.estimates.beamHero+' / 发']);
     if(actor.id==='V005')stat.push(['护盾能量',count(val.energy)+'%']);
     if(m||actor.id==='V007')stat.push(['能量外壳',val.immune?'免击退':'未生效'],[m?'攻击方式':'护盾剩余',m?(ray?'死亡射线':'近战'):val.status+' 秒'],['跳跃倍率',val.jump+'×']);
     if(actor.id==='V006')stat.push(['队友生命',count(val.allyHP)],['相位剩余',val.phase+' 秒'],['位置',val.position+' 米']);
     if(actor.id==='V002'||actor.id==='V003')stat.push(['得分',val.points],['减速',val.slow+' 秒'],['封锁',val.disarm+' 秒']);
     if(!m&&actor.id!=='V007')stat.push([val.curing?'使用剩余':'解药时限',val.late?'已失效':(val.curing||val.serum)+' 秒'],['可见度',count(val.vision*100)+'%'],['状态剩余',val.status+' 秒']);
     numbers.replaceChildren(...stat.map(([k,v])=>{const x=make('div','');x.append(make('dt',k),make('dd',v));return x}));
     skill.textContent=m?(ray?'切至近战':'切至射线'):actor.id==='V005'?(val.ward?'收盾':'开盾'):obj.caption;
     light.textContent=ray?'发射射线':'轻击';
     skill.disabled=!actor.alive||val.cooldown>0||!!actor.transfer||!!val.curing;
     gear.parentElement.hidden=m||actor.id==='V007';
     crouch.parentElement.hidden=actor.id!=='V005';
     still.disabled=!actor.alive;
     hit.textContent='受击 '+samples[+sample.value][2];
     hit.disabled=!actor.alive;
     light.disabled=!actor.alive||!!actor.transfer||!!val.curing||cooldown>0||ray&&!val.rayAmmo;
     heavy.disabled=ray||light.disabled;
     late.hidden=m;late.disabled=!actor.alive||val.late;
     evolve.hidden=actor.id!=='V007';evolve.disabled=!actor.alive||!val.late;
     dir.hidden=actor.id!=='V005';
     revive.hidden=actor.alive||val.human;revive.disabled=!val.canRevive;
     revive.textContent=val.canRevive?'重生':'近战击倒 · 无法重生';
     antidote.hidden=m||actor.id==='V007';antidote.disabled=val.serum<=0||!!actor.transfer;
     label.textContent=obj.caption+'　'+obj.input;
     desc.textContent=obj.summary;
     limits.textContent=obj.estimate+' '+(m||actor.id==='V007'?'':'血清是开局道具。取消英雄目标，近身轻击感染后，15 秒内可用解药，使用需 2 秒，进入终极时刻后失效。')+' 数值仅作试算，演示动作时长独立。';
     history.replaceChildren(...actor.history.slice(-6).reverse().map(v=>make('p',v.time.toFixed(2)+' 秒　'+v.text)));
     visit.textContent='查看对应动作　'+labelFor(actor.id,viewKey);
   }
   reset();dialog.showModal();dialog.scrollTop=0;
 }
 globalThis.ArchiveNumbers={open};
})();
