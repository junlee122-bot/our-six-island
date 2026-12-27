shader_type canvas_item;
// Soot on the glass of your own eyes: thick at the rim, a few dabs further in, sliding down as it goes. The middle stays clear.
uniform float amount = 0.; uniform float run = 0.;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * f * (f * (f * 6. - 15.) + 10.); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { float s = 0., a = .5; for (int i = 0; i < 4; i++) { s += a * n(p); p = mat2(vec2(.8, .6), vec2(-.6, .8)) * p * 2.03 + 7.1; a *= .5; } return s; }
void fragment() {
	vec2 q = (UV - .5) * vec2(1.78, 1.), p = q - vec2(0., .035 * run * run * (.4 + n(vec2(q.x * 9., 1.))));
	float d = length(q * vec2(.62, 1.)), b = fb(p * 4.6 + 3.);
	float k = smoothstep(.66, .86, b + smoothstep(.3, .68, d) * .5);
	k = max(k, smoothstep(.66, .78, fb(p * 3.1 + 40.)) * smoothstep(.1, .3, d) * .7);
	COLOR = vec4(vec3(.075, .062, .056) + .05 * fb(p * 30.), k * amount * .9);
}
