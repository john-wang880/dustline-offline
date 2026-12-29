'use strict';
// Install only the locally generated HTML. Keep large data: URIs out of individual
// browser protocol messages so this also tests the self-contained distributions.
module.exports=async function fixture(page,html){
  if(html.length<44000000){
    await page.setContent(html,{waitUntil:'domcontentloaded',timeout:140000});
    return;
  }
  await page.evaluate(()=>{ document.open(); });
  let start=0;
  while(start<html.length){
    let end=Math.min(start+3500000,html.length);
    const unit=html.charCodeAt(end-1);
    if(unit>=0xd800&&unit<=0xdbff)end--;
    await page.evaluate(chunk=>{ document.write(chunk); },html.slice(start,end));
    start=end;
  }
  await page.evaluate(()=>{ document.close(); });
  await page.waitForFunction(()=>document.readyState!=='loading',null,{timeout:140000});
};
