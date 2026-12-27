shader_type sky;
// What you see when you look up. `top` and `bot` are the haze over the sea that shows from above; the rest is the real sky, over the horizon.
uniform vec3 top : source_color; uniform vec3 bot : source_color; uniform vec3 amb : source_color; uniform float amb_k = 1.;
uniform vec3 zen : source_color; uniform vec3 mid : source_color; uniform vec3 rim : source_color; // overhead, half way, along the horizon
uniform vec3 lit : source_color; uniform vec3 dim : source_color; // clouds: the side to the sun, the side away
uniform vec3 orb : source_color; uniform vec3 at = vec3(0., 1., 0.); // the sun, or the moon at night, and where it stands
uniform float dusk = 0.; uniform float night = 0.; uniform float cover = .5; uniform float dull = 0.; uniform float cheap = 0.; uniform float now = 0.;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * f * (f * (f * 6. - 15.) + 10.); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p, int n) { float a = .5, s = 0.; for (int i = 0; i < n; i++) { s += a * n2(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3; a *= .5; } return s; }
// Round-topped heaps: broad shapes first, small billows bitten out of their rims.
float heap(vec2 p, int n) { return fbm(p, n) + .16 * (1. - abs(2. * n2(p * 2.3 + 4.) - 1.)); }
float stars(vec3 d, float size, float few) { vec3 a = abs(d); vec2 u = a.y > max(a.x, a.z) ? d.xz / a.y : a.x > a.z ? d.yz / a.x + 9. : d.xy / a.z + 19.; u *= size; vec2 i = floor(u); float r = h(i); if (r < few) { return 0.; }
	vec2 c = vec2(.25 + .5 * h(i + 3.1), .25 + .5 * h(i + 7.7)); float big = (r - few) / (1. - few); return smoothstep(.05 + .13 * big * big, 0., length(fract(u) - c)) * (.45 + .55 * big) * (.72 + .28 * sin(now * (1.2 + 2. * h(i + 1.)) + r * 90.)); }
void sky() {
	if (AT_CUBEMAP_PASS) { COLOR = mix(bot * .55, amb, smoothstep(-.25, .35, EYEDIR.y)) * amb_k; }
	else {
		vec3 d = EYEDIR; float y = d.y, up = max(y, 0.);
		vec3 low = mix(bot, top, smoothstep(-.7, -.22, y));
		if (y < -.12) { COLOR = low; }
		else {
			float sd = dot(d, at), side = .5 + .5 * dot(normalize(d.xz + 1e-5), normalize(at.xz + 1e-5));
			// The band along the sea is warm toward the sun and cool behind you.
			vec3 r = mix(rim, mix(mid, rim, .35 + .65 * side), dusk);
			r *= 1. + .35 * (1. - max(max(dusk, night), dull)); vec3 c = mix(r, mid, smoothstep(0., mix(.3, .2 + .2 * side, dusk), up)); c = mix(c, zen, smoothstep(.12, .85, up));
			c += orb * dusk * (.34 * pow(max(sd, 0.), 7.) + .3 * pow(max(sd, 0.), 40.)) * (1. - dull);
			c += orb * (1. - dusk) * (1. - night) * .2 * pow(max(sd, 0.), 24.) * (1. - dull);
			c += orb * night * (.05 * pow(max(sd, 0.), 9.) + .16 * pow(max(sd, 0.), 160.)) * (1. - dull);
			float clear = 1. - dull;
			if (night > .01) {
				// A pale river of small stars from one shore to the other.
				float riv = dot(d, normalize(vec3(.62, .42, -.66))), w = exp(-riv * riv * 16.), dust = fbm(d.xz * 3.4 + d.y * 2.1, 4);
				vec3 s = vec3(.34, .42, .78) * w * smoothstep(.28, .72, dust) * .26;
				s += (stars(d, 26., .9) * vec3(1., .96, .88) * 1.5 + stars(d, 58., .86) * vec3(.8, .88, 1.) * .8 + stars(d, 110., .93 - .3 * w) * .5);
				// Now and then one falls.
				float k = floor(now / 9.), f = fract(now / 9.) * 9., a = 6.28 * h(vec2(k, 3.)); vec3 p0 = normalize(vec3(cos(a), .75 + .4 * h(vec2(k, 5.)), sin(a))), dir = normalize(cross(p0, vec3(.3, 1., .2))) - vec3(0., .5, 0.);
				if (f < .9) { vec3 q = d - normalize(p0 + dir * f * .5); vec3 dn = normalize(dir); float l = dot(q, -dn); s += vec3(1., .97, .9) * step(0., l) * smoothstep(.2, 0., l) * smoothstep(.004, 0., length(q + dn * l)) * sin(f / .9 * PI) * 1.6; }
				c += s * night * clear * smoothstep(.0, .16, up);
			}
			// The sun is a soft disc; the moon has its grey seas.
			float R = mix(mix(.034, .062, dusk), .05, night), e = acos(clamp(sd, -1., 1.));
			float disc = smoothstep(R, R * mix(.72, .92, max(night, dusk)), e) * clear; vec3 x = normalize(cross(at, vec3(0., 1., 0.))), v = cross(x, at); vec2 m = vec2(dot(d, x), dot(d, v)) / R;
			vec3 face = mix(orb * 2.6, (orb + vec3(.0, .22, .2)) * 2.1, dusk); face = mix(face, orb * (1.12 - .3 * smoothstep(.42, .62, fbm(m * 1.7 + 3., 3)) - .16 * dot(m, m)), night);
			c = mix(c, face, disc);
			if (up > .008) {
				float far = smoothstep(.015, .16, up);
				vec2 p = d.xz / (up + .16), blow = vec2(now * .006, now * .0025); int n = cheap > .5 ? 3 : 6;
				vec2 to = normalize(at.xz + 1e-5) * .13;
				float a = heap(p * 1.5 + blow, n), th = mix(.72, .36, cover), den = smoothstep(th, th + .085, a), b = heap(p * 1.5 + blow + to, cheap > .5 ? 2 : 3);
				float sh = clamp(.62 + (a - b) * 2.4 - smoothstep(th + .1, th + .42, a) * .42, 0., 1.);
				vec3 cl = mix(dim, lit, sh) * mix(1.75, 1., max(max(dusk, night), dull)); float rimlit = pow(max(sd, 0.), 5.) * (1. - den); cl += orb * rimlit * (.25 + .5 * dusk) * clear; cl += orb * night * .1 * pow(max(sd, 0.), 14.);
				c = mix(c, cl, den * far * mix(.94, .72, night));
				// Thin high streaks, and long bars low over the evening sea.
				float veil = smoothstep(.5, .86, fbm(vec2(p.x * .5 + p.y * .32, p.y * 1.7 - p.x * .9) + blow * .6 + 11., n)) * (.28 + .3 * dusk) * clear;
				c = mix(c, mix(lit, r, .25), veil * far * (1. - den) * (1. - .6 * night));
				vec2 q = vec2(atan(d.x, -d.z) * 3.2, up * 34.); float bar = smoothstep(.56, .8, fbm(q + vec2(now * .004, 3.), 4)) * smoothstep(.0, .03, up) * smoothstep(.26, .08, up);
				c = mix(c, mix(dim, lit, .35 + .65 * side), bar * dusk * .8 * clear);
			}
			COLOR = mix(low, c, smoothstep(-.012, .002, y));
		}
	}
}
