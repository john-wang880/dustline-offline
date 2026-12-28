#version 330
in vec2 uv;
uniform sampler2D image;
uniform sampler2D glare;
uniform float bloom;
uniform float exposure;
uniform sampler2D linear_depth;
uniform float span;
uniform int smoothing;
out vec4 finalOut;
float luminance(vec3 a){return dot(a,vec3(.299,.587,.114));}
vec3 mapColor(vec3 c){
    vec3 a=c*(2.51*c+.03);
    vec3 b=c*(2.43*c+.59)+.14;
    c=clamp(a/b,0.,1.);
    float avg=luminance(c);
    return sqrt(clamp(mix(vec3(avg),c,.95),0.,1.));
}
vec3 filterAA(vec2 uv,vec3 c){
    vec2 px=1./vec2(textureSize(image,0));
    vec3 n=texture(image,uv+px*vec2(0,1)).rgb;
    vec3 s=texture(image,uv-px*vec2(0,1)).rgb;
    vec3 e=texture(image,uv+px*vec2(1,0)).rgb;
    vec3 w=texture(image,uv-px*vec2(1,0)).rgb;
    float lo=min(min(luminance(n),luminance(s)),min(luminance(w),luminance(e)));
    float hi=max(max(luminance(n),luminance(s)),max(luminance(w),luminance(e)));
    if(hi-lo<max(.04,.18*hi))return c;
    vec2 dir=vec2(luminance(n-s),luminance(w-e));
    dir=normalize(dir+vec2(.00001))*px;
    vec3 q=(texture(image,uv-dir*.563).rgb+texture(image,uv+dir*.563).rgb)*.5;
    return mix(c,q,.58);
}
float sideAO(vec2 pos,float z){
    float delta=(z-texture(linear_depth,pos).r)*20.;
    return (1.-smoothstep(.024,.135,abs(delta)))*clamp((delta-.0033)*52.,-1.,1.);
}
float pairAO(vec2 dt,float z){
    return max(0.,sideAO(uv+dt,z)+sideAO(uv-dt,z));
}
float contactAO(){
    float z=texture(linear_depth,uv).r;
    if(z>.98 || span<=0.)return 1.;
    vec2 r=vec2(1./float(textureSize(linear_depth,0).x),1./float(textureSize(linear_depth,0).y));
    float u=clamp(2./span,.46,1.7);
    float a=pairAO(r*vec2(3.64,.736)*u,z)+pairAO(r*vec2(1.24,3.27)*u,z);
    a+=pairAO(r*vec2(-5.2,3.3)*u,z)+pairAO(r*vec2(-4.2,-5.1)*u,z);
    a+=.73*(pairAO(r*vec2(9.8,1.3)*u,z)+pairAO(r*vec2(-1.63,10.33)*u,z));
    return clamp(1.-a*.084,.41,1.);
}
void main(){
    vec3 source=texture(image,uv).rgb;
    if(smoothing==1)source=filterAA(uv,source);
    vec3 c=max(vec3(.0),source*contactAO()+bloom*texture(glare,uv).rgb);
    vec2 z=uv-.5;
    c*=exposure*(1.-.51*dot(z,z));
    vec3 tone=mapColor(c)+vec3(.015,.022,.031);
    float dither=fract(52.982*fract(dot(floor(gl_FragCoord.xy),vec2(.06711,.005837))));
    finalOut=vec4(tone+(dither-.5)/255.,1.);
}

