shader_type spatial;
render_mode diffuse_burley;
// 요동이: the picture itself, eyes that close from above, cheeks and tail tip that can shine, snow and rain like everyone else.
#include "noise.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 lid : source_color = vec3(.93, .47, .36);
instance uniform vec3 mood = vec3(0.); // how far the left and right eye are shut, how much the cheeks shine
instance uniform float gone = 0.; // 1: not here
varying vec3 wn; varying vec3 wp; varying vec4 mark;
void vertex() { mark = COLOR; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 c = texture(tex, UV).rgb; float rough = .6, spec = .3;
	if (mark.r > .25) { // an eye: wet, and with a lid that comes down over it
		rough = .16; spec = .55;
		float shut = mark.r > .75 ? mood.y : mood.x;
		if (shut > .01) { float at = mix(1.08, .3, shut) - .12 * pow(abs(mark.a - .5) * 2., 2.) * shut; float w = fwidth(mark.g) + .004;
			float over = smoothstep(at - w, at + w, mark.g), line = 1. - smoothstep(.045, .045 + w, abs(mark.g - at));
			float under = smoothstep(.8, 1., shut); c = mix(c, lid, max(over, under)); c = mix(c, vec3(.16, .05, .035), line); rough = mix(rough, .6, max(over, under)); spec = mix(spec, .3, over); }
	}
	c *= 1. - g_wet * .12;
	float s = .55 * smoothstep(.55, .95, wn.y + (vn(wp * 14.) - .5) * .5) * smoothstep(.4, 1., g_snow);
	ALBEDO = mix(c, vec3(.88, .92, .96), s * .5); ROUGHNESS = mix(rough, .3, g_wet * .5); SPECULAR = spec; SSS_STRENGTH = .1;
	EMISSION = c * (.05 * (1. - .85 * g_glow) + mark.b * mood.z * 1.6 * vec3(1., .86, .5));
	if (gone > .001 && vn(wp * 26.) < gone * 1.1) { discard; }
}
