shader_type spatial;
// Bends what lies below, tints it by depth, foams where it meets the bank.
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;
#include "noise.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 deep : source_color = vec3(.12, .36, .42); uniform vec3 shallow : source_color = vec3(.4, .7, .66);
uniform float flow = .5; uniform float river = 0.; uniform float clear = 2.4; uniform float side = 0.; uniform float along = 0.; uniform float sea = 0.;
varying vec3 wp; varying vec2 uvv;
float hh(vec2 p) { vec2 q = p + vec2(g_time * flow, 0.); return vn(vec3(q * vec2(1.3, 2.6), g_time * .15)) * .6 + vn(vec3(q * vec2(3.1, 5.) + vec2(g_time * .3, 4.), 1.)) * .3 + vn(vec3(q * 8. - g_time * .5, 2.)) * .1; }
void vertex() { if (sea > .5) VERTEX.y += sin(VERTEX.x * .23 + g_time * .9) * .05 + sin(VERTEX.z * .31 - g_time * 1.1) * .05 - .02; uvv = UV; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec2 fl = along > .5 ? vec2(-uvv.y, uvv.x) : wp.xz * (sea > .5 ? .55 : 1.); float a = hh(fl), e = .06; vec3 n = normalize(vec3((a - hh(fl + vec2(e, 0.))) * 1.1, 1., (a - hh(fl + vec2(0., e))) * 1.1));
	vec2 q = wp.xz * 1.7; float r = h31(vec3(floor(q), 3.)), t = fract(g_time * .9 + r); vec2 f = fract(q) - .5 - (r - .5) * .4; float d = length(f);
	float ring = smoothstep(.07, 0., abs(d - t * .42)) * (1. - t) * g_rain; n = normalize(n + vec3(f.x, 0., f.y) / max(d, .01) * ring * .35);
	if (side > .5) { ALBEDO = deep * .8; ALPHA = .8; ROUGHNESS = .1; }
	else {
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
		vec2 uv = SCREEN_UV + n.xz * .02; float z0 = texture(depth_tex, uv).x; vec4 p0 = INV_PROJECTION_MATRIX * vec4(uv * 2. - 1., z0, 1.); float under = VERTEX.z - p0.z / p0.w;
		if (under < 0.) uv = SCREEN_UV;
		float z1 = texture(depth_tex, SCREEN_UV).x; vec4 p1 = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., z1, 1.); float thick = max(0., VERTEX.z - p1.z / p1.w);
		vec3 bed = textureLod(screen, uv, 0.).rgb; float k = 1. - exp(-max(under, thick * .5) * clear);
		float ice = river * g_snow * smoothstep(.75, .1, thick + (a - .5) * .5);
		float foam = river * smoothstep(.2, .04, thick + (a - .5) * .16) * .55 + smoothstep(.67, .7, a) * smoothstep(.77, .72, a) * .22 * smoothstep(70., 18., -VERTEX.z);
		if (sea > .5) { float w = fract(thick * .55 + g_time * .16 + a * .35); foam = max(foam * .6, smoothstep(1.7, .1, thick) * smoothstep(.8, .97, w) * .8 + smoothstep(.22, .03, thick) * .7); }
		vec3 c = mix(shallow, deep, clamp(thick * 1.1, 0., 1.));
		ALBEDO = mix(c * k * .6 + vec3(foam), vec3(.78, .87, .93), ice); EMISSION = bed * (1. - k) * (1. - foam) * (1. - ice) * mix(vec3(1.), shallow * 1.5, .5);
		ROUGHNESS = mix(.06, .35, ice); SPECULAR = .6; METALLIC = 0.;
	}
}
