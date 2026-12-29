shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

// The architecture is static and axis-aligned. Evaluate the spill of the
// strip lights analytically to keep the range usable on compatibility GPUs.
uniform bool lamp;
varying vec3 world;
varying vec3 axis;

void vertex() {
    world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    axis=NORMAL;
}

float noise2(vec2 cell) {
    vec3 p=fract(vec3(cell.xyx)*0.1031);
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}

void fragment() {
    vec3 p=world;
    vec3 n=abs(axis);
    float wall=min(5.6-abs(p.x),min(21.8-p.z,p.z+4.2));
    float zone=abs(p.x);
    float light=abs(mod(p.z+4.2,2.6)-1.3);
    float strip=abs(zone-1.9);
    float seam=abs(p.y-3.88);
    vec2 uv=(n.y>0.8) ? p.xz : vec2(p.x+p.z,p.y);
    vec3 base=COLOR.rgb;
    if (!lamp) {
        float grain=noise2(floor(uv*241.0))-0.5;
        float flags=noise2(floor(uv*9.0))-0.5;
        base*=1.0+grain*0.08+flags*0.025;
        vec3 cool=vec3(0.35,0.88,1.0);
        vec3 gold=vec3(1.0,0.72,0.43);
        if (axis.y>0.8 && p.y<0.1) {
            float stripe=exp(-abs(zone-2.52)*13.0);
            float pool=1.0/(1.0+dot(p.xz,p.xz)*0.16);
            float edge=smoothstep(-0.3,1.25,wall);
            float lane=1.0-smoothstep(2.14,2.25,zone);
            base*=vec3(0.64,0.74,0.86)*(0.72+0.48*lane+0.53*pool);
            base+=cool*(0.19*stripe+0.04*exp(-abs(zone-2.52)*2.5));
            base+=vec3(0.18,0.23,0.25)*exp(-abs(zone-4.36)*2.2-light*light*1.3);
            base+=gold*pool*0.048;
            base*=0.37+0.63*edge;
            base*=0.76+0.24*exp(-light*light);
        } else {
            float ao=smoothstep(0.0,1.65,p.y);
            float beam=1.0-smoothstep(3.69,4.55,p.y);
            float corner=1.0-smoothstep(4.28,5.74,zone);
            base*=0.35+0.30*ao+0.25*corner;
            if (n.z>0.8 && p.z<-3.5) {
                base*=0.71+0.29*beam;
                float vertical=exp(-strip*4.2)*smoothstep(0.5,1.4,p.y)*beam;
                base+=cool*vertical*0.17;
                base+=vec3(0.24,0.29,0.3)*exp(-abs(p.y-4.14)*2.1)*(1.0-smoothstep(1.12,2.19,zone));
                base+=gold*exp(-abs(zone-3.0)*1.5-abs(p.y-2.9))*0.043;
            } else if (zone>4.8) {
                base*=0.86+0.17*cos(light*2.2);
                base+=cool*0.26*exp(-seam*2.21);
                base+=cool*0.14*exp(-abs(p.y-0.27)*3.0);
            }
            base*=0.82+0.23*axis.y-0.12*axis.x+0.09*axis.z;
        }
    } else {
        base*=1.12;
    }
    ALBEDO=OUTPUT_IS_SRGB ? base : pow(max(base,vec3(0.0)),vec3(2.2));
}
