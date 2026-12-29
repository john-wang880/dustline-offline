#version 330
layout (std140) uniform Skeleton { mat4 deformation[256]; };
uniform mat4 camera;
uniform mat4 light_space;
in vec3 position;
in vec3 normal;
in vec4 color;
in vec4 energy;
in vec4 weights;
in vec4 joint;
in vec3 props;
in vec3 grain;
out vec3 grain_uv;
out vec3 normal_world;
out vec3 point;
out vec4 base;
out vec4 emit;
out vec3 spec;
out vec4 projected;
void main(){
    vec4 p = vec4(position,1.);
    vec3 n = normal;
    if(props.z > -.5){
        mat4 tr = deformation[int(joint.x)]*weights.x;
        if(weights.y > 0.)tr+=deformation[int(joint.y)]*weights.y;
        if(weights.z > 0.)tr+=deformation[int(joint.z)]*weights.z;
        if(weights.w > 0.)tr+=deformation[int(joint.w)]*weights.w;
        p = tr*p;
        n = mat3(tr)*n;
    }
    point=p.xyz;
    normal_world=normalize(n);
    base=color;
    grain_uv=grain;
    emit=energy;
    spec=props;
    gl_Position=camera*p;
    projected=light_space*p;
}
