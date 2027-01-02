#include "noise.gdshaderinc"
#include "litter.gdshaderinc"
uniform float k_snow = 1.; uniform float k_wet = 1.; uniform float k_grain = 1.; uniform float k_puff = 0.;
uniform float k_ground = 0.; uniform float k_sway = 0.; uniform float k_bury = 0.; uniform float k_glow = 0.;
uniform float rough = .82; uniform float metal = 0.; uniform float sss = 0.; uniform float leaf = 0.;
uniform bool use_tex = false; uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float k_thin = 0.; uniform vec3 k_tint = vec3(1.); // a wash of colour over plain plaster
uniform float k_tree = 0.; uniform vec3 sum_a : source_color; uniform vec3 sum_b : source_color; uniform vec3 aut_a : source_color; uniform vec3 aut_b : source_color; uniform vec3 aut_c : source_color; // season.gd
uniform float green = 0.; uniform float turn = 0.; uniform float bare = 0.; uniform float dry = 0.; uniform float k_dry = 0.; uniform float k_gone = 0.; // 1: flowers, away for the winter; 2: fruit, picked all at once
uniform float lie = -1.; // how much snow lies on this; below nothing: whatever falls now
global uniform vec3 g_player;
global uniform float g_cut;
varying vec3 wp; varying vec3 wn; varying vec3 col; varying float lamp;

