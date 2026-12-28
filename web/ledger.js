/* A small offline reconciliation tool. Full terms only. Never stores input. */
(() => {
  'use strict';
  const normalize=s=>s.normalize('NFKC').toLowerCase().replace(/[\s·•\-_—‐–.・/|()（）【】]+/gu,'');
  const labels={exact:'编号或名称',alias:'检索词',multiple:'多个候选',none:'未匹配'};
  function makeIndex(rows) {
    const names=new Map(), aliases=new Map();
    const add=(map,key,row)=>{
      const term=normalize(key);
      if (!term) return;
      if (!map.has(term)) map.set(term,new Set());
      map.get(term).add(row);
    };
    for (const row of rows) {
      for(const term of [row.id,row.name]) add(names,term,row);
      for(const term of row.aliases) add(aliases,term,row);
    }
    return value=>{
      const items=value.split(/[\t\n\r,，、;；]+/u).map(s=>s.trim()).filter(Boolean);
      const visited=new Set();
      return items.map((input,n)=>{
        const key=normalize(input);
        const direct=names.get(key);
        const hits=[...(direct || aliases.get(key) || [])];
        const status=hits.length>1?'multiple':direct?'exact':hits.length?'alias':'none';
        const repeated=!!key && visited.has(key);
        if (key) visited.add(key);
        return {input,n:n+1,hits,status,repeated};
      });
    };
  }
  function csv(entries) {
    const quote=v=>{
      let s=String(v).replaceAll('"','""');
      // Do not treat pasted formulas as executable cells when opened in a sheet.
      if (/^[\s\p{Cf}]*[=+@-]/u.test(s.normalize('NFKC'))) s="'"+s;
      return '"'+s+'"';
    };
    const lines=[['顺序','输入','匹配方式','重复输入','候选编号','库内名称','分册','场景页','资料日期','出处']];
    for (const {input,n,hits,status,repeated} of entries) {
      const values=fn=>hits.map(fn).join(' / ');
      lines.push([n,input,labels[status],repeated?'是':'',values(r=>r.id),values(r=>r.name),
        values(r=>r.group),values(r=>r.chapter.slice(0,2)+'-'+String(r.page).padStart(2,'0')),
        values(r=>r.proof?.date || ''),values(r=>r.proof?.url || '')]);
    }
    return '\uFEFF'+lines.map(line=>line.map(quote).join(',')).join('\r\n')+'\r\n';
  }
  function install({$,rows,openItem,element}) {
    const dialog=$('audit'), input=$('pasteList'), pane=$('lookupRows');
    const check=makeIndex(rows);
    let current=[];
    const update=()=>{
      const stats={exact:0,alias:0,multiple:0,none:0};
      const unique=new Set();
      let repeats=0;
      for(const e of current) {
        stats[e.status]++;
        repeats+=Number(e.repeated);
        if(e.status==='exact') unique.add(e.hits[0].id);
      }
      const caption=`${current.length} 行 · 名称或编号 ${stats.exact} 行（${unique.size} 件） · 检索词 ${stats.alias} 行 · 多个候选 ${stats.multiple} 行 · 未匹配 ${stats.none} 行`;
      $('lookupSummary').textContent=caption+(repeats?' · 重复输入 '+repeats+' 行':'');
      $('reportList').hidden=current.length===0;
      const filter=$('lookupScope').value;
      const shown=current.filter(e=>filter==='all'||e.status===filter||
          (filter==='review' && e.status!=='exact')||(filter==='repeat' && e.repeated));
      pane.replaceChildren();
      $('saveList').disabled=!current.length;
      const fragment=document.createDocumentFragment();
      for (const {n,input:raw,hits,status,repeated} of shown) {
        const line=element('div','lookupLine');
        const category=element('span','lkKind '+status,labels[status]);
        const code=element('span','lkN',String(n));
        const cell=element('span','rawTerm',raw);
        if(repeated) cell.append(element('small','','重复'));
        const buttons=element('div','decisions');
        for(const r of hits) {
          const b=element('button','lkChoice',r.id+'  '+r.name);
          b.title=r.group+' · '+r.proof.date;
          b.onclick=()=>openItem(r,hits);
          buttons.append(b);
        }
        if(!hits.length) buttons.append(element('span','quiet','可检查拼写或旧称'));
        line.append(code,cell,category,buttons);
        fragment.append(line);
      }
      if(!shown.length) fragment.append(element('p','quiet','当前筛选没有结果。'));
      pane.append(fragment);
      pane.scrollTop=0;
    };
    $('auditOpen').onclick=()=>{dialog.showModal();input.focus();};
    $('auditClose').onclick=()=>dialog.close();
    input.oninput=()=>{
      current=[];
      $('lookupScope').value='all';
      $('runList').disabled=!input.value.trim();
      $('exampleList').disabled=!!input.value.trim();
      $('clearList').disabled=!input.value;
      update();
    };
    $('runList').onclick=()=>{ current=check(input.value);update(); };
    $('exampleList').onclick=()=>{
      input.value='AK-47\nA120\n黄金军刺AK\n流光\nC035\n高爆手雷\n幽灵双子';
      input.oninput();
      $('runList').click();
    };
    $('clearList').onclick=()=>{input.value='';input.oninput();input.focus();};
    $('lookupScope').onchange=update;
    $('saveList').onclick=()=>{
      const link=element('a');
      link.download='Archive16-name-check.csv';
      const url=URL.createObjectURL(new Blob([csv(current)],{type:'text/csv;charset=utf-8'}));
      link.href=url;
      document.body.append(link);
      link.click();
      link.remove();
      setTimeout(()=>URL.revokeObjectURL(url),10000);
    };
    input.oninput();
  }
  globalThis.ArchiveLedger={normalize,makeIndex,csv,install};
})();
