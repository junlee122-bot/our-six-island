shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Painted vinyl: the model's own picture, a little snow on the shoulders, wet in rain.
#include "noise.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.); uniform float rough = .62; uniform float soft = .12; uniform float slim = 0.; uniform float lift = 0.;
varying vec3 wn; varying vec3 wp;
void vertex() { VERTEX -= NORMAL * slim; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	// Godot has already turned NORMAL toward the eye on back faces; turning it again would leave them dark.
	vec3 c = texture(tex, UV).rgb * tint; c *= 1. - g_wet * .14;
	float s = .55 * smoothstep(.55, .95, wn.y + (vn(wp * 14.) - .5) * .5) * smoothstep(.4, 1., g_snow);
	ALBEDO = mix(c, vec3(.88, .92, .96), s * .5); ROUGHNESS = mix(rough, .3, g_wet * .5); SPECULAR = .35; SSS_STRENGTH = soft;
	// Skin keeps a little of its own light, so noses and fringes never cut hard shadows across a face.
	BACKLIGHT = c * lift; EMISSION = c * lift * (1. - .85 * g_glow);
}
