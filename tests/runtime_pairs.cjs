/* Build deterministic reference sequences from the existing offline UI logic.
   Run without --sample for all 240 x 6 and 240 x 8 pairings. */
const assert=require('node:assert/strict');
const fs=require('node:fs');
require('../web/strain.js');
require('../web/gold.js');
require('../web/mechanics.js');
const data=require('../catalog/simulation.json');
data.mutation=require('../catalog/mutation.json');
data.gold=require('../catalog/gold.json');
const {Bench,mods}=ArchivePlay;
const sample=process.argv.includes('--sample');
const to=fs.createWriteStream(process.argv[2]);
const picks=new Set('A002 A019 A035 A060 A069 A078 A093 A097 A113 A117 A118 A120 A121 A124 A125 B036 B038 C032 C035 C038 D002 D010 D011 D016'.split(' '));
let cases=0,steps=0,checkpoint=0;
const snapshot=b=>({
  ...b.snapshot(),shield:[b.shieldType(),b.shieldType(1),b.enemyFactor(),b.enemyFactor(true),b.enemyFactor(false,1)],aim:b.aim,speed:b.speed,flight:b.flight,inspect:b.inspect,
  estimate:[b.hitValue(false),b.hitValue(true),b.hitValue(false,.63)],
  energyLock:b.disarmed,progress:[b.heat,b.kick,b.rate,b.loadTime,b.vital,b.allyUntil,b.slowUntil],
  ink:b.markers.slice(-3),events:b.trace.map(e=>[e.type,e.time,e.amount??null,e.bulletCount??null,e.hits??null])
});
function run(code,mode,opts,seq){
 const b=mode==='mutation'?new ArchiveStrain.Example(data.mutation,code,opts):new Bench(data,code,mode,opts);
 const read=()=>mode==='mutation'?{...b.numeric,id:b.id,log:b.history.map(x=>[x.time,x.kind,x.loss??null,x.damage??null,x.hit??null])}:snapshot(b);
 const state={code,mode,opts,initial:read(),ops:[]};
 for(const op of seq){
   steps++;
   if(op===null){state.ops.push({state:read()});checkpoint++;continue}
   const [fn,...args]=typeof op==='number'?['advance',op]:Array.isArray(op)?op:op.split(' ');
   const result=b[fn](...args);
   state.ops.push({fn,args,ok:result===null||result===undefined?null:!!result});
 }
 state.ops.push({state:read()});
 cases++;checkpoint++;
 to.write(JSON.stringify(state)+'\n');
}
const all=Object.keys(data.weapons).filter(k=>!sample||picks.has(k));
const enemies=Object.keys(data.mutation.strains);
const regular=['down left',.44,'up left',.26,null,'tap right',.28,'tap left',.84,null,'tap r',.81,null,3.33,'tap f',.12,'tap v','tap q',1.14,'tap left',.75];
for(const [i,id] of all.entries()){
 for(const [k,mode] of Object.keys(mods).entries()){
   const opts={armor:k%2===0,behind:(k+i)%3===0,wall:k===2,moving:k>1,part:(i+k)%4,distance:k%3,targets:k+1,
      ideal:k%2===0,hp:k===4?35:800,charged:k>0,road:k>2,magazine:k%2===1,bioMag:true,thunder:k%5,
      set:k%4+1,kills:[0,200,600,2000][k%4],seed:100+17*i+3*k};
   run(id,mode,opts,regular);
 }
 for(const [j,v] of enemies.entries()){
   if(sample&&i>3)break;
   run(id,'bio',{mutant:v,late:j>4,targets:4,part:j%4,distance:j%2,behind:j===1,charged:true},
     ['activateEnemy',.45,'tap left',.42,null,'tap right',.2,'tap f','enemyEvolve',.38]);
 }
}
const explicit={
 A002:['down left',3.02,null,2.625,'up left','tap r',.3,'tap q',1.0,'tap left'],
 A019:['tap right','tap left',.070,null,.9,'tap r',.45,'tap q',.81,'tap left',.14],
 A078:['tap right','tap left',1.2,'tap left',1.1],
 A097:['prime','tap f','tap left',.4,'down left',2.5,'up left'],
 A113:['prime','tap f','down left',2.5,null,6,'up left',5],
 A117:['tap right',1.5,null,'tap left',.32,'tap left',1.44,'tap left'],
 A118:['prime','tap right',2.5,null,6],
 A120:['prime','tap f','tap left',.21,'tap left',.2,'tap r',2.44],
 A121:['prime','tap right','tap left',1.1,'tap left',1.4,'tap left',4.7],
 A125:['tap right','down left',1.4,null,'up left',2,'tap left'],
 B038:Array.from({length:32},()=>['tap left',.46]).flat(),
 C035:['tap r',.29,'prime','tap right',.085,null,.43,'tap left',.4,'tap r'],
 D002:['down left',.4,'up left',.62],D011:['tap left',.56,null,.45],D016:['tap left',.6,null,2.4]
};
for(const distance of [0,1,2]){
 for(const seed of [12,650,2501,5091,8888,16030,37319]){
   run('D011','match',{distance,seed,hp:5000},['tap left',.56,null,.43]);
 }
 for(const armor of [true,false])run('D013','match',{distance,armor,hp:5000},['tap left',.54,null,.03]);
 for(const goldProfile of ['2016','strong'])run('D015','bio',{distance,goldProfile,hp:5000},['tap left',.56]);
 run('D019','match',{distance},['tap left',3.19,null,.02]);
}
for(const [key,seq] of Object.entries(explicit)){
 for(const mode of ['challenge','bio','mech'])run(key,mode,{targets:5,part:1,hp:key==='A121'?20000:75},seq);
}
for(const w of Object.values(data.weapons)){
 if(w.secondary==='parry')run(w.id,'challenge',{},[['incoming',.6],.48,'tap right',.3,'incoming',.9]);
 if(w.leftRight||w.timing.spin||w.secondary==='hold')run(w.id,'bio',{},['down right',.92,'down left',.62,null,'up right',.22,'up left',.19,'tap r',2.4]);
 if(w.timing.load==='shell')run(w.id,'challenge',{},['tap left',1.2,'tap left',1.2,'tap r',.81,null,'tap left',1.2,'tap r',3.6]);
}
for(const id of enemies){
 run(id,'mutation',{hp:932},[['use',{distance:3,hero:true}],.38,null,.15,null,2.71,['hurt',118,{type:'heroSword'}],
  ['hurt',188,{type:'bullet'}],['strike',{heavy:true,hero:true}],2,['strike',{distance:8}],1.4,'infect',.1,null,'recover']);
 run(id,'mutation',{late:false},[['finalStage',46],['finalStage',12],'evolve',12.4,null,['hurt',48],1.25,['hurt',56],1.26,null,
    ['arm',2],['strike',{distance:22,wall:true}],1.32,['strike',{distance:22,hero:true}],.21,['hurt',90000],'revive',2.4,null,6]);
 run(id,'mutation',{},['use',2.6,null,4.2,null,'use',12.2,'use',1.2,'infect',15.01,'recover']);
}
for(const id of enemies){
 run(id,'mutation',{withSerum:false,stationary:true,hp:31},[2.99,null,.01,null,.75,['hurt',18],1.36,['rest',false],3.21,null,['rest',true],5.6,null,32]);
 run(id,'mutation',{},['infect',12,'infect',14.99,'recover',1.999,null,.001,null,1,null,1]);
 run(id,'mutation',{},['infect',.4,'recover',1.27,['finalStage',43],1.89,null,'infect','recover',3]);
 run(id,'mutation',{},['infect',.4,'recover',1.27,['hurt',85000,{type:'knife'}],2.15,null,'revive']);
}
for(const type of ['bullet','sniper','flame','bolt','frost','heroSword','heroBomb','knife']){
 for(const crouched of [true,false])run('V005','mutation',{crouched},['use',...([0,1,2,3].flatMap(part=>[['hurt',443,{type,part}],.25,null]))]);
}
run('V008','mutation',{},[['arm',2],.03,...Array.from({length:31},(_,i)=>[['strike',{hero:true,distance:7,wall:i%2===0}],.32,...(i%5===0?[null]:[])]).flat(),null,['arm',3],1.78,null,27]);
for(const id of ['A056','A078','A110','A097','B001'])for(const part of [0,1,2]){
 run(id,'bio',{mutant:'V005',part,crouched:false,withSerum:false,stationary:true},
    ['activateEnemy','down left',1.4,'up left',.31,null,3.21,null,['target',{crouched:true,withSerum:true}],'activateEnemy','down left',1.22,'up left',.41,null]);
}
for(const goldProfile of ['2016','strong'])for(const id of ['A127','A031','A057','A056','B006','C003','D009','A125','A002','A095']){
  for(const goldPieces of [1,3,4]){
    run(id,'challenge',{goldPieces,goldProfile,targets:3},['tap left',.23,'goldSkill',.13,null,'goldPickup',.2,'tap left',.4,null,'tap r',.11,'goldDown',null,'tap left','goldRevive',null,4,'tap q',.61,null,1,'tap left',17.1,'tap f',.2,['goldPickup',true],null]);
  }
}
run('A127','challenge',{goldIds:['A127','B009','C011','D009'],temporary:['B009']},['tap f',['goldPickup',true],.2,'goldDown','goldRevive','goldDown','goldRevive','goldDown','goldRevive']);
const bag=['A078','A113','A097','A120','A113'];
for(const id of ['A002','A009','A064','A077','A078','A086','A097','A113','A120']){
 for(const mode of ['match','bio']){
  run(id,mode,{bag,magazine:true,bioMag:true,shotgunBonus:7,metres:2.2},
      ['tap right',.65,null,1.3,'tap left',1.1,'tap r',2.7,null,'tap right',1.2]);
 }
}
for(const w of Object.values(data.weapons)){
 if(w.features.helmetRange)run(w.id,'match',{armor:true,part:1,distance:2,metres:35},
  ['tap left',.2,null,['target',{metres:35.01}],'tap left',.16,null,['target',{metres:8,wall:true}],'tap left',.21]);
 if(w.cluster.length)run(w.id,'match',{ideal:false,hp:8000,seed:537},
  ['down left',.14,null,.35,null,.71,'up left',.48,null,'tap left',.19,'tap left',.2]);
}
for(const id of ['A093','A083','A051'])for(const mode of ['bio','match','challenge']){
 for(const goldProfile of ['2016','strong'])run(id,mode,{armor:true,targets:3,hp:9000,ideal:false,seed:2,goldProfile},
    ['tap right',.29,null,.7,'tap right',.02,'tap right',.6,null,['target',{distance:1}],'tap right',1.51,'tap right',1.7]);
}
for(const id of ['C006','C022','C023'])run(id,'bio',{hp:1e6},
 ['down left',.4,null,1.6,'up left',.88,'tap right',.9,null,.94]);
