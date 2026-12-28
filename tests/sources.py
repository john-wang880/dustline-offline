"""Recheck page titles, dates and article mentions against HTML only.

Requires lxml. By default only reads a local cache of HTML files named after
the numeric article IDs. To fill missing pages, explicitly pass --download.
No game media, external page dependencies or script resources are requested.
"""
from collections import Counter
from pathlib import Path
import argparse,csv,re,time,unicodedata
from urllib.parse import urlsplit
from urllib.request import urlopen
from lxml import html

ROOT=Path(__file__).resolve().parents[1]

def norm(value):
    return re.sub(r'[-—‐_•·.・:：\s]','',unicodedata.normalize('NFKC',value).upper())

def extract(file,domain):
    markup=file.read_bytes()
    codec='gb18030' if re.search(b'gb(?:2312|k|18030)',markup[:1800],re.I) else 'utf-8'
    markup=markup.decode(codec,errors='replace')
    doc=html.fromstring(markup)
    title=''.join(doc.xpath('//h1/text()')).strip()
    body=''
    if domain=='news.4399.com':
        body='。'.join(n.text_content() for n in doc.xpath('//*[contains(@class,"n-info")]'))
        # Stop at common end-of-article modules, whose links can change later.
        body=re.split('生死狙击精彩推荐|猜你喜欢|小编推荐|其他武器推荐|最新武器推荐|热门推荐|小编猜你|精彩视频|推荐阅读',body)[0]
        column=''.join(doc.xpath('//*[contains(@class,"futit")]/span[3]/text()'))
        date='20'+re.search(r'\b\d\d-\d\d-\d\d\b',column)[0]
    elif domain=='m.juxia.com':
        date=re.search(r'"pubDate":\s*"(\d{4}-\d\d-\d\d)',markup)[1]
    elif domain=='news.7k7k.com':
        title=doc.xpath('string(//title)').split('_')[0].strip()
        column=doc.xpath('string(//*[contains(@class,"artsm_l")])')
        date=re.search(r'更新日期[：:]\s*(\d{4}-\d\d-\d\d)',column)[1]
    else:raise ValueError(domain)
    return title,date,body

def cache(rows,path,download):
    files={}
    for url in sorted(set(r['url'] for r in rows)):
        parts=urlsplit(url)
        if (parts.scheme!='https' or parts.netloc not in ('news.4399.com','m.juxia.com','news.7k7k.com')
            or not re.fullmatch('/[a-zA-Z0-9/-]+/[0-9]+(?:_[1-9][0-9]*)?[.]html',parts.path)
            or parts.query or parts.fragment):raise ValueError(url)
        file=path/Path(parts.path).name
        if file in files.values():raise ValueError('Duplicate cache key: '+file.name)
        files[url]=file
        if not file.is_file() and download:
            file.parent.mkdir(parents=True,exist_ok=True)
            with urlopen(url,timeout=24) as stream:
                if stream.info().get_content_type()!='text/html':raise ValueError(url)
                raw=stream.read(4*1024*1024)
                if not raw or len(raw)>=4*1024*1024:raise ValueError(url)
                file.write_bytes(raw)
            time.sleep(.55)
    missing=[url for url,file in files.items() if not file.is_file()]
    if missing:raise FileNotFoundError(f'{len(missing)} missing page(s), first URL: '+missing[0])
    return {url:extract(file,urlsplit(url).netloc) for url,file in files.items()}

def check(rows,articles,standard):
    out=[]
    for r in rows:
        uid=r['id']
        title,date,body=articles[r['url']]
        assert title.strip()==r['title'].strip(),(uid,title,r['title'])
        assert date==r['date'] and date<='2016-12-31',(uid,date)
        word=norm(r['term'])
        if r['evidence']=='标题':where='标题'
        elif r['evidence']=='正文':where='正文'
        else:where='标题' if word in norm(title) else '正文'
        text=norm(title if where=='标题' else body)
        if uid[0] in 'ABCD':
            # E.g. a reference to AK47-A is not enough to establish base AK47.
            others={norm(n) for alt in standard if alt['id']!=uid
                    for n in [alt['name'],*alt['aliases'].split('|')] if word in norm(n)}
            if word=='手雷':others.add('手雷包')
            for other in sorted(others-{word},key=lambda x:(-len(x),x)):
                text=text.replace(other,'…')
        if not word or word not in text:raise ValueError((uid,word,where,r['url']))
        out.append(dict(id=uid,name=r['name'],term=r['term'],scope=r['evidence'],
                        match=where,date=date,title=title,url=r['url']))
    return out

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--cache',type=Path,default=ROOT/'.local/citations')
    ap.add_argument('--download',action='store_true')
    ap.add_argument('--out',type=Path)
    args=ap.parse_args()
    def read(name):
        with (ROOT/'catalog'/name).open(encoding='utf-8-sig') as f:return list(csv.DictReader(f))
    main=read('period_sources.csv')
    rows=main+read('appendix_sources.csv')
    pages=cache(rows,args.cache,args.download)
    out=check(rows,pages,main)
    if args.out:
        with args.out.open('w',encoding='utf-8-sig',newline='') as f:
            w=csv.DictWriter(f,fieldnames=out[0].keys(),lineterminator='\n')
            w.writeheader()
            w.writerows(out)
    print('SOURCES_OK',len(pages),'pages,',len(out),'entries,',dict(Counter(x['scope'] for x in out)))

if __name__=='__main__':main()
