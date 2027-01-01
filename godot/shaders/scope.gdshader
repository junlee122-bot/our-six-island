shader_type canvas_item;
// What the long glass of the 바람 관측소 shows: clouds by day, stars on a clear night, and drops on the lens when it is wet (pavilions.gd).
uniform vec3 up : source_color; uniform vec3 low : source_color; uniform vec3 puff : source_color;
uniform float stars = 0.; uniform float wet = 0.; uniform float snow = 0.; uniform float full = .5; uniform float drift = 1.;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = .5, s = 0.; for (int i = 0; i < 5; i++) { s += a * n(p); p = p * 2.03 + 7.1; a *= .5; } return s; }
vec3 air(vec2 p, float t) {
	vec3 c = mix(up, low, smoothstep(-.9, .9, p.y));
	for (int k = 0; k < 2; k++) {
		vec2 g = p * (7. + float(k) * 6.), i = floor(g), f = fract(g) - .5;
		float r = h(i + 3.7 * float(k));
		vec2 o = (vec2(h(i + 1.3), h(i + 8.1)) - .5) * .7;
		float d = length(f - o);
		c += stars * step(.55, r) * (.6 + .4 * sin(t * (1. + r * 2.) + r * 40.)) * (smoothstep(.07 * r, 0., d) + .35 * smoothstep(.22 * r, 0., d)) * vec3(1., .95, .82);
	}
	float q = fbm(p * 1.5 * vec2(1., 1.6) + vec2(t * .035, 0.)), e = fbm(p * 1.5 * vec2(1., 1.6) + vec2(t * .035, 0.) + vec2(.05, .12));
	float m = smoothstep(1. - full, 1.22 - full, q);
	return mix(c, puff * (.82 + .9 * clamp(q - e + .1, 0., .3)), m * .94);
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p), t = TIME * drift;
	vec2 b = vec2(0.);
	float shine = 0.;
	if (wet > 0.) { // round drops that hang, and now and then one that runs
		for (int k = 0; k < 2; k++) {
			float s = 4.5 + float(k) * 4.;
			vec2 g = p * s + vec2(float(k) * 2.3, 0.);
			float col = floor(g.x), run = step(.6, h(vec2(col, float(k))));
			g.y -= run * t * (.35 + .5 * h(vec2(col, 9.)));
			vec2 i = floor(g), f = fract(g) - .5;
			vec2 o = (vec2(h(i), h(i + 4.)) - .5) * .45;
			float a = .13 + .2 * h(i + 2.);
			vec2 d = (f - o) * vec2(1., mix(1., .72, run));
			float in_ = smoothstep(a, a - .05, length(d)) * step(.35, h(i + 6.));
			b += d / a * in_ * .55;
			shine += in_ * smoothstep(a * .45, 0., length(d + a * .38));
		}
	}
	vec3 c = wet > 0. ? mix(air(p * .5, t), air(p * .4 - b, t), step(.001, dot(b, b))) : air(p, t);
	c = mix(c, c * .8 + .1, wet * step(dot(b, b), .001) * .5) + shine * .55;
	for (int k = 0; k < 3; k++) { // flakes, near and far
		float s = 5. + float(k) * 4.;
		vec2 g = p * s + vec2(sin(t * .5 + float(k)) * .4, -t * (1.3 - float(k) * .25)), i = floor(g), f = fract(g) - .5;
		c += snow * step(.5, h(i + float(k))) * smoothstep(.13, .05, length(f - (vec2(h(i + 1.), h(i + 5.)) - .5) * .6)) * .8;
	}
	c *= mix(1., .55, smoothstep(.72, .96, r));
	vec3 rim = mix(vec3(.52, .36, .16), vec3(.93, .74, .38), .5 + .5 * dot(normalize(p), vec2(-.6, -.8)));
	c = mix(c, rim, smoothstep(.935, .945, r));
	COLOR = vec4(c, smoothstep(1., .99, r));
}
