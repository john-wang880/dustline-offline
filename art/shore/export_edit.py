"""Export a hand-edited Shore Blender file to Dustline's geometry JSON."""
import json
from pathlib import Path
import bpy

def convert(v):
    # Blender Z up to Godot Y up
    return [round(v.x,6),round(v.z,6),round(-v.y,6)]

def color(mat):
    node=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    output=0
    for channel in node.inputs['Base Color'].default_value[:3]:
        output=(output<<8) + round(255*max(0.,min(1.,channel))**(1/2.2))
    return (output<<8) | int(mat.get('dustline_surface',1))

bpy.context.view_layer.update()
graph=bpy.context.evaluated_depsgraph_get()
triangles=[]
for ob in bpy.context.scene.objects:
    if ob.type!='MESH' or ob.hide_render:
        continue
    obj=ob.evaluated_get(graph)
    transform=obj.matrix_world
    reverse=transform.determinant()>=0.
    normals=transform.to_3x3().inverted().transposed()
    me=obj.to_mesh()
    me.calc_loop_triangles()
    colors=[color(m) for m in me.materials]
    for tri in me.loop_triangles:
        if tri.area<1e-10:
            continue
        indices=reversed(tri.vertices) if reverse else tri.vertices
        v=[convert(transform @ me.vertices[i].co) for i in indices]
        n=convert((normals @ tri.normal).normalized())
        triangles.append([colors[tri.material_index],n,*v])
    obj.to_mesh_clear()
assert triangles
Path('shore.json').write_text(json.dumps(triangles,separators=(',',':')))
print(len(triangles),'triangles from editable scene')
