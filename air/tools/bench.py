"""Paired, offline match playbacks of the production AS3 simulator.

Compile tests/MatchChecks.as with generated MotionMaps and MotionKit in the
source path. Run this tool with the desktop Ruffle build on a local display.
The display is only used to advance Enter_Frame. Each replay uses real
60 Hz Match.step calls, with deterministic inputs and no GPU world drawing.
"""
from __future__ import annotations
import argparse
import concurrent.futures
import hashlib
import itertools
import json
import os
from pathlib import Path
import re
import statistics
import subprocess
import time
from collections import defaultdict

def series(value: str):
    return [int(x) for x in value.split(",")]

from fixtures import LEVELS


def parse(text, rounds, maps=LEVELS):
    out = []
    for line in text.splitlines():
        if "avm_trace: RESULT " not in line:
            continue
        fields = line.split("avm_trace: RESULT ")[-1].split()
        # A round can finish before the first (20 s) HUD sample.
        if fields[8] == "left" and fields[7] == "humanTrace":
            fields.insert(8,"")
        assert fields[5] == "first" and fields[14] == "damage", fields
        out.append(dict(arena=fields[0], round=int(fields[1]), side=fields[2],
                        winner=fields[3], seconds=float(fields[4]), first_infection=float(fields[6]),
                        trace=[int(x) for x in fields[8].split("/") if x],
                        humans=int(fields[10]), mutants=int(fields[11]),
                        cuts=int(fields[fields.index("cuts")+1]),
                        damage=int(fields[fields.index("damage")+1]),
                        turned=float(fields[fields.index("local")+1]),
                        kills=int(fields[fields.index("local")+2]),
                        deaths=int(fields[fields.index("local")+3]),
                        boxes=int(fields[fields.index("boxes")+1]),
                        ms=int(fields[fields.index("ms")+1]),
                        returns=int(fields[fields.index("remedies")+1]) if "remedies" in fields else 0))
        if "probe" in fields and fields[-1]!="-":
            out[-1]["stats"]=json.loads(fields[fields.index("probe")+1])
    if (len(out) != rounds*len(maps) or set(row["arena"] for row in out) != set(maps) or
        "avm_trace: FAIL" in text or "ERROR avm2" in text or
        not re.search(r"avm_trace: MATCHES .* errors 0 ms ",text)):
        raise ValueError("Invalid or incomplete run. Last lines:\n"+"\n".join(text.splitlines()[-5:]))
    return out

def summary(data,keys):
    groups = defaultdict(list)
    for r in data:
        groups[tuple(r[k] for k in keys)].append(r)
    for values,rows in sorted(groups.items()):
        n=len(rows)
        lengths=[r["seconds"] for r in rows]
        wins=sum(r["winner"]=="mutants" for r in rows)
        print(" ".join(f"{k}={v}" for k,v in zip(keys,values)),
              f"mutants {wins}/{n} ({100*wins/n:.1f}%)",
              f"mean {statistics.mean(lengths):.1f}s median {statistics.median(lengths):.1f}s",
              f"90s+ {sum(x>=90 for x in lengths)}",
              f"finale {sum(r['mode']==0 and r['seconds']>=135 for r in rows)}",
              f"cuts {statistics.mean(r['cuts'] for r in rows):.1f}",
              f"early {sum(x<20 for x in lengths)}", flush=True)

        if rows and all("stats" in r for r in rows):
            # Keep diagnosis useful with older captures. Only compare
            # counters present in every simulated round.
            common=set.intersection(*(set(r["stats"]) for r in rows))
            t={k:sum(r["stats"][k] for r in rows) for k in common}
            def pct(k,base="alive"):
                return f"{100*t[k]/max(1,t[base]):.1f}%"
            print("  first 120s, bots only",
                  f"lives {t['lives']/n:.1f} reached 7m {pct('approaches','lives')} 2m {pct('contacts','lives')}",
                  f"swipes {t['clawStarts']/n:.1f} hit {pct('clawHits','clawStarts')} shots {t['shots']/n:.1f}",
                  f"slowed {pct('slowed')} visible {pct('seen')} 2+ guns {pct('crossfire')}",
                  f"blocked {pct('stuck')} cures {t['doses']/n:.1f}",
                  f"5+ clustered {pct('crowds','guards')} on post {pct('ownsPost','guards')}", flush=True)
            if {"cover","jumps","investigating","stationary","blind","patrolling"} <= common:
                print("  movement",
                      f"cover {pct('cover')} jumps {t['jumps']/n:.1f}",
                      f"following clues {pct('investigating')} patrol {pct('patrolling')}",
                      f"still {pct('stationary')} occluded {pct('blind')}", flush=True)
            converted=sum(r["mutants"]-r["starters"]+r["returns"]+r["cuts"] for r in rows)
            print("  roster per round",
                  f"infections +{converted/n:.2f} cures -{statistics.mean(r['returns'] for r in rows):.2f}",
                  f"eliminations -{statistics.mean(r['cuts'] for r in rows):.2f}",
                  f"ending {statistics.mean(r['mutants'] for r in rows):.2f}", flush=True)

