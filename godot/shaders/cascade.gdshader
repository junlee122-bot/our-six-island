shader_type spatial;
// The river going over a step: smooth and clear where it bends over the lip, then strands that open and close, white where it lands.
render_mode cull_disabled, depth_draw_always, specular_disabled;
#include "noise.gdshaderinc"
uniform sampler2D waves : repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	float down = UV.y, t = g_time;
	float broad = texture(waves, vec2(UV.x * .75, down * .10 - t * .10)).b, strand = texture(waves, vec2(UV.x * 2.1 + .3, down * .17 - t * .22)).b, fine = texture(waves, vec2(UV.x * 5.3 + .7, down * .42 - t * .52)).b;
	float s = broad * .36 + strand * .40 + fine * .24, white = smoothstep(.47, .66, s + (down - .5) * .13);
	float foot = smoothstep(.80, 1.02, down + (fine - .5) * .34), lip = smoothstep(.10, .0, down);
	vec3 clear = mix(vec3(.13, .47, .52), vec3(.36, .74, .74), smoothstep(.2, .62, s));
	ALBEDO = mix(mix(clear, vec3(.90, .97, .985), white * (1. - lip * .85)), vec3(.97, .99, 1.), max(foot, g_snow * .55)); ROUGHNESS = .6;
	float e = min(UV.x, 1. - UV.x); ALPHA = smoothstep(0., .09, e + (s - .5) * .12) * mix(.9, .97, max(white, foot));
}
