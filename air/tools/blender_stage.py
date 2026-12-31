"""Prepare editable scenery for the two Stage3D-specific arenas.

Call from the air folder with Python, a directory made by make.py --blends
and a different output directory. Blender then packs the panorama, sets a
linear rotation keys on each real pivot and reopens the result.
"""
import os
from pathlib import Path
import sys

SITES = {'astrolabe': ('Orrery', 2, .119), 'aurora': ('Fan', 1, 1.18)}


def verify(scene, site):
    import bpy
    name, axis, rate = SITES[site]
    part = scene.objects[name]
    scene.frame_set(1)
    assert abs(part.rotation_euler[axis]) < .00001
    scene.frame_set(121)
    assert abs(part.rotation_euler[axis]-4*rate) < .0001
    scene.frame_set(1)
    images = [im for im in bpy.data.images if im.source == 'FILE']
    assert images and all(im.packed_file and im.filepath.startswith('//') for im in images)
    assert not bpy.data.libraries and not bpy.data.texts
    cameras = [item.name for item in scene.objects if item.type == 'CAMERA']
    assert scene.camera and len(cameras) >= 3
    n = sum(len(item.data.polygons) for item in scene.objects if item.type == 'MESH')
    print('CHECK', site, 'faces', n, 'packed images', len(images), 'cameras', cameras, flush=True)


def edit(scene, site, panorama, dest):
    import bpy
    tree = scene.world.node_tree
    shader = next(n for n in tree.nodes if n.type == 'BACKGROUND' and n.inputs[0].is_linked)
    image = bpy.data.images.load(panorama)
    tex = tree.nodes.new('ShaderNodeTexEnvironment')
    tex.location = (-750, -765)
    tex.image = image
    tex.label = 'Stage3D  /  ' + site
    tree.links.new(tex.outputs[0], shader.inputs[0])
    shader.inputs[1].default_value = .71 if site == 'aurora' else .95
    scene.render.fps = 30
    scene.frame_end = 360
    name, axis, rate = SITES[site]
    part = scene.objects[name]
    part.rotation_mode = 'XYZ'
    for frame in (1, 361):
        part.rotation_euler[axis] = (frame-1)*rate/30
        part.keyframe_insert('rotation_euler', index=axis, frame=frame)
    curve = part.animation_data.action.fcurves[0]
    curve.extrapolation = 'LINEAR'
    for key in curve.keyframe_points:
        key.interpolation = 'LINEAR'
    # Keep every packed texture independent of the build machine's paths.
    for im in bpy.data.images:
        if im.source != 'FILE':
            continue
        if not im.packed_file:
            im.pack()
        target = '//textures/' + Path(im.filepath).name
        im.filepath_raw = target
        for file in im.packed_files:
            file.filepath = target
    for screen in bpy.data.screens:
        for area in screen.areas:
            for space in area.spaces:
                if space.type == 'FILE_BROWSER' and space.params:
                    # Do not preserve the workstation's last visited folder.
                    space.params.directory = b'/' * 96
                    space.params.directory = b'//'
    scene.render.filepath = '//frames/' + site + '-'
    verify(scene, site)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=dest, relative_remap=False, compress=True)


def build():
    import argparse
    import subprocess
    import tempfile
    import numpy as np
    from levels import atmosphere
    from level_light import Sun
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('maps', choices=SITES, nargs='+')
    parser.add_argument('--blender', default='blender')
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error('Supply a separate folder for the enhanced scenes')
    args.output.mkdir(exist_ok=True, parents=True)
    env = dict(os.environ)
    env.pop('PYTHONPATH', None)
    for site in args.maps:
        filename = 'Dustline-'+site+'.blend'
        dest = args.output.resolve() / filename
        src = args.source.resolve() / filename
        if src.resolve() == dest.resolve() or dest.exists():
            raise FileExistsError(dest)
        with tempfile.TemporaryDirectory() as folder:
            image = Path(folder) / (site+'-sky.png')
            sun = Sun.direction(site)
            atmosphere(site, sun/np.linalg.norm(sun), 896).save(image)
            for blend, action in [(src, [image, dest]), (dest, [])]:
                cmd = [args.blender, '--background', '--factory-startup', '--disable-autoexec',
                       blend, '-t', '2', '--python-exit-code', '1', '--python',
                       Path(__file__).resolve(), '--', site] + action
                subprocess.run(cmd, check=True, env=env)


if __name__ == '__main__':
    if '--' in sys.argv and 'bpy' in sys.modules:
        import bpy
        args = sys.argv[sys.argv.index('--')+1:]
        if len(args) > 1:
            edit(bpy.context.scene, *args)
        else:
            verify(bpy.context.scene, *args)
    else:
        build()
