"""Extract numerical fields, not game media. The table may reflect later balance changes.

Each row with panel data is read on its own detail page. Compare three
indicators: keys from the embedded comparison, labels/lengths of the visible
bars and printed ammo text. Supplemental matches are restricted to manually
reviewed IDs. Archived dates in period_sources.csv concern names only.
"""
from pathlib import Path
import json, csv, re, argparse, time
from collections import Counter
from urllib.request import urlopen
from lxml import html
from ledger import ROOT,read_rows,synonyms
from read_index import URL

LATER={'A127':'871233','A128':'871234','A133':'748214','A134':'748287','A135':'748224',
       'A136':'748209','A137':'756311','A140':'748197','A141':'748198','A142':'748216'}
FIELDS=['威力','穿透','射速','精准','携带','稳定','范围']
def details(r,file,key,url,variant=False):
    s=file.read_bytes().decode('gb18030','replace')
    doc=html.fromstring(s)
    block=re.split(r'var\s+data_json\s*=\s*',s,1)[1]
    ref=json.JSONDecoder().raw_decode(block)[0][key+('_0' if variant else '')]
    assert ref['url'].replace('http://','https://')==url
    name=ref['shorttitle'].strip()
    assert name in [r['name'],*synonyms(r)],(r['id'],name)
    title=doc.xpath('string(//title)').replace(' ','')
    assert any(w.lower() in title.lower() for w in (name,r['name'])),(r['id'],title)
    data=ref['data']
    if isinstance(data,list):data={str(n):value for n,value in enumerate(data)}
    values={label:data.get(str(n)) for n,label in enumerate(FIELDS)}
    ammo=data.get('7') or ''
    # The first/default panel excludes hidden form/upgrade tabs.
    default=doc.xpath('//div[@class="wq_shuxing_info"]')[int(variant)]
    assert ('none' in default.get('style',''))==variant
    visible=''.join(default.xpath('.//div[@class="danyao"]/span/text()')).strip()
    assert visible==ammo,(r['id'],visible,ammo)
    if ammo:assert re.fullmatch(r'\d+(?:/\d+)?',ammo)
    seen=set()
    for li in default.xpath('.//div[@class="wq-shuxing"]//li'):
        label=li.text_content().strip().strip('：:')
        width=re.fullmatch(r'width:\s*([0-9.]+)px;?',li.xpath('string(.//i/@style)'))[1]
        score=values[label]
        assert isinstance(score,(int,float)) and 0<=score<=100,(r['id'],label,score)
        # 112 CSS-pixels represent 100 points. Published scores are rounded.
        assert abs(score*1.12-float(width))<.02,(r['id'],label,score,width)
        assert label not in seen
        seen.add(label)
    assert seen=={k for k,v in values.items() if v is not None},(r['id'],seen,values)
    feature=dict((div.text_content().strip(),div.getnext().text_content().strip()) for div in
        doc.xpath('//div[@class="titn"]') if div.getnext() is not None and div.getnext().tag=='p')
    bonus=feature.get('武器加成','')
    effects=[tr.xpath('string(./td[1])').strip(' ：:【】') for tr in doc.xpath('//div[contains(@class,"wqtexiao")]//tr[td]')]
    return [ref['wuqi_title'] if variant else name,'形态图鉴' if variant else '同名补查' if r['id'] in LATER else '基础图鉴',ammo,
            *['' if v is None else f'{v:.2f}' for v in values.values()],
            '/'.join(x for x in ['变异','挑战'] if x in bonus),
            ' / '.join(effects),url]

def records(cache,download):
    yield ['编号','名称','分类','面板名称','面板来源','弹药数',*FIELDS,'加成栏提及模式','现行图鉴特效栏','属性出处']
    for r in read_rows():
        uid=r['id']
        if uid[0] not in 'ABCD': continue
        head=[uid,r['name'],r['group']]
        if uid in LATER:
            key=LATER[uid];url=URL+'wq/'+key+'.html'
        elif r['evidence']=='图鉴':
            key=r['index_key'];url=r['source']
        else:
            yield head+['','缺少面板','']+['']*10
            continue
        assert re.fullmatch(re.escape(URL)+'(?:wq|fwq|jzwq|tzwq)/[0-9]+[.]html',url)
        file=cache/(uid+'.html')
        if not file.is_file() and download:
            file.parent.mkdir(parents=True,exist_ok=True)
            with urlopen(url,timeout=22) as h:
                if h.info().get_content_type()!='text/html':raise ValueError(url)
                data=h.read(2*1024*1024)
                if len(data)<3000 or len(data)>=2*1024*1024:raise ValueError(url)
                file.write_bytes(data)
            time.sleep(.4)
        yield head+details(r,file,key,url)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cache',type=Path,default=ROOT/'.local/stats')
    p.add_argument('--out',type=Path,default=ROOT/'catalog/panel.csv')
    p.add_argument('--download',action='store_true')
    p.add_argument('--check',action='store_true')
    args=p.parse_args()
    rows=list(records(args.cache,args.download))
    assert all(len(row)==len(rows[0]) for row in rows)
    if args.check:
        with args.out.open(encoding='utf-8-sig') as f:assert list(csv.reader(f))==rows
    else:
        with args.out.open('w',encoding='utf-8-sig',newline='') as f:
            csv.writer(f,lineterminator='\n').writerows(rows)
    variants=[rows[0]]
    by_id={r['id']:r for r in read_rows()}
    for base,form in [('A117','H002'),('C035','H001')]:
        r=by_id[base]
        fields=details(r,args.cache/(base+'.html'),r['index_key'],r['source'],True)
        variants.append([form,by_id[form]['name'],r['group']]+fields)
    target=args.out.with_name('panel_forms.csv')
    if args.check:
        with target.open(encoding='utf-8-sig') as f:assert list(csv.reader(f))==variants
    else:
        with target.open('w',encoding='utf-8-sig',newline='') as f:
            csv.writer(f,lineterminator='\n').writerows(variants)
    print('SECOND_PANELS',len(variants)-1)
    print('PANELS_OK',len(rows)-1,Counter(row[4] for row in rows[1:]),
          'ammo',sum(bool(row[5]) for row in rows[1:]),'fx',sum(bool(row[-2]) for row in rows[1:]))
if __name__=='__main__':main()
