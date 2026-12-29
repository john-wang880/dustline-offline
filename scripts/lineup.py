"""Render finished cast scenes in Cycles with cameras fitted to evaluated poses."""
from pathlib import Path
import bpy,sys,time,argparse,os,hashlib,json
sys.path.insert(0,str(Path(__file__).resolve().parent))
from cast.roster import ROLES
from cast.strain import STRAINS
from cast.portrait import focus,render
from equip import sha
ROOT=Path(__file__).resolve().parents[1]
# Frames are selected by action + normalised phase, never by character index.
POSES={
 'V001':('guard',.35,-.51), 'V002':('howl',.52,.29),
 'V003':('guard',.23,.41), 'V004':('guard',.47,.23),
 'V005':('guard',.32,-.34), 'V006':('guard',.41,-.26),
 'V007':('guard',.39,.47), 'V008':('guard',.36,-.43)}
ACTS={
 'V001':('whirl',.499,-.87), 'V002':('howl',.612,.938),
 'V003':('snare',.728,.96), 'V004':('fade',.373,.616),
 'V005':('block',.537,-.775), 'V006':('gate',.511,.21),
 'V007':('ward',.41,.064), 'V008':('beam',.538,-1.3)}
EXTRAS={
 'S001':('V001','serum',.523,-.511),'S002':('V005','shell',.557,.44),
 'S003':('V008','evolve',.54,-.73),'S004':('V008','switch',.54,-.815),
 'S005':('V007','heavy',.519,-.794),'S006':('V004','fade',.57,-.535),
 'S007':('V002','run',.17,-.54),'S008':('V003','light',.467,.81)}
def haze(s):
    s.use_nodes=True
    tree=s.node_tree;tree.nodes.clear()
    rl=tree.nodes.new('CompositorNodeRLayers')
    gl=tree.nodes.new('CompositorNodeGlare')
    gl.glare_type='FOG_GLOW';gl.quality='HIGH';gl.threshold=.842;gl.size=7;gl.mix=-.47
    out=tree.nodes.new('CompositorNodeComposite')
    tree.links.new(rl.outputs[0],gl.inputs[0]);tree.links.new(gl.outputs[0],out.inputs[0])
def shot(code,phase):
    if code in ROLES:
        role=ROLES[code]
        return 'equipped',role.prop,'aim',.63,{'A125':-.51,'C035':-.23,'C002':.32,'E010':-.61}.get(role.prop,-.725)
    if code in EXTRAS:return 'cast',*EXTRAS[code]
    return 'cast',code,*(ACTS if phase=='powers' else POSES)[code]
def make(code,phase,args,job):
    started=time.monotonic()
    src,uid,key,t,x=shot(code,phase)
    portrait=phase in ('people','mutants')
    source=ROOT/src/(uid+'.blend')
    if args.edition:
        assert uid.startswith('V') and src=='cast'
        source=args.edition.resolve()/src/(uid+'.blend')
        if phase=='mutants':
            x={'V001':.21,'V002':-.28,'V003':.33,'V004':.31,'V005':-.46,
               'V006':.16,'V007':.055,'V008':.35}[uid]
        if phase=='powers' and uid=='V007':x=.41
        if code=='S002':key,t,x='block',.734,-.778
    note=args.out/(code+'.json');png=args.out/(code+'.png')
    label=sha(source)
    if args.resume and note.exists() and png.exists():
        saved=json.loads(note.read_text())
        if (saved['scene']==label and saved['png']==sha(png) and saved['width']==args.width
              and saved['samples']==args.samples and abs(saved['phase']-t)<.0001
              and saved['key']==key and saved['eye'][0]==x):return
    bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False)
    sc=bpy.context.scene
    b=next(part for part in json.loads(sc['段落']) if part['key']==key)
    f=b['start']+round((b['end']-b['start'])*t)
    sc.frame_set(f)
    bpy.context.view_layer.update()
    if code in ROLES:
        assert any(g.name.startswith('01 · '+code) for g in sc.collection.children)
    if not portrait:haze(sc)
    # Transparent body surfaces disappear through successive alpha events.
    sc.cycles.transparent_max_bounces=24 if uid=='V004' and key=='fade' else 9
    sc.render.resolution_x=args.width
    sc.render.resolution_y=round(args.width*(1.25 if portrait else .75)/2)*2
    meshes=[]
    for group in list(sc.collection.children):
        if portrait and src=='cast' and group.name.startswith('02'):
            group.hide_render=True
            continue
        if group.name[:2] in ('01','02') or (group.name[:2]=='03' and src=='equipped'):
            meshes+=[ob for ob in group.all_objects if ob.type=='MESH' and not ob.hide_render
                     and min(ob.matrix_world.to_scale())>.000015]
    eye=(x,-1,.135 if portrait else .515 if key=='ward' else .218)
    cam=sc.camera
    center=focus(sc,meshes,cam,eye,pad=1.14 if portrait else 1.137)
    print('LINEUP',code,job,uid,key,f,len(meshes),round(cam.data.ortho_scale,4),flush=True)
    temp=png.with_name('.'+png.name)
    render(sc,temp,None,args.samples,True,args.threads)
    os.replace(temp,png)
    record=dict(id=code,source=source.relative_to(ROOT).as_posix(),key=key,phase=t,frame=f,
        eye=eye,meshes=len(meshes),width=args.width,height=sc.render.resolution_y,
        samples=args.samples,scene=label,png=sha(png))
    note.write_text(json.dumps(record,ensure_ascii=False))
    print('PORTRAIT_OK',code,png.name,record['png'],round(time.monotonic()-started,2),flush=True)
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    variants={'mutants':POSES,'people':ROLES,'powers':ACTS,'extra':EXTRAS}
    ap.add_argument('group',choices=variants)
    ap.add_argument('--out',required=True,type=Path)
    ap.add_argument('--width',type=int,default=1024)
    ap.add_argument('--samples',type=int,default=12)
    ap.add_argument('--threads',type=int,default=2)
    ap.add_argument('--only',default='')
    ap.add_argument('--edition',type=Path,help='Use an optional alternate set of cast scenes')
    ap.add_argument('--resume',action='store_true')
    a=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    a.out=a.out.resolve();a.out.mkdir(parents=True,exist_ok=True)
    group=variants[a.group]
    ids=a.only.split(',') if a.only else list(group)
    for j,code in enumerate(ids):
        assert code in group
        make(code,a.group,a,str(j+1)+'/'+str(len(ids)))
if __name__=='__main__':main()

