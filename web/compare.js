/* Linked views for checking independent finishes and alternate forms.
   No third-party content, initial input or filesystem access. */
'use strict';
function ArchiveCompare({$,rows,groups,element,press,picture,hasModel,root,binary,openItem}) {
  const dialog=$('duo'), hint=$('duoMessage'), byId=new Map(rows.map(r=>[r.id,r]));
  const current=[], views=[], sides=[];
  let epoch=0, active=false, prefer=false, same=false, wire=false, light=false;
  const relative=(a,b)=> root(a)===root(b);
  const similar=(a,b)=> a.shape===b.shape && a.slot===b.slot;
  const idText=r=>r.id+'   '+r.name;

  function suggested(row) {
    const others=rows.filter(r=>r!==row);
    return others.find(r=>relative(r,row)) || others.find(r=>similar(r,row)) ||
           others.find(r=>r.group===row.group) || others[0];
  }

  function controls(i) {
    const n=i+1;
    const box=element('section','duoSide');
    const head=element('div','duoHead'), fly=element('button','duoDetail','详情');
    const tag=element('label','duoLabel',i?'B':'A'), sel=element('select');
    tag.htmlFor=sel.id='pick'+n;
    sel.setAttribute('aria-label','选择道具 '+tag.textContent);
    fly.setAttribute('aria-label','打开道具 '+tag.textContent+' 的详情');
    head.append(tag,sel,fly);
    const media=element('div','duoMedia');
    const img=element('img'), canvas=element('canvas');
    canvas.tabIndex=0;canvas.hidden=true;
    canvas.id='view'+n;
    media.append(img,canvas);
    const detail=element('div','duoStats');
    box.append(head,media,detail);
    $('duoItems').append(box);
    fly.onclick=()=>{
      dialog.close();
      openItem(current[i],rows);
    };
    sel.onchange=()=>{
      const next=byId.get(sel.value);
      if (!next || next===current[1-i]) return;
      current[i]=next;
      update();
    };
    return {sel,img,canvas,media,detail};
  }
  for (let i=0;i<2;i++) sides.push(controls(i));

  function fill(i) {
    const row=current[i],other=current[1-i];
    const {sel,img,canvas,detail,media}=sides[i];
    const seen=new Set();
    const options=[];
    function group(label,matches) {
      const pack=element('optgroup');
      pack.label=label;
      for (const r of matches) if (!seen.has(r.id) && r!==other) {
        pack.append(new Option(idText(r),r.id));
        seen.add(r.id);
      }
      if (pack.children.length) options.push(pack);
    }
    group('同款形态',rows.filter(r=>relative(other,r)));
    group('相近造型',rows.filter(r=>similar(other,r)));
    for (const name of groups) group(name,rows.filter(r=>r.group===name));
    sel.replaceChildren(...options);
    sel.value=row.id;
    img.src=picture(row.id);
    img.alt=idText(row);
    canvas.setAttribute('aria-label',idText(row)+' 三维模型，拖动可同时旋转两件道具');
    media.classList.toggle('bright',light);
    const source=element('a','',row.proof.date+' ↗');
    source.href=row.proof.url;
    source.title=row.proof.title;
    source.target='_blank';source.rel='noopener noreferrer';
    const scene=element('b','',row.chapter.slice(0,2)+'  '+row.group+' / '+String(row.page).padStart(2,'0'));
    detail.replaceChildren(scene,
      element('span','',row.parts+' 个部件 · '+row.materials+' 种材质'),
      element('span','',row.triangles.toLocaleString('zh-CN')+' 三角面'),source);
  }

  function display(is3) {
    active=is3;
    for (const s of sides) {s.img.hidden=is3;s.canvas.hidden=!is3;}
    press($('twoPhoto'),!is3);
    press($('twoThree'),is3);
    $('twoTools').hidden=!is3;
  }
  function toggle(button,on) { press($(button),on); }
  function guidance() {
    hint.textContent=active ? '拖动任一件可一起旋转，滚轮缩放。'+
      (same?'两件采用同一美术比例，未校准实物尺寸。':'两件分别适应画面。') :
      current.every(r=>hasModel(r.id)) ? '可切换联动 3D，在同一视角下对照。日期链接指向原始资料。' :
      '渲染图按各自构图展示。选择含两件模型的配套 GLB 目录后，即可联动预览。';
  }
  function dispose() {
    epoch++;
    for (const v of views) {
      v.peer=null;
      v.sharedSpan=null;
      v.clear();
    }
    display(false);
  }
  function adjust() {
    if (!active) return;
    const [a,b]=views;
    if (!a.mesh || !b.mesh) return;
    const span=same?a.mesh.span.map((v,i)=>Math.max(v,b.mesh.span[i])):null;
    for (const v of views) {v.sharedSpan=span;v.bright=light;v.wire=wire;}
    a.draw();
    guidance();
  }

  async function show() {
    const serial=++epoch;
    const pair=current.slice();
    if (!pair.every(r=>hasModel(r.id))) {
      hint.textContent='请退出对照，在详情页选择解压后的 glb 文件夹。';
      return;
    }
    prefer=true;
    hint.textContent='正在载入两件道具…';
    try {
      const buffers=await Promise.all(pair.map(binary));
      if (serial!==epoch || !dialog.open) return;
      const meshes=pair.map((r,i)=>{
        const mesh=ArmoryView.parse(buffers[i],r.id);
        if (mesh.parts.length!==r.parts || mesh.triangles.length!==r.triangles*3) throw Error('模型信息与清单不匹配。');
        return mesh;
      });
      await Promise.all(meshes.map(mesh=>ArchiveSurfaces.prepare(mesh.maps)));
      if (serial!==epoch || !dialog.open) return;
      for (let i=0;i<2;i++) {
        if (!views[i]) views[i]=new ArmoryView.Viewer(sides[i].canvas);
        views[i].peer=null;
        views[i].load(meshes[i]);
      }
      views[0].peer=views[1];views[1].peer=views[0];
      display(true);
      adjust();
    } catch(e) {
      if (serial!==epoch) return;
      dispose();
      hint.textContent=e.message || '无法打开三维对照。';
    }
  }

  function update() {
    dispose();
    for (let i=0;i<2;i++) fill(i);
    guidance();
    if (prefer && current.every(r=>hasModel(r.id))) show();
  }
  $('twoClose').onclick=()=>dialog.close();
  $('twoPhoto').onclick=()=>{prefer=false;dispose();guidance();};
  $('twoThree').onclick=()=>{if (!active) show();};
  $('twoSun').onclick=()=>{
    light=!light;toggle('twoSun',light);
    for (const s of sides) s.media.classList.toggle('bright',light);
    adjust();
  };
  $('twoScale').onclick=()=>{
    same=!same;toggle('twoScale',same);
    if (active) {views[0].zoom=1;views[0].pan=[0,0];adjust();}
  };
  $('twoWire').onclick=()=>{wire=!wire;toggle('twoWire',wire);adjust();};
  for (const b of document.querySelectorAll('[data-both]')) b.onclick=()=>{
    if (active) views[0].preset(b.dataset.both);
  };
  dialog.addEventListener('close',()=>{if (!dialog.open) dispose();});
  return {start(row,is3){
    current[0]=row;
    current[1]=suggested(row);
    prefer=is3;
    same=false;wire=false;
    toggle('twoScale',false);
    toggle('twoWire',false);
    dialog.showModal();dialog.scrollTop=0;
    update();
  }};
}
