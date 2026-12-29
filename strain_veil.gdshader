shader_type spatial;
render_mode blend_mix, unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

// The first-person claw keeps a very faint silhouette in shadow. Grazing
// angles and a travelling glint let the player read the wrist position.
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	float band = 0.5 + 0.5 * sin(64.0 * VERTEX.y + 6.5 * VERTEX.x - TIME * 6.8);
	band = pow(band, 6.0);
	ALBEDO = mix(vec3(0.17, 0.50, 0.76), vec3(0.62, 1.0, 0.94), rim);
	ALPHA = 0.05 + 0.14 * rim + 0.032 * band;
}
