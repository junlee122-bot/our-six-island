shader_type spatial;
render_mode unshaded;
// What is seen through a window: the sky of this very hour, a hill, the tops of trees, all a little out of focus.
#include "noise.gdshaderinc"
global uniform vec3 g_rim; global uniform vec3 g_mid; global uniform vec3 g_orb;
varying vec3 wp;
uniform float calm = 0.; // a clear blue behind clouds that matter (visit.gd)
uniform float wet = 0.; // it rains out there: grey, slanting, and drops that run down the pane (shop.gd)
uniform float white = 0.; // it snows: the hills are pale and the flakes take their time
float h1(float n) { return fract(sin(n * 127.1) * 43758.5); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float lit = mix(.12, 1., clamp((g_lit - .5) * 2., 0., 1.)); // indoors the hour comes in only half way (shop.gd); out there it is night in earnest
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); float along = wp.x + wp.z + v.x * 2.2, y = wp.y - 1.15 + v.y * .5; // it slides a little as you walk past
	vec3 c = mix(g_rim * 1.15, g_mid * 1.1, smoothstep(.2, 1.7, y));
	float cloud = smoothstep(.52, .72, vn(vec3(along * 1.3 + g_time * .02, y * 2.6, 4.)) * .7 + vn(vec3(along * 3.1, y * 6., 9.)) * .3) * smoothstep(.3, .7, y); c = mix(c, mix(g_rim, vec3(1.), .5 * lit) * 1.15, cloud * .75 * (1. - calm)); c = mix(c, vec3(.36, .62, .84) * (.35 + .65 * lit), calm * .62 * smoothstep(.35, .8, y));
	float hill = .42 + .16 * sin(along * .9 + 1.) + .05 * sin(along * 2.7), tree = .24 + .2 * abs(sin(along * 3.1 + 2.)) + .05 * sin(along * 11.);
	vec3 far = mix(vec3(.32, .5, .3), g_rim, .45) * (.25 + .75 * lit), near_ = vec3(.2, .4, .16) * (.2 + .8 * lit) + g_orb * .04;
	c = mix(c, far, smoothstep(.03, -.03, y - hill)); c = mix(c, near_ * (.85 + .3 * vn(vec3(along * 9., y * 9., 1.))), smoothstep(.05, -.05, y - tree));
	c = mix(c, vec3(.56, .64, .69) * (.22 + .78 * lit) * (.92 + .16 * smoothstep(.1, 1.2, y)), wet * mix(.42, .78, smoothstep(-.05, .1, y - hill)));
	c = mix(c, vec3(.9, .93, .96) * (.25 + .75 * lit), white * mix(.58, .6, smoothstep(-.05, .1, y - hill)));
	c *= mix(.5, 1., smoothstep(.12, .6, lit));
	if (wet > .01) {
		float u = wp.x + wp.z * .8;
		for (int i = 0; i < 2; i++) { // the rain itself, far and near
			float f = 9. + 7. * float(i), x = (along + y * .12) * f, n = floor(x), t = fract(y * .55 + g_time * (1.5 + h1(n + 3.) * .7) + h1(n));
			c += vec3(.5, .56, .6) * wet * (.2 + .8 * lit) * .34 * smoothstep(.1, .0, abs(fract(x) - .5)) * smoothstep(.0, .04, t) * smoothstep(.3, .12, t) * step(.35, h1(n + 7.));
		}
		float x = u * 13., n = floor(x), s = .05 + .07 * h1(n + 11.), go = fract(-g_time * s + h1(n)) , at = go * 2.4 + .2, a = fract(x) - .5 - .16 * sin(wp.y * 9. + n), d = wp.y - at; // a drop, and the wet way it came
		float here = step(.45, h1(n + 5.)), drop = smoothstep(.3, .16, length(vec2(a, d * 11.))), way = smoothstep(.13, .05, abs(a)) * smoothstep(0., .03, d) * smoothstep(.5, .1, d);
		c += wet * here * (.2 + .8 * lit) * (vec3(.3, .33, .35) * drop + vec3(.1, .11, .12) * way);
	}
	if (white > .01) {
		for (int i = 0; i < 2; i++) {
			float f = 8. + 6. * float(i); vec2 q = vec2(along + .05 * sin(g_time * .8 + y * 4.), y + g_time * (.16 - .05 * float(i))) * f, n = floor(q); float r = h1(n.x + n.y * 57.);
			c = mix(c, vec3(1.) * (.3 + .7 * lit), white * step(.55, r) * smoothstep(.2, .08, length(fract(q) - .5 - .25 * vec2(sin(r * 40.), cos(r * 40.)))) * .9);
		}
	}
	ALBEDO = c * (.92 + .5 * lit * smoothstep(0., 1.4, y) * .3);
}
