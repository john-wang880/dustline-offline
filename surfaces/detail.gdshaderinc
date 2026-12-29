// Layer order: machined metal, timber, rubber, cloth. No colour-space
// conversion here. These are relative multipliers for the original dyes.
uniform sampler2DArray grain_layers : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray relief_layers : repeat_enable, filter_linear_mipmap;

// UV stores finish properties in DLM3. Project in the part's rest space so
// moving magazines, slides and knuckles carry their own grain. +X is the
// length of the barrel. Blend slopes, not three axis-aligned normals.
vec4 surface_detail(vec3 p, vec3 facet_normal, float layer, out vec3 slope) {
	vec3 w = facet_normal * facet_normal;
	w *= w;
	w /= max(dot(w, vec3(1.)), .001);
	vec3 side = vec3(p.x, -p.y, layer);
	vec3 top = vec3(p.x, -p.z, layer);
	vec3 end = vec3(p.z, -p.y, layer);
	vec4 a = texture(relief_layers, side);
	vec4 b = texture(relief_layers, top);
	vec4 c = texture(relief_layers, end);
	vec3 albedo = texture(grain_layers, side).rgb * w.z +
		texture(grain_layers, top).rgb * w.y + texture(grain_layers, end).rgb * w.x;
	slope = vec3(a.rg - .5, 0.) * w.z + vec3(b.r - .5, 0., b.g - .5) * w.y +
		vec3(0., c.g - .5, c.r - .5) * w.x;
	slope = (slope - facet_normal * dot(facet_normal, slope)) * 2.;
	return vec4(albedo, dot(vec3(c.a, b.a, a.a), w));
}
