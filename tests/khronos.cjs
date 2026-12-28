// Optional third-party conformance pass. Uses the official gltf-validator npm package.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const validator = require('gltf-validator');
const dir = path.resolve(process.argv[2] || path.join(__dirname, '..', 'glb'));
const out = process.argv[3];
(async () => {
  const results = {validator:validator.version(), files:0, errors:0, warnings:0, infos:0, unusedUV:0, issues:{}};
  const names = fs.readdirSync(dir).filter(x => /^[A-Z][0-9]{3}\.glb$/.test(x)).sort();
  if (!names.length) throw new Error('No GLBs found');
  for (const name of names) {
    const data = fs.readFileSync(path.join(dir, name));
    const {issues} = await validator.validateBytes(new Uint8Array(data), {
      uri:name, writeTimestamp:false, maxIssues:0, validateAccessorData:true
    });
    if (issues.truncated) throw new Error('Truncated report for '+name);
    results.files++;
    results.errors += issues.numErrors;
    results.warnings += issues.numWarnings;
    results.infos += issues.numInfos;
    for (const m of issues.messages) {
      const stat = results.issues[m.code] ||= {count:0, severity:m.severity, firstFile:name, message:m.message};
      stat.count++;
      if (m.code === 'UNUSED_OBJECT' && m.pointer?.endsWith('/attributes/TEXCOORD_0')) results.unusedUV++;
    }
    if (issues.numErrors || issues.numWarnings) console.log(name, issues.numErrors, issues.numWarnings);
    if (results.files % 50 === 0) console.log('CHECKED',results.files);
  }
  console.log(JSON.stringify(results, null, 2));
  if (out) fs.writeFileSync(out, JSON.stringify(results, null, 2)+'\n');
  if (results.errors || results.warnings) process.exitCode=1;
})().catch(e => {console.error(e);process.exitCode=1;});
