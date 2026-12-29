#version 330
in vec3 normal_world;
in vec3 point;
in vec4 base;
in vec3 grain_uv;
uniform sampler2DArray finishes;
in vec4 emit;
in vec3 spec; // roughness, blink mask, surface pass
in vec4 projected;
uniform vec3 view_dir;
uniform vec3 eye;
uniform float perspective_on;
uniform vec3 key_dir;
uniform vec3 right_dir;
uniform sampler2DShadow shadow_map;
uniform float opacity;
uniform vec3 foot_l;
uniform vec3 foot_r;
uniform vec3 hips;
uniform vec4 burst;
uniform vec3 burst_rgb;
uniform float step_uv;
out vec4 rgba;

const vec3 warm=vec3(1.0,.806,.67);
const vec3 cool=vec3(.32,.715,1.);
const vec3 sun=vec3(1.,.863,.74);
const vec3 edge=vec3(.94,.48,.225);
const float PI=3.14159265;

float visibility(float nl){
    vec3 p=projected.xyz/projected.w*.5+.5;
    p.z-=.00016+.00047*(1.-nl);
    if(any(greaterThan(abs(p.xy-.5),vec2(.498)))) return 1.;
    vec2 e=vec2(.907,.313)*step_uv;
    float value=2.*texture(shadow_map,p);
    value+=texture(shadow_map,p+vec3(e,0.));
    value+=texture(shadow_map,p-vec3(e,0.));
    value+=texture(shadow_map,p+vec3(e.y,-e.x,0.));
    value+=texture(shadow_map,p-vec3(e.y,-e.x,0.));
    return value/6.;
}

float sat(float a){return clamp(a,0.,1.);}
float sq(float a){return a*a;}
float mask_fall(vec3 pin,float k){
    vec2 d=point.xz-pin.xz;
    return exp2(-dot(d,d)*k);
}
float fres(float a){float x=1.-a;return x*x*x*x*x;}
vec3 lobe(vec3 normal,vec3 view,vec3 L,float rough,vec3 f0,vec3 diffuse){
    vec3 h=normalize(L+view);
    float nv=max(.035,dot(normal,view));
    float nl=sat(dot(normal,L)),nh=sat(dot(normal,h)),hv=sat(dot(h,view));
    float a=sq(rough),a2=sq(a),q=sq(1.+rough)/8.;
    float dep=sq(nh)*(a2-1.)+1.;
    float d=a2/max(.00001,PI*dep*dep);
    float g=1./(4.*mix(nv,1.,q)*mix(nl,1.,q));
    vec3 reflectance=f0+(1.-f0)*fres(hv);
    return (diffuse*(1.-reflectance)/PI + min(3.5,d*g)*reflectance)*nl;
}
void main(){
    vec3 v=normalize(mix(view_dir,eye-point,perspective_on));
    vec3 n=normalize(normal_world);
    if(dot(n,v)<0.)n=-n;
    float nv=sat(dot(n,v)),nl=sat(dot(n,key_dir));
    float sh=visibility(nl);
    vec3 glow=burst_rgb*burst.a/(1.+46.*dot(burst.xyz-point,burst.xyz-point));
    if(spec.z<-.5){
        vec2 xy=point.xz;
        float distance=length(xy);
        float gloss=1.-smoothstep(0.,2.57,distance);
        vec3 ink=mix(vec3(.0068,.0104,.019),vec3(.047,.083,.133),gloss);
        float arc=abs(distance-.732);
        float pixels=max(.001,fwidth(distance));
        float line=1.-smoothstep(.0008,.0013+pixels,arc);
        float a=atan(xy.y,xy.x);
        float tick=1.-smoothstep(.0026,.0045+pixels,abs(fract(a*(24./PI)+.5)-.5));
        float around=tick*(1.-smoothstep(.009,.016+pixels,abs(distance-.705)));
        vec2 grid=abs(fract(xy*2.-.5)-.5)/max(fwidth(xy*2.),vec2(.0001));
        float net=1.-smoothstep(.0,1.,min(grid.x,grid.y));
        ink+=vec3(.072,.152,.18)*(line*.58+around*.9+net*.031*gloss);
        float contact=mask_fall(foot_l,33.)*exp(-6.*abs(foot_l.y-.095))
                      +mask_fall(foot_r,33.)*exp(-6.*abs(foot_r.y-.095));
        float ao=1.-sat(contact)*.64;
        ao*=1.-mask_fall(hips,3.71)*.53;
        ink*=mix(.77,1.,sh)*ao;
        ink+=.11*glow;
        rgba=vec4(mix(vec3(.0061,.009,.016),ink,1.-smoothstep(1.6,4.02,distance)),1.);
        return;
    }
    if(opacity<.999 && spec.y>.5){
        float r=fract(52.982*fract(dot(floor(gl_FragCoord.xy),vec2(.06711056,.00583715))));
        if(r>opacity)discard;
    }
    vec3 paint=base.rgb;
    if(grain_uv.z>.5){
        vec3 dye=texture(finishes,vec3(grain_uv.xy,grain_uv.z-1.)).rgb;
        paint*=mix(dye/12.92,pow((dye+.055)/1.055,vec3(2.4)),step(vec3(.04045),dye));
    }
    float metal=emit.w;
    float rough=clamp(spec.x,.328,.986);
    vec3 f0=mix(vec3(.039),paint,metal),albedo=paint*(1.-metal);
    vec3 r=reflect(-v,n);
    vec3 fill_dir=normalize(view_dir+right_dir*.78+vec3(0.,.41,0.));
    vec3 rim_dir=normalize(-view_dir+right_dir*1.27+vec3(0.,.78,0.));
    vec3 side_dir=normalize(-view_dir-right_dir*1.69+vec3(0.,.26,0.));
    vec3 env=mix(vec3(.158,.142,.142),vec3(.313,.442,.609),n.y*.5+.5);
    vec3 col=albedo*env*.542;
    col+=(f0+(.9-rough*.43-f0)*fres(nv))*mix(vec3(.16,.17,.21),vec3(.622,.82,1.07),sat(r.y*.617+.41))*(1.-rough*.74);
    col+=lobe(n,v,key_dir,rough,f0,albedo)*sun*4.21*(.117+.883*sh);
    col+=lobe(n,v,fill_dir,max(rough,.493),f0,albedo)*vec3(.519,.685,.93)*1.14;
    col+=lobe(n,v,rim_dir,max(rough,.44),f0,albedo)*cool*2.14;
    col+=lobe(n,v,side_dir,max(rough,.475),f0,albedo)*edge*1.53;
    float rim=pow(1.-nv,2.65);
    col+=(.316+.33*(1.-rough))*rim*(cool*sq(sat(dot(n,rim_dir)+.15))+.7*edge*sat(dot(n,side_dir)));
    col+=emit.rgb*1.06;
    col+=glow*(.061+paint*1.38)*(.6+.6*max(0.,dot(n,normalize(burst.xyz-point))));
    rgba=vec4(col,base.a);
}
