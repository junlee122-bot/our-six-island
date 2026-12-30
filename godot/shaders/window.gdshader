shader_type spatial;
render_mode unshaded;
// What is seen through a window: the sky of this very hour, a hill, the tops of trees, all a little out of focus.
#include "noise.gdshaderinc"
global uniform vec3 g_rim; global uniform vec3 g_mid; global uniform vec3 g_orb;
varying vec3 wp;
uniform float calm = 0.; // a clear blue behind clouds that matter (visit.gd)
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float lit = mix(.12, 1., clamp((g_lit - .5) * 2., 0., 1.)); // indoors the hour comes in only half way (shop.gd); out there it is night in earnest
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); float along = wp.x + wp.z + v.x * 2.2, y = wp.y - 1.15 + v.y * .5; // it slides a little as you walk past
	vec3 c = mix(g_rim * 1.15, g_mid * 1.1, smoothstep(.2, 1.7, y));
	float cloud = smoothstep(.52, .72, vn(vec3(along * 1.3 + g_time * .02, y * 2.6, 4.)) * .7 + vn(vec3(along * 3.1, y * 6., 9.)) * .3) * smoothstep(.3, .7, y); c = mix(c, mix(g_rim, vec3(1.), .5 * lit) * 1.15, cloud * .75 * (1. - calm)); c = mix(c, vec3(.36, .62, .84) * (.35 + .65 * lit), calm * .62 * smoothstep(.35, .8, y));
	float hill = .42 + .16 * sin(along * .9 + 1.) + .05 * sin(along * 2.7), tree = .24 + .2 * abs(sin(along * 3.1 + 2.)) + .05 * sin(along * 11.);
	vec3 far = mix(vec3(.32, .5, .3), g_rim, .45) * (.25 + .75 * lit), near_ = vec3(.2, .4, .16) * (.2 + .8 * lit) + g_orb * .04;
	c = mix(c, far, smoothstep(.03, -.03, y - hill)); c = mix(c, near_ * (.85 + .3 * vn(vec3(along * 9., y * 9., 1.))), smoothstep(.05, -.05, y - tree));
	c *= mix(.5, 1., smoothstep(.12, .6, lit));
	ALBEDO = c * (.92 + .5 * lit * smoothstep(0., 1.4, y) * .3);
}
