"""One consistent snapshot for the player, studio index and downstream exports.

Both source ledgers remain readable on their own. All paths in the merged tables
are relative to the repository root. A chosen replacement always brings its
own native file, GLB, camera track, duration and clip boundaries.
"""
import csv
from pathlib import Path
from ledger import ROOT, table
import arm_updates as gear
import revision_set as cast


def source(path):
    if not path:return None
    folder=Path(path).resolve(strict=True)
    folder.relative_to(ROOT)
    return folder


def chosen(folder,ids=None,verify=False):
    if not folder:
        if ids:raise ValueError('Pass --arms when selecting editions of specific items.')
        return {}
    if ids:
        if isinstance(ids,str):ids=ids.split(',')
        return gear.reports(folder,only=ids,verify=verify)
    return gear.reports(folder,verify=verify)


class Index:
    def __init__(self,edition=None,arms=None,only=None,tracks=None):
        self.edition=source(edition)
        self.arms=source(arms)
        self.studies=chosen(self.arms,only)
        self.actors=cast.actors(self.edition)
        self.mutants=cast.mutants(self.edition)
        self.performances={r['id']:r for r in cast.performances(self.edition)}
        self.equipped=gear.equipped(self.arms,self.studies,all_rows=True)
        self.segments=gear.segments(self.studies,all_rows=True)
        self.lenses,self.tracks=cast.cameras(self.edition,tracks)
        if self.studies:
            self.performances.update({r['id']:r for r in gear.arm_rows(self.arms,self.studies)})
            optics,paths=gear.cameras(self.arms,self.studies)
            self.lenses.update(optics)
            self.tracks.update(paths)
        assert len(self.performances)==295 and len(self.equipped)==248
        assert set(self.performances)==set(self.tracks)==set(self.lenses)
        positions={}
        for part in self.segments:
            uid=part['编号']
            assert int(part['起始帧'])==positions.get(uid,0)+1,uid
            positions[uid]=int(part['结束帧'])
        for uid,entry in self.performances.items():
            assert positions[uid]==int(entry['frames']),uid
            assert self.tracks[uid]['source']==entry['sha256_glb'],uid
            assert self.base(uid)==(ROOT/entry['glb']).parent.parent,uid

    def base(self,uid):
        if uid in self.studies:return self.arms
        if self.edition and uid in cast.FORMS:return self.edition
        return ROOT

    def rows(self):
        comparison={r['id']:r for r in table('scene_compare.csv')}
        if self.edition:
            comparison.update({r['id']:r for r in cast.comparison(self.edition)})
        if self.studies:
            register=self.arms/'catalog/scene_compare.csv'
            with register.open(encoding='utf-8-sig') as f:
                found={r['id']:r for r in csv.DictReader(f)}
            for uid in self.studies:
                rec=found[uid]
                assert int(rec['joints'])==self.studies[uid]['held']['armature'],uid
                comparison[uid]=rec
        assert set(comparison)==set(self.performances)
        for key,row in comparison.items():
            assert int(row['frames'])==int(self.performances[key]['frames']),key
        return {'actors':self.actors,'mutants':self.mutants,'equipped':self.equipped,
                'segments':self.segments,'performances':list(self.performances.values()),
                'scene_compare':list(comparison.values())}

    def export(self,path):
        for name,rows in self.rows().items():
            cast.dump_csv(path/(name+'.csv'),rows)
