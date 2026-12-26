shader_type sky;
uniform vec3 top : source_color; uniform vec3 bot : source_color; uniform float star = 0.; uniform vec3 amb : source_color; uniform float amb_k = 1.;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void sky() {
	if (AT_CUBEMAP_PASS) { COLOR = mix(bot * .55, amb, smoothstep(-.25, .35, EYEDIR.y)) * amb_k; }
	else {
		vec3 c = mix(bot, top, smoothstep(-.7, -.22, EYEDIR.y));
		vec2 s = vec2(atan(EYEDIR.x, -EYEDIR.z), EYEDIR.y) * 42., i = floor(s); float r = h(i);
		c += star * step(.93, r) * smoothstep(.13, 0., length(fract(s) - vec2(.3 + .4 * h(i + 3.), .3 + .4 * h(i + 7.)))) * smoothstep(-.35, .05, EYEDIR.y) * (.6 + .4 * sin(TIME * 2. + r * 90.));
		COLOR = c;
	}
}
