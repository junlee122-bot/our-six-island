shader_type spatial;
render_mode diffuse_burley;
// Grass, trodden earth, sand, field soil and bare rock, drawn from distance
// maps so edges stay crisp; snow, rain and puddles on top.
#include "noise.gdshaderinc"
uniform sampler2D splat : filter_linear, repeat_disable;
#include "litter.gdshaderinc"
uniform vec2 half_size; uniform float dry = 0.; uniform float lie = 0.;
varying vec3 wp; varying vec3 wn;
void vertex() { VERTEX.y += .06 * lie * smoothstep(.5, .95, NORMAL.y) * step(.6, VERTEX.y); wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec3 n = normalize(wn); vec4 s = texture(splat, (wp.xz + half_size) / (2. * half_size));
	float n1 = vn(wp * 1.1), n2 = vn(wp * 4.7), n3 = vn(wp * 15.), big = vn(vec3(wp.x * .11, 2., wp.z * .11));
	float wob = (n1 - .5) * .5 + (n2 - .5) * .3;
	float stone = 1.5 - s.r * 3. + wob * .35, dirt = 1.5 - s.g * 3. + wob, soil = s.a * 3. - 1.5 + wob * .25;
	vec3 c = mix(vec3(.3, .44, .13), vec3(.42, .5, .17), smoothstep(.3, .75, n1 * .5 + big * .5));
	c = mix(c, vec3(.235, .39, .13), smoothstep(.55, .8, big));
	c = mix(c, mix(vec3(.40, .345, .165), vec3(.34, .34, .15), smoothstep(.3, .7, n1 * .6 + big * .4)), dry * .78);
	c *= .84 + .32 * n2 * (.6 + .8 * n3);
	vec3 earth = mix(vec3(.52, .355, .2), vec3(.62, .46, .28), n2) * (.88 + .24 * n3);
	c = mix(c, earth, smoothstep(.35, -.15, dirt)); c = mix(c, earth * vec3(.86, .86, .88), smoothstep(.42, .1, stone));
	c = mix(c, vec3(.205, .115, .062) * (.8 + .5 * n2), smoothstep(.12, -.04, soil));
	float rows = soil < 0. ? .5 + .5 * sin(wp.z * 6.283) : 0.; c *= 1. - .22 * rows;
	vec3 sand = mix(vec3(.76, .6, .37), vec3(.86, .73, .5), n1) * (.93 + .14 * n3); c = mix(c, sand, smoothstep(.35, .7, s.b + wob * .3));
	vec3 rock = mix(vec3(.3, .27, .235), vec3(.47, .425, .36), smoothstep(.25, .75, vn(vec3(wp.x * .5, wp.y * 2.2, wp.z * .5)))) * (.75 + .5 * n2);
	float steep = smoothstep(.83, .68, n.y + (n1 - .5) * .16); c = mix(c, rock, steep);
	if (litter > .01) { vec4 l = leaves_on(wp.xz, 1. - smoothstep(.035, .1, max(fwidth(wp.x), fwidth(wp.z)))); c = mix(c, l.rgb, l.a * (1. - steep) * smoothstep(.25, .7, wp.y)); }
	c *= mix(.55, 1., smoothstep(-.35, .35, wp.y)); // damp at the water's edge
	float up = smoothstep(0., .35, n.y), r = .95; c *= 1. - g_wet * (.2 + .25 * up); r = mix(r, .45, g_wet * .8);
	float pud = smoothstep(.56, .64, vn(vec3(wp.xz * .42, 3.)) * .75 + n1 * .25 - smoothstep(1., 0., min(stone, dirt)) * -.06) * smoothstep(.2, .9, g_wet) * smoothstep(.97, .995, n.y);
	vec2 q = wp.xz * 1.6; float hh = h31(vec3(floor(q), 1.)), t = fract(g_time * .9 + hh); vec2 f = fract(q) - .5 - (hh - .5) * .4; float d = length(f), ring = smoothstep(.06, 0., abs(d - t * .42)) * (1. - t) * g_rain;
	c = mix(c, c * .32, pud); r = mix(r, .07, pud); n = normalize(mix(n, normalize(vec3(f.x / max(d, .001) * ring * .3, 1., f.y / max(d, .001) * ring * .3)), max(pud, ring * .6)));
	float sn = smoothstep(0., .16, lie * 1.35 - .62 + wn.y * .62 + ((n1 - .5) * .5 + (n2 - .5) * .22) * .55 - (1. - wn.y) * .25) * smoothstep(.35, .7, wn.y) * step(.01, lie) * smoothstep(.15, .7, wp.y);
	ALBEDO = mix(c, vec3(.86, .9, .95) * (.97 + .05 * n2), clamp(sn, 0., 1.)); ROUGHNESS = mix(r, .8, sn); SPECULAR = .3; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
}
