shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://surfaces/detail.gdshaderinc"
uniform float booth = 0.;
uniform bool resupply = false;
uniform float gilded = 0.;
uniform float pulse = .22;
uniform vec3 tint = vec3(1.,.6,.25);
varying vec3 local;
varying vec3 facet;
varying vec4 paint;
varying flat vec2 finish;

void vertex() {
	local = VERTEX;
	facet = NORMAL;
	paint = COLOR;
	// The original material roles have unique metallic/roughness byte pairs.
	// Resolve them here once per vertex, before perturbing either property.
	ivec2 coat = ivec2(round(vec2(COLOR.a, UV.x)*255.));
	finish = vec2(0., 1./.183);
	if (coat == ivec2(10,99) || coat == ivec2(15,112) || coat == ivec2(15,122)) {
		finish = vec2(1., 1./.293);
	} else if (coat == ivec2(8,163) || coat == ivec2(23,150)) {
		finish = vec2(2., 1./.154);
	} else if (coat == ivec2(10,191)) {
		finish = vec2(3., 1./.124);
	} else if (UV.y > 0. || coat.y <= 54 || coat == ivec2(51,122) || coat == ivec2(31,94)) {
		// Lenses, recesses, ivory, polished chrome and light inlays.
		finish = vec2(-1., 0.);
	}
}

float band(float x, float span) {
	return 1.-smoothstep(0.,span,abs(x));
}

void fragment() {
	vec3 n=normalize(NORMAL);
	if (!FRONT_FACING) { n=-n; }
	vec3 v=normalize(mix(VIEW,vec3(0.,0.,1.),booth));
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
	float grain=0.;
	if (finish.x >= 0.) {
		vec3 slope;
		vec4 tile=surface_detail(local*finish.y,normalize(facet),finish.x,slope);
		// Recenter the measured tile averages so each original skin keeps its hue.
		vec3 mean=vec3(.846,.844,.843);
		float strength=1.64;
		float bump=mix(1.12,.48,gold);
		if (finish.x==1.) {
			mean=vec3(.806,.732,.633);
			strength=1.04;
			bump=.93;
		} else if (finish.x>=2.) {
			mean=vec3(finish.x==2. ? .795 : .825);
			strength=1.76;
			bump=.91;
		}
		base*=clamp(1.+(tile.rgb/mean-1.)*strength,vec3(.44),vec3(1.56));
		rough=clamp(rough+(tile.a-.86)*.69,.11,.97);
		grain=tile.g-mean.g;
		vec3 detail=mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*slope;
		n=normalize(n+detail*(bump/max(.001,length(MODEL_NORMAL_MATRIX*facet))));
	}
	vec3 r=reflect(-v,n);
	vec3 light=normalize(vec3(-.55,.81,.37));
	float face=clamp(.54+.46*dot(n,light),.0,1.);
	float bounce=max(0.,dot(n,normalize(vec3(.51,-.63,.35))));
	float rim=pow(1.-clamp(abs(dot(n,v)),0.,1.),3.5);
	float aperture=clamp(.49+.47*r.y,0.,1.);
	vec3 edge=mix(vec3(1.,.64,.33),vec3(.82,.92,1.),aperture);
	// Reflected sky, a distant warm horizon, and two long studio softboxes.
	float strip=band(r.y+.18,.024+.09*rough)*.36;
	strip+=band(dot(r,vec3(-.72,.69,.11))-.45,.082+.21*rough)*.48;
	strip+=band(dot(r,vec3(.7,.19,.6))+.18,.03+.15*rough)*.24;
	float arc=pow(max(dot(r,light),0.),13.+84.*(1.-rough));
	// A nearby light card gives long flat steel faces a reflected gradient.
	// Keep the varnished wood diffuse, leaving a narrow highlight on its rim.
	float panel=r.y+dot(local,vec3(.83,5.6,-2.4));
	float lobe=band(panel-.48,.21+.37*rough);
	float shadow=band(panel-.05,.36);
	float polish=metal*(1.-rough);
	float sky=.095+.26*aperture+strip*(1.-rough*.5)+arc*.78;
	vec3 lit=base*(.33+.74*face+.13*n.y+booth*.07)+bounce*base*vec3(.14,.08,.05);
	lit*=1.+(.34*lobe-.51*shadow)*polish;
	vec3 reflection=mix(edge,base*vec3(1.22,1.14,1.)+vec3(.115),metal);
	lit+=sky*(reflection*(.07+.62*metal)+vec3(.012))*(.83-.42*rough);
	lit+=vec3(.78,.91,1.)*(rim*(.08+.197*metal)+lobe*polish*.115);
	// A broad, darker reflected wall separates bright bevels on polished steel.
	float steel=smoothstep(.30,.78,metal);
	float wall=dot(r,vec3(.23,.42,.27))+dot(local,vec3(2.31,-2.43,.69));
	float rail=band(wall-.84,.056+.13*rough);
	lit*=1.-steel*(.14+.26*band(wall-.43,.44));
	lit+=vec3(.75,.88,1.)*polish*(.23*rail+.14*band(wall-.89,.29));
	lit+=base*emissive*(.31+pulse*(.57+.44*sin(TIME*4.7+local.x*14.)));
	// A narrow travelling glint follows the actual golden lacquer only.
	float sweep=band(dot(local,vec3(.95,-.36,.27))+1.-mod(TIME*1.53,5.2),.081);
	float sharp=band(dot(local,vec3(.95,-.36,.27))+1.-mod(TIME*1.53,5.2),.014);
	// Gold needs a dark reflected field between the horizon and the long
	// light sources. Saturating yellow on every plane obscures engraving.
	float horizon=r.y + .069*sin(19.*local.x+4.*local.z) + .054*r.z;
	float dark=band(horizon+.085,.235)*.39+band(horizon-.47,.144)*.24;
	float satin=.51 + face*.32 + aperture*.16 - dark + grain*.78;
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
