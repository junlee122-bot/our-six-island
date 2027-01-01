// What has come down from the trees: single leaves near by, and from further off only their colour.
uniform float litter = 0.;
uniform sampler2D fallen : source_color, filter_linear, repeat_disable; // whose leaves, and how thick they lie
uniform vec2 fallen_half = vec2(208., 176.);
vec4 leaves_on(vec2 at, float near) {
	vec4 m = texture(fallen, (at + fallen_half) / (2. * fallen_half));
	float much = m.a * litter; if (much < .01) return vec4(0.);
	vec4 o = vec4(0.);
	for (float i = 0.; i < 3.; i += 1.) {
		vec2 q = at * (4. - i * .5) + vec2(i * 17.3, i * 9.1), id = floor(q); float h = h31(vec3(id, i + 2.)), h2 = h31(vec3(id.yx, i + 7.)), h3 = fract(h2 * 7.31);
		vec2 f = fract(q) - .5 - (vec2(h3, fract(h * 13.7)) - .5) * .42; float a = h2 * 6.283, s = sin(a), c = cos(a); f = vec2(c * f.x + s * f.y, c * f.y - s * f.x) / (.85 + .35 * h3);
		float w = .17 * (1. - pow(abs(f.x) / .33, 1.8)) * (1. + .5 * f.x), e = abs(f.y);
		float on = smoothstep(w, w - .035, e) * step(abs(f.x), .33) * step(h, much * .95);
		vec3 col = m.rgb * (.72 + .5 * h3) * mix(vec3(1.), vec3(1.12, .86, .7), fract(h * 5.7)) * (1. - .28 * smoothstep(.022, .0, e)) * (.86 + .3 * smoothstep(0., .1, e));
		o = mix(o, vec4(col, 1.), on);
	}
	return mix(vec4(m.rgb * .86, much * .5), o, near);
}
