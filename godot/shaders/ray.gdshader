shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1., .95, .85);
uniform float shift = 0.;
void fragment() {
	float side = smoothstep(0., .5, UV.x) * smoothstep(1., .5, UV.x);
	float down = smoothstep(1., .25, UV.y);
	ALBEDO = tint;
	ALPHA = side * side * down * (.13 + .05 * sin(TIME * .5 + shift));
}