def main():
    args=argparse.ArgumentParser(description=__doc__)
    args.add_argument("movie", type=Path)
    args.add_argument("folder", type=Path)
    args.add_argument("--ruffle", default="ruffle")
    args.add_argument("--jobs", type=int, default=1)
    args.add_argument("--timeout", type=int, default=540)
    args.add_argument("--rounds", type=int, default=2)
    args.add_argument("--seeds", type=series, default=[32123,103691])
    args.add_argument("--hunter", type=series, default=[0,1,2])
    args.add_argument("--difficulty", type=series, default=[1])
    args.add_argument("--modes", type=series, default=[0,1])
    args.add_argument("--players", type=series, default=[16])
    args.add_argument("--first", type=series, default=[0])
    args.add_argument("--metrics", action="store_true")
    args.add_argument("--swipes", action="store_true", help="Log per-claw inputs and outcomes for local analysis")
    args.add_argument("--starters", type=series, default=[6])
    args.add_argument("--bonus", type=series, default=[25], help="Strength gain per new infection, 0..100")
    args.add_argument("--coordination", type=series, default=[0])
    args.add_argument("--squad", type=series, default=[2], help="Human squad sizes, from 1 to 4")
    args.add_argument("--no-serum", action="store_true")
    args.add_argument("--idle", action="store_true")
    args.add_argument("--lethal", action="store_true")
    args.add_argument("--report-only", action="store_true")
    args.add_argument("--group", default="hunter,mode")
    args.add_argument("--arena", help="Comma-separated map ids. Defaults to all packaged arenas")
    a=args.parse_args()
    maps = a.arena.split(",") if a.arena else LEVELS
    if len(set(maps))!=len(maps) or set(maps)-set(LEVELS):
        args.error("Select one or more unique arena ids from "+", ".join(LEVELS))
    if a.report_only:
        rows=[r for f in sorted(a.folder.glob("*.json")) for r in json.loads(f.read_text())]
        summary(rows,a.group.split(","))
        return
    movie=a.movie.resolve()
    key=hashlib.sha256(movie.read_bytes()).hexdigest()[:12]
    a.folder.mkdir(exist_ok=True,parents=True)
    cases=list(itertools.product(a.seeds,a.players,a.difficulty,a.first,a.modes,a.hunter,a.starters,a.coordination,a.squad,a.bonus))
    jobs=[]
    for case in cases:
        options=dict(zip(("seed","count","difficulty","first","mode","hunter","starters","coordination","squad","bonus"),case))
        if not 0<=options["bonus"]<=100:
            args.error("bonus must be 0..100")
        if not 1<=options["squad"]<=4:
            args.error("squad size must be 1..4")
        if a.arena:
            options["arena"]=a.arena
        options["rounds"]=a.rounds
        options["hz"]=60
        if a.metrics:
            options["metrics"]=1
        if a.swipes:
            options['swipes']=1
        if a.no_serum:
            options["serum"]=0
        if a.idle:
            options["idle"]=1
        if a.lethal:
            options["lethal"]=1
        jobs.append(options)
    def one(params):
        tag=key+"-"+"-".join(str(k[0])+str(v) for k,v in params.items())
        out=a.folder/(tag+".json")
        if out.exists():
            return json.loads(out.read_text())
        log=out.with_suffix(".log")
        command=[a.ruffle,"--no-gui","-g","gl","-v","0"]
        command+=["-P"+k+"="+str(v) for k,v in params.items()]
        command.append(str(movie))
        env={**os.environ,"RUST_LOG":"error,avm_trace=info","LP_NUM_THREADS":"1","RAYON_NUM_THREADS":"1"}
        with log.open("w") as target:
            proc=subprocess.run(command,stdout=target,stderr=subprocess.STDOUT,
                                env=env,timeout=a.timeout)
        if proc.returncode:
            raise RuntimeError(f"{tag} failed, see {log}")
        try:
            rows=parse(log.read_text(),a.rounds,maps)
        except (AssertionError,ValueError) as err:
            raise RuntimeError(f"{tag} failed, see {log}") from err
        for row in rows:
            row.update(params)
            row["build"]=key
            assert 15<=row["seconds"]<=180.02
            assert row["cuts"]<=params["count"]
            assert row["winner"] in ("mutants","humans")
            assert not (row["winner"]=="humans" and row["humans"]==0)
        temp=out.with_suffix(".tmp")
        temp.write_text(json.dumps(rows,separators=(",",":")))
        temp.replace(out)
        return rows

    all_rows=[]
    start=time.monotonic()
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        for i,res in enumerate(concurrent.futures.as_completed(pool.submit(one,p) for p in jobs)):
            data=res.result()
            all_rows.extend(data)
            print(f"{i+1}/{len(jobs)} ({time.monotonic()-start:.1f}s) seed {data[0]['seed']}", end=" ")
            summary(data,["count","difficulty","mode","hunter"])
    summary(all_rows,a.group.split(","))

if __name__=="__main__":
    main()
