shader_type spatial;
// One firework: points that open out into a shape somebody made. Where each is follows from `age` alone, so that whoever comes late sees it as old as it is.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float age = -9.; // since it opened; before that a spark climbs
uniform float size = 3.; uniform float high = 12.; uniform float soft = 1.; uniform float calm = 0.;
varying float lit; varying vec3 tint; varying vec2 q;
void vertex() {
	vec4 d = INSTANCE_CUSTOM; tint = COLOR.rgb; q = VERTEX.xy; // d: where it belongs, a number of its own, what it is
	vec2 p = d.xy; vec2 way = normalize(p + 1e-4); float w = .1, l = 1.; lit = 0.;
	if (d.w < 1.5) {
		float a = max(age, 0.), e = mix(1. - exp(-a * 4.2), 1., calm), fall = max(a - .8, 0.);
		p = p * size * e; p.y -= fall * fall * mix(.3, .9, d.w) * (1. - calm); p.x += a * a * .09 * (1. - calm);
		float end = mix(1.5, 2.3, d.z); lit = step(0., age) * smoothstep(0., mix(.05, .7, calm), a) * (1. - smoothstep(end, end + .9, a));
		w = mix(.15, .085, d.w) * (.6 + size * .06); l = 1. + (13. * exp(-a * 2.4) + 1.2) * (1. - d.w) * (1. - calm);
		if (d.w > .5) { lit *= (1. - calm) * step(.25, a) * (.3 + .7 * step(.4, fract(d.z * 17. + a * (3. + d.z * 4.)))); tint = mix(tint, vec3(1., .86, .6), .5); }
		else tint = mix(tint, vec3(1.), .55 * exp(-a * 5.) * (1. - calm));
	} else { // the climb
		float u = (age + .7 - d.z * .16) / .7; lit = step(0., u) * step(u, 1.) * (1. - calm) * (1. - d.z) * .6; p = vec2(sin(u * 9.) * .06, -high * (1. - u) * (1. - u) * step(0., u)); way = vec2(0., 1.); w = .11; l = 3.; tint = vec3(1., .82, .55);
	}
	vec3 at = (MODEL_MATRIX * vec4(p, 0., 1.)).xyz, x = normalize(mat3(MODEL_MATRIX) * vec3(way, 0.)), back = normalize(CAMERA_POSITION_WORLD - at), y = normalize(cross(back, x));
	float px = distance(CAMERA_POSITION_WORLD, at) * .0016; if (w < px) { lit *= w / px; w = px; } // never thinner than can be drawn
	at += x * q.x * w * l + y * q.y * w; if (lit < .004) at = vec3(0., -900., 0.);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.);
}
void fragment() { float r = dot(q, q); if (r > 1.) discard; ALBEDO = tint * tint * lit * soft * (exp(-r * 3.4) * 2.9 + .4 * (1. - r)); }
