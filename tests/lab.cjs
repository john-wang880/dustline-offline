/* Offline tests use local generated HTML as fixture data. */
const fs=require('node:fs'), path=require('node:path'),assert=require('node:assert/strict');
const {chromium}=require('playwright');
const file=path.resolve(process.argv[2]);
const out=path.resolve(process.argv[3]),dir=path.dirname(file);
const html=fs.readFileSync(file,'utf8');
const {mode,rows,game,movies,effects}=JSON.parse(html.match(/<script type="application\/json" id="data">(.*?)<\/script>/s)[1]);
fs.mkdirSync(out,{recursive:true});
const props={headless:true,args:['--use-angle=swiftshader']};
if(process.env.CHROMIUM_PATH)props.executablePath=process.env.CHROMIUM_PATH;
else if(fs.existsSync('/usr/bin/chromium'))props.executablePath='/usr/bin/chromium';
async function test(){
 const chrome=await chromium.launch(props);
 try{
  const page=await chrome.newPage({viewport:{width:1366,height:930},locale:'zh-CN',offline:true,acceptDownloads:true});
  const errors=[];
  page.setDefaultTimeout(26000);
  page.on('pageerror',e=>{errors.push(e.message);console.error('browser error',e.message.slice(0,166))});
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,156))});
  await page.route('**/*',async r=>{
   let req=r.request(),u=new URL(req.url()),k=u.pathname.slice(1);
   if(u.host==='archive.invalid'&&req.method()==='GET'&&/^(?:editions\/02\/arms\/)?(?:(?:effects|renders|flashes)\/[ABCDHEF]\d{3}\.webp|motion\/[ABCDHEF]\d{3}\.mp4)$/.test(k)){
      let data=fs.readFileSync(path.join(dir,k));
      await r.fulfill({status:200,body:data,contentType:k.endsWith('.mp4')?'video/mp4':'image/webp'});
   }else{errors.push('blocked '+u.href.slice(0,100));await r.abort()}
  });
  await require('./archive_fixture.cjs')(page,html.replace('<head>','<head><base href="https://archive.invalid/">'));
  const shot=name=>page.screenshot({animations:'disabled',path:path.join(out,mode+'-'+name+'.png')});
  const txt=id=>page.textContent('#'+id);
  const click=id=>page.click('#'+id);
  const sel=(id,value)=>page.selectOption('#'+id,value);
  const choose=uid=>sel('labWeapon',uid);
  const fit=async id=>{
    const size=await page.locator('#'+id).evaluate(el=>[el.clientWidth,el.scrollWidth]);
    assert(size[1]<=size[0]+2,id+': '+size);
  };
  function ok(){assert.equal(errors.length,0,errors.slice(0,4).join('\n'))}
  assert.equal(rows.length,334);assert.equal(Object.keys(game.weapons).length,240);ok();
  await click('labOpen');
  await page.locator('#lab[open]').waitFor();
  assert.equal(await page.locator('#labWeapon option').count(),240);
  assert.equal(await txt('labCode'),'A120');assert.equal(await txt('labAmmo'),'36');
  await page.locator('#labPhoto').evaluate(i=>i.decode());
  await fit('lab');await shot('play');
  await sel('labCount','5');await click('labPrime');await page.keyboard.press('f');
  assert.match(await txt('labTrace'),/直线贯穿/);ok();
  await click('labPause');assert.equal(await txt('labPause'),'继续');
  await shot('energy');await click('labPause');
  await choose('A069');await sel('labMode','match');
  assert.equal(await txt('labReserve'),'/ 230');
  await click('labLeft');assert.equal(await txt('labAmmo'),'179');
  await page.keyboard.press('r');assert.match(await txt('labState'),/装填中/);
  await page.waitForFunction(()=>document.querySelector('#labAmmo').textContent==='180');
  assert.equal(await txt('labReserve'),'/ 229');
  await choose('A095');assert(await page.isDisabled('#labR'));assert.equal(await txt('labAmmo'),'300');
  await choose('A113');await sel('labMode','challenge');await click('labPrime');await click('labF');
  await click('labLeft');assert.equal(await txt('labAmmo'),'36');assert.match(await txt('labCharge'),/队友/);
  await page.keyboard.press('v');assert.match(await txt('labInspect'),/爆头/);
  await choose('C035');await page.keyboard.press('r');assert.equal(await txt('labCode'),'H001');
  await choose('A117');await click('labRight');await page.waitForFunction(()=>document.querySelector('#labCode').textContent==='H002');
  await choose('A086');await click('labDual');assert.match(await txt('labAmmo'),/34·34/);
  await choose('B034');await click('labLeft');assert.equal(await txt('labAmmo'),'6');
  await click('labCock');await click('labLeft');assert.equal(await txt('labAmmo'),'5');
  await choose('D002');await click('labLeft');assert.equal(await txt('labAmmo'),'0');
  await page.waitForFunction(()=>document.querySelector('#labTrace').textContent.includes('致盲'));
  await choose('A002');await sel('labMode','match');
  await page.click('#labGear summary');await page.check('#labDrake');await page.check('#labHalo');
  assert.equal(await txt('labReserve'),'/ 70');
  await page.click('#labEvidence summary');assert.match(await txt('labFindings'),/第三发/);
  assert((await page.locator('#labFindings a').count())>=2);
  await page.uncheck('#labDrake');await page.uncheck('#labHalo');
  await choose('A064');await sel('labMetres','2.2');assert.match(await txt('labCharge'),/可触及/);
  await sel('labMetres','2.3');assert.match(await txt('labCharge'),/超出/);
  await choose('A012');await sel('labMetres','35');await page.check('#labArmor');await sel('labPart','1');
  assert.match(await txt('labCharge'),/头盔增强/);
  await sel('labMetres','36');assert.match(await txt('labCharge'),/超出/);
  await page.uncheck('#labArmor');await sel('labPart','0');await sel('labDistance','0');
  await choose('A093');await sel('labMode','bio');await click('labRight');
  assert.match(await txt('labAmmoType'),/下挂 3/);
  assert.match(await txt('labTrace'),/下挂霰弹 · 5\/5/);
  await sel('labTyrant','2016');assert.equal(await txt('labAmmo'),'35');
  assert.equal(await txt('labReserve'),'/ 70');assert.match(await txt('labPolicy'),/同期记录/);
  await sel('labTyrant','strong');assert.equal(await txt('labAmmo'),'36');
  await page.locator('#labEvidence summary').click();
  await page.locator('#labEvidence').scrollIntoViewIfNeeded();await shot('observations');
  await choose('C032');assert.equal(await txt('labAmmo'),'100%');
  await page.locator('#labLeft').scrollIntoViewIfNeeded();
  await page.locator('#labLeft').hover();await page.mouse.down();
  await page.waitForFunction(()=>document.querySelector('#labState').textContent.includes('连续锯击'));
  await page.waitForFunction(()=>document.querySelector('#labAmmo').textContent!=='100%');
  await page.mouse.up();await page.waitForFunction(()=>document.querySelector('#labAmmo').textContent==='100%');
  await choose('A002');await sel('labMode','chicken');await click('labLeft');await click('labR');
  await page.waitForFunction(()=>!document.querySelector('#labPickup').disabled);
  await click('labPickup');assert.equal(await txt('labReserve'),'/ 60');await fit('lab');
  await choose('A120');await click('labReset');
  const fileEvent=page.waitForEvent('download');await click('labExport');
  const saved=await fileEvent;assert(saved.suggestedFilename().includes('A120-'));
  await click('labClose');await page.fill('#query','A069');
  await page.click('.tile[data-id="A069"]');await click('fxStill');
  await page.locator('#product').evaluate(i=>i.decode());
  assert.match(await txt('hint'),rows.find(r=>r.id==='A069').edition?/云雷/:/电弧冲击/);await shot('fx');
  if(movies.A069){
    await click('motionStart');
    await page.waitForFunction(()=>document.querySelector('#motion').currentTime>.04||document.querySelector('#message').textContent.includes('播放器'));
    const played=await page.locator('#motion').evaluate(e=>e.videoWidth>300&&!e.paused);
    assert(played,'video could not start');await click('motionStart');
  }
  await click('photo');await click('labDetail');assert.equal(await txt('labCode'),'A069');
  await page.keyboard.press('Escape');assert.equal(await page.locator('#reader').isVisible(),true);await click('close');
  await page.fill('#query','H008');await page.click('.tile[data-id="H008"]');
  await click('labDetail');assert.equal(await txt('labCode'),'H008');await click('labClose');await click('close');
  await page.fill('#query','F013');await page.click('.tile[data-id="F013"]');assert(!await page.locator('#labDetail').isVisible());await click('close');
  await click('labOpen');
  await choose('A127');await sel('labMode','challenge');await sel('goldPieces','4');
  assert.match(await txt('goldQuick'),/4 件.*战场急救/);
  assert.match(await txt('goldBonus'),/本枪备弹 \+152/);
  await click('goldCast');await click('goldAlly');assert.match(await txt('labTrace'),/队友拾取/);
  await click('goldDown');assert.match(await txt('labState'),/阵亡/);await click('goldRevive');
  assert.match(await txt('goldReport'),/复活 1 次/);
  await sel('goldProfile','2016');assert.match(await txt('goldBonus'),/本枪备弹 \+38/);
  await sel('goldPieces','-1');await page.check('#goldTempC');
  assert.match(await txt('goldQuick'),/3 件.*战场急救 2 级/);
  await sel('goldSlotD','');assert.match(await txt('goldQuick'),/2 件/);
  await page.uncheck('#goldTempC');assert.match(await txt('goldQuick'),/3 件.*战场急救 3 级/);
  assert(await page.locator('#goldSlotA').isDisabled());await shot('gold');
  await sel('goldProfile','strong');await sel('goldPieces','1');
  await choose('D004');await sel('labMode','match');await click('labLeft');assert.match(await txt('labState'),/仅限变异模式/);
  await choose('A002');await sel('labMode','bio');await sel('labStrain','V005');
  await page.locator('#labEnemyImage').evaluate(i=>i.decode());
  assert.match(await txt('labEnemyName'),/铁甲体/);assert.match(await txt('labHealth'),/5500/);
  assert.equal(await page.locator('#labStrain option').count(),9);
  await page.uncheck('#labSerum');assert.match(await txt('labHealth'),/4500/);
  await page.check('#labSerum');await sel('labPart','2');await click('labAbility');
  assert.doesNotMatch(await txt('labEnemyState'),/减伤/);
  await page.check('#labCrouch');assert.match(await txt('labEnemyState'),/减伤/);
  await page.uncheck('#labCrouch');await sel('labPart','0');
  await click('labAbility');assert.match(await txt('labEnemyState'),/减伤/);
  await click('labPause');await shot('block');await click('labPause');
  await sel('labFace','side');assert.doesNotMatch(await txt('labEnemyState'),/减伤/);
  await sel('labStrain','V003');await click('labAbility');await click('labLeft');
  assert.equal(await txt('labAmmo'),'30');assert.match(await txt('labEnemyState'),/武器封锁/);
  await sel('labStrain','V007');await page.check('#labLate');await click('labEvolve');
  assert.equal(await page.getAttribute('#toCreature','href'),mode==='project'?'stage.html#V008':null);
  assert.match(await txt('labEnemyName'),/终极母体/);assert.match(await txt('labHealth'),/40000/);
  await page.uncheck('#labLate');await sel('labStrain','V006');await click('labAbility');await click('labFast');
  assert.match(await txt('labEnemyState'),/2660/);ok();
  for(const width of [1040,851,755,390,320]){
    await page.setViewportSize({width,height:805});await fit('lab');await fit('labWeapon');
    await fit('labMutant');
    if(width===390){await page.locator('#labMutant').scrollIntoViewIfNeeded();await shot('mobile-hero');
      await choose('A117');await page.locator('#labModel').scrollIntoViewIfNeeded();await shot('mobile-play')}
  }
  ok();
  console.log('LAB_UI_OK',mode,'weapons',Object.keys(game.weapons).length,'effects',Object.keys(effects).length,'videos',Object.keys(movies).length);
 }finally{await chrome.close()}
}
test().catch(e=>{console.error(e.message.slice(0,350), e.stack?.split('\n').slice(-2));process.exitCode=1});
