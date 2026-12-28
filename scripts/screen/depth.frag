#version 330
in vec4 emit;
in vec4 base;
in vec3 spec;
uniform float opacity;
void main(){
    if(base.a<.8||max(emit.x,max(emit.y,emit.z))>.42|| (opacity<.25 && spec.y>.5))discard;
}

