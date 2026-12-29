/* Catalogue search, reading, local model loading and navigation. */
(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const {mode,tracks,rows,groups,embedded={},pics,effects,effectNames,movies,game} = JSON.parse($('data').textContent);
  $('data').remove();
  const lookup = new Map(rows.map(item => [item.id,item]));
  const desktop = mode==='project';
  const packed = mode==='packed';
  const moves=new Set(tracks);
  if(desktop){
    $('toStage').href='stage.html';
    $('toStage').hidden=false;
  }
  const local = !['https:','http:'].includes(location.protocol);
  const folder = !packed && (local || !desktop);
  const hasModel = key => packed || !!embedded[key] || (desktop && !local) || files.has(key);
  const picture = key => pics[key] || 'renders/'+key+'.webp';
  const effect=key=>effects[key];
  const glb = key => (lookup.get(key).fileRoot||'')+'glb/'+key+'.glb';
  const names = {图鉴:'图鉴记录',补录:'公告补录',形态:'附加形态',旁证:'装备道具',待核:'年份待核'};
  const main = item => ['图鉴','补录'].includes(item.evidence);
  const root = item => item.parents.at(-1) || item.id;
  const count = fn => rows.filter(fn).length;
  const pad = n => String(n).padStart(2,'0');
  const number = n => n.toLocaleString('zh-CN');
  const norm = ArchiveLedger.normalize;
  const index = new Map(rows.map(r => [r.id,[r.name,r.id,r.slot,r.group,r.period,r.note,r.evidence,r.design,r.gameName,...r.aliases,...r.parents].map(norm)]));
  const query = $('query'), reader = $('reader'), results = $('results');
  const nav = new Map(), tiles = new Map(), files = new Map();
  const pale = new Set('graphite carbon iron charcoal olive walnut forest wood dark'.split(' '));
  const dusk = new Set('ivory silver lunar moon nickel ice halo diamond candy lilac'.split(' '));
  const press = (e,value) => e.setAttribute('aria-pressed', String(value));
  const element = (tag,cls='',text='') => {
    const obj=document.createElement(tag);
    if (cls) obj.className=cls;
    if (text) obj.textContent=text;
    return obj;
  };
  const lab=ArchiveLab.install({$,data:game,picture,effect,lookup,element,desktop});
  $('labOpen').onclick=()=>lab.open('A120');
  $('labDetail').onclick=()=>lab.open(root(selected),selected.id);
  const info = $('info');
  let preferFx=false;
  let selected = null, visible = [], sequence = [];
  let viewer = null, preferThree = false, epoch = 0, blobURL = null;
  let loadedKey = null, loading = null;

  const baseCount=count(main);
  const extras=count(r => r.evidence==='旁证');
  const forms=count(r => r.evidence==='形态');
  $('summary').textContent=`${baseCount} 款常规武器 · ${groups.length} 个分册 · ${rows.length} 件模型`;
  $('scope').textContent=`四份对比表中查到 ${count(r => r.evidence==='图鉴')} 款，另从公告和活动等资料补入 ${count(r => r.evidence==='补录')} 款。附录收录 ${extras} 件装备和道具、${forms} 个附加形态。附录单列。`;
  $('masterLink').hidden=!desktop;
  if(desktop) {
    $('save').classList.remove('primary');
    $('save').textContent='GLB';
  }
  $('help3d').textContent=packed ?
    '解压整个文件夹后打开 index.html，点击 3D 即可预览，也能直接下载 GLB。请保留同目录的 models 文件夹。' :
    folder ? '在详情页点「选择 GLB 目录」，选中解压后的 glb 文件夹。文件仅在本机读取，需与本版图鉴配套。' :
    '点击 3D 可直接查看模型。点击下载 GLB 保存当前条目。';
  const upgraded=count(r=>r.edition===2);
  if(upgraded){
    $('which').add(new Option('精修版 · '+upgraded,'edition'));
    $('scope').textContent+=' 其中 '+upgraded+' 件可在「精修版」中单独筛选。';
    if(Object.keys(embedded).length)$('help3d').textContent='精修版条目已内置三维模型和特效影片，可直接点「3D」。其余条目可通过「选择 GLB 目录」读取本机文件。';
  }
  const hero=lookup.get('A120') || rows[0];
  $('hero').src=picture(hero.id);
  $('hero').alt=hero.name;
  $('featureTitle').textContent=hero.id+'  /  '+hero.name+'  ↗';
  $('featured').onclick=() => openItem(hero,rows);
  for (const [i,g] of ['',...groups].entries()) {
    const name=g || '全部模型';
    const b=element('button',i===10?'sub':'');
    b.append(element('span','',pad(i)),document.createTextNode(name),element('em'));
    b.onclick=() => { $('group').value=g; filter(); };
    nav.set(g,b);
    $('sections').append(b);
    const option=element('option','',g || '全部分册');
    option.value=g;
    $('group').append(option);
  }

  function tile(r) {
    if (tiles.has(r.id)) return tiles.get(r.id);
    const b=element('button','tile');
    b.dataset.id=r.id;
    const panel=element('span','image'+(pale.has(r.finish)?' pale':dusk.has(r.finish)?' dusk':''));
    const img=element('img');
    img.loading='lazy';
    img.decoding='async';
    img.alt='';
    img.src=picture(r.id);
    panel.append(img);
    const caption=element('span','caption');
    const meta=element('span','meta',r.group);
    if (r.period!=='待核') meta.append(element('time','',r.period));
    caption.append(element('b','',r.name),meta);
    b.append(panel,element('span',r.evidence==='待核'?'id pending':'id',r.id),caption);
    b.onclick=() => openItem(r,visible);
    tiles.set(r.id,b);
    return b;
  }

  function filter(jump=true) {
    const terms=query.value.split(/\s+/u).map(norm).filter(Boolean);
    const period=$('period').value, group=$('group').value, which=$('which').value;
    const matches=rows.filter(r => {
      if (period && r.period!==period) return false;
      if (which && (which==='edition'?r.edition!==2:which==='main'? !main(r) : r.evidence!==which)) return false;
      const values=index.get(r.id);
      return terms.every(key => values.some(v => v.includes(key)));
    });
    for (const [key,button] of nav) {
      button.setAttribute('aria-current', String(group===key));
      button.lastElementChild.textContent=String(key ? matches.filter(v => v.group===key).length : matches.length);
    }
    visible=matches.filter(r => !group || r.group===group);
    const cmp=(a,b) => a.id.localeCompare(b.id);
    switch ($('sort').value) {
      case 'id':visible.sort(cmp);break;
      case 'time': {
        const yr=r => r.period==='待核'?9999:r.period==='早期'?2012:Number(r.period);
        visible.sort((a,b) => yr(a)-yr(b) || cmp(a,b));break;
      }
      case 'name':visible.sort((a,b) => a.name.localeCompare(b.name,'zh-CN',{numeric:true}) || cmp(a,b));break;
    }
    $('heading').textContent=group || (visible.length===rows.length?'全部模型':'筛选结果');
    $('tally').textContent=visible.length+' / '+rows.length;
    $('empty').hidden=visible.length!==0;
    results.replaceChildren(...visible.map(tile));
    const bar=document.querySelector('.finder');
    const top=bar.parentElement.querySelector('.banner').getBoundingClientRect().bottom;
    if (jump && top<0) window.scrollBy({left:0,top,behavior:'instant'});
  }
  function reset() {
    query.value='';
    for (const key of ['group','period','which']) $(key).value='';
    $('sort').value='chapter';
    filter();
  }
  $('clear').onclick=reset;
  $('restart').onclick=reset;
  $('grid').onclick=$('rows').onclick=e => {
    const list=e.currentTarget.id==='rows';
    results.classList.toggle('list',list);
    press($('grid'),!list); press($('rows'),list);
    filter();
  };
  for (const key of ['group','period','which','sort']) $(key).onchange=() => filter();
  query.oninput=() => filter();
  query.onkeydown=e => {
    if (e.key==='Enter' && !e.isComposing && visible.length) openItem(visible[0],visible);
  };
  $('help').onclick=() => info.showModal();
  $('done').onclick=() => info.close();
  $('close').onclick=() => reader.close();
  for (const dialog of [reader,info,$('duo'),$('audit'),$('lab')]) {
    dialog.addEventListener('click',e => {
      if (e.target!==dialog) return;
      const {top,left,right,bottom}=dialog.getBoundingClientRect();
      if (e.clientX<left || e.clientX>right || e.clientY<top || e.clientY>bottom) dialog.close();
    });
  }

  function fact(key,value) {
    $('facts').append(element('dt','',key),element('dd','',value));
  }
  function source(title,href,tooltip) {
    const link=element('a','',title);
    link.title=tooltip;
    link.target='_blank'; link.rel='noopener noreferrer'; link.href=href;
    const ns='http://www.w3.org/2000/svg';
    const icon=document.createElementNS(ns,'svg');
    const use=document.createElementNS(ns,'use');
    use.setAttribute('href','#i-link');
    icon.append(use);
    link.append(icon);
    $('sources').append(link);
  }
  function related(r) {
    const block=$('family');
    const items=rows.filter(item => root(r)===root(item));
    block.hidden=items.length<2;
    if (block.hidden) return;
    block.replaceChildren(element('p','','关联形态'));
    for (const alt of items) {
      const b=element('button','',alt.id===root(r)?'基础款':alt.name.split('·').at(-1).trim());
      b.title=alt.id+' '+alt.name;
      b.setAttribute('aria-label',b.title);
      b.setAttribute('aria-current',String(alt.id===r.id));
      b.onclick=() => openItem(alt,items);
      block.append(b);
    }
  }

  const packets=new Map();
  globalThis.receiveArchiveModel=(key,base64) => {
    const recv=packets.get(key);
    if (recv) recv.resolve(base64);
  };
  function packet(key) {
    if (packets.has(key)) return packets.get(key).promise;
    const script=element('script');
    script.src='models/'+key+'.js';
    let resolve,reject;
    const promise=new Promise((a,b) => {resolve=a; reject=b;});
    packets.set(key,{resolve,promise});
    script.onload=script.onerror=() => {
      // Data is delivered synchronously by receiveArchiveModel on a successful load.
      reject(Error('没有读到模型。请完整解压压缩包，并保留 models 文件夹。'));
      packets.delete(key);
      script.remove();
    };
    document.head.append(script);
    return promise;
  }

  async function binary(r) {
    let buffer;
    if (files.has(r.id)) {
      const file=files.get(r.id);
      if (file.size!==r.bytes) throw Error('这件 GLB 的版本与图鉴不符，请选择同一版本的 glb 目录。');
      buffer=await file.arrayBuffer();
    } else if (packed||embedded[r.id]) {
      if (!globalThis.DecompressionStream) throw Error('请用支持 gzip 解压的新版本浏览器打开。');
      const payload=atob(embedded[r.id] || await packet(r.id));
      const bytes=new Uint8Array(payload.length);
      for (let i=0; i<bytes.length; i++) bytes[i]=payload.charCodeAt(i);
      const zip=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
      buffer=await new Response(zip).arrayBuffer();
    } else if (!local && desktop) {
      const res=await fetch(glb(r.id));
      if (!res.ok) throw Error('没有找到该模型，请检查 glb 文件夹。');
      buffer=await res.arrayBuffer();
    } else throw Error('请选择包含 '+r.id+'.glb 的目录。');
    if (buffer.byteLength!==r.bytes) throw Error('文件长度不符，请使用配套的 GLB 包。');
    if (globalThis.crypto?.subtle) {
      const digest=await crypto.subtle.digest('SHA-256',buffer);
      const sha=Array.from(new Uint8Array(digest),v => v.toString(16).padStart(2,'0')).join('');
      if (sha!==r.sha256) throw Error('此模型的校验值不符。请选择本版图鉴配套的文件。');
    }
    return buffer;
  }
  function ensure(r=selected) {
    if (r.id!==loadedKey) {
      loadedKey=r.id;
      loading=binary(r).catch(error => {
        if (loadedKey===r.id) loadedKey=null;
        throw error;
      });
    }
    return loading;
  }
  function stopMovie(){
    const video=$('motion');video.pause();video.hidden=true;
    if(video.hasAttribute('src')){video.removeAttribute('src');video.load()}
    press($('motionStart'),false);$('motionStart').textContent='播放';
  }
  function release() {
    stopMovie();
    epoch++;
    loadedKey=null;
    loading=null;
    if (blobURL) URL.revokeObjectURL(blobURL);
    blobURL=null;
    viewer?.clear();
  }
  function status(str) {
    $('message').hidden=!str;
    $('message').textContent=str;
  }
  function details(three) {
    stopMovie();
    $('stage').classList.remove('fx');$('backdrop').hidden=false;
    $('product').src=picture(selected.id);
    $('product').alt=selected.name+' · Blender 渲染图';
    press($('fxStill'),false);press($('photo'),!three);
    press($('three'),three);
    $('product').hidden=three;
    for (const k of ['model','partsBox','tools']) $(k).hidden=!three;
    $('hint').textContent=three ? '拖动旋转 · 滚轮或双指缩放 · Shift 拖动平移 · 双击复位' :
      (hasModel(selected.id)?'点击 3D 可旋转查看部件':'选中本版 GLB 文件夹即可查看 3D');
  }
  function partList(mesh) {
    const controls=mesh.parts.map((part,i) => {
      const b=element('button','',part.label);
      b.title=part.label+' · '+number(part.count/3)+' 三角面';
      press(b,part.enabled);
      b.onclick=() => {
        part.enabled=!part.enabled;
        press(b,part.enabled);
        viewer.draw();
      };
      return b;
    });
    $('parts').replaceChildren(...controls);
    $('showAll').onclick=() => {
      mesh.parts.forEach((part,i) => {
        part.enabled=true;
        press(controls[i],true);
      });
      viewer.draw();
    };
  }
  function showPhoto() {
    epoch++;
    status('');
    details(false);
  }
  function showFx(play=false) {
    if(!effect(selected.id))return showPhoto();
    epoch++;preferThree=false;preferFx=true;
    details(false);status('');press($('photo'),false);press($('fxStill'),true);
    $('stage').classList.add('fx');$('backdrop').hidden=true;
    $('product').src=effect(selected.id);$('product').alt=selected.name+' · '+effectNames[selected.id];
    $('hint').textContent=effectNames[selected.id]+'  /  Blender 第 17 帧';
    if(play&&movies[selected.id]){
      const key=selected.id,video=$('motion'),ticket=epoch;
      video.muted=true;video.src=movies[key];video.hidden=false;$('product').hidden=true;
      press($('motionStart'),true);$('motionStart').textContent='停止';
      $('hint').textContent=effectNames[key]+'  /  48 帧循环 · 24 fps';
      video.play().catch(()=>{
        if(ticket!==epoch||!reader.open)return;
        showFx(false);status('这个浏览器无法播放 H.264，请使用系统播放器打开对应视频。');
      });
    }
  }
  $('fxStill').onclick=()=>showFx(false);
  $('motionStart').onclick=()=>showFx($('motion').hidden);
  async function showModel() {
    const item=selected;
    if (!hasModel(item.id)) {
      status('请选择包含 '+item.id+'.glb 的 glb 文件夹。选中的文件只在本机读取。');
      return;
    }
    const ticket=++epoch;
    status('正在读取 '+item.id+' …');
    try {
      const buffer=await ensure(item);
      if (ticket!==epoch || !reader.open) return;
      if (!viewer) viewer=new ArmoryView.Viewer($('model'));
      const mesh=viewer.mesh?.id===item.id ? viewer.mesh : ArmoryView.parse(buffer,item.id);
      await ArchiveSurfaces.prepare(mesh.maps);
      if (ticket!==epoch || !reader.open) return;
      if (mesh.triangles.length/3!==item.triangles || mesh.parts.length!==item.parts) throw Error('部件与图鉴记录不匹配。');
      status('');
      details(true);
      partList(mesh);
      viewer.bright=$('stage').classList.contains('bright');
      viewer.wire=$('wire').getAttribute('aria-pressed')==='true';
      if (viewer.mesh!==mesh) viewer.load(mesh);
      else viewer.draw();
      preferThree=true;preferFx=false;
    } catch (error) {
      if (ticket!==epoch) return;
      preferThree=false;
      details(false);
      status(error.message);
    }
  }
  function links(r) {
    $('studioFile').hidden=!desktop;
    $('studioFile').href=r.fileRoot?r.fileRoot+'studio/'+r.studio:'studio/'+r.chapter+'/'+encodeURIComponent(r.studio);
    $('studioFile').download=r.studio;
    $('studioFile').title=r.studio+(r.fileRoot?' · 精修版':' · 5 个静态视角');
    $('fxFile').hidden=!desktop;
    $('fxFile').href=r.fileRoot?r.fileRoot+'action/'+r.id+'.blend':'action/'+r.chapter+'/'+r.id+'%20FX.blend';
    $('fxFile').download=r.id+' FX.blend';
    $('book').hidden=!desktop;
    $('book').href=r.fileRoot?r.fileRoot+'equipped/'+r.id+'.blend':'library/'+r.chapter+'.blend';
    $('book').textContent=r.fileRoot?'持械 .blend':'整册 .blend';
    $('book').title=r.fileRoot?'精修武器与完整持械动作':'下载 Blender 分册';
    $('book').download=(r.fileRoot?r.id+' Equipped':r.chapter)+'.blend';
    const save=$('save');
    save.download=r.id+'.glb';
    save.title=r.id+'.glb · '+(r.bytes/1048576).toFixed(2)+' MiB';
    save.hidden=!desktop && !hasModel(r.id);
    if (desktop) save.href=glb(r.id);
    else save.href='#';
    $('locate').hidden=!folder;
    $('locate').textContent=files.size?'更换 GLB 目录':'选择 GLB 目录';
    $('fileNote').textContent=embedded[r.id]?'已内置精修版 GLB，可直接旋转、对照或下载。':folder
      ? files.has(r.id) ? '已在本机识别 '+files.size+' 个配套文件。' :
        files.size ? '当前目录缺少 '+r.id+'.glb。' : '选择解压后的 glb 文件夹即可预览 3D，所有文件仅在本机读取。'
      : 'GLB · '+(r.bytes/1048576).toFixed(2)+' MiB · '+(packed?'可离线下载单件':r.fileRoot?'精修版 · 可另下载持械动作场景':'单件含 5 个静态视角，整册含分类陈列页');
  }
  $('save').onclick=async e => {
    if (desktop) return;
    e.preventDefault();
    const r=selected;
    try {
      const buffer=await ensure(r);
      if (selected!==r) return;
      if (!blobURL) blobURL=URL.createObjectURL(new Blob([buffer],{type:'model/gltf-binary'}));
      const a=element('a');
      a.href=blobURL;
      a.download=r.id+'.glb';
      document.body.append(a);
      a.click();
      a.remove();
    } catch(error) {
      if (selected===r) status(error.message);
    }
  };

  const duo=ArchiveCompare({$,rows,groups,element,press,picture,hasModel,root,binary,openItem});
  $('compare').onclick=() => duo.start(selected,preferThree);
  function openItem(item,items) {
    release();
    selected=item;
    sequence=items;
    const n=sequence.indexOf(item);
    $('prev').disabled=$('next').disabled=sequence.length<=1;
    $('position').textContent=String(n+1).padStart(2,'0')+' / '+sequence.length;
    $('code').textContent=item.id;
    $('name').textContent=item.name;
    $('aliases').textContent=item.aliases.length ? '别名  '+item.aliases.join('  /  ') : '';
    $('notes').textContent=item.design+(item.note?'  '+item.note:'');
    const tags=[item.edition===2?'精修版':'',item.group, item.period==='待核' ? '' : item.period, names[item.evidence]];
    $('tags').replaceChildren(...tags.filter(Boolean).map(x => element('span',x==='年份待核'?'chip pending':'chip',x)));
    $('product').src=picture(item.id);
    $('product').alt=item.name+' · Blender 渲染图';
    $('facts').replaceChildren();
    const w=game.weapons[root(item)];
    const match=moves.has(item.id)?item.id:moves.has(root(item))?root(item):null;
    $('labSummary').hidden=!w&&!match;
    $('labDetail').hidden=!w;
    $('toEquip').hidden=!match;
    if(match){
      $('toEquip').href='stage.html#'+match;
      $('toEquip').textContent=(match===item.id?'持械动作':'原款 '+match+' 动作')+' ↗';
    }else $('toEquip').removeAttribute('href');
    $('fxStill').hidden=!effect(item.id);$('motionStart').hidden=!movies[item.id];
    if(w?.mag)fact('弹量',w.mag+(w.reserve?' / '+w.reserve:'')+' · '+w.ammoSource);
    if(w?.score.accuracy)fact('精准 / 稳定',w.score.accuracy+' / '+w.score.stability+(w.scoreId===w.id?'':' · 估值'));
    if(item.edition===2)fact('动态部件',item.moving+' 个活动件 · '+item.effectObjects+' 个特效对象');
    fact('大图位置',item.plate);
    fact('场景',item.chapter.slice(0,2)+'  '+item.group+' / '+pad(item.page));
    fact('网格',item.parts+' 个部件 · '+item.materials+' 种材质');
    fact('顶点 / 三角面',number(item.vertices)+' / '+number(item.triangles));
    if (item.proof) fact(item.parents.length?'形态旁证':'日期旁证',item.proof.date+' · '+item.proof.evidence);
    if (item.proof && ['模式资料','形态资料'].includes(item.proof.evidence)) fact('记录用语',item.proof.term);
    related(item);
    $('sources').replaceChildren();
    const same=item.source===item.proof?.url;
    source(same?'日期来源':item.evidence==='图鉴'?'图鉴页':'资料来源',item.source,same?item.proof.title:item.source);
    if (item.proof && !same) source(item.parents.length?'形态记录':'同期记录',item.proof.url,item.proof.title);
    if (item.base && ![item.source,item.proof?.url].includes(item.base.url)) source('原款记录',item.base.url,item.base.title);
    links(item);
    showPhoto();
    if (!reader.open) reader.showModal();
    reader.scrollTop=0;
    if (preferFx&&effect(item.id))showFx(false);
    else if (preferThree && hasModel(item.id)) showModel();
  }
  function step(n) {
    if (sequence.length<=1) return;
    openItem(sequence[(sequence.indexOf(selected)+n+sequence.length)%sequence.length],sequence);
  }
  reader.addEventListener('close',() => {
    release();
    $('showAll').onclick=null;
    $('parts').replaceChildren();
    selected=null;
  });
  $('next').onclick=() => step(1);
  $('prev').onclick=() => step(-1);
  $('backdrop').onclick=() => {
    const on=$('stage').classList.toggle('bright');
    press($('backdrop'),on);
    if (viewer) {viewer.bright=on; viewer.draw();}
  };
  $('photo').onclick=() => {
    preferThree=false;preferFx=false;
    showPhoto();
  };
  $('three').onclick=() => {
    if (hasModel(selected.id)) showModel();
    else {
      status('选择解压后的 glb 文件夹即可读取三维模型。');
      $('files').click();
    }
  };
  $('wire').onclick=() => {
    viewer.wire=!viewer.wire;
    press($('wire'),viewer.wire);
    viewer.draw();
  };
  for (const e of document.querySelectorAll('[data-angle]')) e.onclick=() => viewer.preset(e.dataset.angle);
  $('locate').onclick=() => $('files').click();
  $('files').onchange=() => {
    const selectedFiles=[...$('files').files];
    if (!selectedFiles.length || !selected) return;
    files.clear();
    for (const file of selectedFiles) {
      const key=file.name.toUpperCase().replace(/\.GLB$/,'');
      if (/\.glb$/i.test(file.name) && lookup.has(key)) files.set(key,file);
    }
    $('files').value='';
    release();
    links(selected);
    showPhoto();
    showModel();
  };
  document.addEventListener('keydown',e => {
    if ($('lab').open || e.isComposing || e.altKey || e.ctrlKey || e.metaKey || info.open || $('duo').open || ($('audit').open && !reader.open)) return;
    if (reader.open && (e.key==='ArrowLeft' || e.key==='ArrowRight')) {
      e.preventDefault();
      step(e.key==='ArrowLeft'?-1:1);
    } else if (!reader.open && e.key==='/' && document.activeElement!==query) {
      e.preventDefault();
      query.focus();
      query.select();
    }
  });
  ArchiveLedger.install({$,rows,openItem,element});
  filter(false);
  const initial=location.hash.slice(1).toUpperCase();
  if (lookup.has(initial)) openItem(lookup.get(initial),rows);
})();
