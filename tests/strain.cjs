/* Only synthetic time and offline project files are used in this test. */
const assert=require('node:assert/strict');
const book=require('../catalog/mutation.json');
const data={...require('../catalog/simulation.json'),mutation:book};
require('../web/strain.js');
require('../web/mechanics.js');
const {Example}=ArchiveStrain,{Bench}=ArchivePlay;
const eq=(a,b)=>assert.deepEqual(a,b);
const create=(i,o)=>new Example(book,'V00'+i,o);
eq(Object.values(book.strains).map(x=>x.term),['疾风体','咆哮体','缠绕体','魅影','铁甲体','妖姬','母体','终极母体']);
assert.throws(()=>create(9));
for(let i=1;i<=8;i++){
  const person=create(i);
  assert(!person.finalStage(46));
  if(i<8)assert(person.finalStage(45));
  person.advance(11.99);eq(person.shell,false);
  person.advance(.01);eq(person.shell,true);
  assert(person.hurt(1).immune);
  person.advance(2.49);
  assert(person.hurt(1).immune);
  person.advance(.01);
  eq(person.shell,false);
  person.advance(11.98);eq(person.shell,false);person.advance(.02);assert(person.shell);
  person.hurt(80000);eq(person.hp,0);assert(!person.use());
  assert(person.revive());eq(person.visibility,.05);
  person.advance(4.999);eq(person.visibility,.05);person.advance(.001);eq(person.visibility,1);
  const hit=person.strike({distance:1});assert(hit.infection);
  person.advance(10);person.infect();
  if(i<=6){
    eq(person.numeric.serum,15);person.advance(14.95);assert(person.recover());
    assert(person.full&&person.human&&!person.alive);
    const spare=create(i);spare.infect();spare.advance(15);assert(!spare.recover());
  }else assert(!person.recover());
}
{
  const e=create(1);eq(e.move,1);e.use();assert(e.move>1.85);
  const before=e.move;e.hurt(3800);assert(e.move>before);e.advance(6);assert(e.move>1.2&&!e.activeNow);
  assert(!e.use());e.advance(6);assert(e.use());
}
{
  const e=create(2);e.use({distance:8.01});eq(e.points,0);
  e.advance(12);e.use({distance:8});eq(e.points,2);eq(e.numeric.slow,6);
  e.advance(6);eq(e.numeric.slow,0);
}
{
  const e=create(3);e.use({hero:true});eq(e.history.at(-1).damage,1000);eq(e.numeric.disarm,0);
  e.advance(12);e.use({wall:true});eq(e.numeric.disarm,0);
  e.advance(12);e.use();eq(e.numeric.disarm,6);eq(e.points,3);
}
{
  const e=create(4);e.use();eq(e.visibility,.05);e.advance(6);eq(e.visibility,1);
}
{
  const e=create(5);assert(e.use());eq(e.hurt(1652).loss,287);
  for(const facing of ['back','side','above','below'])eq(e.hurt(100,{facing}).loss,100);
  eq(e.hurt(1200,{type:'heroBomb'}).loss,600);eq(e.hurt(3000,{type:'heroSword'}).loss,0);
  eq(e.hurt(100,{type:'knife'}).loss,20);assert(e.move<1);e.advance(2);eq(e.numeric.energy,65);
  e.use();assert(!e.shield);e.advance(1);eq(e.numeric.energy,75);
  e.use();e.advance(5);assert(!e.shield&&e.energy>0&&e.energy<10);
}
{
  const e=create(6,{hp:2000,allyHP:3880});assert(!e.use({aimed:false}));
  assert(e.use());eq(e.move,0);e.advance(.41);eq(e.hp,2300);eq(e.ally.hp,4000);
  eq(e.numeric.position,e.ally.position);assert(!e.numeric.collision&&e.move>1);
  e.advance(3);assert(e.numeric.collision);
  const f=create(6,{hp:1750});f.use();f.ally.hp=0;f.advance(.5);eq(f.hp,1750);eq(f.position,0);
}
{
  const e=create(7);eq(e.hp,11000);e.use();eq(e.hurt(540,{facing:'back'}).loss,54);
  assert(!e.evolve());e.finalStage();assert(e.evolve());eq(e.hp,40000);
  assert(!e.evolve());assert(e.arm(2));eq(e.weapon,'beam');
  const blocked=e.strike({distance:21,wall:true});eq(blocked.hit,false);eq(blocked.damage,0);
  e.advance(2);assert(e.strike({distance:24}).infection);
  e.advance(2);const hero=e.strike({distance:21,hero:true});assert(hero.damage>0&&!hero.infection);
  e.advance(2);e.arm(3);eq(e.strike({hero:true}).damage,3000);
  e.advance(1);eq(e.strike({heavy:true,hero:true}).damage,4500);
}
{
  const bench=new Bench(data,'A002','bio',{mutant:'V003'});
  bench.tap('left');bench.advance(.5);bench.reload();assert(bench.loading);
  bench.activateEnemy();assert(!bench.loading&&bench.disarmed);assert(!bench.tap('left'));bench.advance(6);
  assert(!bench.disarmed);assert(bench.tap('left'));
  const b=new Bench(data,'A002','bio',{mutant:'V005'});
  b.activateEnemy();eq(b.impact(1652,'测试'),287);eq(b.hp,4500-287);
  b.facing='back';eq(b.impact(100,'测试'),100);eq(b.hp,b.enemy.hp);
  b.target({mutant:'V006',late:false});b.impact(600,'测试');b.activateEnemy();b.advance(.44);eq(b.hp,3200);
  b.target({mutant:'V007',late:true});assert(b.enemyEvolve());eq(b.hp,40000);
  b.target({mutant:''});eq(b.hp,2000);
}
let n=0;
for(const id in data.weapons)for(const mutant in book.strains){
  const b=new Bench(data,id,'bio',{mutant});b.activateEnemy();b.down('left');b.advance(1.35);b.up('left');
  b.advance(3);
  assert(b.hp===b.enemy.hp&&b.hp>0&&b.hp<=b.targetMax&&b.ammo>=0&&b.reserve>=0,id+' '+mutant);
  n++;
}
console.log('STRAIN_OK',Object.keys(book.strains).length,'targets',n,'weapon/target pairs');

