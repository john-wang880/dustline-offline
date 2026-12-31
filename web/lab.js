/* Local sandbox for the balance sheet, hotkeys and event ledger. */
(() => {
 'use strict';
 function install({$,data,picture,effect,lookup,element,desktop}){
   const modal=$('lab'),select=$('labWeapon'),mode=$('labMode');
   const {weapons,modes}=data;
   const canvas=$('labCanvas'),ctx=canvas.getContext('2d');
   const {Bench,names}=ArchivePlay;
   let volley=null;
   let b,paused=false,lastTime=0,loopId=0,previewTo=0,stage='',lastEvent=-1,lastTuning='',lastPaint=-1,inspect=false;
   const setText=(id,text)=>{const node=$(id);if(node.textContent!==String(text))node.textContent=text};
   const key=n=>String(n).padStart(2,'0');
   const pct=n=>Math.max(0,Math.min(100,n)).toFixed(1)+'%';
   const change=()=>modal.open&&!paused;
   const recaptures=new Set();
   const triggers={left:'labLeft',right:'labRight',r:'labR',f:'labF',q:'labQ',v:'labV'};
   const hot={Space:'left',KeyZ:'right',KeyR:'r',KeyQ:'q',KeyF:'f',KeyV:'v',KeyP:'p'};
   const time=v=>Math.max(0,v).toFixed(1)+' 秒';
   const fmt=v=>Number.isFinite(v)?String(Number(v.toFixed(2))):'—';
   const bool=id=>$(id).checked;
   const n=id=>Number($(id).value);
   const tmode=()=>mode.value;
   const summary=uid=>weapons[uid];
   const groups=new Map();
   for(const w of Object.values(weapons)){
     if(!groups.has(w.group)){
        const opt=element('optgroup');opt.label=w.group;select.add(opt);groups.set(w.group,opt);
     }
     groups.get(w.group).append(new Option(w.id+'  '+w.name,w.id));
   }
   for(const [k,label] of Object.entries(modes))mode.add(new Option(label,k));
   for(const r of Object.values(data.mutation.strains))$('labStrain').add(new Option(r.term+' · '+r.health,r.id));
   const slots=['A','B','C','D'];
   const goldSets=slots.map((slot,i)=>{
     const row=element('div','slot');
     const sel=element('select');sel.id='goldSlot'+slot;
     const temp=element('input');temp.id='goldTemp'+slot;temp.type='checkbox';
     const which=['主武器','副武器','近战','投掷'][i];
     sel.setAttribute('aria-label',which);
     temp.setAttribute('aria-label',which+'限期');
     const lock=element('label');lock.append(temp,'限期');
     row.append(element('span','',which),sel,lock);$('goldEdit').append(row);
     sel.onchange=()=>{temp.checked=false;reset()};
     temp.onchange=()=>reset();
     return {slot,sel,temp};
   });
   function goldSelection(id){
     const preset=n('goldPieces'),profile=$('goldProfile').value;
     const ids=[],temporary=[];
     const auto=ArchiveGold.loadout(data.gold,id,preset<0?1:preset,profile);
     const tier=data.gold.profiles[profile];
     const counted=k=>data.gold.items[k]?.gold||tier.added.includes(k);
     const custom=preset<0;
     $('goldEdit').hidden=!custom;
     for(const {slot,sel,temp} of goldSets){
       const held=id.startsWith(slot);
       const previous=sel.value;
       const want=held?id:custom?previous:auto.find(k=>k.startsWith(slot));
       sel.replaceChildren(new Option('空位',''));
       for(const k of Object.keys(data.gold.items)){
         if(!k.startsWith(slot)||k!==id&&!counted(k))continue;
         sel.add(new Option(data.gold.items[k].name,k));
       }
       sel.disabled=held;sel.value=want||'';
       if(!sel.value)sel.value='';
       temp.disabled=!sel.value||!counted(sel.value);
       if(temp.disabled||!custom||previous!==sel.value)temp.checked=false;
       if(sel.value){
         ids.push(sel.value);
         if(temp.checked)temporary.push(sel.value);
       }
     }
     return {goldIds:ids,goldProfile:profile,temporary};
   }
   function equipGold(){
     const g=b.gold;if(!g)return;
     const s=g.snapshot(),a=g.stock(b.id);
     const hud=$('labGold');
     hud.open=s.counted.includes(b.id)||s.pieces>1||n('goldPieces')===-1||hud.contains(document.activeElement);
     setText('goldQuick',(b.classic?'2016':'增强')+'  /  '+s.pieces+' 件'+(s.skill?'  /  '+s.label+' '+s.level+' 级':''));
     $('goldSlots').replaceChildren(...s.ids.map(uid=>{
       const tag=element('span',s.counted.includes(uid)?'gilt':'',weapons[uid].name+(b.opts.temporary.includes(uid)?' · 限期':''));
       tag.title=uid;return tag;
     }));
     const lines=[s.pieces+' 件黄金装备'];
     if(a.extraReserve)lines.push('本枪备弹 +'+a.extraReserve);
     if(a.extraPool)lines.push('弹池 +'+a.extraPool);
     if(s.xpBonus)lines.push('经验 +'+s.xpBonus+'%');
     if(a.noDrop)lines.push('阵亡保留');
     if(s.trail)lines.push('装备幻影');
     setText('goldBonus',lines.join(' · '));
     const note=[b.classic?'采用 2016 年套装条件。':'增强档含后来的弹匣、经验、快切快换、眩晕和神弓计件变化。'];
     if(s.pieces<n('goldPieces')&&n('goldPieces')>1)note.push('保留选中的武器，不能重复占用同一槽位。');
     if(!b.ch&&s.skill)note.push('切到挑战模式可使用黄金主武器技能。');
     if(s.skill&&!b.id.startsWith('A'))note.push('使用技能需要切换到对应的主武器。');
     if(s.pieces)note.push('自动补齐按永久装备试算，技能倍率、持续与冷却未完整实测。');
     if(n('goldPieces')===-1)note.push('正在试用的栏位已锁定，限期件不计入套装。');
     setText('goldNote',note.join(''));
   }
   function goldPanel(){
     const g=b.gold;if(!g||!$('labGold').open)return;
     const s=g.snapshot(),a=b.id.startsWith('A')&&s.skill&&b.ch;
     const live=['自身 '+b.vital,'队友 '+s.allyHP];
     if(b.ch)live.push('复活 '+s.revives+' 次');
     if(s.cooldown)live.push('冷却 '+time(s.cooldown));
     if(s.pack)live.push('医疗包 '+time(s.pack));
     if(s.active)live.push('生效 '+time(s.active));
     if(s.speed!==1)live.push('速度 ×'+s.speed);
     if(s.damage!==1)live.push('伤害 ×'+s.damage);
     if(s.jump!==1)live.push('跳跃 ×'+s.jump);
     setText('goldReport',live.join('  ·  '));
     setText('goldCast',s.label+' · '+s.level+' 级');
     $('goldCast').hidden=!a;$('goldCast').disabled=paused||!s.alive||!!s.cooldown||!!b.loading;
     for(const id of ['goldAlly','goldSelf']){
       $(id).hidden=!a||s.skill!=='aid';$(id).disabled=paused||!s.pack||!s.alive;
     }
     $('goldDown').hidden=!s.alive;$('goldDown').disabled=paused;
     $('goldRevive').hidden=s.alive;$('goldRevive').disabled=paused||!s.canRevive;
     setText('goldRevive',s.canRevive?'免费复活':'请重置武器');
   }
   function opponent(){
     $('labMutant').hidden=!b.bio;
     const e=b.enemy;
     $('labOptions').hidden=$('labOpponent').hidden=!e;
     $('labSerum').parentElement.hidden=!e?.actor.gearBonus;
     $('labCrouch').parentElement.hidden=e?.id!=='V005';
     $('labLate').disabled=!e||$('labStrain').value==='V008';
     $('labFace').disabled=!e||b.behind;
     if(!e)return;
     const r=e.actor,values=e.numeric;
     const picture=$('labEnemyImage');
     if(picture.dataset.code!==e.id){
       if(desktop){
         $('toCreature').href='stage.html#'+e.id;
         $('toCreature').hidden=false;
       }
       picture.dataset.code=e.id;picture.src=data.opponents[e.id];picture.alt=r.alias+' · '+r.term;
     }
     picture.style.opacity=String(values.vision);
     setText('labEnemyName',r.term+'   /   '+r.caption);
     setText('labMutDesc',r.summary);
     $('labEvolve').hidden=!(e.id==='V007'&&e.late);
     setText('labAbility',e.id==='V005'?e.shield?'收盾':'开盾':e.id==='V008'?e.weapon==='beam'?'切回近战':'切换射线':'施放'+r.caption);
     $('labAbility').disabled=paused||values.cooldown>0||!!e.transfer||e.id==='V005'&&!e.shield&&e.energy<.001;
     $('labEvolve').disabled=$('labFast').disabled=paused;
     const detail=['移速 ×'+fmt(values.speed)];
     if(values.restIn)detail.push('下次恢复 '+time(values.restIn));
     if(e.id==='V005')detail.push(e.crouched?'蹲下':'站立','盾能量 '+pct(values.energy),b.behind?'背身':$('labFace').selectedOptions[0].textContent);
     if(e.id==='V006')detail.push('队友生命 '+values.allyHP,e.transfer?'准备传送':values.phase?'相位移动':'可碰撞');
     if(e.id==='V008')detail.push(values.weapon==='beam'?'射线已选':'近战已选');
     if(values.vision<1)detail.push('不透明度 '+pct(values.vision*100));
     if(values.status)detail.push('技能剩余 '+time(values.status));
     if(values.cooldown)detail.push('冷却 '+time(values.cooldown));
     if(b.disarmed)detail.push('主副武器封锁 '+time(b.disableUntil-b.clock));
     if(b.clock<b.slowUntil)detail.push('受到减速 '+time(b.slowUntil-b.clock)+' · 自身移速 ×'+fmt(b.speed));
     if(values.immune)detail.push('能量外壳 · 免击退');
     if(b.enemyFactor(false,b.charge)<1)detail.push('当前减伤 '+pct((1-b.enemyFactor(false,b.charge))*100));
     if(values.late)detail.push('终极时刻');
     setText('labEnemyState',detail.join('   ·   '));
     setText('labEnemyNote',r.hpNote+' '+r.estimate+' 选择新目标或更换命中部位会重置目标状态。');
   }
   const tune=()=>{
     const w=b.w,s=b.score,d=w.origin,tm=b.tm,g=b.w.kind,k=b.bio?'m':b.armor?'a':'h';
     const replaced=b.charge>.999||b.combined;
     const sig=[b.id,b.part,b.mode,b.grenadeOffset,b.friendly,b.mutant,b.loadTime,b.firstEmptyUsed,b.rangeMetres,b.armor,b.wall,b.behind,b.isBoss,b.distance,b.combined,b.burstMode,b.zoom,Math.floor(b.charge*100),b.set,b.gold?.active?b.gold.effect.damage||1:1,b.enemyFactor(false,b.charge),b.enemyFactor(true)].join('_');
     if(sig===lastTuning)return;
     lastTuning=sig;
     const rows=[];
     const put=(label,v,known,suffix='')=>{
       const div=element('div');
       div.append(element('small','',label),element('b',known?'':'estimate',(known?'':'≈ ')+fmt(v)+suffix));
       rows.push(div);
     };
     if(tm.reload)put(b.loading?.first?'首匣加速':'换弹',b.loadTime,!!d.reload&&b.loadTime===tm.reload,' s');
     if(b.features.altReach)put('刺刀距离',b.features.altReach,true,' m');
     if(b.val.grenadeRadius)put('榴弹半径',b.val.grenadeRadius,true,' m');
     if(w.secondary==='grenade'){
       const measured=b.id==='A083'&&b.grenadeOffset===0&&(b.friendly||!b.bio||b.classic);
       put(b.friendly?'友方榴弹伤害':'榴弹伤害',Math.round(b.grenadeDamage()),measured);
     }
     if(b.val.cycleSwap)put('切回周期',b.val.cycleSwap,true,' s');
     if(b.features.publicInterval)put('战绩展示',b.features.publicInterval,true,' s');
     if(b.features.helmetRange)put('头盔判定',b.features.helmetRange,true,' m');
     if(w.secondary==='underbarrel')put('下挂弹丸',b.val.secondaryPellets,true,' 颗');
     if(b.thrown)put('投出后等待',b.throwDelay,!!d.fuse,' s');
     if(!b.thrown)put('每秒次数',b.rate,tm.rateReported&&!b.combined&&(b.zoom===0||!!(d.aimRate||d.aimRpm)));
     if(!b.melee&&!b.thrown){
       put('精准',s.accuracy,w.scoreId===b.id);
       put('稳定',s.stability,w.scoreId===b.id);
       put('穿透',s.penetrate,w.scoreId===b.id);
     }
     if(s.range)put('范围',s.range,w.scoreId===b.id);
     if(!b.thrown)put('携带',s.mobility,w.scoreId===b.id);
     if(s.power)put('威力',s.power,w.scoreId===b.id);
     const reliable=d[k+b.part]&&!b.ch&&!b.wall&&!b.behind&&!b.distance&&!replaced&&!b.charge&&!b.w.moon&&b.mode!=='head';
     if(b.id==='C035'&&b.ch){
       put('烈风次数',b.features.galeUses,true);
       put('烈风伤害',Math.round(b.features.galeHit*(b.isBoss?b.features.galeBossScale:1)),!b.isBoss);
     }
     if(b.id==='D009'&&!b.classic){
       put('范围倍率',b.blastScale,false,' ×');
       put('快投引信',(b.val.fuse??.55)*b.features.quickFuseScale,false,' s');
     }
     if(b.id==='D011')put('首响试算',Math.round(b.doubleBlast(b.distance,false)*b.enemyFactor(false,b.charge)),false);
     else put(b.id==='C032'?'每次锯击':b.melee?'轻击伤害':b.thrown?'中心伤害':'单次全中',Math.round(b.hitValue(false,b.charge)*b.enemyFactor(false,b.charge)*b.blastPower*(b.id==='C032'?.45:1)),!!reliable&&!b.thrown&&b.id!=='C032'&&b.enemyFactor(false,b.charge)===1);
     if(w.dmg.alt)put(b.melee?'重击伤害':'近战伤害',Math.round(b.hitValue(true)*b.enemyFactor(true)),b.enemyFactor(true)===1&&!!(d[(b.bio?'altM':b.armor?'altA':'alt')+b.part]&&!b.behind&&!b.ch));
     if(w.pellets>1)put('单次弹丸',w.pellets,!!d.pellets);
     $('labTuning').replaceChildren(...rows);
   };
   function notes(w){
     const area=$('labFindings'),records=[...(data.references[w.id]||[])];
     if(w.id[0]==='A'&&b.mode==='chicken')records.push(...data.references['全体主武器']);
     for(const r of w.spreadNotes){
       const title=[r.distance==='未注明距离'?'':r.distance,r.mode,r.observation].filter(Boolean).join(' · ');
       const grade={N:'计数',A:'约值',Q:'形态',T:'建议'}[r.grade]||'';
       const text=[grade,r.value+r.unit,r.sample?'试射 '+r.sample+' 发':'',r.note].filter(Boolean).join(' · ');
       records.push({label:title,text,sources:[r]});
     }
     area.replaceChildren();$('labEvidence').hidden=!records.length;
     setText('labEvidenceCount',records.length+' 条');
     for(const entry of records){
       const row=element('div');
       row.append(element('b','',entry.label),element('p','',entry.text));
       for(const r of entry.sources){
         const a=element('a','',r.date+' ↗');
         a.target='_blank';a.rel='noopener noreferrer';a.href=r.url;a.title=r.key;
         row.append(a);
       }
       area.append(row);
     }
   }
   const policy=()=>{
     const w=b.w;
     notes(w);
     const origin=b.id==='A093'&&b.classic?'同期记录':w.ammoSource;
     setText('labPolicy','≈ 为估值或条件换算。'+(w.scoreId!==w.id?'缺少原面板，评分参照 '+w.scoreId+'。':'')+
       (b.melee?'':'弹量依据为'+origin+'。')+(w.known?'有评测记录的项目包括'+w.known+'。':''));
     const sources=$('labSources');sources.replaceChildren();
     const link=(text,href,title)=>{
       const a=element('a','',text+' ↗');a.target='_blank';a.rel='noopener noreferrer';
       a.href=href;a.title=title||text;sources.append(a);
     };
     link(w.panelUrl?'图鉴属性':'武器记录',w.panelUrl||w.refUrl);
     for(const ref of w.refs){const r=data.sources[ref];link(r.date,r.url,r.title)}
     if(b.gold?.pieces){
       link('套装记录','https://news.4399.com/gonglue/ssjj/yxgl/wq/664081.html');
       if(!b.classic)link('后期改动','https://games.sina.com.cn/w/y/2017-06-13/fyfzhpq6855881.shtml');
     }
   };
   function scatter(){
     ctx.clearRect(0,0,440,440);ctx.save();ctx.translate(220,210);ctx.lineWidth=1.5;
     ctx.strokeStyle='#1f3242';
     for(let i=-4;i<=4;i++){
       ctx.beginPath();ctx.moveTo(-220,i*46);ctx.lineTo(220,i*46);ctx.moveTo(i*46,-210);ctx.lineTo(i*46,230);ctx.stroke();
     }
     const ring=(x,y,r,c,f=null)=>{
       ctx.beginPath();ctx.arc(x,y,r,0,Math.PI*2);
       if(f){ctx.fillStyle=f;ctx.fill()}
       ctx.strokeStyle=c;ctx.stroke();
     };
     const radius=b.part===1?64:128;
     if(!b.melee&&!b.thrown){
       for(const r of [180,128,64,26])ring(0,0,r,'#3c5366');
       ctx.lineWidth=2;
       ring(0,0,radius,'#74b9ae','#81ebd00c');
       const spread=b.aim;
       ctx.setLineDash([6,7]);ring((spread.lateral||0)*8,-spread.drift*8,Math.min(195,spread.scatter*8),'#efc378');ctx.setLineDash([]);
       for(const point of b.markers){
         const recent=point.serial===b.stats.shots;
         ctx.globalAlpha=recent?1:Math.max(.24,.72-(b.clock-point.t)/20);
         const c=point.hit?'#83e7cc':'#ff916e';
         ring(point.x*8,point.y*8,recent?7.4:5,c,c);
       }
       ctx.globalAlpha=1;
     }else{
       const moving=b.pending||(b.thrown&&b.stats.shots);
       const reach=Math.min(192,(b.score.range||63)*2.02);
       for(const r of [174,120,66])ring(0,0,r,'#385267');
       if(b.id==='D011'&&b.lastJump){
         const x=b.lastJump.offset*38,h=b.lastJump.band>2?'#ed8f78':'#ffc07c';
         ctx.save();ctx.strokeStyle=h;ctx.lineWidth=4;ctx.beginPath();
         ctx.moveTo(0,-8);ctx.quadraticCurveTo(x/2,-105,x,-8);ctx.stroke();
         ring(x,-8,31,h,h+'33');ring(x,-8,8,h,h);ctx.restore();
       }
       ring(0,0,reach,b.thrown?'#efc378':'#7cdac4',moving?'#7cdac426':'#7cdac40b');
       for(let i=0;i<b.targets;i++){
         const a=i/Math.max(1,b.targets)*Math.PI*2;
         const r=b.targets===1?0:reach*.61;
         ring(r*Math.cos(a),r*Math.sin(a),16,'#83e7cc',moving?'#83e7cc':'#325c60');
       }
     }
     ctx.strokeStyle='#fff6d9';ctx.lineWidth=3;ctx.beginPath();
     for(const [x,y] of [[0,1],[0,-1],[-1,0],[1,0]]){
       ctx.moveTo(x*13,y*13);ctx.lineTo(x*26,y*26);
     }
     ctx.stroke();
     ctx.font='23px system-ui, sans-serif';ctx.textAlign='center';ctx.fillStyle='#bdd0da';
     ctx.fillText(b.melee||b.thrown?'范围示意':b.ideal?'散布示意 · 全中':'散布判定 · 圈内命中',0,214);ctx.restore();
   }
   function paint(force=false){
     if(!b||(!force&&b.clock-lastPaint<1/30))return;
     lastPaint=b.clock;const w=b.w,now=b.clock;
     if(stage!==b.visual){
       stage=b.visual;$('labPhoto').src=picture(stage);
       setText('labCode',stage);setText('labView',lookup.get(stage).name);
       const fx=effect(stage);
       $('labEffect').hidden=true;
       if(fx)$('labEffect').src=fx;else $('labEffect').removeAttribute('src');
     }
     if(lastEvent!==b.serial){
       const burst=b.recent.find(o=>o.n>lastEvent&&['fire','swing','impact','skill','throw'].includes(o.type));
       if(burst)previewTo=now+(b.melee||b.thrown||burst.type==='skill'?.76:.35);
       lastEvent=b.serial;
       const logs=b.recent.slice(0,7).map(e=>{
          const r=element('div',e.type);r.append(element('time','',e.time.toFixed(2)+' s'),element('span','',e.message));return r;
       });
       $('labTrace').replaceChildren(...logs);
     }
     $('labEffect').hidden=!(now<previewTo&&effect(stage)&&$('labEffect').complete&&$('labEffect').naturalWidth>0);
     $('labPhoto').hidden=!$('labEffect').hidden;
     setText('labAmmo',b.id==='C032'?Math.floor(b.sawEnergy*100+1e-6)+'%':b.melee?'∞':b.leftRight?b.arms.join('·'):b.ammo);
     setText('labReserve',b.melee||b.thrown||b.tm.load==='pool'?'':'/ '+b.reserve);
     setText('labAmmoType',b.id==='C032'?'锯击能量':b.leftRight?'左 · 右 ／ 备弹':w.ammoType+(w.secondary==='grenade'?' · 榴弹 '+b.extra:w.secondary==='underbarrel'?' · 下挂 '+b.extra:''));
     $('labPickup').disabled=b.reserve>=b.backup||paused;
     let status='就绪',bar=100,extra='';
     if(b.melee)extra='范围 '+fmt(b.score.range);
     if(b.id==='C032'){
       const warming=b.sawStart>=0&&!b.sawRunning;
       bar=warming?100*(now-b.sawStart)/b.val.sawWarm:b.sawEnergy*100;
       status=warming?'预热 · '+time(b.sawStart+b.val.sawWarm-now):b.sawRunning?'连续锯击':b.sawEnergy<1?'恢复能量':'可以启动';
       extra=b.sawRunning?'持续 '+time(b.sawEnergy*b.val.sawDuration):b.sawEnergy<b.features.sawRestart?'回到 20% 可启动':'按住左键 · 预热 0.6 秒';
     }
     if(b.w.kind==='machine'&&b.tm.load==='pool')extra='连续弹池 · 无需换弹';
     if(b.rateEnergy>0){
        bar=b.energy;status=names[b.id]+' · '+pct(b.energy);
        extra=b.energy>=100?'可释放技能':b.id==='A121'?'命中目标可积攒暴怒弹':'可点「预充能量」直接试用';
        if(b.rage||b.id==='A121')extra='暴怒弹 '+b.rage+' / 3'+(b.rageMode?' · 已切换':'');
        if(b.awake){status='已觉醒 · 剩余 '+b.awake+' 次';extra='射击消耗觉醒次数'}
        if(b.buff){
          const span=b.id==='A118'?b.val.duration:b.ch?b.val.buff:8;
          status=names[b.id]+' · 剩余 '+time(b.bonusUntil-now);bar=(b.bonusUntil-now)/span*100;
          extra=(b.free?'免耗弹 · ':'')+'移速 ×'+fmt(b.speed)+(b.allyUntil>now?' · 队友 '+time(b.allyUntil-now):'');
          if(b.id==='A118'&&b.ch)extra+=' · 生命 '+b.vital;
        }
     }else if(!extra)extra=b.thrown?'单次投掷后可重置':'切回 '+fmt(b.tm.swap)+' 秒';
     if(b.id==='B019'&&b.next>now&&b.ammo){
       status='复位中 · '+time(b.next-now);bar=100*(1-(b.next-now)/2);
     }
     if(b.tm.load==='stream')extra='松开发射 · 自动补入下一组';
     if(b.features.firstEmptyFactor)extra=b.firstEmptyUsed?'本条生命已用过首匣加速':'首次空匣约 '+fmt(b.tm.reload*b.features.firstEmptyFactor)+' 秒';
     if(w.secondary==='underbarrel'||w.secondary==='grenade')extra=(w.secondary==='underbarrel'?'下挂霰弹':'榴弹')+(b.extra<1?'已用尽':b.side>now?'冷却 '+time(b.side-now):'可用')+' · 已发射 '+b.stats.subshots;
     if(b.features.altReach)extra=fmt(b.rangeMetres)+' 米 · 刺刀'+(b.rangeMetres<=b.features.altReach?'可触及':'超出距离');
     if(b.features.helmetRange&&b.mode==='match'&&b.part===1&&b.armor&&!b.wall)extra=fmt(b.rangeMetres)+' 米 · '+(b.rangeMetres<=b.features.helmetRange?'头盔增强范围内':'超出增强范围');
     if(b.mech&&b.flight.time>1)extra='飞行时间 ×2 · 飞行速度 ×1.3';
     if(b.w.moon)extra='暗月 '+b.set+' 件 · '+(b.set>=4?'变异强化':b.set>=3?'灰烬':b.set>=2?'额外备弹':'单件');
     if(b.zoom)status='瞄准 '+b.zoom+' 档';
     if(b.burstMode)status='三连发';
     if(b.combined)status='组合形态';
     if(b.id==='C035'&&b.ch){
       if(b.galeLeft){
         status='烈风 · 剩余 '+b.galeLeft+' 次';
         extra=b.isBoss?'右键 · 首领减伤，免击飞':'右键发出 · 直线击飞';
         bar=100*b.galeLeft/b.features.galeUses;
       }else extra='烈风 '+pct(b.energy)+' · 击杀可加速';
     }
     if(b.id==='A097'){
       const ready=b.canUse&&b.energy>=100&&!b.awake;
       setText('rightText',ready?'启动觉醒':w.altName);
       if(ready)extra='右键启动 · 左键射出';
     }
     if(b.ice)status='冰霜箭';
     if(b.tm.spin){bar=b.spool*100;status=b.spool>=.9999?'已预热':'预热 '+pct(bar)}
     if(b.chargeStart>=0){bar=b.charge*100;status=(b.ice?'冰霜箭 · ':'')+'蓄力 '+pct(bar)}
     if(b.held&&b.thrown)status='松开投掷';
     if(b.pin>=0)status=b.pin-now>.18?'来袭 '+time(b.pin-now):'右键反击！';
     if(b.loading){
       status=(b.loading.first?'首匣加速 · ':'装填中 · ')+time(b.loading.until-now);
       bar=100*(now-b.loading.at)/(b.loading.until-b.loading.at);
     }else if(b.ready>now){status='切换中 · '+time(b.ready-now)}
     else if(!b.ammo&&!b.melee&&!b.free&&!b.rageMode&&b.extra<=0)status=b.reserve?'按 R 装填':'已用尽 · 重置后再试';
     if(b.thrown){
       const flight=b.events.find(e=>e.key==='throw'||e.key==='second');
       if(flight){
         status=(flight.key==='second'?'第二响倒计时 ':b.quickThrow?'快投倒计时 ':'起爆倒计时 ')+time(flight.at-now);
         bar=100*(1-(flight.at-now)/(flight.key==='second'?.42:b.throwDelay));
       }
       if(b.lastJump)extra=(b.lastJump.offset>0?'向右':'向左')+'弹跳 '+fmt(Math.abs(b.lastJump.offset))+' 米 · '+(['近距','中距','远距','范围外'][b.lastJump.band]);
     }
     const hands=b.handUntil.map(t=>Math.max(0,t-now));
     if(hands.some(t=>t>0)){
       status=hands.map((t,i)=>(i?'右':'左')+(t>0?'装填 '+time(t):'可开火')).join(' · ');
       bar=100*(1-Math.max(...hands)/b.loadTime);
     }
     if(b.braced){status='已架枪 · 禁止移动';extra='右键收起支架'}
     $('labMoving').disabled=b.melee||b.thrown||b.braced;
     if(b.braced)$('labMoving').checked=false;
     if(b.comboKills>1&&now<=b.comboUntil)extra='COMBO ×'+b.comboKills+' · 还剩 '+time(b.comboUntil-now);
     if(b.id==='D002'&&b.ch)status='挑战模式禁带闪光弹';
     if(b.id==='D004'&&!b.bio)status='仅限变异模式';
     if(volley)extra='试射 '+(b.stats.shots-volley.start)+' / '+volley.count+' 发';
     if(!volley&&b.w.curves?.length&&b.seriesCount>0&&now-b.lastShotAt<.32){
       const trace=b.traceRecord(b.w.curves);
       if(trace&&trace.settle)extra='连射第 '+b.seriesCount+' 发 · 第 '+trace.settle+' 发起趋稳';
     }
     if(b.gold&&!b.gold.alive)status=b.gold.revives?'阵亡 · 可免费复活':'阵亡 · 需重置';
     if(paused)status='暂停 · '+status;
     setText('labState',status);setText('labCharge',extra);
     $('labTimer').style.width=pct(bar);
     $('labLife').style.width=pct(b.hp*100/b.targetMax);setText('labHealth',b.hp+' / '+b.targetMax);
     setText('labFxState',Object.entries(b.effects).map(([k,t])=>k+' '+time(t-now)).join(' · ')||'');
     setText('labTotal','出手  '+b.stats.shots+'   命中  '+b.stats.hits+'\n累计伤害  '+b.stats.damage+'\n击破  '+b.stats.kills+'   换弹  '+b.stats.reloads);
     setText('labClock',now.toFixed(1)+' s');
     $('labInspect').hidden=!inspect;
     if(inspect){
       const i=b.inspect;
       setText('labInspect','V  ·  '+i.name+'   击破 '+i.kills+'  /  爆头 '+i.headRate+'%  /  近战 '+i.blade+'  /  总伤害 '+i.damage+(i.instant?'  /  瞬狙 '+i.instant:'')+(i.kept?'  ·  阵亡保留':''));
     }
     $('labLeft').classList.toggle('held',b.held);
     $('labRight').classList.toggle('held',b.rHeld);
     $('labCock').setAttribute('aria-pressed',String(b.rHeld));
     $('labSeries').disabled=paused||!!b.loading||(!volley&&!b.ammo);
     setText('labSeries',volley?'停止试射':'连射 '+Math.min(10,b.ammo||b.max)+' 发');
     if(!b.melee&&!b.thrown)setText('rText',b.loading?'装填中':'换弹');
     opponent();goldPanel();scatter();tune();
   }


   function endSeries(){
     if(!volley)return;
     b.up('left');
     const fired=b.stats.shots-volley.start;
     const landed=b.stats.hits-volley.hits;
     b.log('sample','试射 '+fired+' 发 · 命中 '+landed+' 次');
     volley=null;
   }
   function simulate(delta){
     if(!volley){b.advance(delta);return}
     // Integrate at shorter intervals so a long frame cannot spend extra rounds.
     while(delta>1e-8){
       const step=Math.min(delta,.01);
       b.advance(step);delta-=step;
       if(b.stats.shots>=volley.start+volley.count||!b.held||b.clock>volley.expire||b.loading){
         endSeries();b.advance(delta);break;
       }
     }
   }
   function frame(now){
     if(!modal.open)return;
     if(change()){
       simulate(Math.min(.08,Math.max(0,now-lastTime)/1000));
       paint();
     }
     lastTime=now;loopId=requestAnimationFrame(frame);
   }
   function state(){
     return {mutant:$('labStrain').value,facing:$('labFace').value,late:bool('labLate'),withSerum:bool('labSerum'),stationary:bool('labRest'),crouched:bool('labCrouch'),part:n('labPart'),distance:n('labDistance'),metres:n('labMetres'),targets:n('labCount'),armor:bool('labArmor'),
       wall:bool('labWall'),moving:bool('labMoving'),behind:bool('labBack'),ideal:bool('labIdeal'),boss:tmode()==='challenge'&&bool('labBoss')};
   }
   function reset(){
     endSeries();
     if(b)b.stop();
     const uid=select.value,w=summary(uid);
     const choices=$('labMetres'),limit=w.features.altReach||w.features.helmetRange;
     if(choices.dataset.weapon!==uid){
       choices.dataset.weapon=uid;
       choices.replaceChildren(new Option('跟随距离档','0'));
       if(limit){
         const beyond=limit+(limit>10?1:.1);
         choices.add(new Option(fmt(limit)+' 米',String(limit)));
         choices.add(new Option(fmt(beyond)+' 米',fmt(beyond)));
       }
       $('labEvidence').open=false;
     }
     const bag=['A113','A120','A078','A097'].filter((key,i)=>i===3?n('labShotgun')>0:bool(['labDrake','labHalo','labFlame'][i]));
     const gear=goldSelection(uid);
     if(uid==='A093')gear.goldProfile=$('labTyrant').value;
     if(uid==='D015')gear.goldProfile=$('labFootball').value;
     if(uid==='A083')gear.goldProfile=$('labGrenade').value;
     if((w.potential||w.moon)&&bool('labTemporary')&&!gear.temporary.includes(uid))gear.temporary.push(uid);
     b=new Bench(data,uid,tmode(),{...state(),magazine:bool('labMag'),bioMag:bool('labBio'),bag,
       ...gear,grenadeOffset:uid==='A083'?n('labOffset'):0,friendly:uid==='A083'&&tmode()==='match'&&bool('labFriendly'),
       shotgunBonus:n('labShotgun'),set:n('labSet'),thunder:n('labThunder'),kills:n('labTier'),road:bool('labRoad')});
     $('altDistanceBox').hidden=!limit;
     $('rifleOneBox').hidden=w.kind!=='rifle'||uid==='A113';
     $('rifleTwoBox').hidden=w.kind!=='rifle'||uid==='A120';
     $('sniperBox').hidden=w.kind!=='sniper'||uid==='A078';
     $('shotgunBox').hidden=w.kind!=='shotgun';
     $('tyrantBox').hidden=uid!=='A093';
     $('footballBox').hidden=uid!=='D015'||!b.bio;
     $('grenadeOffsetBox').hidden=uid!=='A083';
     $('grenadeProfileBox').hidden=uid!=='A083'||!b.bio;
     $('friendlyBox').hidden=uid!=='A083'||b.mode!=='match';
     $('temporaryBox').hidden=!(w.potential||w.moon);
     $('labSeries').hidden=!w.automatic||w.pellets!==1||w.explosive||b.melee||b.thrown||b.leftRight||!!b.tm.charge;
     $('labPickup').hidden=tmode()!=='chicken'||uid[0]!=='A'||w.timing.load==='pool';
     previewTo=0;stage='';lastEvent=-1;lastPaint=-1;lastTuning='';inspect=false;paused=false;
     setText('labPause','暂停');$('labPause').setAttribute('aria-pressed','false');
     const oldSpin=b.classic&&w.features.brace;
     setText('leftText',oldSpin?'预热连发':w.primary);setText('rightText',oldSpin?'按住预热':w.altName);
     const golden=b.ch&&uid.startsWith('A')&&b.gold?.skill?b.gold.snapshot().label:'';
     setText('rText',uid==='C035'?'切换形态':'换弹');setText('fText',w.fSkill||golden||'技能');
     equipGold();
     $('labR').disabled=uid!=='C035'&&!b.loadTime;
     $('labRight').disabled=w.secondary==='none'||(w.secondary==='quickThrow'&&b.classic);
     if(w.secondary==='quickThrow'&&b.classic)setText('rightText','2016 档无快投');
     $('labF').disabled=(!b.canUse||!w.fSkill)&&!golden;
     $('labPrime').hidden=!b.canUse;
     $('labWarn').hidden=w.secondary!=='parry'||!b.ch;
     $('labDual').hidden=!b.leftRight;
     $('labCock').hidden=w.secondary!=='hold';
     $('magBox').hidden=b.melee||b.thrown;
     $('bioBox').hidden=!b.bio||b.melee||b.thrown;
     $('roadBox').hidden=!b.mech||uid==='A115';
     $('moonBox').hidden=!w.moon;
     $('tierBox').hidden=!w.potential;
     $('extraBox').hidden=w.kind!=='machine';
     $('labGear').hidden=[...$('labGear').querySelectorAll('label')].every(e=>e.hidden);
     setText('labDesc',w.description);
     const tip={
       hold:'鼠标按住右键再点左键。触屏可点「扣住右键」，再按单发。',
       spin:w.features.brace&&!b.classic?'直接开火。右键架枪提高精准和稳定，再按右键收起。':w.features.keepSpin?'轻点左键启动预热，换弹或切枪时重置。':w.features.motorLatch?'右键启动后继续预热，移动减慢。换弹或切枪时重置。':'按住左键等待预热，或先按住右键再开火。',
       quickThrow:b.classic?'左键松开后投出。切到增强档可以右键快速投掷。':'左键松开后投出。右键直接投掷并缩短引信时间。快投比例为演示估计。',
       blade:uid==='A097'&&b.canUse?'充满后右键优先觉醒，再用左键射出。可点「预充能量」试用。':'',
       gale:b.ch?'先预充，再用右键连续发出三次烈风。勾选挑战首领，对照减伤与击飞。':'按 R 组合或拆分。切到挑战模式可试用烈风。',
       parry:b.ch?'点「模拟怪物来袭」，在倒计时末尾用右键反击。':'切到挑战模式可试用一闪。',
       tip:'按住左键蓄力后松开。切到挑战可更换箭头。',
       dual:'按住左右键同时开火。触屏可按住「同时齐射」。',
       underbarrel:'右键发射下挂霰弹，一次消耗 1 发。关掉「全部命中」可检查每发 5 颗弹丸命中几颗。',
       scopeCharge:'先按右键开镜，蓄力满后按左键。'
     }[w.secondary];
     setText('labTip',tip||'在图上按鼠标左右键，或使用下方按钮。空格主动作，Z 副动作，R 换弹，Q 切回。');
     $('bossBox').hidden=!b.ch||!(uid==='C035'||w.moon);
     $('labArmor').disabled=b.bio||b.melee||(b.thrown&&b.id!=='D013');
     $('labWall').disabled=b.melee||b.thrown;
     $('labMoving').disabled=b.melee||b.thrown;
     $('labIdeal').disabled=b.melee||b.thrown;
     $('labPart').disabled=b.thrown;
     const note=b.canUse&&b.w.fSkill?'可预充后按 F 试用 '+b.w.fSkill:'切换模式或武器将重置本次试用';
     b.log('setup',note);lastTime=performance.now();policy();paint(true);
   }
   function pause(val){
     if(!b||!modal.open)return;
     endSeries();paused=val;b.stop();
     setText('labPause',paused?'继续':'暂停');
     $('labPause').setAttribute('aria-pressed',String(paused));
     paint(true);
   }
   function op(k,down){
     if(!change())return;
     if(down&&volley)endSeries();
     if(k==='v'&&down)inspect=!inspect;
     if(k==='both'){
       b[down?'down':'up']('right');b[down?'down':'up']('left');
     }else b[down?'down':'up'](k);
     paint(true);
   }
   function bind(id,key){
     const el=$(id);const taps=new Map();
     el.addEventListener('contextmenu',e=>e.preventDefault());
     el.addEventListener('pointerdown',e=>{
       if(e.button!==0&&e.button!==2)return;
       const k=key||(e.button===2?'right':'left');
       e.preventDefault();el.setPointerCapture(e.pointerId);taps.set(e.pointerId,k);op(k,true);
     });
     el.addEventListener('pointermove',e=>{
       if(key||!change()||e.pointerType!=='mouse'||!taps.has(e.pointerId))return;
       for(const [n,k,active] of [[1,'left',b.held],[2,'right',b.rHeld]])if(!!(e.buttons&n)!==active)op(k,!!(e.buttons&n));
     });
     const release=e=>{
       if(taps.has(e.pointerId)){
         if(key)op(key,false);
         else if(e.pointerType==='mouse'){
           if(!(e.buttons&1))op('left',false);if(!(e.buttons&2))op('right',false);
         }else op(taps.get(e.pointerId),false);
         taps.delete(e.pointerId);
       }
     };
     for(const name of ['pointerup','pointercancel','lostpointercapture'])el.addEventListener(name,release);
     el.addEventListener('click',e=>{if(e.detail===0&&key){op(key,true);op(key,false)}});
   }
   for(const [k,id] of Object.entries(triggers))bind(id,k);
   bind('labModel');bind('labDual','both');
   $('labCock').onclick=()=>op('right',!b.rHeld);
   $('labSeries').onclick=()=>{
     if(!change())return;
     if(volley){endSeries();paint(true);return}
     if(b.held||b.rHeld||b.loading||!b.ammo||b.burstMode){
       b.log('setup','先松开操作键并切回连续射击');paint(true);return;
     }
     $('labIdeal').checked=false;b.ideal=false;b.markers=[];
     volley={start:b.stats.shots,hits:b.stats.hits,count:Math.min(10,b.ammo),expire:b.clock+b.tm.spin+10};
     if(!b.down('left')&&!b.held)endSeries();
     paint(true);
   };
   $('labPause').onclick=()=>pause(!paused);
   $('labReset').onclick=reset;
   $('labTarget').onclick=()=>{b.target(state());b.markers=[];b.log('setup','已重置目标');paint(true)};
   $('labCrouch').onchange=()=>{b.crouched=bool('labCrouch');if(b.enemy)b.enemy.crouched=b.crouched;paint(true)};
   $('labRest').onchange=()=>{b.stationary=bool('labRest');if(b.enemy)b.enemy.rest(b.stationary);paint(true)};
   for(const id of ['labStrain','labLate','labSerum'])$(id).onchange=()=>{
     for(const o of $('labStrain').options){
       const item=data.mutation.strains[o.value];
       if(item)o.textContent=item.term+' · '+(bool('labSerum')?item.health:item.baseHealth);
     }
     b.target(state());b.markers=[];b.log('setup','已选择 '+(b.enemy?.actor.term||'基础靶'));paint(true);
   };
   $('labFace').onchange=()=>{b.facing=$('labFace').value;paint(true)};
   $('labAbility').onclick=()=>{if(change()){b.activateEnemy();paint(true)}};
   $('labEvolve').onclick=()=>{if(change()){b.enemyEvolve();paint(true)}};
   $('labFast').onclick=()=>{if(change()){b.stop();b.advance(1);lastTime=performance.now();paint(true)}};
   $('labGold').ontoggle=()=>{if(b)goldPanel()};
   for(const [id,fn] of Object.entries({goldCast:()=>b.goldSkill(),goldSelf:()=>b.goldPickup(),goldAlly:()=>b.goldPickup(true),goldDown:()=>b.goldDown(),goldRevive:()=>b.goldRevive()}))
     $(id).onclick=()=>{if(change()){fn();paint(true)}};
   $('labPickup').onclick=()=>{if(change()){b.pickup();paint(true)}};
   $('labPrime').onclick=()=>{if(change()){b.prime();paint(true)}};
   $('labWarn').onclick=()=>{if(change()){b.incoming(1.1);paint(true)}};
   $('labExport').onclick=()=>{
     const csv=[['编号','模式','模拟秒','事件','说明','数值','目标数'],...b.trace.map(e=>[b.id,modes[b.mode],e.time,e.type,e.message,e.amount??'',e.targets??''])];
     const file=new Blob(['\ufeff'+csv.map(row=>row.map(v=>'"'+String(v).replaceAll('"','""')+'"').join(',')).join('\r\n')],{type:'text/csv;charset=utf-8;'});
     const link=element('a');
     link.href=URL.createObjectURL(file);link.download=b.id+'-'+modes[b.mode]+'-试用记录.csv';link.click();
     setTimeout(()=>URL.revokeObjectURL(link.href),2000);
   };
   $('labClose').onclick=()=>modal.close();
   for(const id of ['labWeapon','labMode','goldProfile','goldPieces','labMag','labBio','labThunder','labSet','labTier','labRoad','labDrake','labHalo','labFlame','labTyrant','labFootball','labOffset','labGrenade','labFriendly','labTemporary'])$(id).onchange=reset;
   $('labShotgun').onchange=()=>{
     $('labShotgun').value=String(Math.max(0,Math.min(999,Math.floor(n('labShotgun'))||0)));
     reset();
   };
   $('labMetres').onchange=()=>{
     if(n('labMetres'))$('labDistance').value=n('labMetres')<=3?'0':'2';
     b.target(state());b.markers=[];lastTuning='';paint(true);
   };
   for(const id of ['labPart','labDistance','labCount','labArmor','labWall','labMoving','labBack','labBoss','labIdeal'])$(id).onchange=()=>{
     if(id==='labDistance')$('labMetres').value='0';
     b.target(state());b.markers=[];lastTuning='';paint(true);
   };
   window.addEventListener('keydown',e=>{
     if(!modal.open||e.metaKey||e.ctrlKey||e.altKey||e.isComposing||!hot[e.code])return;
     if(e.code==='Space'&&['SELECT','INPUT','BUTTON','SUMMARY'].includes(e.target.tagName))return;
     if(e.repeat){e.preventDefault();return}
     e.preventDefault();recaptures.add(e.code);op(hot[e.code],true);
   });
   window.addEventListener('keyup',e=>{
     if(!recaptures.has(e.code))return;
     recaptures.delete(e.code);e.preventDefault();op(hot[e.code],false);
   });
   window.addEventListener('blur',()=>{if(modal.open&&b){b.stop();paint(true)}});
   document.addEventListener('visibilitychange',()=>{if(document.hidden&&modal.open)pause(true)});
   modal.addEventListener('close',()=>{
     cancelAnimationFrame(loopId);b?.stop();recaptures.clear();b=null;
     $('labPhoto').removeAttribute('src');$('labEffect').removeAttribute('src');
   });
   function open(id,shown){
     const uid=data.variants[id]||id;
     if(!weapons[uid])return;
     select.value=uid;
     mode.value=data.gold.items[uid].skill?'challenge':uid==='D004'?'bio':['A118','A120','A113','A097','A110','A125','C035','C038','C025','C026','C028','C029','D016'].includes(uid)?'challenge':
       ['A115','A121'].includes(uid)?'mech':weapons[uid].moon?'bio':'match';
     $('labCount').value='1';$('labPart').value='0';$('labDistance').value='0';
     for(const i of modal.querySelectorAll('input[type=checkbox]'))i.checked=i.id==='labIdeal'||i.id==='labSerum';
     for(const s of ['labThunder','labTier','labSet','labStrain','labFace','goldPieces','goldProfile','labFootball','labOffset','labGrenade'])$(s).selectedIndex=0;
     if(shown&&shown[0]==='H'&&+shown.slice(1)>=4)$('labTier').selectedIndex=((+shown.slice(1)-4)%3)+1;
     $('labShotgun').value='0';$('labTyrant').selectedIndex=0;
     $('labMetres').dataset.weapon='';$('labGear').open=false;
     if(!modal.open)modal.showModal();
     reset();
     if(shown==='H001'||/^H00[789]$/.test(shown))b.combined=true;
     if(shown==='H002'||/^H01[345]$/.test(shown)){b.tap('right');b.advance(b.tm.charge+.01)}
     if(shown==='H003'){b.prime();b.skill()}
     paint(true);modal.scrollTop=0;modal.focus({preventScroll:true});
     cancelAnimationFrame(loopId);lastTime=performance.now();loopId=requestAnimationFrame(frame);
   }
   return {open};
 }
 globalThis.ArchiveLab={install};
})();
