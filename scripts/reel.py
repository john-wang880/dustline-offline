"""Chaptered silent screening reels from the actual per-item H.264 movies.

The left column and reference marks use libass. No time-stretching, pose
interpolation or frame generation is performed while assembling a reel.
"""
from pathlib import Path
import sys,argparse,tempfile,subprocess,json,os,math,re
from ledger import ROOT,read_rows,table,CHAPTERS
from cast.roster import ROLES
from cast.strain import STRAINS
from profiles import get
ITEMS={r['id']:r for r in read_rows()}
FX={r['编号']:r['特效名称'] for r in table('fx.csv')}
BASE={r['编号']:r for r in table('gameplay.csv')}
PROPS={r['道具编号']:r for r in table('equipped.csv')}
ROWS={r['id']:r for r in table('performances.csv')}
PROFILES=get()['strains']
SKILL_NOTES=[
    ('低生命时加速','暴走约 6 秒'),('以自身为中心','8 米内减速 6 秒'),
    ('普通目标','主副武器封锁 6 秒'),('短暂隐身','不透明度降至 5%'),
    ('正面减伤','消耗能量维持'),('定向传送','自身和队友恢复生命'),
    ('护盾减伤并加速','末段 45 秒可进化'),('双束射线','墙体可以阻挡')]
PICKS='A002 A069 A117 A113 A120 A097 B036 A125 C002 C035 D010 D016'.split()
DEMO='A002 A069 A113 A120 A097 A117 B036 C025 C035 C038 D010 A125'.split()
def cmd(args,**opts):return subprocess.run(list(map(str,args)),check=True,**opts)
def at(frame):
    # Round event boundaries to the preceding centisecond, so frame zero
    # and very short named takes do not pick up labels from a previous item.
    t=math.floor(frame*100/24)
    return f'{t//360000}:{t//6000%60:02}:{t//100%60:02}.{t%100:02}'
def clean(s):return re.sub(r'[\\{}]','',str(s)).replace('\n',' ')
class Labels:
    def __init__(self):
        self.lines=['[Script Info]','ScriptType: v4.00+','PlayResX: 1280','PlayResY: 720',
          'ScaledBorderAndShadow: yes','WrapStyle: 2','YCbCr Matrix: TV.709','','[V4+ Styles]',
          'Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding']
        for name,font,bold in [('s','Noto Sans CJK SC',0),('b','Noto Sans CJK SC',-1),('m','DejaVu Sans Mono',-1)]:
            self.lines.append('Style: %s,%s,32,&H00F6F6F6,&H00FFFFFF,&H00000000,&H00000000,%s,0,0,0,100,100,0,0,1,0,0,7,0,0,0,1'%(name,font,bold))
        self.lines+=['','[Events]','Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text']
    def caption(self,a,b,x,y,body,size=28,style='s',color='E8F1F4',width=0):
        text=clean(body);bgr=color[4:6]+color[2:4]+color[0:2]
        if width:
            estimate=sum(.53 if ord(k)<128 else .84 for k in text)
            size=min(size,int(width/max(1,estimate)))
        self.lines.append('Dialogue: 0,%s,%s,%s,,0,0,0,,{\\an7\\pos(%d,%d)\\c&H%s&\\fs%d}%s'%(
            at(a),at(b),style,x,y,bgr,size,text))
    def add(self,a,b,idx,n,code,mode,clip):
        t=self.caption
        isfx=mode in ('fx','weapons')
        mutant=code in PROFILES;person=code in ROLES
        gold='FFCB85';teal='75E7D0';muted='A6BFCE'
        ink=gold if code in ('V007','V008') else teal
        series='ULTIMATE' if mutant else 'EFFECTS' if isfx else 'MOTION'
        if mutant:
            p=PROFILES[code];name=p['term']
            line='本版代号   '+p['alias']
            details=SKILL_NOTES[int(code[-1])-1] if mode=='skills' else ('独立角色动作','含完整技能施放')
        elif person:
            name=ROLES[code].name;line='角色索引   '+ROLES[code].ref
            details=('角色独立动作','步态与姿势切换')
        else:
            p=ITEMS[code];name=p['name'];line=p['group']
            if isfx:
                details=('原创武器光效','峰值帧   017')
                if code in BASE:
                    r=BASE[code];q=r['弹匣']
                    if q and q!='0':details=('弹量   '+q+' / '+r['备弹'],'装填   '+r['换弹方式'])
                    if code.startswith('D'):details=('投掷道具','用后耗尽')
                    if code=='C032':details=('持续锯击','停用回充')
            else:
                row=PROPS[code];details=(row['角色编号']+'   '+row['本版代号'],'持械动作展示')
        t(a,b,32,40,'ARCHIVE   /   16',23,'m',teal)
        t(a,b,32,77,series+'    '+f'{idx:02d} / {n:02d}',19,'m',muted)
        t(a,b,30,151,code,35,'m',ink)
        t(a,b,28,204,name,59 if mutant else 48,'b',width=264)
        t(a,b,31,270,line,28,'s',muted,width=255)
        t(a,b,31,350,'技能片段' if mode=='skills' else '特效' if isfx else '当前动作',23,'b',ink)
        if mode=='skills':
            t(a,b,30,382,PROFILES[code]['caption'],43,'b',width=258)
        elif isfx:
            t(a,b,30,382,FX[code],40,'b',width=258)
        else:
            for part in clip['segments']:
                start=a+part['start']-1;end=a+part['end']
                t(start,end,30,382,part['title'],40,'b',width=258)
        for j,line in enumerate(details):t(a,b,31,473+38*j,line,28,'s',muted,width=256)
        first=clip['first']
        t(a,b,32,598,'F %03d  –  %03d'%(first,first+b-a-1),24,'m',ink)
        t(a,b,32,649,'24 FPS    /    2016',18,'m',muted)
        # Tick marks make position readable when scrubbing a long compilation.
        t(a,b,340,17,'BLENDER   /   FX' if isfx else 'GLB   /   MOTION',16,'m','7D939F')
        return f'{code} {name}'
