"""Shared naming, dates and page layout for the static archive."""
import csv, re
from functools import lru_cache
from pathlib import Path
from uuid import uuid5, NAMESPACE_URL
from math import ceil

ROOT=Path(__file__).resolve().parents[1]

CHAPTERS=['步枪','狙击枪','机枪','冲锋枪','霰弹枪','弓弩','副武器','近战武器','投掷武器','模式装备','随身道具','附加形态']
SLUGS=['Rifles','Marksman','Support','SMG','Shotguns','Archery','Sidearms','Melee','Throwables','Mode','Gear','Variants']
CATALOGS={group:str(uuid5(NAMESPACE_URL,'urn:dustline:archive-16:'+s)) for group,s in zip(CHAPTERS,SLUGS)}
def chap(group):
    i=CHAPTERS.index(group)
    return f'{i+1:02d}_{SLUGS[i]}'

def filename(row):
    name = re.sub(r'[/\\:*?"<>|\x00-\x1f]', '_', row['name']).rstrip('. ')
    return row['id']+' '+name+'.blend'

def table(file):
    with (ROOT/'catalog'/file).open(encoding='utf-8-sig') as f:
        return list(csv.DictReader(f))

def read_rows():
    return table('armory.csv')

def pages(records):
    if not records:return
    count=ceil(len(records)/12)
    per,remainder=divmod(len(records),count)
    for j in range(count):
        a=j*per+min(j,remainder)
        yield records[a:a+per+int(j<remainder)]

@lru_cache(None)
def _records():
    return {r['id']:r for r in read_rows()}

@lru_cache(None)
def _proof():
    return {r['id']:r for f in ('period_sources.csv','appendix_sources.csv') for r in table(f)}

def parents(row):
    keys=[]
    while row['evidence']=='形态':
        uid=row['note'][:4]
        if uid in keys:raise ValueError('Circular parentage')
        keys.append(uid)
        row=_records()[uid]
    return keys

def evidence(row):
    return _proof()[row['id']]

def original(row):
    family=parents(row)
    return _proof()[family[-1]] if family else None

def synonyms(row):
    records=[evidence(row),original(row)]
    return list(dict.fromkeys(term for src in records if src for term in src['aliases'].split('|') if term))

def addresses(rows):
    urls={}
    for g in CHAPTERS:
        for j,tray in enumerate(pages([r for r in rows if r['group']==g]),1):
            chapter=chap(g)
            for r in tray:
                urls[r['id']]=(chapter,j)
    return urls

