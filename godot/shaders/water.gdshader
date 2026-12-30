shader_type spatial;
// Water you can see into. What lies below is dimmed by how deep it lies, straight down, so the colour belongs to the
// place and not to where you stand. All its movement comes from one small picture (water.res), whose smaller copies are
// calm: far away nothing flickers. There are no drawn outlines on it; white is only where it breaks on something.
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;
#include "noise.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap; // which way it leans (rg), how high it stands (b), a net of light (a)
uniform vec3 deep : source_color = vec3(.12, .36, .42); uniform vec3 shallow : source_color = vec3(.4, .7, .66);
uniform float clear = 1.; // how much of what lies below is gone after a metre
uniform float size = 1.; uniform float chop = .2; uniform float flow = .1; // waves: metres, how steep, metres a second
uniform float river = 0.; uniform float along = 0.; uniform float sea = 0.; uniform float fall = 0.; uniform float side = 0.;
uniform vec4 feet[3]; // where the waterfalls come down: x, z, half as wide, height
global uniform vec3 g_rim; global uniform vec3 g_mid; global uniform vec3 g_orb; global uniform vec3 g_at; // the sky, to give back
global uniform vec4 g_beam; // the lighthouse: x, z, which way, how bright
varying vec3 wp; varying vec2 uvv; varying vec3 lp;

