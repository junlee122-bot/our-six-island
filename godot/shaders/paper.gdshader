shader_type spatial;
render_mode cull_back, diffuse_burley;
// A papered wall, or a floor laid over the boards.
#include "noise.gdshaderinc"
#include "print.gdshaderinc"
uniform vec3 cover : source_color = vec3(1.);
uniform vec3 second : source_color = vec3(1.);
uniform int kind = 0;
uniform bool ground = false;
uniform float shine = .9;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	vec2 m = ground ? wp.xz : abs(wn.x) > .5 ? vec2(wp.z, wp.y) : wp.xy;
	m.x = mod(m.x, 60.);
	vec3 c = print_on(kind, cover, second, m, max(fwidth(wp.x) + fwidth(wp.z), fwidth(wp.y)) * .7 + .0004);
	ALBEDO = c * (.95 + .1 * vn(wp * 2.3)) * (.97 + .06 * vn(wp * 22.));
	ROUGHNESS = shine;
	SPECULAR = .35;
}
