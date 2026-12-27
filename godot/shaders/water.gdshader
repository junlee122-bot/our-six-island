shader_type spatial;
// Bends what lies below, tints it by depth, foams where it meets the bank.
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;
#include "noise.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 deep : source_color = vec3(.12, .36, .42); uniform vec3 shallow : source_color = vec3(.4, .7, .66);
uniform float flow = .5; uniform float river = 0.; uniform float clear = 2.4; uniform float side = 0.; uniform float along = 0.; uniform float sea = 0.; uniform float fall = 0.; // a bowl with water dropping into it
global uniform vec3 g_rim; global uniform vec3 g_mid; global uniform vec3 g_orb; global uniform vec3 g_at; // the sky, for the sea to give back
global uniform vec4 g_beam; // the lighthouse: x, z, which way, how bright
varying vec3 wp; varying vec2 uvv; varying vec3 lp;
float hh(vec2 p) { vec2 q = p + vec2(g_time * flow, 0.); return vn(vec3(q * vec2(1.3, 2.6), g_time * .15)) * .6 + vn(vec3(q * vec2(3.1, 5.) + vec2(g_time * .3, 4.), 1.)) * .3 + vn(vec3(q * 8. - g_time * .5, 2.)) * .1; }
void vertex() { if (sea > .5) VERTEX.y += sin(VERTEX.x * .23 + g_time * .9) * .05 + sin(VERTEX.z * .31 - g_time * 1.1) * .05 - .02; uvv = UV; lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec2 fl = along > .5 ? vec2(-uvv.y, uvv.x) : wp.xz * (sea > .5 ? .55 : 1.); float a = hh(fl), e = .06; vec3 n = normalize(vec3((a - hh(fl + vec2(e, 0.))) * 1.1, 1., (a - hh(fl + vec2(0., e))) * 1.1));
	vec2 q = wp.xz * 1.7; float r = h31(vec3(floor(q), 3.)), t = fract(g_time * .9 + r); vec2 f = fract(q) - .5 - (r - .5) * .4; float d = length(f);
	float ring = smoothstep(.07, 0., abs(d - t * .42)) * (1. - t) * g_rain; n = normalize(n + vec3(f.x, 0., f.y) / max(d, .01) * ring * .35);
	// Where the curtain lands: a restless ring of foam, and rings running out from it.
	float land = 0.; if (fall > .5) { float r2 = length(lp.xz), high = step(3.4, wp.y), hit = mix(1.281, .634, high), off = r2 - hit; vec2 od = lp.xz / max(r2, .01); float chop = vn(vec3(lp.xz * 9., g_time * 3.2)) * .6 + vn(vec3(lp.xz * 21., g_time * 5.)) * .4;
		float on = step(r2, 4.) * step(wp.y, 4.2) * step(length(wp.xz), 4.); land = smoothstep(.16, .0, abs(off) - .02 + (chop - .5) * .13) * smoothstep(.25, .6, chop + .15) * on;
		float w = sin(abs(off) * 34. - g_time * 9.) * exp(-abs(off) * 5.) * on; n = normalize(n + vec3(od.x, 0., od.y) * w * .32 * sign(off) + vec3(chop - .5, 0., chop - .5) * land * .7); }
	if (side > .5) { ALBEDO = deep * .8; ALPHA = .8; ROUGHNESS = .1; }
	else {
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
		vec2 uv = SCREEN_UV + n.xz * .02; float z0 = texture(depth_tex, uv).x; vec4 p0 = INV_PROJECTION_MATRIX * vec4(uv * 2. - 1., z0, 1.); float under = VERTEX.z - p0.z / p0.w;
		if (under < 0.) uv = SCREEN_UV;
		float z1 = texture(depth_tex, SCREEN_UV).x; vec4 p1 = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., z1, 1.); float thick = max(0., VERTEX.z - p1.z / p1.w);
		vec3 bed = textureLod(screen, uv, 0.).rgb; float k = 1. - exp(-max(under, thick * .5) * clear);
		float ice = river * g_snow * smoothstep(.75, .1, thick + (a - .5) * .5);
		float foam = river * smoothstep(.2, .04, thick + (a - .5) * .16) * .55 + smoothstep(.67, .7, a) * smoothstep(.77, .72, a) * .22 * smoothstep(70., 18., -VERTEX.z);
		if (sea > .5) { float w = fract(thick * .55 + g_time * .16 + a * .35); foam = max(foam * .6, smoothstep(1.7, .1, thick) * smoothstep(.8, .97, w) * .8 + smoothstep(.22, .03, thick) * .7); }
		foam = max(foam, land * .85);
		vec3 c = mix(shallow, deep, clamp(thick * 1.1, 0., 1.));
		if (sea > .5) {
			// Straight-down depth, not depth along the view: colour then stays with the sea floor.
			vec4 pr = INV_PROJECTION_MATRIX * vec4(uv * 2. - 1., under < 0. ? z1 : z0, 1.); vec3 bw = (INV_VIEW_MATRIX * vec4(pr.xyz / pr.w, 1.)).xyz; float dp = max(0., wp.y - bw.y);
			float m1 = smoothstep(0., 1.7, dp), m2 = smoothstep(1.7, 4.6, dp);
			c = mix(mix(vec3(.36, .84, .76), vec3(.085, .56, .6), m1), vec3(.03, .27, .44), m2) * (.94 + .12 * a);
			k = mix(.16, .8, smoothstep(0., 1.9, dp)) + .2 * m2;
			// Net of light on the sand, and a scatter of glints on top.
			vec2 cq = bw.xz * .62; float c1 = abs(vn(vec3(cq + vec2(g_time * .16, 0.), g_time * .22)) - .5), c2 = abs(vn(vec3(cq * 1.7 - vec2(0., g_time * .13), 5. + g_time * .2)) - .5);
			bed += vec3(.5, .52, .42) * pow(1. - min(1., (c1 + c2) * 2.6), 3.) * smoothstep(3.2, .3, dp) * smoothstep(0., .25, dp) * (1. - .8 * g_wet);
			foam += smoothstep(.83, .87, vn(vec3(wp.xz * vec2(1.1, 2.3) + g_time * .22, g_time * .5))) * .55 * smoothstep(150., 30., -VERTEX.z);
		}
		ALBEDO = mix(c * k * (sea > .5 ? .8 : .6) + vec3(foam), vec3(.78, .87, .93), ice); EMISSION = bed * (1. - k) * (1. - foam) * (1. - ice) * (sea > .5 ? vec3(.86, 1.04, 1.) : mix(vec3(1.), shallow * 1.5, .5));
		if (sea > .5) { // seen along its back the sea is all sky, with a road of light under the sun
			vec3 V = normalize(CAMERA_POSITION_WORLD - wp); float far = smoothstep(20., 160., -VERTEX.z); vec3 m = normalize(mix(n, vec3(0., 1., 0.), .45 + .3 * far)), R = reflect(-V, m); R.y = abs(R.y);
			float fr = pow(1. - clamp(V.y, 0., 1.), 4.) * .78; float low = 1. - smoothstep(.15, .5, g_at.y); vec3 sk = mix(mix(g_mid * vec3(.62, .84, .98), g_rim, .25 + .75 * low), g_mid, smoothstep(.02, .5, R.y));
			vec2 h1 = normalize(-V.xz), h2 = normalize(g_at.xz + 1e-5); float road = pow(max(dot(h1, h2), 0.), mix(26., 90., far)) * smoothstep(.75, .2, abs(V.y - g_at.y * .7)) , wink = smoothstep(.46, .7, a + .12 * vn(vec3(wp.xz * 2.3, g_time * 1.6)));
			ALBEDO *= 1. - fr; EMISSION = mix(EMISSION, sk * .82, fr) + g_orb * road * (.1 + wink * .9) * fr * (.35 + 2.6 * low); }
		if (sea > .5 && g_beam.w > .01) { // a road of light goes round over the water, broken by every wave
			vec2 r_ = wp.xz - g_beam.xy; float ds = length(r_), an = atan(r_.x, r_.y) - g_beam.z; an = abs(mod(an + 3.14159, 6.28318) - 3.14159);
			float road_ = exp(-an * an / .013) + .22 * exp(-an * an / .1), reach = smoothstep(4., 16., ds) * exp(-ds / 120.);
			float glint = smoothstep(.44, .68, a + .14 * vn(vec3(wp.xz * 2.1, g_time * 1.5))) * .9 + smoothstep(.62, .75, vn(vec3(wp.xz * vec2(.7, 1.6) - g_time * .2, g_time * .3))) * .5;
			EMISSION += vec3(1., .83, .5) * g_beam.w * road_ * reach * (.3 + glint * 1.5);
		}
		ROUGHNESS = mix(.06, .35, ice); SPECULAR = .6; METALLIC = 0.;
	}
}
