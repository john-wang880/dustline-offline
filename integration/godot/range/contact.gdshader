shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec3 site;
uniform vec4 ink : source_color;
uniform float radius = 0.4;
uniform float energy = 0.0;
varying vec3 world_point;

void vertex() {
    world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    float radius_at_hit = distance(site, world_point) / radius;
    float spot = 1.0 - smoothstep(0.14, 1.0, radius_at_hit);
    float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
    ALBEDO = ink.rgb;
    ALPHA = clamp(spot * energy * (0.47 + 0.85 * rim * rim), 0.0, 1.0);
}
