shader_type spatial;
render_mode diffuse_burley, cull_back;
// Thread on cloth: only where there is thread. It hangs with the cloth it is sewn to (doll.gdshader); how freely is in the second pair of numbers.
#include "noise.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec3 swing = vec3(0.); instance uniform vec2 damp = vec2(-1.);
void vertex() { float w = UV2.x; VERTEX += swing * w; VERTEX.y += dot(swing.xz, swing.xz) * w * w * 1.6; }
void fragment() {
	vec4 c = texture(tex, UV); float wet = damp.x < 0. ? g_wet : damp.x;
	if (UV.x < 0. || UV.y < 0. || UV.x > 1. || UV.y > 1.) { discard; }
	ALBEDO = c.rgb * (1. - wet * .2); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = .45; ROUGHNESS = mix(.58, .3, wet); SPECULAR = .3; EMISSION = c.rgb * .06 * (1. - .85 * g_glow);
}
