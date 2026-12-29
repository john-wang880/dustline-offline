shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://surfaces/detail.gdshaderinc"

// Skinning has already moved VERTEX. These two custom channels contain
// the bind-space position and normal so the grain follows each finger.
varying vec3 anchor;
varying vec3 rest;
varying flat vec2 tile;

void vertex() {
	anchor = CUSTOM0.xyz;
	rest = CUSTOM1.xyz;
	tile = vec2(0., 7.4);
	if (UV.x >= .70) {
		tile = vec2(3., 12.4);
	} else if (UV.x > .54) {
		tile = vec2(2., 10.6);
	}
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) n = -n;
	vec3 p = normalize(rest);
	vec3 slope;
	vec4 albedo = surface_detail(anchor*tile.y, p, tile.x, slope);
	float mean = tile.x==3. ? .825 : (tile.x==2. ? .795 : .844);
	float grain = dot(albedo.rgb,vec3(.23,.64,.13)) - mean;
	// Express the bind-space grain slope in the moving surface tangent plane.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 bump = dx*dot(slope,dFdx(anchor)) + dy*dot(slope,dFdy(anchor));
	bump /= max(1.e-9,dot(dx,dx)+dot(dy,dy));
	n = normalize(n+clamp(bump,-.26,.26)*.84);
	float metal = COLOR.a;
	float rough = clamp(UV.x+(albedo.a-.86)*.54,.15,.94);
	float fabric = smoothstep(.5,.76,rough);
	vec3 base = COLOR.rgb * clamp(1.+grain*mix(1.67,2.74,fabric),.61,1.4);
	vec3 v = normalize(VIEW);
	vec3 key = normalize(vec3(-.65,.86,.36));
	vec3 low = normalize(vec3(.69,-.45,.12));
	vec3 fill = normalize(vec3(.72,.54,-.37));
	float diffuse = clamp(.34+.67*dot(key,n),.02,1.);
	float warm = max(dot(low,n),0.);
	float cool = max(dot(fill,n),0.);
	float rim = pow(1.-clamp(dot(n,v),0.,1.),3.);
	float reflectivity = .08 + metal*.36 + (1.-rough)*.15;
	vec3 r = reflect(-v,n);
	float shine = pow(max(0.,dot(r,key)),6.+(1.-rough)*78.);
	float trim = 1.-smoothstep(.0,.05+.4*rough,abs(dot(r,vec3(.76,.58,-.25))-.3));
	float kicker = pow(cool,3.)*reflectivity*(.38+.56*rim);
	vec3 lit = base*(.43+.77*diffuse+.17*cool+.095*warm);
	lit += vec3(.96,.68,.46)*warm*(.019+.06*rim);
	lit += vec3(.66,.83,1.)*(kicker+rim*(.051+.16*metal));
	lit += vec3(1.,.96,.87)*(shine*.86+trim*.31)*reflectivity;
	lit += base*UV.y*(.68+.12*sin(TIME*3.8));
	ALBEDO = min(lit,vec3(1.));
}
