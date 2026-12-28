#version 330
in vec2 uv;
uniform sampler2D image;
uniform vec2 tap;
uniform int first;
out vec4 colorOut;
vec3 value(vec2 p){
    vec3 s=texture(image,p).rgb;
    float v=max(max(s.x,s.y),s.z);
    return first==1?s*max(v-.72,0.)/(v+.001):s;
}
void main(){
    if(first==1){
        vec2 step1=.5/vec2(textureSize(image,0));
        vec3 reduced=vec3(0.);
        for(int i=0;i<4;i++)for(int j=0;j<4;j++)
            reduced+=value(uv+vec2(float(i)*2.-3.,float(j)*2.-3.)*step1);
        colorOut=vec4(reduced/16.,1.);
        return;
    }
    vec3 c=value(uv)*.227027;
    c+=(value(uv+tap*1.384615)+value(uv-tap*1.384615))*.316216;
    c+=(value(uv+tap*3.230769)+value(uv-tap*3.230769))*.070270;
    colorOut=vec4(c,1.);
}

