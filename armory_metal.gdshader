shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float booth = 0.;
uniform bool resupply = false;
uniform float gilded = 0.;
uniform float pulse = .22;
uniform vec3 tint = vec3(1.,.6,.25);
varying vec3 local;
varying vec3 facet;
varying vec4 paint;

void vertex() {
	local = VERTEX;
	facet = NORMAL;
	paint = COLOR;
}

float band(float x, float span) {
	return 1.-smoothstep(0.,span,abs(x));
}

void fragment() {
	vec3 n=normalize(NORMAL);
	if (!FRONT_FACING) { n=-n; }
	vec3 v=normalize(mix(VIEW,vec3(0.,0.,1.),booth));
	vec3 r=reflect(-v,n);
	vec3 base=paint.rgb;
	float metal=paint.a;
	float rough=clamp(UV.x,.07,1.);
	float emissive=UV.y;
	if(resupply){
		float mark=smoothstep(.17,.46,base.r-base.b)*smoothstep(.41,.72,base.r);
		base=mix(base,vec3(.086,.94,.663),mark);
		emissive+=mark*.51;
	}
	float gold=gilded*smoothstep(.19,.41,base.r-base.b)*smoothstep(.42,.72,base.r);
	metal=mix(metal,.92,gold);
	rough=mix(rough,.19,gold);
	vec3 light=normalize(vec3(-.55,.81,.37));
	float face=clamp(.54+.46*dot(n,light),.0,1.);
	float bounce=max(0.,dot(n,normalize(vec3(.51,-.63,.35))));
	float rim=pow(1.-abs(dot(n,v)),3.5);
	float aperture=clamp(.49+.47*r.y,0.,1.);
	vec3 edge=mix(vec3(1.,.64,.33),vec3(.82,.92,1.),aperture);
	// Reflected sky, a distant warm horizon, and two long studio softboxes.
	float strip=band(r.y+.18,.024+.09*rough)*.36;
	strip+=band(dot(r,vec3(-.72,.69,.11))-.45,.082+.21*rough)*.48;
	strip+=band(dot(r,vec3(.7,.19,.6))+.18,.03+.15*rough)*.24;
	float arc=pow(max(dot(r,light),0.),13.+84.*(1.-rough));
	float sky=.14+.29*aperture+strip*(1.-rough*.5)+arc*.78;
	vec3 lit=base*(.56+.59*face+booth*.06)+bounce*base*vec3(.13,.08,.05);
	vec3 reflection=mix(edge,base*vec3(1.3,1.16,1.)+vec3(.12),metal);
	lit+=sky*(reflection*(.07+.68*metal)+vec3(.018))*(.86-.47*rough);
	lit+=vec3(.78,.91,1.)*rim*(.103+.225*metal);
	lit+=base*emissive*(.31+pulse*(.57+.44*sin(TIME*4.7+local.x*14.)));
	// A narrow travelling glint follows the actual golden lacquer only.
	float sweep=band(dot(local,vec3(.95,-.36,.27))+1.-mod(TIME*1.53,5.2),.081);
	float sharp=band(dot(local,vec3(.95,-.36,.27))+1.-mod(TIME*1.53,5.2),.014);
	// Gold needs a dark reflected field between the horizon and the long
	// light sources. Saturating yellow on every plane obscures engraving.
	float horizon=r.y + .069*sin(19.*local.x+4.*local.z) + .054*r.z;
	float dark=band(horizon+.085,.235)*.39+band(horizon-.47,.144)*.24;
	float satin=.51 + face*.32 + aperture*.16 - dark;
	vec3 alloy=vec3(1.,.628,.166)*satin+base*vec3(.136,.087,.061);
	alloy+=vec3(1.,.802,.457)*(strip*.88+arc*.89+band(horizon-.156,.057)*.37);
	alloy+=vec3(.99,.924,.619)*(.124*rim+sharp*.84+sweep*.29);
	alloy+=vec3(.716,.54,.21)*emissive*.77;
	lit=mix(lit,alloy,gold);
	lit+=tint*emissive*pulse*.19;
	lit+=vec3(.025,.037,.055)*(.5+.5*facet.y);
	// Preserve embossed panel boundaries on bright finishes.
	lit=mix(lit,vec3(.83)+.17*(1.-exp((.83-lit)*3.2)),step(vec3(.83),lit));
	ALBEDO=clamp(lit,vec3(.0),vec3(1.));
}
