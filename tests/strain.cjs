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
  eq(person.numeric.serum,0);assert(!person.recover());
  const primary=create(i),base=create(i,{withSerum:false});
  eq(primary.maxHP-base.maxHP,i<=6?1000:0);
  primary.infect();primary.advance(10);primary.infect();
  if(i<=6){
    eq(primary.numeric.serum,15);primary.advance(14.95);assert(primary.recover());
    eq(primary.numeric.curing,2);assert(!primary.use()&&!primary.recover()&&!primary.strike());
    primary.advance(1.999);assert(!primary.human);eq(primary.numeric.curing,.001);
    primary.advance(.001);assert(primary.full&&primary.human&&!primary.alive);
    eq(primary.numeric.protection,2);eq(primary.visibility,.05);assert(primary.move>1);
    primary.advance(2);eq(primary.numeric.protection,0);eq(primary.visibility,1);eq(primary.move,1);
    const spare=create(i);spare.infect();spare.advance(15);assert(!spare.recover());
    spare.infect();spare.recover();spare.advance(1.998);spare.finalStage();spare.advance(.01);
    assert(!spare.human&&!spare.curing&&!spare.recover());eq(spare.numeric.serum,0);
    const fall=create(i);fall.infect();fall.recover();fall.hurt(99500);fall.advance(3);
    assert(!fall.human&&fall.revive()&&fall.alive);assert(!fall.recover());
  }else assert(!primary.recover());
  base.hurt(99990,{type:'knife'});assert(!base.revive());eq(base.numeric.canRevive,false);
  const rest=create(i,{stationary:true,hp:1});
  rest.advance(2.95);eq(rest.hp,1);rest.advance(.05);eq(rest.hp,1+Math.round(rest.maxHP*.1));
  rest.advance(.35);rest.hurt(60);const hurtHP=rest.hp;
  eq(rest.numeric.restIn,3);rest.advance(1.5);rest.rest(false);rest.advance(3);eq(rest.hp,hurtHP);
  rest.rest();rest.advance(2.95);eq(rest.hp,hurtHP);rest.advance(.05);assert(rest.hp>hurtHP);
  rest.advance(240);eq(rest.hp,rest.maxHP);eq(rest.numeric.restIn,0);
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
  for(const [type,part,raw,shielded] of [['bullet',0,1652,287],['sniper',0,1000,354],['flame',0,1294,453],['bolt',1,1740,600],['bolt',0,1097,465],['frost',1,1676,696],['frost',0,999,417]]){
    const a=create(5);a.use();eq(a.hurt(raw,{type,part}).loss,shielded);
    eq(a.hurt(raw,{type,part:2}).loss,raw);a.crouched=true;
    assert(a.hurt(raw,{type,part:2}).loss<raw);
  }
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
  e.advance(2);const hero=e.strike({distance:21,hero:true});assert(hero.damage===500&&!hero.infection);eq(e.rayAmmo,19);
  e.advance(2);e.arm(3);eq(e.strike({hero:true}).damage,3000);
  e.advance(1);eq(e.strike({heavy:true,hero:true}).damage,4500);
}
{
  const e=create(8);e.arm(2);e.strike({hero:true});eq(e.rayAmmo,19);
  e.advance(.99);eq(e.rayAmmo,19);e.advance(.01);eq(e.rayAmmo,20);
  for(let i=0;i<30&&e.rayAmmo;i++){e.strike({wall:true});if(e.rayAmmo)e.advance(.32)}
  eq(e.rayAmmo,0);e.advance(.32);assert(!e.strike());e.arm(3);e.advance(20);eq(e.rayAmmo,20);
  const b=new Bench(data,'A002','bio',{mutant:'V002'});eq(b.speed,1);
  b.activateEnemy();eq(b.speed,.53);b.advance(6);eq(b.speed,1);
  for(const [id,part,raw,loss] of [['A056',1,1740,600],['A078',0,1294,453],['A110',1,1676,696]]){
    const t=new Bench(data,id,'bio',{mutant:'V005',part});t.activateEnemy();
    eq(t.impact(raw,'测试',{power:1}),loss);eq(t.hp,5500-loss);
    t.target({withSerum:false,part:2,crouched:false});t.activateEnemy();eq(t.hp,4500);eq(t.impact(777,'测试'),777);
    t.target({crouched:true});t.activateEnemy();assert(t.impact(777,'测试')<777);
  }
}
{
  const bench=new Bench(data,'A002','bio',{mutant:'V003'});
  bench.tap('left');bench.advance(.5);bench.reload();assert(bench.loading);
  bench.activateEnemy();assert(!bench.loading&&bench.disarmed);assert(!bench.tap('left'));bench.advance(6);
  assert(!bench.disarmed);assert(bench.tap('left'));
  const b=new Bench(data,'A002','bio',{mutant:'V005'});
  b.activateEnemy();eq(b.impact(1652,'测试'),287);eq(b.hp,5500-287);
  b.facing='back';eq(b.impact(100,'测试'),100);eq(b.hp,b.enemy.hp);
  b.target({mutant:'V006',late:false});b.impact(600,'测试');b.activateEnemy();b.advance(.44);eq(b.hp,4200);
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
