// Offline Chromium test of our own generated page. Only local archive paths
// are available. Network requests outside the fixture fail this test.
const {chromium}=require('playwright');
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
const {createHash}=require('node:crypto');
const source=path.resolve(process.argv[2]),dir=path.dirname(source),out=path.resolve(process.argv[3]);
fs.mkdirSync(out,{recursive:true});
const content=fs.readFileSync(source,'utf8');
const data=JSON.parse(content.match(/<script id="data" type="application\/json">(.+?)<\/script>/s)[1]);
const mode=data.mode;
const file=k=>path.join(out,mode+'-'+k+'.png');
const name=id=>data.rows.find(row=>row.id===id);
const sha=buf=>createHash('sha256').update(buf).digest('hex');
async function run(){
 const opts={headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']};
 if(process.env.CHROMIUM_PATH)opts.executablePath=process.env.CHROMIUM_PATH;
 else if(fs.existsSync('/usr/bin/chromium'))opts.executablePath='/usr/bin/chromium';
 const browser=await chromium.launch(opts);
 try{
  const errors=[];
  const page=await browser.newPage({viewport:{width:1366,height:874},locale:'zh-CN',offline:true,acceptDownloads:true});
  page.setDefaultTimeout(140000);page.setDefaultNavigationTimeout(140000);
  page.on('pageerror',e=>{console.error(e.stack);errors.push(e.message)});
  page.on('console',msg=>{if(msg.type()==='error'){errors.push(msg.text().slice(0,180));console.error(msg.text().slice(0,180))}});
  await page.route('**/*',async r=>{
    const u=new URL(r.request().url()),key=u.pathname.slice(1);
    if(u.host==='player.invalid'&&r.request().method()==='GET'){
      if(key==='stage.html')return r.fulfill({status:200,body:'<!doctype html><meta charset="utf-8">',contentType:'text/html;charset=utf-8'});
      if(/^(?:editions\/02\/(?:arms\/)?)?(?:(?:renders|portraits)\/[A-Z]\d{3}\.webp|(?:cinema|skills)\/[A-Z]\d{3}\.mp4|models\/[A-Z]\d{3}\.js|(?:repertory|playback)\/[A-Z]\d{3}\.glb)$/.test(key)){
        const type={webp:'image/webp',mp4:'video/mp4',js:'application/javascript',glb:'model/gltf-binary'}[key.split('.').at(-1)];
        return r.fulfill({status:200,body:fs.readFileSync(path.join(dir,key)),contentType:type});
      }
    }
    errors.push(key.slice(0,128));return r.abort();
  });
  await page.goto('https://player.invalid/stage.html',{waitUntil:'domcontentloaded'});
  await require('./archive_fixture.cjs')(page,content);
  const L=id=>page.locator('#'+id);
  const click=id=>L(id).click(),text=id=>L(id).textContent();
  const waitReady=async(id)=>{
    await page.waitForFunction(id=>document.querySelector('#uid')?.textContent===id&&
      (document.querySelector('#source').textContent!=='准备中'||!document.querySelector('#recover').hidden),id);
    if((await text('source'))!=='实时三维')throw Error(id+' '+(await text('source'))+' '+await text('waiting')+' '+await text('toast'));
    await page.waitForFunction(()=>!!document.querySelector('#pixels').textContent);
    assert.equal(await L('camera').locator('option').count(),name(id).camera.lenses.length+1);
    assert.equal(await L('clips').locator('option').count(),name(id).clips.length+1);
    assert.deepEqual(errors,[]);
    console.log('LOAD',id,await text('pixels'),await L('frame').inputValue());
  };
  async function pick(id){
    await page.locator('.entry[data-id="'+id+'"]').click();await waitReady(id);
  }
  async function fit(){
    const dims=await page.evaluate(()=>['body','header','main','#inspector','#timeline','#topbar'].map(key=>{
      const e=document.querySelector(key);return [key,e.scrollWidth-e.clientWidth]
    }));
    for(const [key,d] of dims)assert(d<3,key+' oversized by '+d);
  }
  async function shot(k){
    // The compositor may still be presenting the previous GL surface when the DOM is ready.
    await page.waitForFunction(()=>{
      const c=document.querySelector('#viewport'),box=document.querySelector('#screen');
      return c.hidden||c.dataset.id===document.querySelector('#uid').textContent&&
        c.dataset.frame===document.querySelector('#frame').value&&
        c.dataset.camera===document.querySelector('#camera').value&&
        c.dataset.size===box.clientWidth+'x'+box.clientHeight;
    });
    await page.evaluate(()=>new Promise(done=>{
      const c=document.querySelector('#viewport');
      if(c.hidden)return done();
      c.getContext('webgl2').finish();
      requestAnimationFrame(()=>requestAnimationFrame(()=>done()));
    }));
    await page.screenshot({path:file(k),animations:'disabled',timeout:150000});
    console.log('CAPTURE',k,fs.statSync(file(k)).size);
  }
  await waitReady('V008');
  await fit();await shot('start');
  await click('settings');await L('quality').selectOption('lite');await click('settings');
  assert.equal(await L('frame').inputValue(),'596');
  await click('next');assert.equal(await L('frame').inputValue(),'597');
  await click('prev');assert.equal(await L('frame').inputValue(),'596');
  const download=page.waitForEvent('download');await click('download');
  const glb=await download;assert.equal(glb.suggestedFilename(),'V008.glb');
  assert.equal(sha(fs.readFileSync(await glb.path())),name('V008').sha);
  await click('special');await click('castTest');await click('behindWall');await click('strikeTest');
  assert.match(await text('testBody'),/死亡射线被掩体挡住/);
  assert(await L('strikeTest').isDisabled());
  assert.match(await text('testBody'),/下次攻击0\.32 秒/);
  assert.match(await text('testBody'),/射线弹药19 \/ 20/);
  await click('shortTest');assert(await L('strikeTest').isEnabled());
  assert.match(await text('testBody'),/下次补充0\.5 秒/);
  await click('shortTest');assert.match(await text('testBody'),/射线弹药20 \/ 20/);
  await click('behindWall');await click('strikeTest');
  assert.match(await text('testBody'),/英雄 −/);
  await shot('effects');await page.keyboard.press('Escape');
  await click('switchView');
  await page.waitForFunction(()=>!document.querySelector('#film').hidden&&document.querySelector('#film').readyState>=2);
  await click('switchView');await waitReady('V008');
  await L('speed').selectOption('.5');await click('run');
  await page.waitForFunction(()=>document.querySelector('#frame').value!=='596');
  await click('run');
  await L('frame').fill('493');await L('frame').press('Enter');assert.equal(await L('clips').inputValue(),'Preview');
  await pick('V007');await click('special');assert(await L('evolveTest').isDisabled());
  await click('finalTest');await click('evolveTest');assert.match(await text('testTitle'),/终极母体/);
  await page.keyboard.press('Escape');
  await pick('V005');await click('special');await click('castTest');await click('takeTest');
  assert.match(await text('testBody'),/−287/);
  await L('testHit').selectOption('1');await click('takeTest');assert.match(await text('testBody'),/−1652/);
  await L('crouchTest').check();await click('takeTest');assert.match(await text('testBody'),/−287/);
  await L('withSerum').uncheck();assert.match(await text('testBody'),/初始生命 4500/);
  await L('targetHero').uncheck();await click('strikeTest');await click('serumTest');
  assert.match(await text('testBody'),/使用剩余/);await click('stepTest');
  assert(await L('castTest').isDisabled());await click('stepTest');
  assert.match(await text('testBody'),/已补满/);await page.keyboard.press('Escape');
  await L('find').fill('隐身');assert.equal(await page.locator('.entry').count(),1);await pick('V004');
  await L('find').fill('');await L('camera').selectOption('5');
  await L('frame').fill('111');await L('frame').press('Enter');await shot('face');
  await click('settings');
  const save=page.waitForEvent('download');await click('still');
  const picture=await save;assert.equal(picture.suggestedFilename(),'V004-F111.png');
  const frame=fs.readFileSync(await picture.path());
  assert.equal(frame.readUInt32BE(16),620);assert(frame.length>6000);
  await picture.saveAs(file('face-export'));
  await click('settings');
  await L('camera').selectOption('0');
  for(const uid of ['V001','V002','V003','V006']){
    await pick(uid);assert.equal(await L('clips').inputValue(),name(uid).focus);
    await click('special');await click('castTest');await click('stepTest');await click('stepTest');
    assert((await text('testBody')).length>85);await page.keyboard.press('Escape');
  }
  await pick('V008');
  if(mode!=='mutants'){
    await page.locator('nav button[data-group=p]').click();await waitReady('P001');
    await click('special');await waitReady('A002');assert.equal(await page.locator('.entry').count(),248);
    await L('camera').selectOption('4');await shot('first');
    await L('find').fill('C035');await pick('C035');
    await L('clips').selectOption('link');await click('run');await L('frame').fill('82');await L('frame').press('Enter');
    await shot('link');
    await L('find').fill('南瓜高爆');await pick('D010');
    await L('camera').selectOption('6');await L('frame').fill('65');await L('frame').press('Enter');
    await page.locator('nav button[data-group=v]').click();await waitReady('V008');
  }
  for(const [width,height] of [[1080,765],[825,960],[393,852],[340,650]]){
    await page.setViewportSize({width,height});await fit();
    if(width===393||width===1080)await shot('screen'+width);
  }
  await page.evaluate(()=>location.hash='#V007/ward/509/6');
  await waitReady('V007');
  assert.equal(await L('frame').inputValue(),'509');
  assert.equal(await L('camera').inputValue(),'6');
  await click('help');assert(await L('instructions').isVisible());await page.keyboard.press('Escape');
  assert.deepEqual(errors,[]);
  console.log('UI_OK',mode,data.rows.length,'offline');
 }finally{await browser.close()}
}
run().catch(e=>{console.error(e.stack);process.exitCode=1});
