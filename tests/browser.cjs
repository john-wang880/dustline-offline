// Offline UI integration suite. No HTTP server. Fixtures are supplied by this test.
// node tests/browser.cjs /path/to/unpacked/Archive16/index.html /path/to/test-output
'use strict';
const fs=require('node:fs');
const path=require('node:path');
const assert=require('node:assert/strict');
const {createHash}=require('node:crypto');
const {chromium}=require('playwright');
const file=path.resolve(process.argv[2] || path.join(__dirname,'..','index.html'));
const dir=path.dirname(file);
const out=process.argv[3] ? path.resolve(process.argv[3]) : null;
const source=fs.readFileSync(file,'utf8');
const {rows,mode,groups,embedded={}}=JSON.parse(source.match(/<script type="application\/json" id="data">(.*?)<\/script>/s)[1]);
const counts=fn => rows.filter(fn).length;
const name=id => rows.find(r=>r.id===id);
const sha=data=>createHash('sha256').update(data).digest('hex');
async function run() {
  const opts={headless:true,args:['--use-angle=swiftshader']};
  if (process.env.CHROMIUM_PATH) opts.executablePath=process.env.CHROMIUM_PATH;
  else if (fs.existsSync('/usr/bin/chromium')) opts.executablePath='/usr/bin/chromium';
  const browser=await chromium.launch(opts);
  try {
    if (out) fs.mkdirSync(out,{recursive:true});
    const page=await browser.newPage({viewport:{width:1366,height:890},locale:'zh-CN',offline:true,acceptDownloads:true});
    page.setDefaultTimeout(60000);
    const errors=[];
    page.on('pageerror',e=>errors.push(e.message));
    page.on('console',msg=>{if(msg.type()==='error') errors.push(msg.text().slice(0,160));});
    await page.route('**/*',async route=>{
      const request=route.request();
      const u=new URL(request.url());
      const key=u.pathname.slice(1);
      if (u.host==='archive.invalid' && request.method()==='GET' &&
          /^(?:editions\/02\/arms\/)?(models\/[A-H]\d{3}\.js|(?:renders|effects|flashes)\/[A-H]\d{3}\.webp)$/.test(key)) {
        await route.fulfill({status:200,body:fs.readFileSync(path.join(dir,key)),
          contentType:key.endsWith('.js')?'text/javascript':'image/webp'});
      } else {
        errors.push('Unexpected request '+request.url().slice(0,128));
        await route.abort();
      }
    });
    const fixture=source.replace('<head>','<head><base href="https://archive.invalid/">');
    await require('./archive_fixture.cjs')(page,fixture);
    const count=()=>page.locator('.tile').count();
    const mustFit=async selector=>{
      const delta=await page.locator(selector).evaluate(e=>e.scrollWidth-e.clientWidth);
      assert(delta<3,selector+' horizontal overflow '+delta);
    };
    const shot=async key=>{
      if (!out) return;
      await page.screenshot({path:path.join(out,mode+'-'+key+'.png'),animations:'disabled'});
    };
    const waitFor=async selector=>page.locator(selector).waitFor({state:'visible'});
    const open=async key=>{
      await page.fill('#query',key);
      await page.click('.tile[data-id="'+key+'"]');
      assert.equal(await page.textContent('#code'),key);
      assert.equal(await page.textContent('#name'),name(key).name);
      assert((await page.textContent('#facts')).includes(String(name(key).page).padStart(2,'0')));
    };
    const close=async()=>page.keyboard.press('Escape');
    const reset=async()=>page.click('#clear');
    const modelOpen=async()=>{
      await page.waitForFunction(()=>!document.querySelector('#tools').hidden ||
        (!document.querySelector('#message').hidden && !document.querySelector('#message').textContent.startsWith('正在读取')));
      const err=await page.textContent('#message');
      if (err) throw Error(err);
      await waitFor('#model');
    };
    const checkMesh=async id=>{
      await modelOpen();
      assert.equal(await page.locator('#parts button').count(),name(id).parts);
      assert(await page.locator('#model').evaluate(c=>c.width>100 && c.height>100 && c.getContext('webgl2').getError()===0));
      assert.equal(await page.textContent('#code'),id);
    };
    assert.equal(await count(),rows.length);
    await page.evaluate(()=>document.querySelector('#hero').decode());
    await mustFit('body');
    await shot('browse');
    console.log('RENDERED',mode,rows.length);
    if(rows.some(r=>r.edition===2)){
      await page.selectOption('#which','edition');
      assert.equal(await count(),counts(r=>r.edition===2));
      await page.selectOption('#which','');
      assert.equal(await count(),rows.length);
    }
    await page.click('#help');await waitFor('#info');await close();
    await page.click('#auditOpen');
    await waitFor('#audit');
    assert(await page.isDisabled('#runList'));
    await page.click('#exampleList');
    assert.equal(await page.locator('.lookupLine').count(),7);
    assert.equal(await page.locator('.lkKind.none').count(),1);
    assert.equal(await page.locator('.lkKind.multiple').count(),1);
    assert.equal(await page.locator('.lkKind.alias').count(),1);
    assert(await page.isDisabled('#exampleList'));
    assert((await page.textContent('#lookupSummary')).includes('名称或编号 4 行（4 件）'));
    await mustFit('#lookupRows');
    await shot('list-check');
    await page.selectOption('#lookupScope','none');
    assert.equal(await page.locator('.lookupLine').count(),1);
    assert.equal(await page.textContent('.rawTerm'),'幽灵双子');
    const [report]=await Promise.all([page.waitForEvent('download'),page.click('#saveList')]);
    assert.equal(report.suggestedFilename(),'Archive16-name-check.csv');
    const result=fs.readFileSync(await report.path(),'utf8');
    assert.equal(result.trim().split('\r\n').length,8);
    assert(result.includes('A002') && result.includes('E008 / E024'));
    await report.delete();
    await page.selectOption('#lookupScope','review');
    assert.equal(await page.locator('.lookupLine').count(),3);
    await page.selectOption('#lookupScope','all');
    await page.locator('.lkChoice').filter({hasText:'A002'}).click();
    assert.equal(await page.textContent('#code'),'A002');
    await close();
    assert(await page.isVisible('#audit'));
    await page.fill('#pasteList','A001, A001\n<img src="missing">');
    assert(await page.isHidden('#reportList'));
    await page.click('#runList');
    assert.equal(await page.locator('.rawTerm img').count(),0);
    await page.selectOption('#lookupScope','repeat');
    assert.equal(await page.locator('.lookupLine').count(),1);
    await page.click('#clearList');
    assert(await page.isEnabled('#exampleList'));
    await page.click('#auditClose');
    console.log('RECONCILE_OK');
    await page.keyboard.press('/');
    assert(await page.evaluate(()=>document.activeElement.id==='query'));
    for(const [key,match] of [['ＡＫ－４７','A002'],['AWP','A009'],['QbZ 95 式','A001'],['沙鹰','B006'],['蝰蛇','B036'],['AK12大圣','A129'],['SCAR甜蜜版','A081'],['死亡射线','E026']]) {
      await page.fill('#query',key);
      assert.equal(await page.locator('.tile[data-id="'+match+'"]').count(),1,key);
    }
    await page.fill('#query','__no_such_model__');
    assert.equal(await count(),0);
    await page.click('#restart');
    await page.selectOption('#which','main');
    assert.equal(await count(),counts(r=>'ABCD'.includes(r.id[0])));
    await page.selectOption('#period','2016');
    assert.equal(await count(),counts(r=>'ABCD'.includes(r.id[0]) && r.period==='2016'));
    await reset();
    await page.selectOption('#which','旁证');
    assert.equal(await count(),counts(r=>'EF'.includes(r.id[0])));
    await reset();
    await page.click('#rows');
    assert(await page.locator('#results').evaluate(e=>e.classList.contains('list')));
    await page.selectOption('#sort','id');
    assert.equal(await page.locator('.tile').first().getAttribute('data-id'),'A001');
    await page.click('#grid');await reset();
    await open('C035');
    assert.equal(await page.locator('#family button').count(),counts(r=>r.id==='C035'||r.parents.includes('C035')));
    await page.locator('#family button[title^="H009"]').click();
    assert.equal(await page.textContent('#code'),'H009');
    await page.keyboard.press('ArrowRight');
    assert.equal(await page.textContent('#code'),'C035');
    await page.keyboard.press('ArrowLeft');
    assert.equal(await page.textContent('#code'),'H009');
    await close();await reset();
    await open('A002');
    await page.click('#compare');
    await waitFor('#duo');
    assert.equal(await page.inputValue('#pick1'),'A002');
    assert.equal(await page.inputValue('#pick2'),'A003');
    assert.equal(await page.locator('#pick2 option').count(),rows.length-1);
    await page.selectOption('#pick2','A127');
    await page.selectOption('#pick1','A003');
    await page.click('#twoSun');
    await shot('compare');
    await page.click('#twoSun');
    await page.locator('.duoDetail').last().click();
    assert.equal(await page.textContent('#code'),'A127');
    await close();await reset();
    console.log('FILTERS_OK');
    for(const width of [320,390,620,668,830,861,1060,1450,1680]) {
      await page.setViewportSize({width,height:833});
      await mustFit('body');
      await mustFit('.finder');
      await mustFit('.brandbar');
      if(width===320 || width===620) {
        await page.click('#auditOpen');
        await page.click('#exampleList');
        await mustFit('#audit');
        await mustFit('#lookupRows');
        if(width===320)await shot('list-check-phone');
        await page.fill('#pasteList','m'.repeat(120));
        await page.click('#runList');
        await mustFit('#lookupRows');
        await page.click('#clearList');
        await close();
      }
      if(width<=1000) {
        const w=await page.locator('#group').evaluate(e=>e.clientWidth);
        assert(w>=80,'group too narrow, '+w+' for '+width);
      }
      if(width===320 || width===668 || width===830) {
        await open('C035');
        await mustFit('#reader');
        await page.click('#compare');
        await mustFit('#duo');
        assert.equal(await page.inputValue('#pick2'),'H001');
        if(width===320)await shot('compare-mobile');
        await close();await close();await reset();
      }
      if(width===390) {
        await shot('phone');
        for(const group of groups) {
          await page.selectOption('#group',group);
          assert.equal(await count(),counts(r=>r.group===group));
        }
        await reset();
        await open('H009');
        await mustFit('#reader'); await shot('phone-detail');
        await close();
        await reset();
      }
    }
    console.log('LAYOUT_OK');
    await page.setViewportSize({width:1400,height:920});
    await open('A120');
    assert.equal(await page.locator('#studioFile').isVisible(),mode==='project');
    assert.equal(await page.locator('#book').isVisible(),mode==='project');
    assert.equal(await page.locator('#toEquip').isVisible(),mode==='project');
    assert.equal(await page.getAttribute('#toStage','href'),mode==='project'?'stage.html':null);
    assert.equal(await page.getAttribute('#toEquip','href'),mode==='project'?'stage.html#A120':null);
    if (mode==='project') {
      assert.equal(await page.getAttribute('#studioFile','download'),name('A120').studio);
      assert.equal(decodeURIComponent(await page.getAttribute('#studioFile','href')),name('A120').edition?'editions/02/arms/studio/A120.blend':'studio/01_Rifles/A120 圣光骑士.blend');
      assert.equal(await page.getAttribute('#book','href'),name('A120').edition?'editions/02/arms/equipped/A120.blend':'library/01_Rifles.blend');
      assert.equal(await page.getAttribute('#masterLink a','href'),'complete/Archive16.blend');
      await mustFit('#labSummary');
      await mustFit('.spread article .actions:not(#labSummary)');
    }
    await shot('item');
    if (mode==='packed'||embedded.A120) {
      const expected=name('A120').sha256;
      const [dl]=await Promise.all([page.waitForEvent('download'),page.click('#save')]);
      assert.equal(dl.suggestedFilename(),'A120.glb');
      assert.equal(sha(fs.readFileSync(await dl.path())),expected);
      await dl.delete();
      await page.click('#three');
    } else {
      // Feed a synthetic local selection to the same input event handler without
      // needing any browser access to a directory on the host.
      const glb=fs.readFileSync(path.join(__dirname,'..',name('A120').fileRoot||'','glb/A120.glb'));
      await page.evaluate(data=>{
        const bytes=Uint8Array.from(atob(data),c=>c.charCodeAt(0));
        const input=document.querySelector('#files');
        const list=new DataTransfer();
        list.items.add(new File([bytes],'A120.glb'));
        input.files=list.files;
        input.dispatchEvent(new Event('change'));
      },glb.toString('base64'));
    }
    await checkMesh('A120');
    await shot('mesh');
    await page.click('#parts button:first-child');
    assert.equal(await page.locator('#parts button[aria-pressed=false]').count(),1);
    await page.click('#showAll');
    assert.equal(await page.locator('#parts button[aria-pressed=false]').count(),0);
    for(const angle of ['front','top','rear','reset']) {
      await page.click('[data-angle="'+angle+'"]');
      await checkMesh('A120');
    }
    await page.locator('#model').hover();
    await page.mouse.down();await page.mouse.move(343,254,{steps:3});await page.mouse.up();
    await page.keyboard.press('0');
    await page.click('#backdrop');await page.click('#wire');
    await shot('wire');
    await page.click('#wire');await page.click('#backdrop');await page.click('#photo');
    assert(await page.locator('#product').isVisible());
    await close();
    if(mode==='packed') {
      await open('A002');
      await page.click('#three');
      await checkMesh('A002');
      await page.click('#compare');
      await waitFor('#twoTools');
      await page.selectOption('#pick2','A127');
      await waitFor('#twoTools');
      await page.click('[data-both="front"]');
      const paired=async()=>page.evaluate(()=>['view1','view2'].map(id=>{
        const canvas=document.getElementById(id);
        const gl=canvas.getContext('webgl2'),program=gl.getParameter(gl.CURRENT_PROGRAM);
        if (gl.getError()!==0 || canvas.clientWidth<=0) throw Error('Comparison failed');
        return [...gl.getUniform(program,gl.getUniformLocation(program,'view'))];
      }));
      const front=await paired();
      assert.deepEqual(front[0],front[1]);
      await page.focus('#view1');
      await page.keyboard.press('a');
      const moved=await paired();
      assert.deepEqual(moved[0],moved[1]);
      assert.notDeepEqual(front[0],moved[0]);
      await page.click('#twoScale');await page.click('#twoWire');
      await page.click('[data-both="top"]');
      await page.click('#twoWire');
      await page.click('[data-both="reset"]');
      assert.equal(await page.locator('#twoScale').getAttribute('aria-pressed'),'true');
      await shot('compare3d');
      await page.setViewportSize({width:375,height:812});
      await mustFit('#duo');await shot('compare3d-phone');
      await page.click('#twoPhoto');await page.click('#twoThree');
      await waitFor('#twoTools');
      await page.click('#twoClose');
      await checkMesh('A002');await close();
      await page.setViewportSize({width:1400,height:920});
      console.log('LINKED_3D_OK');
      await open('B036');
      await page.click('#three'); await checkMesh('B036'); await shot('pair');
      await page.locator('#family button[title^="H021"]').click();
      await checkMesh('H021');
      await page.click('#next');
      await checkMesh('B036');
      await close();
      for (const key of ['C035','D009','E007','F013','A009','A125','H009']) {
        await open(key);
        await checkMesh(key);
        if (key==='H009') {
          await page.setViewportSize({width:375,height:820});
          await mustFit('#reader');
          await shot('phone-mesh');
        }
        await close();
      }
    }
    assert.deepEqual(errors,[]);
    console.log('BROWSER_OK',mode);
  } finally {await browser.close();}
}
run().catch(e=>{console.error(e);process.exitCode=1});
