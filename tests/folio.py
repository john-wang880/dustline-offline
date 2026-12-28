"""Verify all checklist pages, destinations, article links and fillable fields."""
from collections import Counter
from pathlib import Path
from itertools import combinations
import sys,argparse,re
import pymupdf as fitz
from pypdf import PdfReader
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from ledger import pages, CHAPTERS,read_rows,chap,evidence

def norm(value):return re.sub(r'\s+','',value)

def verify(path):
    reader=PdfReader(str(path))
    rows=read_rows()
    schedule=[(g,n,p) for g in CHAPTERS
              for n,p in enumerate(pages([r for r in rows if r['group']==g]),1)]
    assert len(reader.pages)==len(schedule)+2
    fields=reader.get_fields()
    uids={r['id'] for r in rows}
    assert set(fields)==uids
    root=reader.trailer['/Root']['/AcroForm']['/Fields']
    refs={e.idnum for e in root}
    assert len(refs)==len(root)==len(fields)
    observed=set()
    links=0
    widgets=0
    checks=Counter()
    with fitz.open(str(path)) as doc:
        assert len(doc)==len(reader.pages)
        toc=doc.get_toc()
        assert len(toc)==2+len(CHAPTERS)+len(schedule)
        assert [t[2] for t in toc if t[0]==2]==list(range(3,len(doc)+1))
        for i,p in enumerate(reader.pages):
            page=doc[i]
            text=norm(page.get_text())
            assert '�' not in text
            assert f'{i+1:02d}/{len(doc):02d}' in text
            annotations=[a.get_object() for a in p.get('/Annots',[])]
            targets=Counter()
            on_page=set()
            for a in annotations:
                if a['/Subtype']=='/Link':
                    if '/Dest' in a:
                        assert a['/Dest'][0].idnum in {b.indirect_reference.idnum for b in reader.pages}
                        checks['internal']+=1
                    else:
                        b=a['/A']
                        assert b['/S']=='/URI'
                        targets[str(b['/URI'])]+=1
                        links+=1
                elif a['/Subtype']=='/Widget':
                    u=a['/T']
                    assert u not in observed and u in uids
                    observed.add(u);on_page.add(u)
                    assert a.indirect_reference.idnum in refs
                    assert a['/AS']==fields[u]['/V']=='/Off'
                    assert fields[u]['/FT']=='/Btn' and not int(a.get('/Ff',0))&1
                    assert int(a.get('/F',0))&4
                    assert set(a['/AP']['/N'].keys())=={'/Off','/Yes'}
                    widgets+=1
                else:raise AssertionError(a['/Subtype'])
            if i==0:
                assert '武器核对册' in text and '初代页游资料' in text
            elif i==1:
                assert all(g in text and chap(g)+'.blend' in text for g in CHAPTERS)
            else:
                group,n,data=schedule[i-2]
                assert group in text and chap(group)+'.blend' in text
                assert f'场景{chap(group)[:2]}{group}/{n:02d}' in text
                assert {r['id'] for r in data}==on_page
                assert Counter(evidence(r)['url'] for r in data)==targets
                assert len(page.get_images(full=True))==len(data)
                for row in data:
                    assert row['id'] in text and norm(row['name']) in text,(i+1,row['id'])
                    assert evidence(row)['date'] in text
            spans=page.get_text('dict',flags=fitz.TEXT_PRESERVE_WHITESPACE)['blocks']
            spans=[s for b in spans if 'lines' in b for a in b['lines'] for s in a['spans'] if s['text'].strip()]
            parts=[]
            for s in spans:
                r=fitz.Rect(s['bbox'])
                assert page.rect.contains(r),(i+1,s)
                parts.append((s['text'],r))
            for (left,a),(right,b) in combinations(parts,2):
                overlap=a&b
                if overlap.width>1.45 and overlap.height>.49*min(a.height,b.height):
                    raise AssertionError((i+1,left,right,overlap))
            checks['text']+=len(parts)
            checks['images']+=len(page.get_images(full=True))
    assert observed==uids and widgets==links==len(rows)
    assert checks['internal']==len(schedule)+len(CHAPTERS)+5
    print('FOLIO_VERIFIED',len(reader.pages),'pages',widgets,'editable checks,',links,'article links,',dict(checks))

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('file',type=Path)
    verify(p.parse_args().file)
