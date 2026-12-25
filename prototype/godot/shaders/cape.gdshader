shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D tex : source_color; uniform float speed = 0.; uniform float phase = 0.;
global uniform float g_time; varying vec3 vp;
void vertex() {
	float u = VERTEX.x, q = .5 - VERTEX.y, w = .27 + .2 * q;
	float wave = sin(g_time * 3.2 - q * 4. + u * 5.) * .022 * q * (1. + 2. * speed) + sin(phase * 2. - q * 3.) * .035 * q * speed;
	VERTEX = vec3(u * 2. * w, .385 - q * (.72 - .12 * speed), -.13 - .11 * (1. - 4. * u * u) - q * (.1 + .34 * speed) + wave);
	vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() { vec3 n = normalize(cross(dFdx(vp), dFdy(vp))); NORMAL = n.z < 0. ? -n : n; ALBEDO = texture(tex, UV).rgb; ROUGHNESS = .8; BACKLIGHT = ALBEDO * .15; }
