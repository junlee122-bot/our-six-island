shader_type spatial;
// What the sea gives back a moment after: laid thinly over the bay, so that the water itself, the lighthouse on it and a float in it stay as they are.
// The shape hangs head down below the water line, broken into short level strokes by every wave. Never a gloss over the whole of it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray shapes : repeat_disable, filter_linear;
uniform vec4 spot[6]; // where in the sky it opened, and how large
uniform vec4 what[6]; // how long ago it reached the water (or -1), which shape, how strong, how long it stays
uniform vec4 ring[12]; // colours that friends laid on the ripples: colour, how long ago
uniform vec3 mid = vec3(26., 0., 46.); uniform float calm = 0.;
uniform float time = 0.;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 C = CAMERA_POSITION_WORLD, o = vec3(0.); float off = distance(C.xz, wp.xz); float n1 = textureLod(waves, wp.xz / 9. + time * .012, 0.).b, n2 = textureLod(waves, wp.xz.yx / 4.3 - time * .02, 1.).b;
	for (int i = 0; i < 6; i++) {
		float a = what[i].x; if (a < 0. || a > what[i].w + 1.) continue;
		vec2 to = spot[i].xz - C.xz; float far = length(to); vec2 dir = to / far, side = vec2(dir.y, -dir.x);
		float ahead = dot(wp.xz - C.xz, dir); if (ahead < 1.) continue;
		float s = far / ahead, lat = dot(wp.xz - C.xz, side) * s, deep = C.y * s - C.y; // where the line of sight would come out behind the water
		if (abs(lat) > spot[i].w * 1.7 || deep > 22.) continue;
		float sway = (textureLod(waves, vec2(lat / 30., deep / 5. - time * .03), 0.).b - .5) * 4.2; float R = spot[i].w * 1.12;
		vec2 p = vec2((lat + sway * (.7 + a * .3)) / R, (deep - .3 - R * .5) / (R * .5)); // flattened: from the walk only a narrow band of the bay shows over the bank if (abs(p.x) > 1.3 || abs(p.y) > 1.3) continue;
		vec4 c = textureLod(shapes, vec3(p.x * .5 / 1.3 + .5, .5 - p.y * .5 / 1.3, what[i].y), 0.);
		float cut = textureLod(waves, vec2(lat / 17., deep / 2.3 + time * .035), 0.).b; float bars = mix(smoothstep(.38, .56, cut), .8, calm * .6);
		float on = smoothstep(0., mix(.22, .8, calm), a) * (1. - smoothstep(what[i].w * .45, what[i].w, a));
		o += c.rgb * c.rgb / max(max(c.r, max(c.g, c.b)), .001) * bars * on * what[i].z;
	}
	for (int i = 0; i < 12; i++) { // one narrow band after another, each its own colour: they are never stirred together
		float a = ring[i].w; if (a < 0. || a > 11.) continue;
		float d = distance(wp.xz, mid.xz + vec2(float(i % 3) - 1., float(i % 2)) * 5.) + (n1 - .5) * 2.2, at = 1. + a * 2.1, w = .16 + a * .035;
		float band = exp(-pow((d - at) / w, 2.)) + .4 * exp(-pow((d - at + 1.5 + a * .1) / w, 2.));
		o += ring[i].rgb * band * smoothstep(.36, .6, n2) * smoothstep(0., .8, a) * (1. - smoothstep(6., 11., a)) * 1.1;
	}
	ALBEDO = o; ALPHA = 1.;
}
