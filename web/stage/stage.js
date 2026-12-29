(() => {
 'use strict';
 const $=id=>document.getElementById(id),R=ArchiveRig;
 const data=JSON.parse($('data').textContent);$('data').remove();
 const items=new Map(data.rows.map(r=>[r.id,r]));
 const movie=$('film'),canvas=$('viewport'),screen=$('screen');
 const toggle=(id,show)=>$(id).hidden=!show;
 const pressed=(element,truth)=>element.setAttribute('aria-pressed',String(!!truth));
 const active=id=>$(id).getAttribute('aria-pressed')==='true';
 const update=(id,v)=>$(id).textContent=v;
 const el=(kind,text='',c='')=>{const n=document.createElement(kind);n.className=c;n.textContent=text;return n};
 const glyph=id=>{
   const s=document.createElementNS('http://www.w3.org/2000/svg','svg'),u=document.createElementNS(s.namespaceURI,'use');
   u.setAttribute('href','#s-'+id);s.setAttribute('aria-hidden','true');s.append(u);return s;
 };
 const identify=v=>v.normalize('NFKC').toLowerCase().replace(/[.\s_\-/·]/g,'');
 const pretty=n=>Number(n).toLocaleString('en-US');
 const three=n=>String(n).padStart(3,'0');
 const portal=data.mode==='project',small=data.mode==='mutants',portable=data.mode==='portable';
 const local=location.protocol==='file:';
 const labels={v:'终极变异',p:'人物',g:'持械'};
 const targets={v:'V008',g:'A002',p:'P001'};
 const byGroup={v:[],g:[],p:[]},folders=new Map(),tabs={};
 const home=()=>({yaw:0,pitch:0,zoom:1,panX:0,panY:0});
 let row,take,group,stamp,view,asset,raw,kind='pending',activeJob=0;
 let drawRequest=null,frameRequest=null,camera=0,running=false,offset=home(),prevCamera;
 let baseTime,baseFrame,rate=1,firstFilm=1,limitFilm=false,shutter=null;
 let toastAt=0,desiredPlay=false;
 let currentTags=new Map();
 const tools=['prev','run','next','frame','scrub','clips'];
 function toast(text){
   clearTimeout(toastAt);update('toast',text);toggle('toast',true);
   toastAt=setTimeout(()=>toggle('toast',false),3600);
 }
 const save=(blob,name)=>{
   const anchor=el('a');const object=URL.createObjectURL(blob);
   anchor.href=object;anchor.download=name;anchor.click();
   setTimeout(()=>URL.revokeObjectURL(object),30000);
 };
 function identifyFile(f){
   const key=f.name.replace(/\.glb$/i,'').toUpperCase();
   return items.has(key)&&f.size===items.get(key).size?key:null;
 }
 function accept(fileList,choose=false) {
   let first,total=0;
   for(const file of fileList){
     const id=identifyFile(file);if(!id)continue;
     folders.set(id,file);first??=id;total++;
   }
   if(!total){toast('未匹配到动画文件，请选 repertory 或 playback 内的 GLB');return}
   toast('匹配到 '+total+' 个动画文件，使用时逐件校验');
   if(choose&&first!==row.id)select(first);
   else if(folders.has(row.id))load3D();
   else if(kind==='pending')select(first);
 }
 const calls=new Map();
 globalThis.onArchiveTake=(id,payload)=>{if(calls.has(id))calls.get(id).done(payload)};
 function readScript(id) {
   if(calls.has(id))return calls.get(id).promise;
   const tag=document.createElement('script');let cleanup;
   const promise=new Promise((resolve,reject)=>{
     const fail=()=>{cleanup();reject(Error('找不到本地模型数据，请先完整解压文件夹'))};
     const cancel=setTimeout(fail,95000);
     cleanup=()=>{clearTimeout(cancel);calls.delete(id);tag.remove()};
     calls.set(id,{done:bytes=>{cleanup();resolve(bytes)}});
     tag.onerror=fail;tag.src='models/'+id+'.js';
   });
   calls.get(id).promise=promise;
   document.head.append(tag);return promise;
 }
 function cleanName(id){return String(id).replace(/[^A-Z0-9]/g,'')}
 async function decode(source) {
   if(typeof DecompressionStream==='undefined')throw Error('浏览器版本过旧，请选动画文件或更新浏览器');
   const from=new Blob([R.unbase64(source)]);
   const stream=from.stream().pipeThrough(new DecompressionStream('gzip'));
   return new Response(stream).arrayBuffer();
 }
 async function binary(info) {
   let buffer;
   if(folders.has(info.id))buffer=await folders.get(info.id).arrayBuffer();
   else if(info.bundle)buffer=await decode(info.bundle);
   else if(portable)buffer=await decode(await readScript(cleanName(info.id)));
   else if(!local&&portal){
     const res=await fetch(info.glb,{credentials:'omit',redirect:'error'});
     if(!res.ok)throw Error('找不到动画文件');
     buffer=await res.arrayBuffer();
   }else throw Error('请先选择 '+(info.type==='g'?'playback':'repertory')+' 文件夹或对应 GLB');
   if(buffer.byteLength!==info.size)throw Error('模型大小和对应工程不符');
   if(globalThis.crypto?.subtle){
     const hash=await crypto.subtle.digest('SHA-256',buffer);
     if([...new Uint8Array(hash)].map(b=>b.toString(16).padStart(2,'0')).join('')!==info.sha){
       folders.delete(info.id);
       throw Error('文件校验失败，请选用相同版本的 '+info.id+'.glb');
     }
   }else if(folders.has(info.id))throw Error('浏览器不支持本地校验，请直接在本机打开此查看器');
   return buffer;
 }
 function enableTimeline(ok){
   for(const id of tools)$(id).disabled=!ok;
   for(const key of currentTags.values())key.disabled=!ok;
   if(limitFilm)update('partsCount','仅技能视频');
   else update('partsCount',String(row.clips.length).padStart(2,'0')+' 段');
 }
 function setSource(next,canSwap){
   kind=next;
   const gl=next==='gl';
   const film=next==='film';
   update('source',gl?'实时三维':film?(limitFilm?'技能视频':'动作视频'):'准备中');
   update('switchView',gl?'切换视频':'切换三维');
   toggle('switchView',canSwap);
   toggle('film',film);toggle('viewport',gl);
   for(const k of ['settings','cameraBox','gesture','pan','reset'])toggle(k,gl);
   if(!gl)panel(false);
   enableTimeline(gl||film);
   toggle('wash',!gl&&!film);
   $('download').disabled=!(raw||portal||row.bundle||portable||folders.has(row.id));
 }
 function pending(label,problem=false) {
   setSource('pending',!!(row.film||row.movie)&&problem);
   update('waiting',label);update('source',problem?'暂未加载':'准备中');
   toggle('spinner',!problem);toggle('recover',problem);
   if(row.image){$('placeholder').src=row.image;toggle('placeholder',true)}
   else toggle('placeholder',false);
 }
 const clearVideo=()=>{
   movie.onloadedmetadata=movie.onerror=movie.onended=null;
   movie.pause();if(movie.hasAttribute('src')){movie.removeAttribute('src');movie.load()}
 };
 function setVideoCursor(){
   if(kind!=='film'||movie.readyState<1)return;
   movie.currentTime=R.clamp((stamp-firstFilm+.08)/24,0,Math.max(0,movie.duration-.002));
 }
 function loadFilm(resume=false){
   pause();desiredPlay=false;
   const job=++activeJob,source=row.film||row.movie;
   if(!source){pending('此条目只提供实时三维',true);return}
   clearVideo();pending('读取本地演示视频');
   limitFilm=!row.film;
   if(limitFilm){
     const focus=row.clips.find(p=>p.key===row.focus);
     firstFilm=focus.a;
     const frame=take.key===focus.key?stamp:focus.a;
     choose(focus.key,false,frame);
   }else firstFilm=1;
   movie.onloadedmetadata=()=>{
     if(job!==activeJob)return;
     setSource('film',true);
     setVideoCursor();frameLabels();
     if(resume)start();
   };
   movie.onerror=()=>{
     if(job!==activeJob)return;
     pending('视频读取失败。请检查文件是否已完整解压，或选择 GLB。',true);
     update('switchView','切换三维');
   };
   movie.onended=()=>{if(running&&kind==='film'){if(active('loop'))restart();else{pause();seek(take.b)}}};
   movie.src=source;movie.load();
 }
 async function load3D(resume=false,allowFilm=true){
   const job=++activeJob,candidate=row;
   pause();clearVideo();desiredPlay=resume;
   limitFilm=false;
   if(portal&&local&&!row.bundle&&!folders.has(row.id)&&allowFilm&&(row.film||row.movie)){
     loadFilm(resume);return;
   }
   pending('正在读取 '+row.id+' 的骨骼与材质');
   try {
     const src=raw||await binary(candidate);
     if(job!==activeJob)return;
     raw=src;
     if(!view)view=ArchiveStage(canvas);
     if(!asset){
       asset=R.rig(src,candidate.id);
       if(asset.count!==row.count||asset.joints!==row.bones)throw Error('骨架与索引不对应');
       if(!row.tracks)row.tracks=R.track(row.follow);
     }
     await ArchiveSurfaces.prepare(asset.geo.maps);
     if(job!==activeJob)return;
     view.load(asset);
     setSource('gl',!!(row.film||row.movie));
     frameLabels();repaint();
     if(desiredPlay)start();
   }catch(error){
     if(job!==activeJob)return;
     if(portal&&local&&!row.bundle&&!folders.has(row.id)&&!allowFilm){
       if(row.film||row.movie)loadFilm();
       else pending(error.message,true);
       $('dir').click();return;
     }
     if(allowFilm&&(row.film||row.movie)){
       toast('三维暂不可用，已切换视频。'+error.message);
       loadFilm(resume);return;
     }
     pending(error.message,true);
   }
 }
 function screenMode(){
   const choice=$('quality').value;
   const interactive=running||pointers.size>0;
   const best=choice==='high'||choice==='auto'&&!interactive;
   const max=best?1690:choice==='lite'?620:1000;
   const raster=best?Math.max(1.22,devicePixelRatio):1;
   const w=screen.clientWidth,h=screen.clientHeight;
   const scale=Math.min(max/Math.max(w,h),raster);
   return [Math.max(8,Math.round(w*scale)),Math.max(8,Math.round(h*scale)),best];
 }
 function repaint(saveFrame=false){
   if(kind!=='gl'||!view||!asset)return;
   if(drawRequest!=null&&!saveFrame)return;
   if(saveFrame&&drawRequest!=null)cancelAnimationFrame(drawRequest);
   drawRequest=requestAnimationFrame(()=>{
     drawRequest=null;
     if(kind!=='gl'||!view||!asset)return;
     try{
       const g=view.gl;
       if(shutter){
         const ready=g.clientWaitSync(shutter,0,0);
         if(ready===g.TIMEOUT_EXPIRED){repaint(saveFrame);return}
         g.deleteSync(shutter);shutter=null;
       }
       const [w,h,quality]=screenMode();
       view.resize(w,h,quality);
       const options={glow:$('glow').checked,floor:$('floor').checked,exposure:+$('level').value/100};
       prevCamera=view.draw(row,stamp-1,camera,offset,options);
       shutter=g.fenceSync(g.SYNC_GPU_COMMANDS_COMPLETE,0);g.flush();
       canvas.dataset.id=row.id;
       canvas.dataset.frame=stamp;
       canvas.dataset.camera=camera;
       canvas.dataset.size=screen.clientWidth+'x'+screen.clientHeight;
       update('pixels',w+' × '+h+'    /    '+(view.samples>1?'MSAA '+view.samples+'×':'FXAA'));
       if(saveFrame){
         const name=row.id+'-F'+three(stamp)+'.png';
         canvas.toBlob(blob=>{if(blob)save(blob,name);else toast('未能保存此帧')},'image/png');
       }
     }catch(error){
       if(!view.gl.isContextLost()){
         pause();pending('三维画面无法绘制。'+error.message,true);
       }
     }
   });
 }
 const clipAt=v=>row.clips.find(c=>v>=c.a&&v<=c.b);
 function frameLabels(){
   if(!take)return;
   const span=take.b-take.a+1;
   if(document.activeElement!==$('frame'))$('frame').value=stamp;
   $('scrub').value=stamp;
   $('scrub').style.setProperty('--progress',100*(stamp-take.a)/Math.max(1,span-1)+'%');
   update('sequence',take.key==='Preview'?(clipAt(stamp)?.name||'整段播放'):take.name);
   update('now',((stamp-take.a)/24).toFixed(2));update('end',(span/24).toFixed(2));
   update('frameInfo','F '+three(take.a)+' – '+three(take.b));
   $('scrub').setAttribute('aria-valuetext','第 '+stamp+' 帧');
 }
 function pause(){
   running=desiredPlay=false;
   if(frameRequest!=null)cancelAnimationFrame(frameRequest);
   frameRequest=null;movie.pause();
   $('run').replaceChildren(glyph('play'));$('run').setAttribute('aria-label','播放');$('run').title='播放';
   repaint();
 }
 function seek(n){
   if(!Number.isFinite(n))return;
   stamp=R.clamp(Math.round(n),take.a,take.b);
   baseFrame=stamp;baseTime=performance.now();
   frameLabels();setVideoCursor();repaint();
 }
 function restart(){
   seek(take.a);
   if(kind==='film')movie.play().catch(()=>pause());
 }
 function tick(time){
   if(!running)return;
   let next=kind==='film'?Math.floor(movie.currentTime*24+.001)+firstFilm:
     baseFrame+Math.floor(Math.max(0,time-baseTime)*24*rate/1000);
   if(next>take.b){
     if(!active('loop')){pause();seek(take.b);return}
     next=take.a+(next-take.a)%(take.b-take.a+1);
     seek(next);
     if(kind==='film'&&movie.paused)movie.play().catch(()=>pause());
   }
   if(next!==stamp&&next>=take.a){stamp=next;frameLabels();repaint()}
   frameRequest=requestAnimationFrame(tick);
 }
 function start(){
   if(kind==='pending'){desiredPlay=true;return}
   if(running)return;
   if(stamp===take.b)seek(take.a);
   running=true;baseTime=performance.now();baseFrame=stamp;
   if(kind==='film'){
     movie.playbackRate=rate;
     movie.play().catch(()=>{if(kind==='film')pause()});
   }
   $('run').replaceChildren(glyph('pause'));$('run').setAttribute('aria-label','暂停');$('run').title='暂停';
   repaint();frameRequest=requestAnimationFrame(tick);
 }
 function playToggle(){running?pause():start()}
 function choose(key,play=false,at=null){
   pause();
   take=key==='Preview'?{key,name:'整段播放',a:1,b:row.count}:row.clips.find(p=>p.key===key);
   if(!take)return;
   $('clips').value=key;
   $('scrub').min=take.a;$('scrub').max=take.b;
   $('frame').max=row.count;
   for(const [id,node] of currentTags)pressed(node,key===id);
   if(kind==='film'&&limitFilm&&key!==row.focus){
     setSource('pending',false);
     seek(at??take.a);load3D(play,false);return;
   }
   seek(at??take.a);
   if(play)start();
 }
 function anywhere(v){
   const k=R.clamp(Math.round(v),1,row.count);
   pause();if(k<take.a||k>take.b)choose('Preview',false,k);else seek(k);
   $('frame').value=stamp;
 }

 function link(text,url){
   const a=el('a',text);
   a.target='_blank';a.rel='noreferrer';a.href=url;return a;
 }
 function metrics(values){
   const host=$('meters');
   host.replaceChildren(...values.map(([k,v])=>{
     const pair=el('div');
     pair.append(el('dt',k),el('dd',v));
     return pair;
   }));
 }
 const fullTime=entry=>(entry.count/24).toFixed(2);
 function details(){
   const stats=[['骨骼',row.bones],['片段',row.clips.length],['总帧数',row.count]];
   const k=row.id,feature=$('special');
   const note='三维造型与动作独立制作。动作时长按演示需要调整。';
   update('uid',k);update('line',row.type==='v'?'终极变异 / 2016':row.shape);
   update('title',row.title);
   $('refs').replaceChildren();$('secondary').querySelector('details').open=false;
   $('original').href=row.source;
   toggle('blend',portal);
   if(portal)$('blend').href='./'+row.blend;
   feature.hidden=false;
   if(row.type==='v'){
     const a=data.strains.strains[k];
     update('brief','本版代号 '+row.alias+'　/　'+a.group);
     metrics([['生命',pretty(a.health)],['对英雄轻击',pretty(a.light)],['对英雄重击',pretty(a.heavy)]]);
     update('feature',a.caption);update('trigger',a.input);
     update('desc',a.summary);
     update('notes',a.hpNote+a.estimate+note);
     for(const key of a.refs){
       const ref=data.strains.refs[key];
       if(ref)$('refs').append(link(ref.date+'　'+ref.title+' ↗',ref.url));
     }
     feature.textContent='技能试算';
     feature.onclick=()=>{
       pause();
       ArchiveNumbers.open(data.strains,k,($id,action)=>{
         if($id===row.id)choose(action,true);
         else select($id,action,true);
       },(id,key)=>items.get(id)?.clips.find(c=>c.key===key)?.name??key);
     };
   }else if(row.type==='p'){
     update('brief','资料词 '+row.term+'　/　'+fullTime(row)+' 秒');
     metrics(stats);update('feature','配套持械动作');update('trigger',row.pair);
     update('desc',row.description);
     update('notes','历史称呼用于检索角色资料。人物、面罩和装备不使用真人肖像。'+note);
     feature.textContent='查看 '+row.arm;
     feature.onclick=()=>select(row.pair);feature.hidden=!items.has(row.pair);
   }else{
     const c=row.controls;
     update('brief',row.role+' '+row.alias+'　/　'+fullTime(row)+' 秒');
     const mag=c['弹匣'],hit=c['无甲身伤'];
     if(mag&&c['换弹秒'])metrics([['弹匣',mag],['备弹',c['备弹']],['换弹秒',c['换弹秒']]]);
     else metrics(stats);
     update('feature',c['左键']?'操作与试算':'模式装备');update('trigger',c['F技能']);
     let desc=c['功能与限制']||'模式装备仅提供动作示意。';
     if(c['左键']){
       const controls=['左键 '+c['左键']];
       if(c['右键']&&c['右键']!=='无独立副动作')controls.push('右键 '+c['右键']);
       desc=controls.join('，')+'。'+desc;
     }
     update('desc',desc);
     update('notes',(hit?'无甲身伤试算 '+hit+'。'+(c['精准']?'精准 '+c['精准']+'。':'')+
       '弹量依据为'+c['弹量依据']+'。评测已知项为'+c['评测已知项']+'。其余数值包含估计。':'')+note);
     if(portal&&c['左键'])$('refs').append(link('打开武器图鉴 ↗','index.html#'+row.id));
     feature.textContent='查看角色 '+row.alias;
     feature.onclick=()=>select(row.role);
     feature.hidden=!items.has(row.role);
   }
   feature.append(glyph('expand'));
 }
 function populate(){
   const opts=[new Option('整段播放','Preview')];
   for(const part of row.clips)opts.push(new Option(part.name+'　'+three(part.a)+'–'+three(part.b),part.key));
   $('clips').replaceChildren(...opts);
   currentTags.clear();$('quick').replaceChildren();
   const keys=row.type==='v'?['Preview',row.focus,'guard','run','light','heavy','evolve','switch','serum','shell']:
      row.type==='p'?['Preview','idle','walk','run','dodge','jump','hit','signal']:
      ['Preview',...row.clips.map(t=>t.key)];
   for(const key of new Set(keys)){
     const part=row.clips.find(t=>t.key===key);
     if(!part&&key!=='Preview')continue;
     const tag=el('button',part?part.name:'整段');
     tag.dataset.key=key;tag.title=part?part.name+'  /  '+part.key:'Preview';
     tag.onclick=()=>choose(key,true);
     currentTags.set(key,tag);$('quick').append(tag);
   }
   $('camera').replaceChildren(new Option('自动跟随',0),...row.camera.lenses.map((v,i)=>new Option(v[0],i+1)));
   camera=0;offset=home();prevCamera=null;pressed($('pan'),false);canvas.classList.remove('move');
   details();panel(false);
 }
 function search(){
   const q=identify($('find').value);
   const hits=byGroup[group].filter(r=>r.terms.includes(q));
   update('counter',hits.length+' / '+byGroup[group].length);
   const list=$('list');
   list.replaceChildren(...hits.map(r=>{
      const btn=el('button','','entry'+(group==='g'?' gear':''));
      btn.dataset.id=r.id;pressed(btn,r===row);
      const icon=el('div','','icon'),desc=el('div','','text');
      if(r.image){
        const image=el('img');image.loading='lazy';image.decoding='async';image.src=r.image;image.alt='';
        icon.append(image);
      }
      desc.append(el('span',r.id,'label'),el('strong',r.title));
      const subtitle=group==='v'?data.strains.strains[r.id].caption:group==='g'?r.shape:r.term;
      desc.append(el('small',subtitle));
      btn.append(icon,desc,glyph('expand'));
      btn.onclick=()=>select(r.id);return btn;
   }));
   if(!hits.length)list.append(el('p','没有匹配的名称或动作','empty'));
   if(!q)mark();
 }
 function mark(){
   const list=$('list');
   for(const btn of list.querySelectorAll('.entry')){
     const here=btn.dataset.id===row?.id;pressed(btn,here);
     if(here){
       const a=list.getBoundingClientRect(),b=btn.getBoundingClientRect();
       if(b.top<a.top)list.scrollTop-=a.top-b.top;
       else if(b.bottom>a.bottom)list.scrollTop+=b.bottom-a.bottom;
       if(b.left<a.left)list.scrollLeft-=a.left-b.left;
       else if(b.right>a.right)list.scrollLeft+=b.right-a.right;
     }
   }
 }
 function changeGroup(next){
   if(!byGroup[next]?.length)return;
   group=next;update('groupName',labels[next]);
   for(const key in tabs)pressed(tabs[key],key===group);
   $('find').value='';search();
 }
 function select(uid,clip=null,play=false){
   const info=items.get(uid);if(!info)return;
   if(row?.id===uid){
     if(clip&&(clip==='Preview'||row.clips.some(c=>clip===c.key)))choose(clip,play);
     return;
   }
   activeJob++;pause();clearVideo();asset=null;raw=null;limitFilm=false;
   kind='pending';row=info;targets[row.type]=uid;
   if(group!==info.type)changeGroup(info.type);
   else if(!$('list').querySelector('[data-id="'+uid+'"]')){$('find').value='';search()}
   mark();populate();$('inspector').scrollTop=0;
   const selected=clip&&row.clips.some(p=>p.key===clip)?clip:row.focus;
   choose(selected,false,clip||play?null:row.sample);
   try{history.replaceState(null,'','#'+uid)}catch{}
   document.title=info.title+' ｜ 动作查看器';
   load3D(play);
 }
 function panel(on){
   toggle('settingsPanel',on);$('settings').setAttribute('aria-expanded',String(on));
 }
 function homeView(){offset=home();repaint()}
 const pointers=new Map();
 let turn=null;
 function remember(){
   const p=[...pointers.values()];
   if(!p.length){turn=null;canvas.classList.remove('drag');repaint();return}
   const first=p[0],other=p[1]||first;
   turn={x:(first.x+other.x)/2,y:(first.y+other.y)/2,len:Math.hypot(first.x-other.x,first.y-other.y),
       offset:{...offset},pan:active('pan')||first.pan||p.length>1};
 }
 canvas.oncontextmenu=e=>e.preventDefault();
 canvas.addEventListener('pointerdown',e=>{
   if(kind!=='gl')return;
   canvas.setPointerCapture(e.pointerId);
   pointers.set(e.pointerId,{x:e.clientX,y:e.clientY,pan:e.button>0||e.shiftKey});
   canvas.classList.add('drag');remember();
 });
 canvas.addEventListener('pointermove',e=>{
   if(!turn||!pointers.has(e.pointerId))return;
   const entry=pointers.get(e.pointerId);entry.x=e.clientX;entry.y=e.clientY;
   const [a,b=a]=pointers.values();
   const dx=(a.x+b.x)/2-turn.x,dy=(a.y+b.y)/2-turn.y,o=turn.offset;
   if(turn.pan){
     const scale=(prevCamera?.height||.42)/Math.max(1,screen.clientHeight);
     offset.panX=R.clamp(o.panX-dx*scale,-4,4);
     offset.panY=R.clamp(o.panY+dy*scale,-4,4);
     if(turn.len>0)offset.zoom=R.clamp(o.zoom*Math.hypot(a.x-b.x,a.y-b.y)/turn.len,.42,6);
   }else{
     offset.yaw=o.yaw-dx*.008;
     offset.pitch=R.clamp(o.pitch+dy*.007,-1.6,1.6);
   }
   repaint();
 });
 function release(e){if(pointers.delete(e.pointerId))remember()}
 for(const e of ['pointerup','pointercancel','lostpointercapture'])canvas.addEventListener(e,release);
 canvas.addEventListener('wheel',e=>{
   if(kind!=='gl')return;
   e.preventDefault();offset.zoom=R.clamp(offset.zoom*Math.exp(-e.deltaY*(e.deltaMode?.038:.0015)),.42,6);repaint();
 },{passive:false});
 canvas.ondblclick=homeView;
 $('pan').onclick=()=>{pressed($('pan'),!active('pan'));canvas.classList.toggle('move',active('pan'))};
 $('camera').onchange=()=>{camera=+$('camera').value;homeView()};
 $('reset').onclick=homeView;
 $('settings').onclick=()=>panel($('settingsPanel').hidden);
 $('still').onclick=()=>{pause();repaint(true)};
 for(const id of ['floor','glow','level','quality'])$(id).oninput=()=>repaint();
 $('run').onclick=playToggle;
 $('prev').onclick=()=>{pause();seek(stamp-1)};
 $('next').onclick=()=>{pause();seek(stamp+1)};
 $('loop').onclick=()=>pressed($('loop'),!active('loop'));
 $('speed').onchange=()=>{rate=+$('speed').value;baseFrame=stamp;baseTime=performance.now();movie.playbackRate=rate};
 $('frame').onchange=()=>anywhere(+$('frame').value);
 $('frame').onkeydown=e=>{if(e.key==='Enter')e.target.blur()};
 $('clips').onchange=()=>choose($('clips').value,true);
 $('scrub').oninput=()=>{pause();seek(+$('scrub').value)};
 $('find').oninput=search;
 $('files').onclick=()=>$('dir').click();
 $('pick').onclick=()=>$('single').click();
 $('retry').onclick=()=>load3D();
 $('dir').onchange=e=>{if(e.target.files.length)accept(e.target.files);e.target.value=''};
 $('single').onchange=e=>{if(e.target.files.length)accept(e.target.files,true);e.target.value=''};
 screen.ondragover=e=>e.preventDefault();
 screen.ondrop=e=>{e.preventDefault();accept(e.dataTransfer.files,true)};
 $('switchView').onclick=()=>{
   if(kind==='gl'||kind==='pending'&&$('switchView').textContent==='切换视频')loadFilm(running);
   else if(portal&&local&&!row.bundle&&!folders.has(row.id))$('dir').click();
   else load3D(running,false);
 };
 $('download').onclick=async()=>{
   const activeRow=row;
   try{
     if(!raw&&portal&&!folders.has(row.id)){
       const a=el('a');a.href='./'+row.glb;a.download=row.id+'.glb';a.click();return;
     }
     const buffer=raw||await binary(activeRow);
     save(new Blob([buffer],{type:'model/gltf-binary'}),activeRow.id+'.glb');
   }catch(e){toast(e.message)}
 };
 $('full').onclick=async()=>{
   const box=$('player');
   try{
     if(document.fullscreenElement)await document.exitFullscreen();
     else if(box.classList.contains('bigger'))box.classList.remove('bigger');
     else await box.requestFullscreen();
   }catch{box.classList.toggle('bigger')}
   repaint();
 };
 $('help').onclick=()=>{pause();$('instructions').showModal()};
 document.querySelectorAll('.close').forEach(n=>n.onclick=()=>n.closest('dialog').close());
 document.addEventListener('keydown',e=>{
   if(e.key==='Escape'){
     if(!$('settingsPanel').hidden)panel(false);
     else $('player').classList.remove('bigger');
   }
   if(!row||kind==='pending'||document.querySelector('dialog[open]')||e.ctrlKey||e.metaKey||e.altKey)return;
   if(e.target.closest('input,select,button,a,summary'))return;
   if(e.code==='Space'){e.preventDefault();if(!e.repeat)playToggle()}
   else if(['ArrowLeft','ArrowRight','Home','End'].includes(e.code)){
     e.preventDefault();pause();
     seek(e.code==='Home'?take.a:e.code==='End'?take.b:stamp+(e.code==='ArrowLeft'?-1:1));
   }
 });
 document.addEventListener('pointerdown',e=>{if(!e.target.closest('#settingsPanel,#settings'))panel(false)});
 document.addEventListener('visibilitychange',()=>{if(document.hidden&&running)pause()});
 canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();pause();view=null;shutter=null;pending('图形设备已暂停，请重试',true)});
 canvas.addEventListener('webglcontextrestored',()=>load3D());
 const resize=new ResizeObserver(()=>{repaint();mark()});resize.observe(screen);
 function openHash(){
   const [id,key,frame,lens]=location.hash.slice(1).split('/');
   if(items.has(id.toUpperCase())){
     select(id.toUpperCase(),key||null);
     if(frame&&/^\d+$/.test(frame))anywhere(+frame);
     if(lens&&/^\d+$/.test(lens)&&+lens<=row.camera.lenses.length){
       $('camera').value=lens;
       camera=+lens;
       homeView();
     }
   }
   else select(items.has('V008')?'V008':data.rows[0].id);
 }
 window.addEventListener('hashchange',openHash);
 for(const r of data.rows){
   r.terms=identify([r.id,r.term,r.alias,r.shape,r.title,r.arm,r.pair,r.role,r.description,...r.clips.map(c=>c.name+c.key)].join(' '));
   byGroup[r.type].push(r);
 }
 for(const g of ['v','p','g'])if(byGroup[g].length){
   const btn=tabs[g]=el('button',labels[g]);btn.dataset.group=g;btn.append(el('span',String(byGroup[g].length).padStart(2,'0')));
   btn.onclick=()=>select(items.has(targets[g])?targets[g]:byGroup[g][0].id);
   $('groups').append(btn);
 }
 document.body.classList.toggle('solo',small);
 toggle('files',portal);toggle('filesHelp',portal);toggle('openArmory',portal);
 openHash();
})();