vec2 lean(vec2 p) { return texture(waves, p).rg * 2. - 1.; }
vec3 world(vec2 uv, mat4 ip, mat4 iv) { vec4 p = ip * vec4(uv * 2. - 1., texture(depth_tex, uv).x, 1.); return (iv * vec4(p.xyz / p.w, 1.)).xyz; }
/** Small facets that catch the light as they rock: one short stroke to a cell, lying across the way to the light. Too far off to be told apart they become their own average. */
float spark(vec2 p, float cell, vec3 V, vec3 L, vec2 lie, float rough, float t) {
	vec3 h = normalize(V + L); float rr = rough * rough * h.y * h.y + 1e-4, hh = dot(h.xz - lie * h.y, h.xz - lie * h.y); // how far the water would have to lean to send you the light
	vec2 to = normalize(L.xz + 1e-4), q = vec2(dot(p, vec2(-to.y, to.x)) / 2.1, dot(p, to)) / cell, fw = fwidth(q); if (hh > rr * 2.6) return 0.;
	float near = 1. - smoothstep(.25, .8, max(fw.x, fw.y)), wide = exp(-hh / (rr * .34));
	if (near < .01) return wide * .16;
	vec2 i = floor(q), f = fract(q) - .5; float r = h31(vec3(i, 3.)), r2 = h31(vec3(i, 17.)), turn = t * (.7 + r) + r2 * 6.283;
	vec3 m = normalize(vec3(lie.x + (r - .5 + .35 * sin(turn)) * rough, 1., lie.y + (r2 - .5 + .35 * cos(turn * 1.13)) * rough));
	float hit = smoothstep(mix(.955, .985, smoothstep(.15, .5, L.y)), .998, dot(reflect(-V, m), L));
	f -= (vec2(r, r2) - .5) * vec2(.35, .5); f.y += f.x * f.x * (r - .5) * 1.2; float w = mix(.16, .34, r2); float shape = smoothstep(1., .35, length(vec2(f.x / w, f.y / .13)));
	return mix(wide * .16, hit * shape + wide * .05, near);
}
/** Rings where drops fall, a new place for each. */
vec2 drops(vec2 p, float t) {
	vec2 c = floor(p); float r = h31(vec3(c, 5.)), k = t + r, n = floor(k), u = k - n; vec2 f = fract(p) - .5 - (vec2(h31(vec3(c, n)), h31(vec3(c.yx, n + 40.))) - .5) * .5; float d = length(f);
	return f / max(d, .02) * smoothstep(.028, 0., abs(d - u * .24)) * (1. - u) * sqrt(u);
}
void vertex() { if (sea > .5) VERTEX.y += sin(VERTEX.x * .23 + g_time * .9) * .05 + sin(VERTEX.z * .31 - g_time * 1.1) * .05 - .02; uvv = UV; lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	if (side > .5) { ALBEDO = deep * .8; ALPHA = .8; ROUGHNESS = .1; }
	else {
		vec3 V = normalize(CAMERA_POSITION_WORLD - wp); float off = -VERTEX.z;
		// ---- how it lies
		vec2 p = along > .5 ? vec2(uvv.x, uvv.y - g_time * flow) : wp.xz, w = vec2(1., -.6) * g_time * (along > .5 ? .03 : .06 + flow);
		vec2 lie = (lean(p / (size * 7.) + w / size * .11) + lean(p.yx / (size * 4.3) + w.yx / size * .17 + .37) * .75) * chop + lean(p / (size * 1.9) - w / size * .4) * chop * .32;
		if (sea > .5 && off > 30.) lie = mix(lie, lean(wp.xz / 46. + g_time * .008) * chop * .8, smoothstep(30., 160., off));
		float high = texture(waves, p / (size * 9.) + w / size * .08).b;
		vec2 ring = g_rain > .01 ? (drops(wp.xz * .95, g_time * .8) + drops(wp.xz * 1.35 + 9.3, g_time * 1.05)) * g_rain * (1. - smoothstep(18., 44., off)) : vec2(0.);
		// Where a curtain of water lands: a restless ring of foam, and rings running out from it.
		float land = 0.;
		if (fall > .5) { float r2 = length(lp.xz), hit = mix(1.281, .634, step(3.4, wp.y)), o = r2 - hit; vec2 od = lp.xz / max(r2, .01); float chop_ = vn(vec3(lp.xz * 9., g_time * 3.2)) * .6 + vn(vec3(lp.xz * 21., g_time * 5.)) * .4;
			float on = step(r2, 4.) * step(wp.y, 4.2) * step(length(wp.xz), 4.); land = smoothstep(.15, .0, abs(o) - .02 + (chop_ - .5) * .13) * smoothstep(.3, .65, chop_ + .12) * on;
			lie += od * sin(abs(o) * 30. - g_time * 8.) * exp(-abs(o) * 5.) * on * .14 * sign(o) + vec2(chop_ - .5) * land * .3; }
		if (along > .5) for (int i = 0; i < 3; i++) { vec2 o = wp.xz - feet[i].xy; if (abs(wp.y - feet[i].w) < 1.6) { // and at the foot of each fall
			float d = max(abs(o.x) - feet[i].z, 0.) + max(o.y, -o.y * 2.), ch = texture(waves, wp.xz * .55 - vec2(0., g_time * .35)).b * .6 + texture(waves, wp.xz.yx * 1.3 + vec2(g_time * .3, 0.)).b * .4;
			land = max(land, smoothstep(.0, .22, ch - .18 - d * .24)); lie += normalize(o + .01) * sin(d * 9. - g_time * 6.) * exp(-d * 1.1) * .12; } }
		vec3 n = normalize(vec3(-lie.x - ring.x * .5, 1., -lie.y - ring.y * .5)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);

		// ---- what lies below, bent a little: the deeper the more, and never at the very edge
		vec3 b0 = world(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX); float thick = max(0., VERTEX.z - (VIEW_MATRIX * vec4(b0, 1.)).z), d0 = clamp(wp.y - b0.y, 0., 30.);
		vec2 uv = SCREEN_UV + (VIEW_MATRIX * vec4(n.x, 0., n.z, 0.)).xy * vec2(1., -1.) * min(d0, 1.6) * .11 * PROJECTION_MATRIX[1][1] / max(off, 1.) * smoothstep(0., .25, thick);
		vec3 b1 = world(uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX); if (b1.y > wp.y - .02) { uv = SCREEN_UV; b1 = b0; }
		// Far off along the water the ground is no longer seen; from above it still is.
		float open_ = sea * smoothstep(6., 40., off * (1. - V.y) * (1. - V.y)), dp = mix(clamp(wp.y - b1.y, 0., 4.6), 4.6, open_), way = dp * mix(1.55, 1., clamp(V.y, 0., 1.)); // a slanting look goes a longer way
		vec3 through = exp(-way * clear * vec3(1.15, .42, .47)) * (1. - open_); float murk = mix(1. - exp(-way * clear * .62), 1., open_);
		vec3 bed = textureLod(screen, uv, 0.).rgb;
		// The sun through the waves draws a net on the ground, soft and only where it is shallow.
		if (dp < 3. && off < 40. && g_wet < .9 && g_at.y > .1 && fall < .5) { vec2 cq = (b1.xz + g_at.xz * dp * .5) / 2.6; float net = min(textureLod(waves, cq + g_time * .013, off * .08).a, textureLod(waves, cq * .83 - g_time * .011 + .4, off * .08).a);
			bed *= 1. + 1.1 * smoothstep(.03, .5, net) * smoothstep(.04, .35, dp) * exp(-dp * 1.1) * g_lit * smoothstep(.1, .5, g_at.y) * (1. - g_wet) * (1. - smoothstep(12., 40., off)); }
		vec3 body = mix(shallow, deep, 1. - exp(-way * (sea > .5 ? .42 : .9))) * (.93 + .14 * high);

		// ---- white: a line that comes and goes on the sand, a thin one round whatever stands in it
		float foam = 0.;
		if (d0 < .75 || thick < .1) { float lace = textureLod(waves, wp.xz * .42 + vec2(g_time * .02, high * .25), off * .035).a * .55 + textureLod(waves, wp.xz * .9 - g_time * .02, off * .07).b * .6;
		if (sea > .5) { float slow = texture(waves, wp.xz / 34. + g_time * .006).b * 6., in_ = .5 + .5 * sin(g_time * .75 + slow), gentle = smoothstep(.02, .3, thick) ;
			float edge = .03 + .10 * in_; foam = smoothstep(edge + .05 + lace * .05, edge - .02, d0) * .9;
			float far_ = .5 - .34 * fract(g_time * .075 + slow * .3), fade = sin(fract(g_time * .075 + slow * .3) * 3.1416); foam = max(foam, smoothstep(.055, .0, abs(d0 - far_) - .015) * smoothstep(.34, .6, lace) * fade * .75 * gentle); }
		foam = max(foam, smoothstep(.04, .0, thick - lace * .04) * lace * mix(.4, .9, g_lit) * (1. - smoothstep(25., 60., off))); }
		foam = clamp(max(foam, land), 0., 1.);
		float ice = 0., crack = 0.; if (river > .5 && g_snow > .01 && dp < 1.2) { ice = g_snow * smoothstep(.62, .3, dp + (textureLod(waves, wp.xz / 9., 0.).b - .5) * .7); crack = smoothstep(.45, .8, textureLod(waves, wp.xz / 5., off * .03).a); }

		// ---- the sky on it, more the flatter you look
		vec3 m = normalize(vec3(n.x * .55, 1., n.z * .55)), R = reflect(-V, m); R.y = abs(R.y); float low = 1. - smoothstep(.15, .5, g_at.y);
		float fr = mix(.02, 1., pow(1. - clamp(dot(V, m), 0., 1.), 4.6)) * mix(.62, .8, sea); vec3 sk = mix(mix(g_rim, g_mid, mix(.62, .2, low)), g_mid, smoothstep(.0, .42, R.y)) * mix(vec3(.62, .88, .98), vec3(1.), low);
		vec3 warm = g_orb * (1. + 1.7 * low * g_lit) * (1. - ice); float dry = (1. - g_rain) * (1. - .7 * foam);
		float glit = spark(wp.xz, mix(.17, .34, low), V, normalize(g_at), lie * .5, mix(.32, .42, low), g_time * 1.7) + spark(wp.xz + 31., mix(.36, .7, low), V, normalize(g_at), lie * .5, mix(.26, .34, low), g_time * 1.2) * .8;

		vec3 paint = mix(body * murk, vec3(.95, .985, .97), foam); vec3 glow_ = bed * through * (1. - foam);
		paint = mix(paint, mix(vec3(.60, .80, .90), vec3(.88, .95, .99), crack * .7 + .3 * high), ice * .92); glow_ *= 1. - ice * .92; fr *= 1. - .75 * max(foam, ice);
		ALBEDO = paint * (1. - fr) * mix(.72, 1., g_lit); EMISSION = glow_ * (1. - fr) + sk * fr * .9 + warm * glit * dry * mix(.35, 1., smoothstep(.2, .7, g_lit)) + vec3(.55, .70, .74) * (length(ring) * .16 + dot(ring, vec2(.7)) * .08) * (.2 + g_lit);
		if (sea > .5 && g_beam.w > .01) { // the lighthouse lays a road of light over the water, broken by every wave
			vec2 r_ = wp.xz - g_beam.xy; float ds = length(r_), an = atan(r_.x, r_.y) - g_beam.z; an = abs(mod(an + 3.14159, 6.28318) - 3.14159);
			float road = exp(-an * an / .011) + .16 * exp(-an * an / .09), reach = smoothstep(4., 16., ds) * exp(-ds / 95.); vec2 o = r_ / max(ds, 1.), q = vec2(dot(wp.xz, vec2(-o.y, o.x)), ds);
			float bits = smoothstep(.46, .78, texture(waves, q / vec2(6.5, 3.) + vec2(0., g_time * .06)).b) * .8 + smoothstep(.5, .8, texture(waves, q / vec2(3., 1.4) - vec2(0., g_time * .09)).b) * .6;
			EMISSION += vec3(1., .80, .47) * g_beam.w * g_beam.w * (1. - .9 * smoothstep(.2, .6, g_lit)) * road * reach * (.42 + bits * 1.5); }
		if (sea > .5) { // and where it ends it is the sky's own edge
			float end = smoothstep(180., 560., off); ALBEDO *= 1. - end; EMISSION = mix(EMISSION, g_rim * mix(vec3(.80, .93, 1.), vec3(1.), low), end); }
		ROUGHNESS = .6; SPECULAR = .1; METALLIC = 0.;
	}
}
// The sun's own light is in the small strokes above. A lamp leaves a soft broken streak. What throws a shadow has thrown it on the ground below already: up here it is only half as dark.
void light() {
	float to = clamp(dot(NORMAL, LIGHT), 0., 1.);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += to * mix(.45, 1., ATTENUATION) * LIGHT_COLOR / PI;
	else { DIFFUSE_LIGHT += to * ATTENUATION * LIGHT_COLOR / PI; SPECULAR_LIGHT += pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.), 160.) * ATTENUATION * LIGHT_COLOR * .5; }
}
