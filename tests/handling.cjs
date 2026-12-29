/* Evidence-specific tests complement the independent GDScript replay.
   Every observation attached to the controls is traceable to a source row. */
'use strict';
const assert=require('node:assert/strict');
const data=require('../catalog/simulation.json');
data.mutation=require('../catalog/mutation.json');
data.gold=require('../catalog/gold.json');
require('../web/strain.js');
require('../web/gold.js');
require('../web/mechanics.js');
const load=(id,mode='match',options={})=>new ArchivePlay.Bench(data,id,mode,{hp:999999,...options});
const held=(b,s,key='left')=>{b.down(key);b.advance(s);b.up(key);return b};
const count=(b,key)=>b.trace.filter(e=>e.type===key).length;
const verify=b=>{
  assert.equal(b.ammo+b.reserve+b.stats.spent,b.totalStart+b.stats.returned+b.stats.picked);
  if(b.leftRight){
    assert.equal(b.ammo,b.arms[0]+b.arms[1]);
    assert(b.arms.every((n,i)=>Number.isInteger(n)&&n>=0&&n<=b.capacity[i]));
  }
};
const n=(a,b)=>assert(Math.abs(a-b)<1e-6,a+' vs '+b);
const eq=assert.equal;
let shots=0,loaded=0;
for(const key of ['left','right']){
  const i=Number(key==='right'),other=i?'left':'right';
  const b=held(load('A086','bio'),3.1,key);
  eq(b.arms[i],0);eq(b.arms[1-i],35);
  assert(!b.loading&&b.handLoading(i)&&!b.handLoading(1-i));
  const before=b.handUntil[i]-b.clock;
  n(before,2.3+34/11-3.1);
  b.down(other);b.advance(before-.01);
  eq(b.arms[i],0);assert(b.arms[1-i]<12);assert(!b.tap(key));b.up(other);
  b.advance(.011);eq(b.arms[i],35);eq(b.reserve,175);eq(b.stats.reloads,1);
  assert(b.tap(key));eq(b.arms[i],34);verify(b);
  // Both hands loaded simultaneously. Switching interrupts both, returning no free rounds.
  assert(b.reload());assert(b.handLoading(0)&&b.handLoading(1));const left=[...b.arms];
  b.advance(.9);b.swap();b.advance(3);assert.deepEqual(b.arms,left);
  eq(b.stats.reloads,1);verify(b);
}
for(const dt of [.009,.127,.91,3.15]){
  const b=load('A086','bio',{hp:1e8});
  b.down('left');b.down('right');
  for(let t=0;t<32;t+=dt){b.advance(Math.min(dt,32-t));verify(b)}
  b.stop();b.advance(3);verify(b);
  eq(b.ammo,0);eq(b.reserve,0);eq(b.stats.shots,280);eq(b.stats.reloads,6);
  shots+=b.stats.shots;loaded+=b.stats.reloads;
}
for(const [id,second] of [['A078',1.2],['A091',.8]]){
  const b=load(id);b.tap();b.swap();
  b.advance(second-.002);b.tap();eq(b.stats.shots,1);
  b.advance(.002);b.tap();eq(b.stats.shots,2);
  const held=load(id);held.tap();held.advance(second);held.tap();eq(held.stats.shots,1);
}
for(const w of Object.values(data.weapons)){
  if(!w.features.meleeDuringLoad)continue;
  const b=load(w.id);b.tap();b.advance(.44);assert(b.reload(),w.id);
  b.tap('right');b.advance(.04);
  assert(b.loading&&b.pending,w.id);b.advance(8);verify(b);eq(b.ammo,b.max,w.id);
  eq(b.stats.shots,2,w.id);
}
for(const id of ['A028','A030','A056']){
  const b=load(id,'challenge');
  const spread=b.aim.scatter;
  b.tap('right');n(b.aim.scatter,spread);
  const old=load(id,'challenge',{goldProfile:'2016'}),hip=old.aim.scatter;
  old.tap('right');assert(old.aim.scatter<hip,id);
}
for(const id of ['A079','A111']){
  const b=load(id);assert(b.tap('right'));eq(b.zoom,1);
  b.tap('right');eq(b.zoom,0);
}
{
  const b=load('A031','match',{moving:true}),s=b.aim.scatter;
  eq(b.tm.spin,0);b.tap('right');assert(b.braced&&!b.moving);
  assert(b.aim.scatter<s);eq(b.speed,0);b.tap();eq(b.stats.shots,1);
  b.reload();eq(b.braced,false);
  const old=load('A031','match',{goldProfile:'2016'});
  assert(old.tm.spin>0);old.tap();eq(old.stats.shots,0);
}
for(const [id,key] of [['A049','left'],['A023','right']]){
  const b=load(id);b.tap(key);b.advance(b.tm.spin+.4);
  eq(b.spool,1);eq(b.stats.shots,0);b.tap();eq(b.stats.shots,1);
  b.swap();eq(b.spool,0);b.advance(4);eq(b.spool,0);
}
{
  const b=load('A083','bio');eq(b.grenadeDamage(),500);eq(b.grenadeDamage(4.5),250);
  eq(b.grenadeDamage(10),0);eq(b.grenadeDamage(0,true),9);
  b.armor=true;eq(b.grenadeDamage(0,true),7);
  eq(load('A083','bio',{goldProfile:'2016'}).grenadeDamage(),391);
  eq(load('A051','challenge').extra,5);
  eq(load('A051','bio',{mutant:'V007'}).grenadeDamage(),480);
  eq(load('A115','mech').flight.speed,1.3);
  eq(load('A002','mech',{bag:['A115']}).flight.time,2);
}
for(const id of ['C003','C009','C011','C018']){
  for(const [mode,old,behind,heal] of [['match',false,true,true],['match',true,true,false],['challenge',false,true,false],['bio',false,false,false]]){
    const b=load(id,mode,{hp:1,health:12,behind,goldProfile:old?'2016':'strong'});
    b.tap();b.advance(1.5);eq(b.stats.kills,1,id);
    eq(b.vital,heal?100:12,id);
  }
}
{
  const b=load('A113','bio');b.tap('v');b.advance(89.99);b.tap('v');eq(count(b,'display'),1);
  b.advance(.01);b.tap('v');eq(count(b,'inspect'),3);eq(count(b,'display'),2);
  const c=load('A002','challenge',{hp:1});c.tap();c.advance(3);c.tap();eq(c.snapshot().comboChain,2);
  c.advance(3.01);eq(c.snapshot().comboChain,0);
  const d=load('D002','challenge');assert(!d.tap());eq(d.ammo,1);
  const e=load('A124','bio',{moonIds:['A124','B037','C036','D018','D018'],temporary:['C036']});
  eq(e.set,3);
  eq(load('C035','bio',{temporary:['C035'],kills:2000}).stage,0);
}
const trace=(id,options={})=>{
 const b=load(id,'match',options);b.down('left');const a=[b.aim];
 for(let f=1;f<12;f++){b.advance(1/b.rate);a.push(b.aim)}
 b.up('left');return a;
};
{
 const near=trace('A053'),mid=trace('A053',{distance:1});
 eq(near[3].drift,0);assert(near[4].drift>0);assert(mid[3].drift>0);
 n(near[6].drift,near[9].drift);assert(near[7].lateral<0&&mid[7].lateral>0);
 const ak=trace('A002');assert(ak[1].drift>0);n(ak[4].drift,ak[9].drift);
 const m=load('A110','match',{moving:true}),s=load('A110');
 n(m.aim.scatter,s.aim.scatter);
 for(const t of ['A002','A053','A063','A081','A111'])for(const d of [0,1,2]){
   const b=load(t,'match',{distance:d});held(b,.6);b.advance(.45);
   eq(b.pattern,0);eq(b.traceRecord(b.w.curves),null);
 }
}
console.log('HANDLING_OK',shots,'alternating or concurrent shots,',loaded,'independent reloads,',
 Object.values(data.weapons).filter(w=>w.features.meleeDuringLoad).length,'reload melee actions');