for(const id of ['A132','B039'])run(id,'match',{},['tap right','tap left',.11,null,.07,null,.49,'tap left',.1,'tap q',1.3]);
for(const power of [0,.124,.125,.45,.99,1])for(const mode of ['challenge','bio','match']){
 run('A110',mode,{hp:1e5,seed:10,wall:true,part:2,armor:true,targets:7},
   ['tap right','down left',1.3*power,null,'up left',.36,null,'tap left',.5,['target',{wall:false}],'down left',1.31,'up left',.1]);
}
run('A002','chicken',{},['pickup','down left',.77,'up left','tap r',2.45,null,'pickup',null,'tap p','pickup']);
run('C032','match',{hp:1e6},['down left',.58,null,.08,null,15.94,null,.98,'down left',.02,'down left',.66,null,'up left',5.01]);
run('B028','match',{autoReload:false},Array.from({length:19},()=>['tap left',1.4,null]).flat());
run('B019','match',{},Array.from({length:15},()=>['tap left',1.99,null,'tap left',.01,null]).flat());
run('B022','match',{autoReload:false},['tap left',.71,'tap r',3,'down left',3.1,'up left',null,'tap r',.2,'tap q',1,'tap r',.71,null,1.49,null,'down left',2.84,'up left','tap r',.3,null,2.1]);
for(const w of Object.values(data.weapons)){
 if(w.features.meleeDuringLoad)run(w.id,'match',{hp:1e5,part:1},
    ['tap left',.44,'tap r',.03,'tap right',.65,null,3.2,null]);
 if(w.curves?.length||w.cluster.length){
  const seen=new Set();
  for(const r of [...w.curves,...w.cluster]){
   const distance=[1,2,4].findIndex(k=>r.band&k);
   const moving=r.move===1;
   const repr=[distance,moving,r.mode,r.scope].join('/');
   if(seen.has(repr))continue;
   seen.add(repr);
   const pre=r.scope===1||r.mode==='burst'?['tap right',.15]:[];
   const seq=r.mode==='tap'?Array.from({length:11},(_,i)=>['tap left',1/w.timing.rate+.01,i%2?null:.001]).flat()
       :['down left',.11,null,.32,null,.29,null,.31,null,.51,'up left',.19,null,.14];
   run(w.id,'match',{distance,moving,hp:5e4,ideal:false,seed:133},[...pre,...seq]);
  }
 }
}
for(const goldProfile of ['strong','2016']){
 for(const id of ['A023','A031','A049','A068'])run(id,'match',{goldProfile,moving:true},
  ['tap right',.1,null,2.0,null,'down left',.23,'up left',null,.47,'tap right',.7,'tap r',.1,null,.8,'tap q',1.55]);
 for(const id of ['A028','A030','A056','A079','A111'])run(id,'challenge',{goldProfile,ideal:false},
  ['tap left',.4,null,'tap right',1.38,null,'tap left',.2,null,'tap right',.43]);
 for(const id of ['C003','C009','C011','C018'])for(const mode of ['match','challenge'])
  run(id,mode,{goldProfile,health:5,behind:true,hp:1},['down left',1.2,null,1.07,'up left',null,.5,'tap right',.88,null,3.1]);
 for(const id of ['A083','A051'])for(const mutant of ['V003','V007','V008'])
  run(id,'bio',{goldProfile,mutant},['tap right',.33,null,1.3,['target',{grenadeOffset:4.5}], 'tap right',.32,null,1.2,['target',{grenadeOffset:12}],'tap right',.4]);
}
for(const arm of ['left','right']){
 const other=arm==='left'?'right':'left';
 run('A086','bio',{hp:1e6,ideal:true},['down '+arm,3.14,null,.2,'up '+arm,'down '+other,.72,null,1.29,null,.38,null,.8,'tap '+arm,'up '+other,.4,null,'tap r',1.2,null,'tap q',3.42]);
}
for(const id of ['A078','A091'])run(id,'match',{},['tap left','tap q',.79,null,.02,'tap left',.32,null,.08,'tap left',1.2]);
run('A002','mech',{bag:['A115']},['tap left',.23]);
run('A113','match',{},['tap v','tap v',89.99,'tap v',null,.01,'tap v']);
run('A124','bio',{moonIds:['B037','D018','B037','C036'],temporary:['D018'],hp:1,ashesImmune:false,boss:true},['down left',.41,'up left']);
for(const mode of ['bio','challenge','match'])run('A097',mode,{hp:1e5,charged:true},['tap right',null,.1,'tap left',.05,null,.8,'tap right',.6]);
for(const boss of [false,true])run('C035','challenge',{boss,part:1,behind:true,hp:1e5,targets:3},
    ['tap r',.42,'tap q','tap right',null,2.58,'prime','tap right',.2,null,.51,'tap right',.2,null,.51,'tap right',.2,null,.6,'tap r',1.98,'tap left',.03,'tap left',1]);
run('C035','challenge',{hp:1e5},[119.5,null,.51,null,'tap right',.5]);
for(const goldProfile of ['strong','2016'])run('D009','match',{goldProfile,hp:1e5},
    ['down left',.1,'tap right',null,'up left',.3,null,.06,null,.2,null,'tap right',1]);
run('C035','match',{temporary:['C035'],kills:2000},['tap r',.3,'tap left',.65]);
run('A110','match',{moving:true},['down left',1.44,null,'up left',.6]);
for(const id of ['C017','C018','C020','C028'])run(id,'match',{hp:5e4},['down left',1.6,null,1.7,'up left',.54,'tap right',.64]);
run('D002','challenge',{},['tap left',.1,null,1.2]);
run('A002','challenge',{hp:1},['tap left',3,'tap left',.4,null,2.601,null,'tap left',.1]);
assert(cases>=(sample?200:3360));
to.end(()=>console.log('PAIRS',cases,'operations',steps,'checkpoints',checkpoint));
