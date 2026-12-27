shader_type spatial;
// A thin curtain of water. Everything is told by height, never by the picture's own axes, so it can only fall:
// smooth where it leaves the lip, faster and torn into strands and drops as it comes down.
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled, specular_schlick_ggx;
#include "noise.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
varying vec3 lp; varying float age; varying float all;
void vertex() {
	float wide = step(.7, length(VERTEX.xz)); // the big bowl's curtain or the small one's
	float top = mix(1.928, 1.464, wide), low = mix(1.44, .586, wide);
	age = sqrt(max(0., top - VERTEX.y) * .55); // seconds since this water left the lip
	all = sqrt((top - low) * .55);
	float u = age / all, a = atan(VERTEX.x, VERTEX.z);
	VERTEX.xz *= 1. + u * (.018 * sin(a * 9. + g_time * 2.3 - age * 14.) + .012 * sin(a * 23. - g_time * 3.1 - age * 20.));
	lp = VERTEX;
}
void fragment() {
	float u = clamp(age / all, 0., 1.), born = g_time - age; vec2 d = normalize(lp.xz) * length(lp.xz); // born: when this bit of water left the lip
	float broad = vn(vec3(d * 3.2, born * 1.6)), strand = vn(vec3(d * 17., born * 1.1 + 7.)), fine = vn(vec3(d * 34., born * 9.));
	float tear = mix(.12, .60, u * u), body = smoothstep(tear, tear + .22, strand * .62 + broad * .38);
	float drops = smoothstep(.62, .74, vn(vec3(d * 26., born * 17.))) * smoothstep(.45, .9, u);
	float lip = smoothstep(.10, .0, u), spray = smoothstep(.82, 1., u) * smoothstep(.35, .7, fine);
	float white = clamp(smoothstep(.52, .8, fine * .6 + strand * .4) * (.25 + .55 * u) + drops * .8 + spray * .7 + lip * .35, 0., 1.);
	vec3 n = normalize(vec3((strand - .5) * 1.3 + (fine - .5) * .5, (broad - .5) * .5, 1.)); NORMAL = normalize(NORMAL + n * vec3(.55, .3, 0.));
	vec3 back = textureLod(screen, SCREEN_UV + (n.xy) * .012, 0.).rgb;
	float a = clamp(body * mix(.62, .5, u) + drops * .6 + spray * .5 + lip * .3, 0., .92), rim = pow(1. - abs(dot(NORMAL, VIEW)), 3.);
	ALBEDO = mix(vec3(.62, .84, .86), vec3(.97, .99, 1.), white) * mix(.35, .9, white); EMISSION = back * vec3(.78, .92, .93) * (1. - white) * .62 + vec3(.1, .055, .02) * g_glow * (.4 + white);
	ROUGHNESS = mix(.05, .4, white); SPECULAR = .6; ALPHA = clamp(a + rim * .25 * body, 0., .95) * (1. - .85 * g_snow);
}
