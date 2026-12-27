// Prints for quilts, walls and floors, in metres, so that a stripe is as wide on a pillow as in the shop's book.
float _hs(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float _bar(float x, float a) { return smoothstep(.25 - a, .25 + a, abs(fract(x) - .5)); }
vec2 _drop(vec2 m, float s) { vec2 q = m / s; q.x += .5 * mod(floor(q.y), 2.); return fract(q) - .5; } // every other row half a step over
vec3 print_on(int kind, vec3 c, vec3 b, vec2 m, float w) { // w: metres to a pixel
	if (kind == 1) return mix(c, b, _bar(m.x / .15, w / .15));
	if (kind == 2) return mix(c, b, .5 * (_bar(m.x / .16, w / .16) + _bar(m.y / .16, w / .16)));
	if (kind == 3) return mix(c, b, 1. - smoothstep(.17, .17 + w / .08, length(_drop(m, .13))));
	if (kind == 4) { float h = _hs(floor(m / .19)); return mix(c, b, h < .34 ? 0. : h < .67 ? .5 : 1.); }
	if (kind == 5) { vec2 s = _drop(m, .22); return mix(c, b, 1. - smoothstep(-.01, .015 + w * 4., length(s) - .13 - .055 * cos(atan(s.x, s.y) * 5.))); }
	if (kind == 6) return mix(c, b, _bar((m.y + .022 * sin(m.x * 30.)) / .12, w / .12));
	if (kind == 7) { vec2 s = _drop(m, .2); float a = w / .16;
		c = mix(c, vec3(.78, .13, .08), 1. - smoothstep(.21, .21 + a, length(s * vec2(.92, 1.))));
		vec2 t = s + vec2(0., .12); return mix(c, vec3(.2, .36, .12), 1. - smoothstep(0., a, length(t) - .07 - .05 * cos(atan(t.x, t.y) * 5.))); }
	if (kind == 8) return mix(c, b, smoothstep(.44 - w / .11, .44 + w / .11, abs(fract(m.x / .11) - .5))); // a pinstripe
	if (kind == 9) { vec2 s = _drop(m, .3); float l = 1e3; // a sprig: a stalk and four leaves
		for (int i = 0; i < 4; i++) { float side = i % 2 == 0 ? 1. : -1.; vec2 p = s - vec2(side * .075, -.1 + float(i / 2) * .15); float an = side * .75; p = vec2(p.x * cos(an) - p.y * sin(an), p.x * sin(an) + p.y * cos(an)); l = min(l, length(p * vec2(1.9, 1.)) - .085); }
		l = min(l, max(abs(s.x) - .009, abs(s.y) - .2)); return mix(c, b, 1. - smoothstep(0., w / .2, l)); }
	if (kind == 10) { vec2 g = abs(fract(m / vec2(.34, .5)) - .5); return mix(c, b, smoothstep(.47 - w * 2., .47 + w * 2., max(g.x, g.y))); } // panels of paper, a seam between
	// ---- floors
	if (kind == 20) { float r = floor(m.y / .3), x = m.x / 1.7 + _hs(vec2(r, 3.)), n = floor(x); c = mix(c, b, _hs(vec2(n, r)) * .8 + .2 * sin(m.y * 70. + sin(m.x * 5. + r * 7.) * 2.) * .5);
		float g = min(abs(fract(m.y / .3 + .5) - .5) * .3, abs(fract(x + .5) - .5) * 1.7); return c * mix(.68, 1., smoothstep(.002, .007 + w, g)); }
	if (kind == 21 || kind == 25) { float s = kind == 21 ? .5 : .32; vec2 q = m / s; float k = mod(floor(q.x) + floor(q.y), 2.); c = mix(c, b, k); vec2 g = (.5 - abs(fract(q) - .5)) * s; return c * mix(.8, 1., smoothstep(.003, .009 + w, min(g.x, g.y))); }
	if (kind == 22) { vec2 q = m / vec2(1.1, .9); vec2 g = (.5 - abs(fract(q) - .5)) * vec2(1.1, .9); c = mix(c, b, .5 * _hs(floor(q))); return c * mix(.9, 1., smoothstep(.004, .016 + w, min(g.x, g.y))); }
	if (kind == 23) return mix(c, b, .5 + .5 * sin(m.x * 210.) * sin(m.y * 210.) * smoothstep(.02, .004, w));
	if (kind == 24) { vec2 q = mat2(vec2(.7071, .7071), vec2(-.7071, .7071)) * m / .16; float n = floor(q.x), k = floor(q.y); float d = mod(n - k, 6.); // herringbone
		bool h = d < 3.; vec2 id = h ? vec2(n - d, k) : vec2(n, k + d - 5.); vec2 f = fract(q); float g = h ? min(f.y, 1. - f.y) : min(f.x, 1. - f.x); float e = h ? (d < .5 ? f.x : d > 1.5 ? 1. - f.x : 1.) : (d > 4.5 ? f.y : d < 3.5 ? 1. - f.y : 1.);
		return mix(c, b, _hs(id)) * mix(.74, 1., smoothstep(.02, .06 + w * 6., min(g, e))); }
	return c;
}
