shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The lighthouse's light in the air: brightest at the glass, soft at its edges, gone before it ends.
uniform float power = 0.;
varying float far;
void vertex() { far = .5 - VERTEX.y / 120.; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))) + .0001, 1.6);
	ALBEDO = vec3(1., .86, .56);
	ALPHA = power * .4 * pow(max(1. - far, .0001), 1.7) * edge * smoothstep(0., .012, far) * smoothstep(1.5, 5., -VERTEX.z);
}
