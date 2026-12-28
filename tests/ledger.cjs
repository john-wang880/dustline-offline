// Exercise the catalog's local list checker against the full generated index.
'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
require('../web/ledger.js');
const {makeIndex,normalize,csv}=globalThis.ArchiveLedger;
const html=fs.readFileSync(process.argv[2] || path.join(__dirname,'..','index.html'),'utf8');
const {rows}=JSON.parse(html.match(/<script type="application\/json" id="data">(.*?)<\/script>/s)[1]);
const check=makeIndex(rows);
for (const col of ['id','name']) {
  const exact=check(rows.map(r=>r[col]).join('\r\n'));
  assert.equal(exact.length,rows.length);
  exact.forEach(({hits,status,repeated,n},i)=>{
    assert.equal(n,i+1);
    assert(!repeated);
    assert.equal(status,'exact',rows[i][col]);
    assert.deepEqual(hits.map(r=>r.id),[rows[i].id]);
  });
}
assert.deepEqual(check(' ;，；、\n\t '), []);
assert.equal(normalize(' ＡＫ－４７ '),normalize('AK47'));
const mixed=check('ＡＫ－４７\t 黄金军刺AK，流光,  幽灵双子\r\nRPK暗星、AWP；AK 47;d001');
assert.deepEqual(mixed.map(r=>r.status),['exact','alias','multiple','none','exact','alias','exact','exact']);
assert.deepEqual(mixed.map(r=>r.hits.map(i=>i.id).sort()),[['A002'],['A127'],['E008','E024'],[],['A126'],['A009'],['A002'],['D001']]);
assert.deepEqual(mixed.filter(i=>i.repeated).map(i=>i.n), [7]);
assert.equal(check('鬼绞（卓越级）')[0].hits[0].id,'C032');
assert.equal(check('鬼绞')[0].hits[0].id,'C032');
assert.equal(check('黄金军刺')[0].status,'none');
const unknown=check('=SUM(1)\n+3\n-X\n@ref\n＝"value"\n\u200b＝"value"');
assert(unknown.every(e=>e.status==='none'));
const file=csv([...mixed,...unknown]);
assert(file.startsWith('\uFEFF"顺序"'));
assert(file.includes('""value""'));
assert(file.includes('https://'));
const lines=file.trim().split('\r\n');
assert.equal(lines.length,1+mixed.length+unknown.length);
assert(lines.slice(-unknown.length).every(row=>row.split(',')[1].startsWith("\"'")));
console.log('LIST_CHECK_OK',rows.length,'names, IDs, aliases, repeated entries and CSV');
