"""Smoke test in an isolated Blender process with a real sidebar and local GL."""
from pathlib import Path
import sys, importlib, os, traceback, time
import bpy
from mathutils import Vector

opts=sys.argv[sys.argv.index("--")+1:]
path=Path(opts[0]).resolve()
folder=path/'Archive16'
out=Path(opts[1]).resolve()
out.mkdir(parents=True,exist_ok=True)
wait=0
bpy.context.preferences.view.show_splash=False

def area():
    return max((a for a in bpy.context.screen.areas if a.type=='VIEW_3D'),key=lambda a:a.width*a.height)

def set_pose(uid,variant,frame):
    p=bpy.context.window_manager.archive16
    p.query=uid
    p.results=False
    bpy.ops.archive16.choose(uid=uid,variant=variant)
    bpy.ops.archive16.append(uid=uid,variant=variant,new_scene=True)
    bpy.ops.archive16.preview(uid=uid,variant=variant,key="*",frame=frame)
    sc=bpy.context.scene
    obj=sc.camera
    a=area()
    v=a.spaces.active
    v.shading.type='SOLID'
    v.shading.color_type='MATERIAL'
    v.shading.show_cavity=True
    v.shading.cavity_type='BOTH'
    v.shading.show_specular_highlight=True
    v.overlay.show_overlays=False
    v.show_region_ui=True
    v.show_gizmo=False
    v.overlay.show_floor=False
    v.region_3d.view_perspective='ORTHO'
    if uid=="A002":
        v.region_3d.view_distance=1.96
        v.region_3d.view_rotation=Vector((1.0,.58,-.17)).to_track_quat('-Z','Y')
        v.region_3d.view_location=Vector((0,-0.08,0.99))
    else:
        v.region_3d.view_distance=2.64
        v.region_3d.view_rotation=Vector((.45,1.0,-.19)).to_track_quat('-Z','Y')
        v.region_3d.view_location=Vector((0,.16,1.0))
        p.alt=True
    a.tag_redraw()

def select_tab():
    a=area()
    ui=next(r for r in a.regions if r.type=='UI')
    print("NATIVE_REGION",ui.width,ui.height,flush=True)
    if hasattr(ui,'active_panel_category'):
        ui.active_panel_category='Archive 16'
    a.tag_redraw()

def capture(label):
    a=area()
    with bpy.context.temp_override(area=a):
        bpy.ops.wm.redraw_timer(type='DRAW_WIN_SWAP', iterations=2)
        status=bpy.ops.screen.screenshot(filepath=str(out/(label+'.png')))
        print("NATIVE_SCREEN",label,status,flush=True)

def drive():
    global wait
    try:
        if wait==0:
            print("START_UI",folder,flush=True)
            assert not bpy.data.filepath
            bpy.context.preferences.view.show_splash=False
            bpy.context.preferences.filepaths.save_version=0
            langs={item.identifier for item in bpy.types.PreferencesView.bl_rna.properties["language"].enum_items}
            for language in ('zh_HANS','zh_CN'):
                if language in langs:
                    bpy.context.preferences.view.language=language
                    bpy.context.preferences.view.use_translate_interface=True
                    break
            assert (path/'plugin/archive16/__init__.py').exists()
            sys.path.insert(0,str(path/'plugin'))
            plugin=importlib.import_module("archive16")
            plugin.register()
            p=bpy.context.window_manager.archive16
            p.folder=str(folder)
            bpy.ops.archive16.refresh()
            assert len(plugin.panel.inputs(p)[0].available)>0
            set_pose("A002","gear",84)
        elif wait==1:
            select_tab()
        elif wait==2:
            capture("gear")
            set_pose("V005","cast",513)
        elif wait==3:
            select_tab()
        elif wait==4:
            capture("cast")
            print("NATIVE_UI_OK",flush=True)
            bpy.ops.wm.quit_blender()
            return None
        wait+=1
        return 2.2 if wait%2 else 5.2
    except Exception:
        traceback.print_exc()
        bpy.ops.wm.quit_blender()
        return None
bpy.app.timers.register(drive,first_interval=1.5)
