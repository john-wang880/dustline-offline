/* Regression cases for ordinary inputs and mode-specific combinations. */
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const base=path.resolve(__dirname,'..');
require('../web/mechanics.js');
const data=require('../catalog/simulation.json');
const {Bench,mods}=ArchivePlay;
const gun=(id,mode='match',o={})=>new Bench(data,id,mode,o);
const eq=(a,b,n)=>assert.deepEqual(a,b,n);
const near=(a,b)=>assert.ok(Math.abs(a-b)<1.e-4,a+' != '+b);
const press=(b,t,key='left')=>{b.down(key);b.advance(t);b.up(key);return b};
const right=b=>b.tap('right');
const shots=b=>b.stats.shots;
const last=(b,k)=>b.trace.filter(x=>x.type===k).at(-1);
const check=b=>{
  const w=b.w;
  for(const v of [b.ammo,b.reserve,b.hp,b.extra,b.energy,b.rage,b.awake,b.charge,b.spool,b.stats.damage])
    assert.ok(Number.isFinite(v)&&v>=0,b.id+' bad '+v);
  assert.ok(b.energy<=100.000001&&b.ammo<=b.max&&b.charge<=1&&b.rage<=3);
  if(b.leftRight){
    eq(b.arms[0]+b.arms[1],b.ammo);
    assert(b.arms.every((a,i)=>a>=0&&a<=b.capacity[i]));
  }
  eq(b.totalStart+b.stats.returned,b.ammo+b.reserve+b.stats.spent,b.id+' accounting');
  if(w.kind==='melee')eq(b.ammo,0);
};
let cases=0;
const test=(name,cb)=>{try{cb();cases++}catch(e){console.error('failed scenario',name);throw e}};
test('rifle magazine transfer',()=>{
 const b=gun('A002');eq(b.w.score.accuracy,56.33);eq(b.ammo,30);
 press(b,.45);assert(shots(b)>=4);eq(b.ammo,30-shots(b));
 assert(b.reload());b.advance(b.loadTime-.02);assert(b.ammo<30);b.advance(.03);
 eq(b.ammo,30);eq(b.reserve,60-shots(b));check(b);
});
test('G11 continuous pool and additions',()=>{
 const b=gun('A095','bio',{magazine:true,bioMag:true,thunder:4});eq(b.max,700);
 press(b,79);eq(b.ammo,0);eq(b.reserve,0);eq(shots(b),700);assert(!b.reload());eq(b.stats.reloads,0);check(b);
 eq(gun('A095').max,300);
});
test('select strongest and keep modes',()=>{
 const b=gun('A069','bio');eq(b.ammo,180);eq(b.reserve,410);eq(b.loadTime,1.8);
 eq(gun('A069').reserve,230);
 const a=gun('A060','bio',{magazine:true,bioMag:true});eq(a.reserve,140);
 eq(gun('A060').reserve,80);eq(gun('A060','match',{magazine:true}).reserve,120);
 const v=gun('A113','challenge',{charged:true});assert(v.skill());
 eq(v.bonusUntil,12);eq(v.allyUntil,6);eq(v.speed,1.5);assert(!v.skill());
 press(v,7);eq(v.ammo,36);assert(v.stats.shots>=60);eq(v.stats.spent,0);
 v.advance(5.1);assert(!v.free);eq(v.speed,1);assert(v.tap());eq(v.ammo,35);check(v);
 for(const mode of ['mech','bio','chicken']){
   const m=gun('A113',mode,{charged:true});assert(m.skill());eq(m.bonusUntil,8);eq(m.allyUntil,0);eq(m.speed,1);
 }
 assert(!gun('A113','match',{charged:true}).skill());
});
test('regen, no overflow and kill requirement',()=>{
 const b=gun('A078','bio',{hp:100000});b.tap();b.advance(2);eq(b.ammo,14);eq(b.stats.returned,0);
 b.target({hp:1});b.tap();eq(b.ammo,15);eq(b.stats.returned,2);check(b);
 const m=gun('A078','bio',{hp:1});m.ammo-=7;m.reserve+=7;m.tap();eq(m.stats.returned,5);check(m);
 const c=gun('A078','match',{hp:1});right(c);c.tap();eq(c.stats.returned,1);eq(c.inspect.instant,1);
 const s=gun('A120','match',{hp:1});s.tap();s.advance(.2);eq(s.ammo,35);s.part=1;s.tap();
 eq(s.ammo,36);eq(s.stats.returned,2);eq(s.inspect.headRate,50);check(s);
});
test('interrupt one shell and whole magazine',()=>{
 let b=gun('A041');b.tap();b.advance(1.2);b.tap();b.advance(1);const n=b.ammo;
 assert(b.reload());b.advance(.8);eq(b.ammo,n+1);b.tap();assert(!b.loading);eq(b.ammo,n);check(b);
 b=gun('A002');b.tap();b.advance(.23);b.reload();b.advance(.33);b.swap();b.advance(3);eq(b.ammo,29);eq(b.reserve,60);check(b);
 b=gun('A035');b.tap();b.advance(.23);b.reload();right(b);b.advance(.63);assert(b.loading);eq(shots(b),2);b.advance(3);eq(b.ammo,35);check(b);
});
test('two independent hands and simultaneous operation',()=>{
 for(const uid of ['A086','A101','A124']){
   const b=gun(uid);const start=[...b.arms];press(b,.37,'right');
   eq(b.arms[0],start[0]);assert(b.arms[1]<start[1]);b.advance(.2);
   b.down('right');press(b,.63);b.up('right');assert(b.arms[0]<start[0]);
   b.reload();b.advance(4);eq(b.arms,start);check(b);
 }
});
test('three-shot groups include a partial final group',()=>{
 const b=gun('B032','match',{autoReload:false});eq(b.loadTime,2.2);
 right(b);eq(b.loadTime,2);eq(b.burstMode,true);
 b.tap();b.advance(.22);eq(b.ammo,18);eq(shots(b),3);
 b.advance(.3);b.reserve+=16;b.ammo=2;b.tap();b.advance(.28);eq(b.ammo,0);eq(shots(b),5);check(b);
});
test('held safety and spin',()=>{
 let b=gun('B034');b.tap();eq(shots(b),0);b.down('right');b.tap();b.up('right');eq(shots(b),1);check(b);
 b=gun('A049');press(b,1);eq(shots(b),0);
 b.down('right');b.advance(2.02);eq(shots(b),0);press(b,.14);assert(shots(b)>=2);b.up('right');check(b);
});
test('under-barrel quota is separate',()=>{
 for(const [id,normal,mutant,challenge] of [['A051',1,5,1],['A083',1,5,1],['A093',2,4,4]]){
   for(const [mode,n] of [['match',normal],['bio',mutant],['challenge',challenge]]){
     const b=gun(id,mode,{targets:3});eq(b.extra,n);
     for(let i=0;i<n;i++){assert(right(b));b.advance(1.6)}
     assert(!right(b));eq(b.ammo,b.max);eq(b.extra,0);eq(last(b,'impact').targets,3);check(b);
   }
 }
});
test('charged shot and arrow tips',()=>{
 const b=gun('A117','bio',{targets:7});eq(b.visual,'A117');right(b);
 b.advance(1.5);eq(b.charge,1);eq(b.visual,'H002');eq(b.score.penetrate,99);
 b.tap();eq(b.charge,0);assert(last(b,'impact').targets>=4);check(b);
 const a=gun('A110');assert(!right(a));eq(a.ice,false);eq(a.hitValue(false,1),139);
 const c=gun('A125','challenge',{hp:10000,targets:5});right(c);press(c,1.31);
 assert(c.effects['冻结']>c.clock);eq(last(c,'impact').targets,5);eq(c.ammo,c.max-1);check(c);
});
test('mode-specific energy and extra ammo',()=>{
 for(const mode of ['challenge','bio']){
   const b=gun('A097',mode,{charged:true});eq(b.reserve,mode==='challenge'?60:36);
   b.skill();eq(b.visual,'H003');b.tap();eq(b.awake,mode==='challenge'?5:0);check(b);
 }
 let b=gun('A120','mech',{charged:true,targets:7});b.skill();eq(last(b,'impact').targets,7);eq(b.energy,0);eq(b.ammo,b.max);
 b=gun('A118','challenge',{health:60});b.advance(20.1);right(b);eq(b.speed,1.4);eq(b.vital,90);b.advance(2.51);eq(b.speed,1);
 b=gun('A118','bio',{charged:true});right(b);eq(b.vital,65);eq(b.speed,1.4);
 b=gun('A115','mech');eq(b.flight,{time:2,speed:1.3});
});
test('rage lasts four separate ticks',()=>{
 const b=gun('A121','mech',{hp:100000});press(b,.99);eq(b.rage,1);b.advance(.6);right(b);const n=b.ammo;
 const dm=b.stats.damage;b.tap();eq(b.stats.damage-dm,132);b.advance(4.1);eq(b.stats.damage-dm,532);eq(n,b.ammo);
 b.prime();eq(b.rage,3);check(b);
});
test('counter, launch, split, backstab, whirlwind',()=>{
 const a=gun('C025','challenge');a.incoming(.65);a.advance(.57);right(a);a.advance(.27);eq(a.stats.skills,1);eq(a.vital,65);eq(last(a,'impact').label,'一闪');
 const b=gun('C035','challenge',{hp:100000,charged:true,targets:5,kills:601});
 eq(b.visual,'H005');b.reload();b.advance(.31);eq(b.visual,'H008');eq(b.score.range,75);right(b);b.advance(.2);eq(last(b,'impact').targets,5);eq(b.energy<10,true);eq(b.effects['击飞']>b.clock,true);
 const c=gun('C035','match',{behind:true});eq(c.hitValue(),135);eq(c.hitValue(true),253);
 const d=gun('C038','head',{targets:5});right(d);d.advance(.2);eq(last(d,'impact').targets,5);
 const f=gun('C032','challenge',{hp:5000});right(f);f.advance(.6);assert(f.effects['击飞']>0);
});
test('moon set and grenades',()=>{
 const b=gun('A124','bio',{set:4,hp:1});eq(b.reserve,210);assert(b.hitValue()>gun('A124','bio').hitValue());
 b.tap();eq(last(b,'kill').ashes,true);
 for(const [uid,mode,label] of [['D002','match','致盲'],['D009','match','眩晕'],['D016','challenge','冻结'],['D017','match','眩晕']]){
   const g=gun(uid,mode,{hp:5000});g.tap();eq(g.ammo,0);g.advance(.61);assert(g.effects[label]>0);if(uid==='D002')eq(g.stats.damage,0);check(g);
 }
 const m=gun('D016','match',{hp:5000});m.tap();m.advance(.6);eq(m.effects['冻结'],undefined);
 const n=gun('D011','match',{hp:5000});n.tap();n.advance(1);eq(n.trace.filter(o=>o.type==='impact').length,2);
});
test('deterministic timing',()=>{
 for(const id of ['A002','A049','A097','A124','C001']){
  const a=gun(id),b=gun(id);
  a.down();b.down();a.advance(3.61);for(let j=0;j<361;j++)b.advance(.01);
  eq(a.stats.shots,b.stats.shots,id);
 }
});
let tried=0,events=0;
const report=[];
for(const [uid,w] of Object.entries(data.weapons)){
  const entries=[];
  for(const key of Object.keys(mods)){
    const b=gun(uid,key,{hp:6000,targets:4,seed:219,magazine:true,bioMag:true,thunder:1,set:4,ideal:false});
    check(b);
    if(w.secondary==='hold')b.down('right');
    press(b,2.65);
    b.up('right');b.advance(1.7);
    if(uid==='D004'&&key!=='bio'){
      eq(shots(b),0);eq(b.ammo,1);assert(b.trace.some(e=>e.message.includes('仅限变异')));
    }else assert(shots(b)>0,uid+' '+key+' primary');
    check(b);
    b.prime();if(b.ch&&w.secondary==='parry')b.incoming(0);
    press(b,.21,'right');b.advance(1.95);check(b);
    b.skill();b.advance(.3);b.reload();b.advance(8.2);check(b);
    b.swap();b.advance(1.6);b.stop();check(b);
    entries.push(b.stats.shots);tried++;events+=b.serial;
    assert(b.visual===uid||data.variants[b.visual]===uid,uid);
  }
  report.push([uid,w.name,...entries]);
}
eq(tried,1440);eq(report.length,240);
if(process.argv.includes('--report'))fs.writeFileSync(path.join(base,'catalog/smoke.csv'),'\uFEFF'+[['编号','名称',...Object.values(data.modes)],...report].map(r=>r.join(',')).join('\n')+'\n');
console.log('MECHANICS_OK',cases,'scenarios,',tried,'mode tests,',events,'events');

