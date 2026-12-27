shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// A quilt on a bed. `top` is where its upper edge lies; pushed down it heaps up at the feet, and it rises over whoever is under it.
#include "noise.gdshaderinc"
#include "print.gdshaderinc"
uniform vec3 cover : source_color = vec3(.6, .7, .6);
uniform vec3 edge : source_color = vec3(1., .9, .7);
uniform vec3 second : source_color = vec3(1., .96, .88);
uniform int kind = 0; // 0 stitched squares, 1 stripes, 2 checks, 3 dots, 4 patches, 5 stars, 6 waves, 7 tomatoes
uniform float half_w = .53;
uniform float z0 = -.41;
uniform float z1 = .88;
uniform float top = -.41;
uniform float body = 0.;   // somebody is under it
uniform float body_x = 0.;
uniform float breath = 0.;
varying vec2 at;
varying vec3 wp;

vec3 cloth(vec2 q) { // q.x across -1..1, q.y from the upper edge 0..1
	float over = max(0., abs(q.x) - .84) / .16;
	float z = mix(top, z1, q.y);
	float heap = clamp(((z1 - z0) / max(.12, z1 - top) - 1.) * .55, 0., 1.);
	float in_ = smoothstep(0., .1, q.y) * (1. - smoothstep(.9, 1., q.y));
	float x = q.x * half_w * (over > 0. ? .995 + .035 * sqrt(over) : 1.);
	float h = .515 + .011 * sin((q.x + 1.) * 6.28) * sin(q.y * 15.7) + .007 * sin(q.y * 9. + q.x * 3.);
	h += heap * in_ * (.075 + .04 * sin(q.y * 21. + q.x * 2.4) + .022 * sin(q.x * 9. + q.y * 13.));
	h += .02 * (1. - smoothstep(.0, .05, abs(q.y - .06)));
	float dx = abs(x - body_x) / .37, legs = smoothstep(.1, .3, z); // broad and round: the arms are under it too
	float tall = mix(mix(.31, .24, smoothstep(-.3, .05, z)) + .014 * breath, .225, legs) + .1 * exp(-(z - .46) * (z - .46) / .011);
	tall *= 1. - smoothstep(.55, .78, z);
	h += body * tall * exp(-dx * dx * dx * dx * mix(1.2, 2.2, legs));
	h -= .1 * pow(max(0., q.y - .93) / .07, 1.5); // tucked in at the foot
	h -= .15 * pow(over, 1.3) + .03 * pow(abs(q.x), 6.);
	return vec3(x, h, z);
}
void vertex() {
	at = vec2(VERTEX.x * 2., VERTEX.z + .5);
	vec3 p = cloth(at), a = cloth(at + vec2(.03, 0.)), b = cloth(at + vec2(0., .015));
	VERTEX = p;
	NORMAL = normalize(cross(b - p, a - p));
	wp = p;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	NORMAL = FRONT_FACING ? n : -n;
	float len = (z1 - top), d = at.y * len; // metres from the upper edge
	float soft = fwidth(d) + .001;
	vec3 c = mix(vec3(1., .96, .88), cover, smoothstep(.17 - soft, .17 + soft, d));
	c = mix(c, edge, smoothstep(.17 - soft, .17, d) * (1. - smoothstep(.2, .2 + soft, d)));
	vec2 m = vec2(at.x * half_w, d), g = m / .19, f = fract(g) - .5; // quilted in squares, a stitch along every line
	float on = step(.2, d);
	if (on > .5) c = print_on(kind, c, second, m, soft);
	vec2 l = abs(f);
	c *= 1. - .1 * smoothstep(.455, .49, max(l.x, l.y)) * on * (kind == 0 || kind == 4 ? 1. : .5);
	c *= .95 + .1 * vn(wp * 26.) ;
	// Whatever lies a hand's breadth under it stays under it, however wide the skirt.
	vec4 near_ = PROJECTION_MATRIX * vec4(VERTEX * (1. - .19 * smoothstep(.04, .2, d) / length(VERTEX)), 1.);
	DEPTH = near_.z / near_.w;
	ALBEDO = c;
	ROUGHNESS = .95;
	SPECULAR = .2;
	BACKLIGHT = c * .12;
}