def run(args):
    mode=args.mode
    arm_entries={}
    take_table=table('segments.csv')
    if args.arms:
        from arm_updates import reports,segments as revised_segments,arm_rows,equipped
        if mode not in ['fx','weapons','equipped','demo']:
            raise ValueError('Choose a weapon or equipped reel for --arms')
        args.arms=args.arms.resolve(strict=True)
        arm_entries=reports(args.arms)
        take_table=revised_segments(arm_entries)
        ROWS.update({r['id']:r for r in arm_rows(args.arms,arm_entries)})
        PROPS.update({r['道具编号']:r for r in equipped(args.arms,arm_entries)})
        FX.update({uid:r['fx']['work'] for uid,r in arm_entries.items()})
    modeids={'skills':list(PROFILES),'mutants':list(PROFILES),'people':list(ROLES),'demo':DEMO,
       'equipped':sorted(PROPS),'fx':PICKS,
       'weapons':sorted(ITEMS,key=lambda k:(CHAPTERS.index(ITEMS[k]['group']),k))}
    ids=args.only.split(',') if args.only else (list(arm_entries) or modeids[mode])
    assert ids and len(set(ids))==len(ids)
    if args.arms:assert set(ids).issubset(arm_entries)
    overlays=Labels();entries=[];atframe=0;args.out.parent.mkdir(parents=True,exist_ok=True)
    segments={}
    for part in take_table:
        segments.setdefault(part['编号'],[]).append({'title':part['动作名称'],'start':int(part['起始帧']),'end':int(part['结束帧'])})
    chapters=[';FFMETADATA1','title=Archive 16 / '+mode]
    parts=[]
    for j,uid in enumerate(ids):
        source=(args.source/(uid+'.mp4')).resolve()
        assert source.is_file() and "'" not in str(source),source
        if mode in ('fx','weapons'):clip={'first':1,'frames':48}
        elif mode=='skills':
            r=next(d for d in table('segments.csv') if d['编号']==uid and d['GLB动作名']==PROFILES[uid]['ability'])
            clip={'first':int(r['起始帧']),'frames':int(r['帧数'])}
        else:clip={'first':1,'frames':int(ROWS[uid]['frames']),'segments':segments[uid]}
        entries.append("file '"+str(source)+"'")
        nextframe=atframe+clip['frames']
        name=overlays.add(atframe,nextframe,j+1,len(ids),uid,mode,clip)
        chapters+=['[CHAPTER]','TIMEBASE=1/24','START='+str(atframe),'END='+str(nextframe),'title='+name]
        parts.append([uid,name,atframe,nextframe,clip['frames']])
        atframe=nextframe
    with tempfile.TemporaryDirectory(dir=args.out.parent) as folder:
        temp=Path(folder).resolve()
        (temp/'captions.ass').write_text('\n'.join(overlays.lines)+'\n',encoding='utf-8-sig')
        (temp/'feed.txt').write_text('\n'.join(entries)+'\n')
        (temp/'index.txt').write_text('\n'.join(chapters)+'\n')
        base="settb=expr=1/24,setpts=N,"
        if mode in ('weapons','fx'):base+='scale=960:540:flags=lanczos,'
        filters=(base+'pad=1280:720:320:(oh-ih)/2:color=0x0C141F,'
            'drawbox=x=0:y=0:w=320:h=720:c=0x13202D:t=fill,'
            'drawbox=x=31:y=113:w=249:h=1:c=0x364A5A:t=fill,'
            'drawbox=x=31:y=326:w=249:h=1:c=0x364A5A:t=fill,'
            'drawbox=x=31:y=570:w=249:h=1:c=0x364A5A:t=fill,'
            'drawbox=x=0:y=153:w=5:h=95:c=0x71D9C6:t=fill,'
            'ass=filename=captions.ass')
        cmd(['ffmpeg','-hide_banner','-v','error','-nostdin','-threads','1','-f','concat','-safe','0','-i','feed.txt',
             '-f','ffmetadata','-i','index.txt','-map','0:v:0','-map_metadata','1','-map_chapters','1',
             '-an','-vf',filters,'-filter_threads','1','-c:v','libx264','-threads','2','-crf','15','-preset','fast',
             '-pix_fmt','yuv420p','-g','24','-r','24','-fps_mode','cfr','-movflags','+faststart','reel.mp4'],cwd=temp)
        doc=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-show_chapters','-of','json','reel.mp4'],cwd=temp))
        assert len(doc['chapters'])==len(ids) and all(s['codec_type']!='audio' for s in doc['streams'])
        main,=[s for s in doc['streams'] if s['codec_type']=='video']
        assert int(main['nb_frames'])==atframe and main['avg_frame_rate']=='24/1',(main['nb_frames'],atframe)
        for section,(_,title,f,g,_) in zip(doc['chapters'],parts):
            assert section['tags']['title']==title
            assert abs(float(section['start_time'])-f/24)<.003 and abs(float(section['end_time'])-g/24)<.003
        os.replace(temp/'reel.mp4',args.out)
    print('REEL_OK',mode,len(ids),atframe,'frames',round(atframe/24,2),'s',args.out.stat().st_size,'bytes',flush=True)
if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('mode',choices=['skills','mutants','people','demo','equipped','fx','weapons'])
    ap.add_argument('--source',type=Path,required=True)
    ap.add_argument('--out',type=Path,required=True);ap.add_argument('--only',default='')
    ap.add_argument('--arms',type=Path)
    run(ap.parse_args())