void vertex() {
	float lay = lie < 0. ? g_snow : lie;
	col = to_linear(COLOR.rgb);
	if (k_tree > .5) { // every leaf and every tree at its own pace. CUSTOM0: where the leaf hangs; trunk 0, leaf 1, the soft middle 2, twig 3, each with a number of its own
		float part = floor(CUSTOM0.a * .5 + .001), h = CUSTOM0.a - part * 2., own = h31(floor(MODEL_MATRIX[3].xyz * 3.) + 1.) - .5;
		float gone = clamp(bare * 1.2 - .1 + own * .5 * (1. - abs(bare * 2. - 1.)), 0., 1.), size = 1.;
		if (part > 2.5) size = smoothstep(.12, .5, gone);
		else if (part > 1.5) size = 1. - smoothstep(.12, .55, gone);
		else if (part > .5) size = 1. - smoothstep(h * .86, h * .86 + .14, gone);
		VERTEX = mix(CUSTOM0.xyz, VERTEX, size);
		if (part > .5 && part < 2.5) {
			float k = fract(h * 7.3), t = smoothstep(0., 1., clamp(turn * 1.9 - h * .5 - .2 + own * .5, 0., 1.));
			vec3 s = mix(sum_a, sum_b, k), a = k < .5 ? mix(aut_a, aut_b, k * 2.) : mix(aut_b, aut_c, k * 2. - 1.);
			if (part > 1.5) { s = sum_a * .82; a = mix(aut_a, aut_b, .4) * .84; }
			col = mix(mix(col, s, smoothstep(h * .6, h * .6 + .4, green)), a, t);
		}
	}
	if (k_gone > 1.5) VERTEX *= step(bare, .45 + .3 * h31(floor(MODEL_MATRIX[3].xyz * 3.) + 1.));
	else if (k_gone > .5) VERTEX *= 1. - smoothstep(.1, .6, bare);
	VERTEX.y += k_puff * lay * smoothstep(.45, .95, NORMAL.y);
	if (k_sway > 0. || k_bury > 0.) {
		vec3 ip = MODEL_MATRIX[3].xyz;
		float sw = sin(g_time * 1.7 + ip.x * .8 + ip.z * 1.1) + .5 * sin(g_time * 4.1 + ip.x * 3. + ip.z * 2.);
		VERTEX.xz += k_sway * g_wind * sw * (VERTEX.y + .12);
		VERTEX.y *= 1. - k_bury * lay;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	lamp = 0.;
	if (k_glow > 0.) { // as it grows dark one house after another puts its light on, and in the morning out: never all in one blink. Indoors the room sees to it
		vec3 o = MODEL_MATRIX[3].xyz; float late = h31(floor(o * 1.7) + 3.);
		lamp = o.x > 600. ? g_glow : g_glow * smoothstep(late * .36, late * .36 + .12, g_glow);
	}
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	// What stands between the camera and you turns to a fine screen.
	if (g_cut > .5 && k_thin < .5 && !IN_SHADOW_PASS) {
		vec3 p = (VIEW_MATRIX * vec4(g_player, 1.)).xyz;
		float by = leaf > 0. ? .1 : 1.1; // a branch may hang right before your face; a wall beside you stays whole
		float low = g_player.y - .35 - wp.y; // below your knees the screen closes little by little: a trunk cut straight through would stand there like a black plate
		if (VERTEX.z > p.z + by && low < 1.3) {
			vec2 at = VERTEX.xy * (p.z / VERTEX.z) - p.xy;
			float d = length(at * vec2(1., .8)), close = smoothstep(1.4, .4, VERTEX.z - p.z), keep = smoothstep(mix(2., .75, close), mix(4.2, 1.5, close), d); keep = max(keep, max(smoothstep(0., 1.3, low), smoothstep(by + (leaf > 0. ? .2 : .8), by, VERTEX.z - p.z))); // and no cut across a trunk that leans towards you
			vec2 q = floor(mod(FRAGCOORD.xy, 4.)); float b = fract(dot(q, vec2(.5, .25)) + dot(floor(q * .5), vec2(.125, .3125)));
			if (keep < .14 + .86 * b && keep < .999) discard;
		}
	}
	vec3 n = normalize(wn);
	if (k_sway > 0.) NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	vec3 c = use_tex ? texture(tex, UV).rgb : col;
	float n1 = vn(wp * 2.3), n2 = vn(wp * 9.);
	if (k_dry > 0.) c = mix(c, vec3(.44, .36, .17) * (.55 + 1.5 * c.g), k_dry * dry * (.55 + .45 * n1));
	c *= 1. + k_grain * ((n1 - .5) * .2 + (n2 - .5) * .12);
	if (k_ground > 0. && litter > .01 && n.y > .9) { vec4 l = leaves_on(wp.xz, 1. - smoothstep(.035, .1, max(fwidth(wp.x), fwidth(wp.z)))); c = mix(c, l.rgb, l.a * step(.45, h31(vec3(floor(wp.xz * .9), 4.)) + .25 * n1)); }
	float up = smoothstep(0., .35, n.y);
	c *= 1. - k_wet * g_wet * (.18 + .24 * up);
	float r = mix(rough, .3, k_wet * g_wet * .8);
	if (k_ground > 0.) {
		float pud = smoothstep(.54, .62, vn(vec3(wp.xz * .42, 3.)) * .75 + n1 * .25) * smoothstep(.2, .9, g_wet) * smoothstep(.9, .99, n.y);
		vec2 q = wp.xz * 1.6; float hh = h31(vec3(floor(q), 1.)), t = fract(g_time * .9 + hh);
		vec2 f = fract(q) - .5 - (hh - .5) * .4; float d = length(f);
		float ring = smoothstep(.06, 0., abs(d - t * .42)) * (1. - t) * g_rain;
		c = mix(c, c * .32, pud); r = mix(r, .07, pud);
		vec3 bent = normalize(vec3(f.x / max(d, .001) * ring * .3, 1., f.y / max(d, .001) * ring * .3));
		n = normalize(mix(n, bent, max(pud, ring * .6)));
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	}
	float edge = (n1 - .5) * .5 + (n2 - .5) * .22;
	float lay = lie < 0. ? g_snow : lie;
	float s = k_snow * smoothstep(0., .16, lay * 1.35 - .62 + wn.y * .62 + edge * .55 - (1. - wn.y) * .25) * smoothstep(.12, .42, wn.y) * step(.01, lay);
	s = clamp(s, 0., 1.);
	c *= k_tint;
	ALBEDO = mix(c, vec3(.86, .9, .95) * (.97 + .05 * n2), s);
	ROUGHNESS = mix(r, .8, s); METALLIC = metal * (1. - s); SPECULAR = .4;
	if (sss > 0.) SSS_STRENGTH = sss;
	if (leaf > 0.) BACKLIGHT = c * leaf * (1. - s);
	EMISSION = col * vec3(1., .5, .16) * k_glow * (.015 + lamp);
}
