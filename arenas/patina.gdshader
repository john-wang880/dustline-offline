shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D pattern : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 gain=vec3(1.);
uniform float lit=0.0;
uniform float rough=0.92;
uniform bool granite=false;
uniform bool iron=false;
uniform bool pavement=false;
uniform bool weather=false;
varying vec3 metres;

void vertex() {
	metres=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// Reuse the existing tiled finish for a little fine relief. Screen
// derivatives follow the real tangents, even on the cut arch stones.
vec3 relief(vec3 n,vec3 v,float height) {
	vec3 i=dFdx(v);
	vec3 j=dFdy(v);
	vec3 a=cross(j,n);
	vec3 b=cross(n,i);
	float det=dot(i,a);
	vec3 slope=(dFdx(height)*a+dFdy(height)*b)*sign(det)/max(abs(det),1e-8);
	return normalize(n-slope*inversesqrt(1.+21.*dot(slope,slope)));
}

void fragment() {
	vec3 surface=texture(pattern,UV).rgb;
	if (granite) {
		vec3 fine=texture(pattern,UV*3.78+vec2(.134,.741)).rgb;
		surface=mix(surface,fine,.23);
		if (weather) {
			float value=dot(surface,vec3(.541,.356,.103));
			vec3 cold=vec3(.777,.825,.885);
			surface=cold*max(.125,(value-.41)*1.88+.512);
		}
	}
	if (pavement || iron) {
		float luminance=dot(surface,vec3(.299,.587,.114));
		float amount=pavement?.58:.28;
		surface=mix(surface,vec3(luminance),amount);
	}
	if (pavement) {
		// Large, offset stains break up the repeated paving stones.
		float grit=texture(pattern,UV.yx*.268+vec2(.144,.743)).g;
		float sand=texture(pattern,UV*1.887+vec2(.02,.328)).b;
		surface*=clamp(.859+grit*.211+sand*.079,.85,1.076);
		if (weather) {
			float rail=1.-smoothstep(.88,1.417+.461*sand,abs(metres.x-.074));
			float oil=1.-smoothstep(.119,.411,abs(abs(metres.x-.074)-.66));
			surface*=mix(vec3(1.),vec3(.796,.691,.624),rail);
			surface*=1.-oil*(.18+.32*grit);
		} else {
			surface*=mix(vec3(1.031,1.,.985),vec3(.954,.945,.936),smoothstep(.523,.852,grit));
		}
	}
	float grain=dot(surface,vec3(.279,.592,.129));
	float depth=granite?.037:(pavement?.019:(iron?.009:.008));
	NORMAL=relief(NORMAL,VERTEX,grain*depth);
	vec3 undercoat=surface*gain*COLOR.rgb;
	ALBEDO=undercoat;
	ROUGHNESS=clamp(rough+(grain-.45)*.087,.49,1.);
	SPECULAR=.21;
	vec3 source=vec3(1.,.636,.326)*UV2.x+vec3(.361,.718,1.)*UV2.y;
	EMISSION=source*(.12+clamp(undercoat,vec3(0),vec3(.93))*.81)*lit;
}
